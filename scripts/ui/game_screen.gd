## Pantalla de partida: mundo del nivel + HUD + pausa + resultados.
extends Control

var level_index := 0
var level: Level
var _world: Node2D
var _hud: Control

var _score_label: Label
var _queue_icons: HBoxContainer
var _enemies_label: Label
var _timer_label: Label
var _combo_label: Label
var _pause_menu: Control


func _init(p_index: int = 0) -> void:
	level_index = p_index


func _ready() -> void:
	# la capa raiz no debe bloquear el raton (el tirachinas usa _unhandled_input)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# sigue procesando entrada aunque el arbol este pausado (para ESC en pausa)
	process_mode = Node.PROCESS_MODE_ALWAYS
	# mundo
	_world = Node2D.new()
	add_child(_world)
	level = preload("res://scenes/levels/level_base.tscn").instantiate()
	level.setup(level_index)
	_world.add_child(level)
	level.victory.connect(_on_victory)
	level.defeat.connect(_on_defeat)
	level.projectiles_changed.connect(_on_projectiles_changed)
	level.enemies_changed.connect(_on_enemies_changed)
	level.time_updated.connect(_on_time_updated)
	# capa de UI
	_hud = Control.new()
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)
	Fx.ui_layer = _hud
	_build_hud()
	_refresh_queue(level.projectile_queue.size())


func _build_hud() -> void:
	_score_label = Ui.title_label("0", 44, Color.WHITE)
	_score_label.position = Vector2(24, 12)
	_score_label.size = Vector2(420, 70)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hud.add_child(_score_label)
	var sub := Ui.label("Puntos", 22, Color(1, 1, 1, 0.78))
	sub.position = Vector2(30, 62)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sub.size = Vector2(300, 40)
	_hud.add_child(sub)
	# cola de proyectiles
	_queue_icons = HBoxContainer.new()
	_queue_icons.add_theme_constant_override("separation", 6)
	_queue_icons.position = Vector2(30, 104)
	_hud.add_child(_queue_icons)
	var ql := Ui.label("Proyectiles:", 22, Color(1, 1, 1, 0.86))
	ql.position = Vector2(30, 98)
	ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ql.size = Vector2(300, 40)
	_hud.add_child(ql)
	_queue_icons.position = Vector2(30, 134)
	# contador de enemigos
	var e_panel := Ui.panel(14)
	e_panel.position = Vector2(1595, 20)
	_hud.add_child(e_panel)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	e_panel.add_child(vb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/enemies/purple_idle_0.png")
	icon.custom_minimum_size = Vector2(52, 52)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	_enemies_label = Ui.label("x 0", 30)
	_enemies_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(_enemies_label)
	vb.add_child(row)
	# temporizador
	_timer_label = Ui.title_label("", 40, Color(1, 0.471, 0.353))
	_timer_label.position = Vector2(810, 14)
	_timer_label.size = Vector2(300, 60)
	_hud.add_child(_timer_label)
	# combo
	_combo_label = Ui.title_label("", 36, Color(1, 0.667, 0.157))
	_combo_label.position = Vector2(810, 80)
	_combo_label.size = Vector2(300, 50)
	_combo_label.visible = false
	_hud.add_child(_combo_label)
	# boton de pausa
	var pause_btn := Ui.icon_button("res://assets/ui/icon_pause.png")
	pause_btn.position = Vector2(1826, 24)
	pause_btn.pressed.connect(_toggle_pause)
	pause_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud.add_child(pause_btn)


func _process(_delta: float) -> void:
	if _score_label:
		_score_label.text = str(GameManager.run_score)
	if GameManager.combo >= 2:
		_combo_label.visible = true
		_combo_label.text = "COMBO x%d" % GameManager.combo
	else:
		_combo_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _pause_menu == null:
			_toggle_pause()
			get_viewport().set_input_as_handled()
		elif get_tree().paused:
			_resume_pause()
			get_viewport().set_input_as_handled()


func _resume_pause() -> void:
	if _pause_menu != null:
		_pause_menu.queue_free()
		_pause_menu = null
	get_tree().paused = false


func _toggle_pause() -> void:
	if _pause_menu != null:
		return
	if get_tree().paused:
		return
	get_tree().paused = true
	_build_pause_menu()


func _build_pause_menu() -> void:
	_pause_menu = _make_overlay()
	_pause_menu.name = "PauseMenu"
	var panel := Ui.panel(44)
	# centrado real: el panel se ajusta al contenido y crece desde el centro
	panel.custom_minimum_size = Vector2(600, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause_menu.add_child(panel)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 20)
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 44
	vb.offset_right = -44
	panel.add_child(vb)
	var title := Ui.title_label("PAUSA", 56)
	vb.add_child(title)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 30)
	vb.add_child(gap)
	var resume := Ui.styled_button("CONTINUAR", 32, Ui.BTN_GREEN)
	resume.pressed.connect(_resume_pause)
	vb.add_child(resume)
	var restart := Ui.styled_button("REINICIAR", 30, Ui.BTN_ORANGE)
	restart.pressed.connect(func():
		get_tree().paused = false
		GameManager.start_level(level_index))
	vb.add_child(restart)
	var select := Ui.styled_button("NIVELES", 30, Ui.BTN_BLUE)
	select.pressed.connect(func():
		get_tree().paused = false
		GameManager.show_level_select())
	vb.add_child(select)
	var menu := Ui.styled_button("MENU PRINCIPAL", 30, Ui.BTN_GRAY)
	menu.pressed.connect(func():
		get_tree().paused = false
		GameManager.show_menu())
	vb.add_child(menu)
	add_child(_pause_menu)


func _make_overlay() -> Control:
	var o := Control.new()
	o.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	o.process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	o.add_child(dim)
	return o


func _on_projectiles_changed(remaining: int) -> void:
	_refresh_queue(remaining)


func _refresh_queue(_remaining: int) -> void:
	for c in _queue_icons.get_children():
		c.queue_free()
	await get_tree().process_frame
	var q := level.projectile_queue.duplicate()
	for type in q:
		_queue_icons.add_child(SpriteFactory.projectile_icon(type, 54))


func _on_enemies_changed(remaining: int) -> void:
	_enemies_label.text = "x %d" % remaining


func _on_time_updated(seconds_left: float) -> void:
	if seconds_left <= 20.0:
		_timer_label.add_theme_color_override("font_color", Color(1, 0.353, 0.275))
		_timer_label.text = "%d" % ceili(seconds_left)
	else:
		_timer_label.text = "%d:%02d" % [int(seconds_left) / 60, int(seconds_left) % 60]


func _on_victory() -> void:
	AudioManager.play("win")
	var score := GameManager.run_score
	var stars := GameManager.stars_for(level_index, score)
	GameManager.level_completed(level_index, score, stars)
	_show_result(true, score, stars)


func _on_defeat() -> void:
	AudioManager.play("lose")
	_show_result(false, GameManager.run_score, 0)


func _show_result(won: bool, score: int, stars: int) -> void:
	var overlay := _make_overlay()
	overlay.name = "ResultOverlay"
	var panel := Ui.panel(48)
	panel.custom_minimum_size = Vector2(800, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	overlay.add_child(panel)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 48
	vb.offset_right = -48
	panel.add_child(vb)
	vb.add_child(Ui.title_label("¡NIVEL SUPERADO!" if won else "¡INTENTALO OTRA VEZ!", 56, Ui.BTN_GREEN if won else Color(1, 0.431, 0.353)))
	# estrellas
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 18)
	for i in 3:
		var t := TextureRect.new()
		t.texture = load("res://assets/ui/icon_star.png" if i < stars else "res://assets/ui/icon_star_empty.png")
		t.custom_minimum_size = Vector2(110, 110)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.pivot_offset = Vector2(55, 55)
		star_row.add_child(t)
		if won and i < stars:
			t.scale = Vector2.ZERO
			var tw := t.create_tween()
			tw.tween_interval(0.35 * i)
			tw.tween_property(t, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	vb.add_child(star_row)
	if won and Fx.world:
		Fx.burst(Fx.world.position + Vector2(0, -200), "star", 24, Color(1, 0.863, 0.353))
	var score_l := Ui.title_label(str(score), 64)
	vb.add_child(score_l)
	var best := SaveManager.best_score(level_index)
	if score > best and won:
		vb.add_child(Ui.label("¡NUEVO RECORD!", 30, Color(1, 0.863, 0.353)))
	var stats_txt := "Enemigos: %d   Bloques: %d   Lanzamientos: %d" % [
		GameManager.stats["enemies_defeated"], GameManager.stats["blocks_destroyed"], GameManager.stats["shots_used"]]
	vb.add_child(Ui.label(stats_txt, 24, Color(1, 1, 1, 0.86)))
	for i in 8:
		vb.add_child(Control.new())
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 20)
	vb.add_child(btns)
	var retry := Ui.styled_button("REINTENTAR", 28, Ui.BTN_ORANGE, Vector2(240, 70))
	retry.pressed.connect(func(): GameManager.start_level(level_index))
	btns.add_child(retry)
	if won and level_index + 1 < LevelsData.level_count():
		var next := Ui.styled_button("SIGUIENTE", 28, Ui.BTN_GREEN, Vector2(240, 70))
		next.pressed.connect(func(): GameManager.start_level(level_index + 1))
		btns.add_child(next)
	elif won:
		vb.add_child(Ui.label("¡Completaste todos los niveles!", 28, Color(1, 0.863, 0.353)))
	var to_select := Ui.styled_button("NIVELES", 28, Ui.BTN_BLUE, Vector2(240, 70))
	to_select.pressed.connect(func(): GameManager.show_level_select())
	btns.add_child(to_select)
	var to_menu := Ui.icon_button("res://assets/ui/icon_home.png")
	to_menu.pressed.connect(func(): GameManager.show_menu())
	btns.add_child(to_menu)
	add_child(overlay)


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		Fx.ui_layer = null
		Fx.world = null
		get_tree().paused = false