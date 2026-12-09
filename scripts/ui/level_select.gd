## Pantalla de seleccion de niveles con progreso y estrellas.
extends Control


func _ready() -> void:
	add_child(Ui.sky_background())
	var title := Ui.title_label("ELIGE UN NIVEL", 64)
	title.position = Vector2(0, 60)
	title.size = Vector2(1920, 90)
	add_child(title)
	var grid := HBoxContainer.new()
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("separation", 44)
	grid.position = Vector2(400, 210)
	grid.size = Vector2(1120, 480)
	add_child(grid)
	for i in LevelsData.level_count():
		grid.add_child(_make_card(i))
	var back := Ui.icon_button("res://assets/ui/icon_home.png")
	back.position = Vector2(30, 30)
	back.tooltip_text = "Volver"
	back.pressed.connect(func(): GameManager.show_menu())
	add_child(back)
	var stats := Ui.label("Puntuacion total: %d" % SaveManager.total_score(), 26)
	stats.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	stats.position = Vector2(40, 990)
	stats.size = Vector2(420, 50)
	add_child(stats)


func _make_card(index: int) -> Control:
	var card := Button.new()
	card.custom_minimum_size = Vector2(300, 380)
	var unlocked: bool = SaveManager.is_unlocked(index)
	var best: int = SaveManager.get_stars(index)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.98, 0.93, 0.75) if unlocked else Color(0.35, 0.35, 0.42)
	normal.corner_radius_top_left = 26
	normal.corner_radius_top_right = 26
	normal.corner_radius_bottom_left = 26
	normal.corner_radius_bottom_right = 26
	normal.border_color = Color(0.8, 0.55, 0.2) if unlocked else Color(0.25, 0.25, 0.3)
	normal.set_border_width_all(5)
	var hover := normal.duplicate()
	if unlocked:
		hover.bg_color = Color(1, 0.97, 0.85)
		hover.border_color = Color(1, 0.75, 0.2)
	card.add_theme_stylebox_override("normal", normal)
	card.add_theme_stylebox_override("hover", hover)
	card.add_theme_stylebox_override("pressed", hover)
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)
	var thumb_panel := Panel.new()
	thumb_panel.custom_minimum_size = Vector2(280, 150)
	# que no se estire a todo el ancho de la tarjeta y tape el borde dorado
	thumb_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	thumb_panel.clip_contents = true
	var tpb := StyleBoxFlat.new()
	tpb.bg_color = Color(0.55, 0.82, 0.95) if unlocked else Color(0.45, 0.45, 0.5)
	tpb.corner_radius_top_left = 14
	tpb.corner_radius_top_right = 14
	tpb.corner_radius_bottom_left = 14
	tpb.corner_radius_bottom_right = 14
	thumb_panel.add_theme_stylebox_override("panel", tpb)
	vb.add_child(thumb_panel)
	if unlocked:
		# el dibujo incluye la tierra decorativa (-200..2400 en el mundo),
		# por lo que ocupa ~2600*s = 260 px; se centra dentro del panel
		var preview := SpriteFactory.level_preview(index, Vector2(220, 120))
		preview.position = Vector2(10, 15)
		thumb_panel.add_child(preview)
	else:
		var lock := TextureRect.new()
		lock.texture = load("res://assets/ui/icon_lock.png")
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lock.offset_left = 80
		lock.offset_right = -80
		thumb_panel.add_child(lock)
	var name_l := Ui.title_label(str(index + 1) + ". " + LevelsData.get_level(index)["name"], 26, Color(0.2, 0.12, 0.06))
	# el outline de 12 px de title_label es para textos grandes; aqui
	# ensucia la fuente pequena, se usa uno fino y con sombra de desplazamiento
	name_l.add_theme_constant_override("outline_size", 4)
	name_l.add_theme_constant_override("shadow_offset_x", 0)
	name_l.add_theme_constant_override("shadow_offset_y", 2)
	name_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.25))
	# salvaguarda: si un nombre largo no cabe, se trunca con elipsis
	# (no usar autowrap junto con trim: la altura del label colapsa a 0)
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vb.add_child(name_l)
	var stars := HBoxContainer.new()
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.add_theme_constant_override("separation", 8)
	for s in 3:
		var t := TextureRect.new()
		t.texture = load("res://assets/ui/icon_star.png" if s < best else "res://assets/ui/icon_star_empty.png")
		t.custom_minimum_size = Vector2(54, 54)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stars.add_child(t)
	vb.add_child(stars)
	var score_l := Ui.label("Mejor: %d" % SaveManager.best_score(index), 22, Color(0.4, 0.3, 0.2))
	vb.add_child(score_l)
	if unlocked:
		card.mouse_entered.connect(func(): AudioManager.play("hover", -10.0))
		card.pressed.connect(func(): GameManager.start_level(index))
	return card