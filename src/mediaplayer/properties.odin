#+private
package mediaplayer

import "../../external/mpv"
import "../session"

import "core:c"
import "core:fmt"
import "core:strings"


// ---------- OBSERVED PROPERTIES ----------

Property_Double_Id :: enum u8 {
	Duration,
	Current_Time,
	Cache_Time,
	Volume,
}

@(private = "file")
PROPERTY_DOUBLE :: [Property_Double_Id]cstring {
	.Duration     = "duration",
	.Current_Time = "time-pos",
	.Cache_Time   = "demuxer-cache-time",
	.Volume       = "volume",
}

Property_Int64_Id :: enum u8 {
	Video_Width,
	Video_Height,
	Frame_Drop_Count,
}

@(private = "file")
PROPERTY_INT64 :: [Property_Int64_Id]cstring {
	.Video_Width      = "dwidth",
	.Video_Height     = "dheight",
	.Frame_Drop_Count = "frame-drop-count",
}

Property_String_Id :: enum u8 {
	Title,
	Filename,
	Video_Codec,
	Hwdec,
	VO,
	AO,
}

@(private = "file")
PROPERTY_STRING :: [Property_String_Id]cstring {
	.Title       = "media-title",
	.Filename    = "filename",
	.Video_Codec = "video-codec",
	.Hwdec       = "hwdec-current",
	.VO          = "current-vo",
	.AO          = "current-ao",
}

Property_Bool_Id :: enum u8 {
	Is_Muted,
	Is_Paused,
	Is_Paused_For_Cache,
	Has_Reached_End,
}

@(private = "file")
PROPERTY_BOOL :: [Property_Bool_Id]cstring {
	.Is_Muted            = "mute",
	.Is_Paused           = "pause",
	.Is_Paused_For_Cache = "paused-for-cache",
	.Has_Reached_End     = "eof-reached",
}

@(require_results)
get_property_double :: proc(id: Property_Double_Id) -> c.double {
	return g_doubles[id]
}

@(require_results)
get_property_int64 :: proc(id: Property_Int64_Id) -> c.int64_t {
	return g_int64s[id]
}

@(require_results)
get_property_string :: proc(id: Property_String_Id) -> cstring {
	return g_strings[id]
}

@(require_results)
get_property_bool :: proc(id: Property_Bool_Id) -> c.bool {
	return g_bools[id]
}

set_property :: proc(userdata: c.uint64_t, prop: mpv.mpv_event_property) {
	// odinfmt: disable
	if userdata == 0 {return}
	if prop.format == mpv.mpv_format.MPV_FORMAT_DOUBLE && userdata > cast(c.uint64_t)len(g_doubles) {return}
    else if prop.format == mpv.mpv_format.MPV_FORMAT_INT64 && userdata > cast(c.uint64_t)len(g_int64s) {return}
    else if prop.format == mpv.mpv_format.MPV_FORMAT_STRING && userdata > cast(c.uint64_t)len(g_strings) {return}
    else if prop.format == mpv.mpv_format.MPV_FORMAT_FLAG && userdata > cast(c.uint64_t)len(g_bools) {return}
	// odinfmt: enable

	#partial switch prop.format {
	case .MPV_FORMAT_DOUBLE:
		{
			index := Property_Double_Id(u8(userdata - 1))
			g_doubles[index] = (cast(^c.double)prop.data)^ if prop.data != nil else 0
		}
	case .MPV_FORMAT_INT64:
		{
			index := Property_Int64_Id(u8(userdata - 1))
			g_int64s[index] = (cast(^c.int64_t)prop.data)^ if prop.data != nil else 0
		}
	case .MPV_FORMAT_FLAG:
		{
			index := Property_Bool_Id(u8(userdata - 1))
			g_bools[index] = prop.data != nil && (cast(^c.int)prop.data)^ != 0
		}
	case .MPV_FORMAT_STRING:
		{
			index := Property_String_Id(u8(userdata - 1))
			free_property_string(index)
			if prop.data != nil {
				src := (cast(^cstring)prop.data)^
				g_strings[index] = strings.clone_to_cstring(string(src) if src != nil else "")
			}
		}
	}
}

reset_properties :: proc() {
	g_doubles = {}
	g_int64s = {}
	g_bools = {}
	for _, id in g_strings {
		free_property_string(id)
	}
}

@(require_results)
observe_property_double :: proc() -> bool {
	for prop, index in PROPERTY_DOUBLE {
		if err := mpv.mpv_observe_property(
			g_mpv_handle,
			cast(c.uint64_t)index + 1,
			prop,
			mpv.mpv_format.MPV_FORMAT_DOUBLE,
		); err < mpv.mpv_error.MPV_ERROR_SUCCESS {
			session.request_exit(
				fmt.tprintf("(mpv_observe_property/%s) %s", prop, mpv.mpv_error_string(err)),
			)
			return false
		}
	}
	return true
}

@(require_results)
observe_property_int64 :: proc() -> bool {
	for prop, index in PROPERTY_INT64 {
		if err := mpv.mpv_observe_property(
			g_mpv_handle,
			cast(c.uint64_t)index + 1,
			prop,
			mpv.mpv_format.MPV_FORMAT_INT64,
		); err < mpv.mpv_error.MPV_ERROR_SUCCESS {
			session.request_exit(
				fmt.tprintf("(mpv_observe_property/%s) %s", prop, mpv.mpv_error_string(err)),
			)
			return false
		}
	}
	return true
}

@(require_results)
observe_property_string :: proc() -> bool {
	for prop, index in PROPERTY_STRING {
		if err := mpv.mpv_observe_property(
			g_mpv_handle,
			cast(c.uint64_t)index + 1,
			prop,
			mpv.mpv_format.MPV_FORMAT_STRING,
		); err < mpv.mpv_error.MPV_ERROR_SUCCESS {
			session.request_exit(
				fmt.tprintf("(mpv_observe_property/%s) %s", prop, mpv.mpv_error_string(err)),
			)
			return false
		}
	}
	return true
}

@(require_results)
observe_property_bool :: proc() -> bool {
	for prop, index in PROPERTY_BOOL {
		if err := mpv.mpv_observe_property(
			g_mpv_handle,
			cast(c.uint64_t)index + 1,
			prop,
			mpv.mpv_format.MPV_FORMAT_FLAG,
		); err < mpv.mpv_error.MPV_ERROR_SUCCESS {
			session.request_exit(
				fmt.tprintf("(mpv_observe_property/%s) %s", prop, mpv.mpv_error_string(err)),
			)
			return false
		}
	}
	return true
}

@(private = "file")
free_property_string :: proc(id: Property_String_Id) {
	if g_strings[id] == nil {return}
	delete(g_strings[id])
	g_strings[id] = nil
}

@(private = "file")
g_doubles: [Property_Double_Id]c.double

@(private = "file")
g_int64s: [Property_Int64_Id]c.int64_t

@(private = "file")
g_strings: [Property_String_Id]cstring

@(private = "file")
g_bools: [Property_Bool_Id]c.bool
