## Pantalla de seleccion de niveles con progreso y estrellas.
extends Control

var _cards: Array[Button] = []
var _selected: int = 0
var _cols: int = 5


func _ready() -> void:
	add_child(Ui.sky_background())
	var title := Ui.title_label("ELIGE UN NIVEL", 64)
	title.position = Vector2(0, 60)
	title.size = Vector2(1920, 90)
	add_child(title)
	# la cuadrilla se adapta al numero de niveles: como maximo 5 por fila
	# y las tarjetas se encogen si no caben en pantalla
	var count := LevelsData.level_count()
	var cols := mini(count, 5)
	_cols = cols
	var rows := ceili(count / float(cols))
	var hsep := 40.0
	var vsep := 36.0
	var avail_w := 1760.0
	var avail_h := 660.0
	var card_w := minf((avail_w - hsep * (cols - 1)) / cols, 300.0)
	var card_h := minf((avail_h - vsep * (rows - 1)) / rows, 380.0)
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", int(hsep))
	grid.add_theme_constant_override("v_separation", int(vsep))
	var total_w := cols * card_w + (cols - 1) * hsep
	var total_h := rows * card_h + (rows - 1) * vsep
	grid.position = Vector2((1920.0 - total_w) / 2.0, 190.0 + (avail_h - total_h) / 2.0)
	add_child(grid)
	for i in count:
		var card := _make_card(i, Vector2(card_w, card_h))
		_cards.append(card)
		grid.add_child(card)
	_apply_selection()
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


func _make_card(index: int, card_size: Vector2) -> Control:
	var card := Button.new()
	card.custom_minimum_size = card_size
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
	# los controles hijos interceptarian el clic y la tarjeta no recibiria
	# el pressed al hacer clic sobre la miniatura o los textos
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)
	var thumb_panel := Panel.new()
	var thumb_w := card_size.x - 24.0
	var thumb_h := minf(150.0, card_size.y - 170.0)
	thumb_panel.custom_minimum_size = Vector2(thumb_w, thumb_h)
	# que no se estire a todo el ancho de la tarjeta y tape el borde dorado
	thumb_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	thumb_panel.clip_contents = true
	# deja pasar el clic hacia la tarjeta (mouse_filter STOP por defecto)
	thumb_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
		# por lo que ocupa ~2600*s px; se centra dentro del panel
		var preview := SpriteFactory.level_preview(index, Vector2(thumb_w - 40.0, thumb_h - 20.0))
		# el ancho real del dibujo es ~2600*s; se centra dentro del panel
		var s := minf((thumb_w - 40.0) / 2200.0, (thumb_h - 20.0) / 1200.0)
		preview.position = Vector2((thumb_w - 2600.0 * s) / 2.0, (thumb_h - 1200.0 * s) / 2.0)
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
	card.set_meta("unlocked", unlocked)
	card.set_meta("base_style", normal)
	if unlocked:
		card.mouse_entered.connect(func(): AudioManager.play("hover", -10.0))
		card.pressed.connect(func(): GameManager.start_level(index))
	return card


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_LEFT:
			_move_selection(-1)
		KEY_RIGHT:
			_move_selection(1)
		KEY_UP:
			_move_selection(-_cols)
		KEY_DOWN:
			_move_selection(_cols)
		KEY_ENTER, KEY_KP_ENTER:
			if SaveManager.is_unlocked(_selected):
				GameManager.start_level(_selected)


func _move_selection(direction: int) -> void:
	if _cards.is_empty():
		return
	_selected = wrapi(_selected + direction, 0, _cards.size())
	AudioManager.play("hover", -10.0)
	_apply_selection()


func _apply_selection() -> void:
	for i in _cards.size():
		var card := _cards[i]
		var base: StyleBoxFlat = card.get_meta("base_style")
		if i == _selected:
			var sb := base.duplicate() as StyleBoxFlat
			sb.border_color = Color(1, 0.6, 0.1)
			card.add_theme_stylebox_override("normal", sb)
		else:
			card.remove_theme_stylebox_override("normal")