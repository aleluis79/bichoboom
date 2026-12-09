## Pantalla de menu principal.
extends Control

var _t := 0.0


func _ready() -> void:
	add_child(Ui.sky_background())
	var vs := size
	if vs.x < 100.0:
		vs = get_viewport_rect().size
	# suelo decorativo
	var ground := ColorRect.new()
	ground.color = Color(0.41, 0.72, 0.33)
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.offset_top = vs.y - 140
	ground.offset_bottom = vs.y - 140 + 26
	add_child(ground)
	var dirt := ColorRect.new()
	dirt.color = Color(0.57, 0.39, 0.23)
	dirt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dirt.offset_top = ground.offset_top + 26
	dirt.offset_bottom = vs.y + 10
	add_child(dirt)
	var ground_top: float = ground.offset_top
	# personajes decorativos
	for i in 3:
		var type: String = ["pelu", "turbo", "tri"][i]
		var s := SpriteFactory.character(type, 1.1)
		s.position = Vector2(360 + i * 150, ground_top - 160.0 * 1.1 * 0.48)
		s.scale.x *= -1 if i == 1 else 1
		add_child(s)
	var e := SpriteFactory.enemy(0.9)
	e.position = Vector2(1520, ground_top - 150.0 * 0.9 * 0.45)
	add_child(e)
	# logo
	var logo := Ui.title_label("BICHOBOOM", 130)
	logo.position = Vector2(0, 150)
	logo.size = Vector2(vs.x, 160)
	add_child(logo)
	var sub := Ui.label("¡Lanzalos, rompe todo y divertite!", 40, Color(1, 1, 1))
	sub.position = Vector2(0, 300)
	sub.size = Vector2(vs.x, 60)
	add_child(sub)
	# botones
	var box := Ui.center_box()
	box.position = Vector2(vs.x * 0.5 - 170, 430)
	box.add_theme_constant_override("separation", 22)
	var play := Ui.styled_button("JUGAR", 38, Ui.BTN_GREEN)
	play.pressed.connect(func(): GameManager.show_level_select())
	var settings := Ui.styled_button("CONFIGURACION", 30, Ui.BTN_BLUE)
	settings.pressed.connect(func(): GameManager.show_settings())
	var quit := Ui.styled_button("SALIR", 30, Ui.BTN_GRAY, Vector2(320, 64))
	quit.pressed.connect(func(): get_tree().quit())
	box.add_child(play)
	box.add_child(settings)
	box.add_child(quit)
	add_child(box)


func _process(delta: float) -> void:
	_t += delta
	# logotipo con balanceo suave
	for c in get_children():
		if c is Label and c.text == "BICHOBOOM":
			c.rotation_degrees = sin(_t * 1.6) * 2.5