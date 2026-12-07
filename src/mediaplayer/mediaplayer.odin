package mediaplayer

import "../../external/mpv"
import "../session"

import "core:c"
import "core:fmt"
import "core:math"
import "core:sync"
import rl "vendor:raylib"
import "vendor:raylib/rlgl"

init :: proc() {
	if session.should_exit() {return}
	init_mpv()
}

update :: proc() {
	if session.should_exit() {return}

	if !sync.atomic_load(&g_is_ready) {return}

	if sync.atomic_exchange(&g_mpv_events, false) {
		event := mpv.mpv_wait_event(g_mpv_handle, 0)
		if event != nil {
			for event.event_id != mpv.mpv_event_id.MPV_EVENT_NONE {
				#partial switch event.event_id {
				case .MPV_EVENT_LOG_MESSAGE:
					if !handle_event_log_message(event) {return}
				case .MPV_EVENT_VIDEO_RECONFIG:
					if !handle_event_video_reconfig(event) {return}
				case .MPV_EVENT_PROPERTY_CHANGE:
					if !handle_event_property_change(event) {return}
				}

				event = mpv.mpv_wait_event(g_mpv_handle, 0)
				if event == nil {break}
			}
		}
	}

	if sync.atomic_exchange(&g_mpv_render, false) {
		if session.should_exit() {return}
		if mpv.mpv_render_update_flags.MPV_RENDER_UPDATE_FRAME not_in
		   mpv.mpv_render_context_update(g_mpv_render_ctx) {return}

		if g_target_texture.id == 0 ||
		   g_target_texture.texture.width <= 0 ||
		   g_target_texture.texture.height <= 0 {
			return
		}

		rlgl.DisableBackfaceCulling()
		rlgl.Viewport(0, 0, g_target_texture.texture.width, g_target_texture.texture.height)

		fbo := mpv.mpv_opengl_fbo {
			fbo             = cast(c.int)g_target_texture.id,
			w               = g_target_texture.texture.width,
			h               = g_target_texture.texture.height,
			internal_format = 0,
		}

		flip_y: c.int = 1
		render_params := [3]mpv.mpv_render_param {
			{type = mpv.mpv_render_param_type.MPV_RENDER_PARAM_OPENGL_FBO, data = &fbo},
			{type = mpv.mpv_render_param_type.MPV_RENDER_PARAM_FLIP_Y, data = &flip_y},
			{type = mpv.mpv_render_param_type.MPV_RENDER_PARAM_INVALID, data = nil},
		}

		if err := mpv.mpv_render_context_render(g_mpv_render_ctx, &render_params[0]);
		   err < mpv.mpv_error.MPV_ERROR_SUCCESS {
			session.request_exit(
				fmt.tprintf("(mpv_render_context_render) %s", mpv.mpv_error_string(err)),
			)
		}

		rlgl.Viewport(0, 0, rl.GetScreenWidth(), rl.GetScreenHeight())
		rlgl.EnableBackfaceCulling()
	}
}

shutdown :: proc() {
	reset_properties()
	mpv.mpv_render_context_free(g_mpv_render_ctx)
	mpv.mpv_terminate_destroy(g_mpv_handle)
	rl.UnloadRenderTexture(g_target_texture)
}

@(require_results)
is_ready :: proc() -> bool {
	return sync.atomic_load(&g_is_ready)
}

@(require_results)
get_texture :: proc() -> rl.Texture2D {
	return g_target_texture.texture
}

load_media :: proc(file: cstring) {
	if session.should_exit() || !is_ready() {return}

	cmd := [3]cstring{"loadfile", file, nil}
	if err := mpv.mpv_command_async(g_mpv_handle, 0, &cmd[0]);
	   err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(
			fmt.tprintf("(mpv_command_async/loadfile) %s", mpv.mpv_error_string(err)),
		)
	}
}

play :: proc() {
	if session.should_exit() || !is_ready() {return}

	flag: c.int = 0
	if err := mpv.mpv_set_property(g_mpv_handle, "pause", mpv.mpv_format.MPV_FORMAT_FLAG, &flag);
	   err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(fmt.tprintf("(mpv_set_property/pause) %s", mpv.mpv_error_string(err)))
	}
}

pause :: proc() {
	if session.should_exit() || !is_ready() {return}

	flag: c.int = 1
	if err := mpv.mpv_set_property(g_mpv_handle, "pause", mpv.mpv_format.MPV_FORMAT_FLAG, &flag);
	   err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(fmt.tprintf("(mpv_set_property/pause) %s", mpv.mpv_error_string(err)))
	}
}

seek :: proc(seconds: c.double, is_absolute: bool = false) {
	if session.should_exit() || !is_ready() {return}
	if math.is_nan(f64(seconds)) || math.is_inf(f64(seconds)) {return}

	time := fmt.ctprintf("%f", seconds)
	cmd := [4]cstring{"seek", time, "absolute" if is_absolute else "relative", nil}
	if err := mpv.mpv_command_async(g_mpv_handle, 0, &cmd[0]);
	   err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(fmt.tprintf("(mpv_command_async/seek) %s", mpv.mpv_error_string(err)))
	}
}

set_volume :: proc(value: c.double, is_absolute: bool = false) {
	if session.should_exit() || !is_ready() {return}
	if math.is_nan(f64(value)) || math.is_inf(f64(value)) {return}

	vol_value := get_property_double(.Volume)
	vol_value = clamp(value if is_absolute else vol_value + value, 0, 100)
	if err := mpv.mpv_set_property(
		g_mpv_handle,
		"volume",
		mpv.mpv_format.MPV_FORMAT_DOUBLE,
		&vol_value,
	); err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(
			fmt.tprintf("(mpv_set_property/volume) %s", mpv.mpv_error_string(err)),
		)
	}
}

mute :: proc() {
	if session.should_exit() || !is_ready() {return}

	if err := mpv.mpv_set_property_string(g_mpv_handle, "mute", "yes");
	   err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(
			fmt.tprintf("(mpv_set_property_string/mute) %s", mpv.mpv_error_string(err)),
		)
	}
}

unmute :: proc() {
	if session.should_exit() || !is_ready() {return}

	if err := mpv.mpv_set_property_string(g_mpv_handle, "mute", "no");
	   err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(
			fmt.tprintf("(mpv_set_property_string/mute) %s", mpv.mpv_error_string(err)),
		)
	}
}

// ---------- PROPERTIES ----------

@(require_results)
get_duration :: proc() -> c.double {return get_property_double(.Duration)}

@(require_results)
get_current_time :: proc() -> c.double {return get_property_double(.Current_Time)}

@(require_results)
get_cache_time :: proc() -> c.double {return get_property_double(.Cache_Time)}

@(require_results)
get_volume :: proc() -> c.double {return get_property_double(.Volume)}

@(require_results)
get_video_width :: proc() -> c.int64_t {return get_property_int64(.Video_Width)}

@(require_results)
get_video_height :: proc() -> c.int64_t {return get_property_int64(.Video_Height)}

@(require_results)
get_frame_drop_count :: proc() -> c.int64_t {return get_property_int64(.Frame_Drop_Count)}

@(require_results)
get_title :: proc() -> cstring {return get_property_string(.Title)}

@(require_results)
get_filename :: proc() -> cstring {return get_property_string(.Filename)}

@(require_results)
get_video_codec :: proc() -> cstring {return get_property_string(.Video_Codec)}

@(require_results)
get_hwdec :: proc() -> cstring {return get_property_string(.Hwdec)}

@(require_results)
get_vo :: proc() -> cstring {return get_property_string(.VO)}

@(require_results)
get_ao :: proc() -> cstring {return get_property_string(.AO)}

@(require_results)
get_is_muted :: proc() -> bool {return get_property_bool(.Is_Muted)}

@(require_results)
get_is_paused :: proc() -> bool {return get_property_bool(.Is_Paused)}

@(require_results)
get_is_paused_for_cache :: proc() -> bool {return get_property_bool(.Is_Paused_For_Cache)}

@(require_results)
get_has_reached_end :: proc() -> bool {return get_property_bool(.Has_Reached_End)}

@(require_results)
get_has_media :: proc() -> bool {return get_property_double(.Duration) > 0}
