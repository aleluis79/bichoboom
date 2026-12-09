## Efectos visuales: particulas de rotura y puntuaciones flotantes.
extends Node

var world: Node2D
var ui_layer: Control
var _tex: Dictionary = {}


func _ready() -> void:
	_tex = {
		"spark": load("res://assets/particles/spark.png"),
		"dust": load("res://assets/particles/dust.png"),
		"chunk": load("res://assets/particles/chunk.png"),
		"star": load("res://assets/particles/star.png"),
	}


func burst(pos: Vector2, kind: String, amount: int = 12, tint: Color = Color.WHITE) -> void:
	if world == null or not is_instance_valid(world):
		return
	if tint.r > 1.5 or tint.g > 1.5 or tint.b > 1.5:
		tint = Color(tint.r / 255.0, tint.g / 255.0, tint.b / 255.0, tint.a)
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.emitting = false
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 180.0
	p.gravity = Vector2(0, 2200)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.9
	match kind:
		"wood":
			p.texture = _tex["chunk"]
			p.amount = 14
			p.initial_velocity_min = 220.0
			p.initial_velocity_max = 480.0
			p.color = Color(0.69, 0.46, 0.24) * tint
		"stone":
			p.texture = _tex["chunk"]
			p.amount = 16
			p.gravity = Vector2(0, 2800)
			p.initial_velocity_min = 180.0
			p.initial_velocity_max = 420.0
			p.color = Color(0.59, 0.61, 0.65) * tint
		"glass":
			p.texture = _tex["spark"]
			p.amount = 18
			p.gravity = Vector2(0, 1800)
			p.initial_velocity_min = 240.0
			p.initial_velocity_max = 560.0
			p.color = Color(0.75, 0.9, 1) * tint
		"dust":
			p.texture = _tex["dust"]
			p.amount = 8
			p.gravity = Vector2(0, -100)
			p.initial_velocity_min = 40.0
			p.initial_velocity_max = 140.0
			p.scale_amount_min = 0.8
			p.scale_amount_max = 1.6
			p.color = tint
		"star":
			p.texture = _tex["star"]
			p.amount = amount
			p.gravity = Vector2(0, 900)
			p.initial_velocity_min = 260.0
			p.initial_velocity_max = 520.0
			p.color = tint
		"speed":
			p.texture = _tex["spark"]
			p.amount = amount
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 100.0
			p.initial_velocity_max = 260.0
			p.scale_amount_min = 0.25
			p.scale_amount_max = 0.5
			p.color = tint
	world.add_child(p)
	p.restart()
	get_tree().create_timer(2.5).timeout.connect(p.queue_free)


func popup(text: String, pos: Vector2, color: Color = Color.WHITE, font_size: int = 34) -> void:
	if ui_layer == null or not is_instance_valid(ui_layer):
		return
	if color.r > 1.5 or color.g > 1.5 or color.b > 1.5:
		color = Color(color.r / 255.0, color.g / 255.0, color.b / 255.0, color.a)
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.15, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sp := pos
	if world != null and is_instance_valid(world) and world.is_inside_tree():
		sp = world.get_viewport().get_canvas_transform() * pos
	l.position = sp - Vector2(120, 20)
	l.size = Vector2(240, 40)
	ui_layer.add_child(l)
	var t := l.create_tween()
	t.set_parallel(true)
	t.tween_property(l, "position:y", l.position.y - 70.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(l, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN).set_delay(0.25)
	t.chain().tween_callback(l.queue_free)