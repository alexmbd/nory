package ui

import "../mediaplayer"

import "core:c"
import rl "vendor:raylib"
import "vendor:raylib/rlgl"

@(private = "file")
Mediaplayer_Page :: struct {}

init_mediaplayer_page :: proc() {
	mediaplayer.init()
}

update_mediaplayer_page :: proc() {
	if rl.IsFileDropped() {
		dropped_files := rl.LoadDroppedFiles()
		defer rl.UnloadDroppedFiles(dropped_files)

		if (dropped_files.count >= 1) {mediaplayer.load_media(dropped_files.paths[0])}
	}

	mediaplayer.update()
}

draw_mediaplayer_page :: proc() {
	rl.ClearBackground(rl.BLACK)

	if mediaplayer.is_ready() {
		target := mediaplayer.get_texture()
		if target.id == 0 || target.width <= 0 || target.height <= 0 {return}

		src := rl.Rectangle{0, 0, cast(f32)target.width, -cast(f32)target.height}
		dst := letterboxed_dst(
			mediaplayer.get_video_width(),
			mediaplayer.get_video_height(),
			cast(c.int64_t)rl.GetScreenWidth(),
			cast(c.int64_t)rl.GetScreenHeight(),
		)

		rlgl.DisableColorBlend()
		rl.DrawTexturePro(target, src, dst, rl.Vector2{0, 0}, 0, rl.WHITE)
		rlgl.EnableColorBlend()
	}
}

shutdown_mediaplayer_page :: proc() {
	mediaplayer.shutdown()
}

@(private = "file")
letterboxed_dst :: proc(video_w, video_h, win_w, win_h: c.int64_t) -> rl.Rectangle {
	if video_w <= 0 || video_h <= 0 || win_w <= 0 || win_h <= 0 {return rl.Rectangle{}}

	video_aspect := cast(c.float)video_w / cast(c.float)video_h
	win_aspect := cast(c.float)win_w / cast(c.float)win_h

	dst: rl.Vector2
	dst.x = cast(c.float)win_h * video_aspect if win_aspect > video_aspect else cast(c.float)win_w
	dst.y = cast(c.float)win_h if win_aspect > video_aspect else cast(c.float)win_w / video_aspect

	return rl.Rectangle {
		x = (cast(c.float)win_w - dst.x) * 0.5,
		y = (cast(c.float)win_h - dst.y) * 0.5,
		width = dst.x,
		height = dst.y,
	}
}
