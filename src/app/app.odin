package app

import "../session"
import "../ui"

import "base:runtime"
import "core:c"
import "core:fmt"
import "core:log"
import rl "vendor:raylib"
import "vendor:stb/sprintf"

run :: proc() {
	g_logger = log.Logger {
		procedure    = custom_log,
		data         = nil,
		lowest_level = .Info,
	}
	context.logger = g_logger
	defer log.destroy_console_logger(g_logger)

	rl.SetTraceLogCallback(raylib_log)
	rl.SetTargetFPS(60)
	rl.SetConfigFlags({.WINDOW_RESIZABLE, .WINDOW_HIDDEN, .MSAA_4X_HINT})
	rl.InitWindow(900, 600, "Nory")
	defer rl.CloseWindow()

	ui.init_mediaplayer_page()
	defer ui.shutdown_mediaplayer_page()

	rl.ClearWindowState({.WINDOW_HIDDEN})
	for !rl.WindowShouldClose() && !session.should_exit() {
		ui.update_mediaplayer_page()

		rl.BeginDrawing()
		ui.draw_mediaplayer_page()
		rl.EndDrawing()
	}
}

@(private = "file")
g_log_raylib: bool = false

@(private = "file")
g_logger: log.Logger

@(private = "file")
raylib_log :: proc "c" (log_level: rl.TraceLogLevel, text: cstring, args: ^c.va_list) {
	if !g_log_raylib {return}

	context = runtime.default_context()
	context.logger = g_logger

	buffer: [1024]byte
	va := args
	n := sprintf.vsnprintf(&buffer[0], len(buffer), text, va)
	if n < 0 {
		log.error("(raylib) Failed to format raylib trace log message")
		return
	}

	msg_len := min(n, len(buffer) - 1)
	msg := string(buffer[:msg_len])

	#partial switch log_level {
	case .TRACE, .DEBUG:
		log.debugf("(raylib) %s", msg)
	case .INFO:
		log.infof("(raylib) %s", msg)
	case .WARNING:
		log.warnf("(raylib) %s", msg)
	case .ERROR, .FATAL:
		log.errorf("(raylib) %s", msg)
	}
}

@(private = "file")
custom_log :: proc(
	data: rawptr,
	level: log.Level,
	text: string,
	options: log.Options,
	location := #caller_location,
) {
	fmt.printf("[Nory %v] %s \n", level, text)
}
