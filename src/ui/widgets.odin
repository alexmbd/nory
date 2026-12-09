#+private
package ui

import "core:c"
import rl "vendor:raylib"

Mouse_Event :: struct {
	pos:      rl.Vector2,
	pressed:  bool,
	down:     bool,
	released: bool,
}

Slider :: struct {
	value:         c.double,
	bounds:        rl.Rectangle,
	handle_color:  rl.Color,
	fill_color:    rl.Color,
	track_color:   rl.Color,
	hovered_color: rl.Color,
	handle_center: rl.Vector2,
	handle_radius: c.float,
	is_dragging:   bool,
	is_hovered:    bool,
}

// The Label owns the **font** and **text** so at the end you should call `destroy_label`
Label :: struct {
	font:       rl.Font,
	text:       cstring,
	text_color: rl.Color,
	bounds:     rl.Rectangle,
}

// The Icon_Button owns the **rl.Texture2D** in the array so at the end you should call `destroy_icon_button`
Icon_Button :: struct($Count: int) where Count > 0 {
	icons:            [Count]rl.Texture2D,
	bounds:           rl.Rectangle,
	icon_index:       int,
	icon_size:        c.float,
	icon_color:       rl.Color, // NOTE: Assumes the SVG/texture is a solid white icon.
	background_color: rl.Color,
	hovered_color:    rl.Color,
	is_hovered:       bool,
}

@(require_results)
load_font_res :: proc(font_data: rawptr, data_size: c.int, font_size: c.int) -> rl.Font {
	return rl.LoadFontFromMemory(".ttf", font_data, data_size, font_size, nil, 0)
}

load_icon_res :: proc() {
	// TODO: Implement with plutosvg
}

// ---------- MOUSE EVENT ----------

@(require_results)
get_mouse_event :: proc(button: rl.MouseButton) -> Mouse_Event {
	return Mouse_Event {
		pos = rl.GetMousePosition(),
		pressed = rl.IsMouseButtonPressed(button),
		down = rl.IsMouseButtonDown(button),
		released = rl.IsMouseButtonReleased(button),
	}
}

// ---------- SLIDER ----------

@(require_results)
is_slider_dragged :: proc(slider: ^Slider, event: Mouse_Event) -> bool {
	if slider == nil {return false}

	if slider.is_dragging {
		val :=
			(event.pos.x - slider.bounds.x) / slider.bounds.width if slider.bounds.width > 0 else 0
		slider.value = cast(c.double)clamp(val, 0, 1)
		if event.released {slider.is_dragging = false}
	} else {
		hit_rect := rl.Rectangle {
			slider.bounds.x - 4.0,
			slider.bounds.y - 4.0,
			slider.bounds.width + 8.0,
			slider.bounds.height + 8.0,
		}
		slider.is_hovered =
			rl.CheckCollisionPointRec(event.pos, hit_rect) ||
			rl.CheckCollisionPointCircle(event.pos, slider.handle_center, slider.handle_radius)
		if slider.is_hovered && event.pressed {
			slider.is_dragging = true
			val :=
				(event.pos.x - slider.bounds.x) / slider.bounds.width if slider.bounds.width > 0 else 0
			slider.value = cast(c.double)clamp(val, 0, 1)
		}
	}
	return slider.is_dragging
}

draw_slider :: proc(slider: ^Slider) {
	if slider == nil {return}

	rl.DrawRectangleRounded(slider.bounds, 1, 4, slider.track_color)

	fill_rect := slider.bounds
	fill_rect.width = fill_rect.width * cast(c.float)slider.value
	rl.DrawRectangleRounded(fill_rect, 1, 4, slider.fill_color)

	if slider.is_hovered {
		fill_rect_outline := rl.Rectangle {
			fill_rect.x - 1,
			fill_rect.y - 1,
			fill_rect.width + 2,
			fill_rect.height + 2,
		}
		rl.DrawRectangleRoundedLinesEx(fill_rect_outline, 1, 4, 4, slider.hovered_color)
	}

	slider.handle_center = rl.Vector2 {
		slider.bounds.x + fill_rect.width,
		slider.bounds.y + slider.bounds.height * 0.5,
	}
	rl.DrawCircleV(slider.handle_center, slider.handle_radius, slider.handle_color)

	if (slider.is_hovered) {
		rl.DrawRing(
			slider.handle_center,
			(slider.handle_radius * 1.25) - 2,
			(slider.handle_radius * 1.25) + 2,
			0,
			360,
			32,
			slider.hovered_color,
		)}
}

// ---------- LABEL ----------

destroy_label :: proc(label: ^Label) {
	if label == nil {return}

	rl.UnloadFont(label.font)
	delete(label.text)
	label^ = {}
}

draw_label :: proc(label: Label) {
	pos: rl.Vector2
	pos.x = label.bounds.x
	pos.y = label.bounds.y
	rl.DrawTextEx(
		label.font,
		label.text,
		pos,
		cast(c.float)label.font.baseSize,
		1,
		label.text_color,
	)
}

// ---------- ICON BUTTON ----------

destroy_icon_button :: proc(button: ^Icon_Button($Count)) {
	if button == nil {return}

	for i in button.icons {
		rl.UnloadTexture(i)
	}
}

@(require_results)
is_button_clicked :: proc(button: ^Icon_Button($Count), event: Mouse_Event) -> bool {
	if button == nil {return false}

	center: rl.Vector2
	center.x = bounds.x + bounds.width * 0.5
	center.y = bounds.y + bounds.height * 0.5
	button.is_hovered = rl.CheckCollisionPointCircle(event.pos, center, bounds.width * 0.75)
	return button.is_hovered && event.pressed
}

draw_button :: proc(button: ^Icon_Button($Count)) {
	if button == nil {return}

	center: rl.Vector2
	center.x = bounds.x + bounds.width * 0.5
	center.y = bounds.y + bounds.height * 0.5
	rl.DrawCircleV(center, bounds.width * 0.75, button.background_color)

	src := rl.Rectangle {
		x      = 0,
		y      = 0,
		width  = cast(c.float)button.icons[button.icon_index].width,
		height = cast(c.float)button.icons[button.icon_index].height,
	}
	rl.DrawTexturePro(
		button.icons[button.icon_index],
		src,
		button.bounds,
		rl.Vector2(0),
		0,
		button.icon_color,
	)

	if (button.is_hovered) {
		rl.DrawRing(
			center,
			(button.bounds.width * 0.85) - 2,
			(button.bounds.width * 0.85) + 2,
			0,
			360,
			32,
			button.hovered_color,
		)
	}
}
