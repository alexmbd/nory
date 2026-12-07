// mpv (0.42.0)
// mpv client api (2.6.0)

// This is a minimal wrapper for the mpv c library
// This copies the exact names of functions, variables, enums, etc. in the library
// This does not include all of the comments in the original library

// NOTE: The functions used in "Nory" are the only ones implemented here

package mpv

import "core:c"

when ODIN_OS == .Windows {
	foreign import lib "lib/windows/mpv.lib"
}

// ---------- client.h ----------

mpv_handle :: distinct rawptr

mpv_error :: enum c.int {
	MPV_ERROR_SUCCESS              = 0,
	MPV_ERROR_EVENT_QUEUE_FULL     = -1,
	MPV_ERROR_NOMEM                = -2,
	MPV_ERROR_UNINITIALIZED        = -3,
	MPV_ERROR_INVALID_PARAMETER    = -4,
	MPV_ERROR_OPTION_NOT_FOUND     = -5,
	MPV_ERROR_OPTION_FORMAT        = -6,
	MPV_ERROR_OPTION_ERROR         = -7,
	MPV_ERROR_PROPERTY_NOT_FOUND   = -8,
	MPV_ERROR_PROPERTY_FORMAT      = -9,
	MPV_ERROR_PROPERTY_UNAVAILABLE = -10,
	MPV_ERROR_PROPERTY_ERROR       = -11,
	MPV_ERROR_COMMAND              = -12,
	MPV_ERROR_LOADING_FAILED       = -13,
	MPV_ERROR_AO_INIT_FAILED       = -14,
	MPV_ERROR_VO_INIT_FAILED       = -15,
	MPV_ERROR_NOTHING_TO_PLAY      = -16,
	MPV_ERROR_UNKNOWN_FORMAT       = -17,
	MPV_ERROR_UNSUPPORTED          = -18,
	MPV_ERROR_NOT_IMPLEMENTED      = -19,
	MPV_ERROR_GENERIC              = -20,
}

mpv_format :: enum c.int {
	MPV_FORMAT_NONE       = 0,
	MPV_FORMAT_STRING     = 1,
	MPV_FORMAT_OSD_STRING = 2,
	MPV_FORMAT_FLAG       = 3,
	MPV_FORMAT_INT64      = 4,
	MPV_FORMAT_DOUBLE     = 5,
	MPV_FORMAT_NODE       = 6,
	MPV_FORMAT_NODE_ARRAY = 7,
	MPV_FORMAT_NODE_MAP   = 8,
	MPV_FORMAT_BYTE_ARRAY = 9,
}

mpv_event_id :: enum c.int {
	MPV_EVENT_NONE               = 0,
	MPV_EVENT_SHUTDOWN           = 1,
	MPV_EVENT_LOG_MESSAGE        = 2,
	MPV_EVENT_GET_PROPERTY_REPLY = 3,
	MPV_EVENT_SET_PROPERTY_REPLY = 4,
	MPV_EVENT_COMMAND_REPLY      = 5,
	MPV_EVENT_START_FILE         = 6,
	MPV_EVENT_END_FILE           = 7,
	MPV_EVENT_FILE_LOADED        = 8,
	MPV_EVENT_IDLE               = 11, // NOTE: Deprecated enum value used with MPV_ENABLE_DEPRECATED
	MPV_EVENT_TICK               = 14, // NOTE: Deprecated enum value used with MPV_ENABLE_DEPRECATED
	MPV_EVENT_CLIENT_MESSAGE     = 16,
	MPV_EVENT_VIDEO_RECONFIG     = 17,
	MPV_EVENT_AUDIO_RECONFIG     = 18,
	MPV_EVENT_SEEK               = 20,
	MPV_EVENT_PLAYBACK_RESTART   = 21,
	MPV_EVENT_PROPERTY_CHANGE    = 22,
	MPV_EVENT_QUEUE_OVERFLOW     = 24,
	MPV_EVENT_HOOK               = 25,
}

mpv_log_level :: enum c.int {
	MPV_LOG_LEVEL_NONE  = 0, // "no"    - disable absolutely all messages
	MPV_LOG_LEVEL_FATAL = 10, // "fatal" - critical/aborting errors
	MPV_LOG_LEVEL_ERROR = 20, // "error" - simple errors
	MPV_LOG_LEVEL_WARN  = 30, // "warn"  - possible problems
	MPV_LOG_LEVEL_INFO  = 40, // "info"  - informational message
	MPV_LOG_LEVEL_V     = 50, // "v"     - noisy informational message
	MPV_LOG_LEVEL_DEBUG = 60, // "debug" - very noisy technical information
	MPV_LOG_LEVEL_TRACE = 70, // "trace" - extremely noisy
}

mpv_event :: struct {
	event_id:       mpv_event_id,
	error:          c.int,
	reply_userdata: c.uint64_t,
	data:           rawptr,
}

mpv_event_log_message :: struct {
	prefix:    cstring,
	level:     cstring,
	text:      cstring,
	log_level: mpv_log_level,
}

mpv_event_property :: struct {
	name:   cstring,
	format: mpv_format,
	data:   rawptr,
}

wakeup_fn :: proc "c" (d: rawptr) // This callback alias does not exist in the actual header file

@(default_calling_convention = "c")
foreign lib {
	mpv_create :: proc() -> mpv_handle ---
	mpv_terminate_destroy :: proc(ctx: mpv_handle) ---
	mpv_initialize :: proc(ctx: mpv_handle) -> mpv_error ---

	mpv_error_string :: proc(error: mpv_error) -> cstring ---
	mpv_request_log_messages :: proc(ctx: mpv_handle, min_level: cstring) -> mpv_error ---

	mpv_get_property :: proc(ctx: mpv_handle, name: cstring, format: mpv_format, data: rawptr) -> mpv_error ---
	mpv_set_property :: proc(ctx: mpv_handle, name: cstring, format: mpv_format, data: rawptr) -> mpv_error ---
	mpv_set_property_string :: proc(ctx: mpv_handle, name: cstring, data: cstring) -> mpv_error ---
	mpv_set_option_string :: proc(ctx: mpv_handle, name: cstring, data: cstring) -> mpv_error ---
	mpv_observe_property :: proc(mpv: mpv_handle, reply_userdata: c.uint64_t, name: cstring, format: mpv_format) -> mpv_error ---

	mpv_set_wakeup_callback :: proc(ctx: mpv_handle, cb: wakeup_fn, d: rawptr) ---

	mpv_wait_event :: proc(ctx: mpv_handle, timeout: c.double) -> ^mpv_event ---

	mpv_command_async :: proc(ctx: mpv_handle, reply_userdata: c.uint64_t, args: [^]cstring) -> mpv_error ---
}

// ---------- render.h ----------

mpv_render_context :: distinct rawptr

mpv_render_param_type :: enum c.int {
	MPV_RENDER_PARAM_INVALID               = 0,
	MPV_RENDER_PARAM_API_TYPE              = 1,
	MPV_RENDER_PARAM_OPENGL_INIT_PARAMS    = 2,
	MPV_RENDER_PARAM_OPENGL_FBO            = 3,
	MPV_RENDER_PARAM_FLIP_Y                = 4,
	MPV_RENDER_PARAM_DEPTH                 = 5,
	MPV_RENDER_PARAM_ICC_PROFILE           = 6,
	MPV_RENDER_PARAM_AMBIENT_LIGHT         = 7, // NOTE: Deprecated enum value
	MPV_RENDER_PARAM_X11_DISPLAY           = 8,
	MPV_RENDER_PARAM_WL_DISPLAY            = 9,
	MPV_RENDER_PARAM_ADVANCED_CONTROL      = 10,
	MPV_RENDER_PARAM_NEXT_FRAME_INFO       = 11,
	MPV_RENDER_PARAM_BLOCK_FOR_TARGET_TIME = 12,
	MPV_RENDER_PARAM_SKIP_RENDERING        = 13,
	MPV_RENDER_PARAM_DRM_DISPLAY           = 14, // NOTE: Deprecated enum value. Use MPV_RENDER_PARAM_DRM_DISPLAY_V2
	MPV_RENDER_PARAM_DRM_DRAW_SURFACE_SIZE = 15,
	MPV_RENDER_PARAM_DRM_DISPLAY_V2        = 16,
	MPV_RENDER_PARAM_SW_SIZE               = 17,
	MPV_RENDER_PARAM_SW_FORMAT             = 18,
	MPV_RENDER_PARAM_SW_STRIDE             = 19,
	MPV_RENDER_PARAM_SW_POINTER            = 20,
}

mpv_render_update_flag :: enum c.uint64_t {
	MPV_RENDER_UPDATE_FRAME = 0, // bit 0 in the bit_set (1 << 0)
}
mpv_render_update_flags :: distinct bit_set[mpv_render_update_flag;c.uint64_t]

mpv_render_param :: struct {
	type: mpv_render_param_type,
	data: rawptr,
}

mpv_render_update_fn :: proc "c" (cb_ctx: rawptr)

@(default_calling_convention = "c")
foreign lib {
	mpv_render_context_create :: proc(res: ^mpv_render_context, mpv: mpv_handle, params: [^]mpv_render_param) -> mpv_error ---
	mpv_render_context_free :: proc(ctx: mpv_render_context) ---

	mpv_render_context_render :: proc(ctx: mpv_render_context, params: [^]mpv_render_param) -> mpv_error ---

	mpv_render_context_set_update_callback :: proc(ctx: mpv_render_context, callback: mpv_render_update_fn, callback_ctx: rawptr) ---
	mpv_render_context_update :: proc(ctx: mpv_render_context) -> mpv_render_update_flags --- // NOTE: The original func returns c.uint64_t
}

// ---------- render_gl.h ----------

mpv_opengl_init_params :: struct {
	get_proc_address:     proc "c" (ctx: rawptr, name: cstring) -> rawptr,
	get_proc_address_ctx: rawptr,
}

mpv_opengl_fbo :: struct {
	fbo:             c.int,
	w:               c.int,
	h:               c.int,
	internal_format: c.int,
}
