#+private
package mediaplayer

import "../../external/mpv"
import "../session"

import "base:runtime"
import "core:c"
import "core:fmt"
import "core:log"
import "core:sync"
import rl "vendor:raylib"
import "vendor:raylib/rlgl"

// ---------- MEDIA PLAYER STATE ----------

g_is_ready: bool = false

g_mpv_handle: mpv.mpv_handle
g_mpv_render_ctx: mpv.mpv_render_context

g_target_texture: rl.RenderTexture2D

g_mpv_render: bool = true
g_mpv_events: bool = false

init_mpv :: proc() {
	g_mpv_handle = mpv.mpv_create()
	if g_mpv_handle == nil {
		session.request_exit("(init) Failed to initialize mpv")
		return
	}

	if !set_option("vo", "libmpv") ||
	   !set_option("hwdec", "auto") ||
	   !set_option("keep-open", "yes") ||
	   !set_option("vid", "auto") {
		return
	}

	if err := mpv.mpv_initialize(g_mpv_handle); err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(fmt.tprintf("(mpv_initialize) %s", mpv.mpv_error_string(err)))
		return
	}

	if err := mpv.mpv_request_log_messages(g_mpv_handle, "warn");
	   err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(
			fmt.tprintf("(mpv_request_log_messages) %s", mpv.mpv_error_string(err)),
		)
		return
	}

	gl_init_params := mpv.mpv_opengl_init_params {
		get_proc_address = get_proc_address,
	}
	// This variable is usually defined as a macro in the render.h as #define MPV_RENDER_API_TYPE_OPENGL "opengl"
	mpv_render_api_type_opengl: cstring = "opengl"
	init_params := [3]mpv.mpv_render_param {
		{
			type = mpv.mpv_render_param_type.MPV_RENDER_PARAM_API_TYPE,
			data = rawptr(mpv_render_api_type_opengl),
		},
		{
			type = mpv.mpv_render_param_type.MPV_RENDER_PARAM_OPENGL_INIT_PARAMS,
			data = &gl_init_params,
		},
		{type = mpv.mpv_render_param_type.MPV_RENDER_PARAM_INVALID, data = nil},
	}
	if err := mpv.mpv_render_context_create(&g_mpv_render_ctx, g_mpv_handle, &init_params[0]);
	   err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(
			fmt.tprintf("(mpv_render_context_create) %s", mpv.mpv_error_string(err)),
		)
		return
	}

	if !observe_property_double() ||
	   !observe_property_int64() ||
	   !observe_property_string() ||
	   !observe_property_bool() {
		return
	}

	mpv.mpv_render_context_set_update_callback(g_mpv_render_ctx, on_mpv_render, nil)
	mpv.mpv_set_wakeup_callback(g_mpv_handle, on_mpv_events, nil)

	sync.atomic_store(&g_is_ready, true)
}

@(require_results)
handle_event_log_message :: proc(event: ^mpv.mpv_event) -> bool {
	if session.should_exit() {return false}
	msg := cast(^mpv.mpv_event_log_message)event.data
	if msg == nil {return false}

	log.warnf("(%s) %s", msg.prefix, msg.text)
	return true
}

@(require_results)
handle_event_video_reconfig :: proc(event: ^mpv.mpv_event) -> bool {
	if session.should_exit() {return false}
	width: c.int64_t
	height: c.int64_t

	if err := mpv.mpv_get_property(
		g_mpv_handle,
		"dwidth",
		mpv.mpv_format.MPV_FORMAT_INT64,
		&width,
	); err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		log.warnf("(mpv_get_property/dwidth) %s", mpv.mpv_error_string(err))
	}

	if err := mpv.mpv_get_property(
		g_mpv_handle,
		"dheight",
		mpv.mpv_format.MPV_FORMAT_INT64,
		&height,
	); err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		log.warnf("(mpv_get_property/dheight) %s", mpv.mpv_error_string(err))
	}

	if width > 0 && height > 0 {
		rl.UnloadRenderTexture(g_target_texture)
		g_target_texture = rl.LoadRenderTexture(cast(c.int)width, cast(c.int)height)
		if g_target_texture.id != 0 {
			rl.SetTextureFilter(g_target_texture.texture, rl.TextureFilter.BILINEAR)
		}
	} else {
		log.warn("(mpv_get_property/dwidth&dheight) Video dimensions still unavailable")
	}
	return true
}

@(require_results)
handle_event_property_change :: proc(event: ^mpv.mpv_event) -> bool {
	if session.should_exit() {return false}
	prop := cast(^mpv.mpv_event_property)event.data
	if prop == nil {return false}

	set_property(event.reply_userdata, prop^)
	return true
}

@(private = "file")
get_proc_address :: proc "c" (ctx: rawptr, name: cstring) -> rawptr {
	addr := rlgl.GetProcAddress(name)
	context = runtime.default_context()
	if addr == nil && !session.should_exit() {
		session.request_exit("(get_proc_address) OpenGL procedure address is nil")
	}
	return addr
}

@(private = "file")
on_mpv_render :: proc "c" (ctx: rawptr) {
	sync.atomic_store(&g_mpv_render, true)
}

@(private = "file")
on_mpv_events :: proc "c" (data: rawptr) {
	sync.atomic_store(&g_mpv_events, true)
}

@(private = "file", require_results)
set_option :: proc(name: cstring, value: cstring) -> bool {
	if err := mpv.mpv_set_option_string(g_mpv_handle, name, value);
	   err < mpv.mpv_error.MPV_ERROR_SUCCESS {
		session.request_exit(
			fmt.tprintf("(mpv_set_option_string/%s) %s", name, mpv.mpv_error_string(err)),
		)
		return false
	}
	return true
}
