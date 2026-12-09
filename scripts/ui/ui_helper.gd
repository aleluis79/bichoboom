## Utilidades para construir widgets con estilo coherente.
class_name Ui
extends RefCounted

const FONT_YELLOW := Color(1, 0.816, 0.235)
const PANEL_BG := Color(0.13, 0.12, 0.22, 0.94)
const BTN_BLUE := Color(0.22, 0.62, 0.95)
const BTN_GREEN := Color(0.32, 0.75, 0.35)
const BTN_ORANGE := Color(0.95, 0.55, 0.15)
const BTN_GRAY := Color(0.45, 0.47, 0.58)


static func styled_button(text: String, font_size: int = 30, bg: Color = BTN_BLUE, min_size: Vector2 = Vector2(320, 74)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(0.9, 0.9, 0.95))
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.corner_radius_top_left = 16
	normal.corner_radius_top_right = 16
	normal.corner_radius_bottom_left = 16
	normal.corner_radius_bottom_right = 16
	normal.shadow_color = Color(0, 0, 0, 0.35)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 4)
	var hover := normal.duplicate()
	hover.bg_color = bg.lightened(0.15)
	var pressed := normal.duplicate()
	pressed.bg_color = bg.darkened(0.2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func(): AudioManager.play("hover", -8.0))
	b.button_down.connect(func(): AudioManager.play("click"))
	return b


static func icon_button(icon_path: String, min_size: Vector2 = Vector2(70, 70)) -> Button:
	var b := Button.new()
	b.icon = load(icon_path)
	b.expand_icon = true
	b.custom_minimum_size = min_size
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1, 1, 1, 0.14)
	normal.corner_radius_top_left = 14
	normal.corner_radius_top_right = 14
	normal.corner_radius_bottom_left = 14
	normal.corner_radius_bottom_right = 14
	var hover := normal.duplicate()
	hover.bg_color = Color(1, 1, 1, 0.26)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func(): AudioManager.play("hover", -8.0))
	b.button_down.connect(func(): AudioManager.play("click"))
	return b


static func panel(pad: int = 30) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.corner_radius_top_left = 24
	sb.corner_radius_top_right = 24
	sb.corner_radius_bottom_left = 24
	sb.corner_radius_bottom_right = 24
	sb.border_color = Color(1, 1, 1, 0.18)
	sb.set_border_width_all(3)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	p.add_theme_stylebox_override("panel", sb)
	return p


static func title_label(text: String, font_size: int = 72, color: Color = FONT_YELLOW) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.05, 1))
	l.add_theme_constant_override("outline_size", 12)
	return l


static func label(text: String, font_size: int = 28, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.15, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	return l


static func sky_background() -> TextureRect:
	var r := TextureRect.new()
	r.stretch_mode = TextureRect.STRETCH_SCALE
	var grad := Gradient.new()
	grad.set_color(0, Color(0.35, 0.7, 0.98))
	grad.set_color(1, Color(0.65, 0.88, 1))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 64
	gt.height = 512
	r.texture = gt
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r


static func center_box() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	return v