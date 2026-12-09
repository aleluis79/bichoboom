## Prueba automatizada de entrada de raton: arrastra la rescate y verifica el lanzamiento.
extends Node


func _mk_btn(pos: Vector2, pressed: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pos
	e.global_position = pos
	e.pressed = pressed
	return e


func _mk_motion(pos: Vector2) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	return e


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		print("[SNIFF-IN] ", event)


func _dump_controls(n: Node, pt: Vector2) -> void:
	if n is Control:
		var c := n as Control
		var r := Rect2(c.get_global_rect().position, c.get_global_rect().size)
		if r.has_point(pt):
			print("[CTRL] ", c.get_path(), " filter=", c.mouse_filter, " rect=", r)
	for ch in n.get_children():
		_dump_controls(ch, pt)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		print("[SNIFF] ", event, " pos_window=", get_window().get_mouse_position())


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await get_tree().process_frame
	print("[MOUSE] ventana=", get_window().size, " visible=", get_viewport().get_visible_rect().size)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	GameManager.setup(root)
	GameManager.start_level(0)
	await get_tree().create_timer(1.5).timeout
	var gs: Control = null
	for c in root.get_children():
		if c.get("level") != null:
			gs = c
	var level: Level = gs.level
	var sling: Slingshot = level.slingshot
	if not sling.has_projectile():
		print("[MOUSE] FRACASO: no hay proyectil cargado")
		get_tree().quit(1)
		return
	# pantalla real (ventana) -> coordenadas de evento
	var scr: Vector2 = sling._project_screen_pos()
	print("[MOUSE] posicion proyectil en pantalla: ", scr)
	_dump_controls(root, scr)
	# 1) presionar sobre el proyectil
	Input.parse_input_event(_mk_btn(scr, true))
	await get_tree().create_timer(0.1).timeout
	print("[MOUSE] aiming tras presionar: ", sling.aiming)
	for i in range(1, 9):
		var t := float(i) / 8.0
		Input.parse_input_event(_mk_motion(scr + Vector2(-90, 60) * t))
		await get_tree().create_timer(0.03).timeout
	print("[MOUSE] proyectil estirado en: ", sling.projectile.global_position if sling.projectile else null)
	# 3) soltar
	Input.parse_input_event(_mk_btn(scr + Vector2(-90, 60), false))
	await get_tree().create_timer(0.3).timeout
	var launched := false
	if gs.level.get("active_projectiles") != null:
		for p in level.active_projectiles:
			if is_instance_valid(p) and p.launched:
				launched = true
	print("[MOUSE] lanzado=", launched, " vel=", (level.active_projectiles[0].linear_velocity if level.active_projectiles.size() > 0 else "-"))
	await get_tree().create_timer(0.5).timeout
	if launched:
		print("[MOUSE] OK")
		get_tree().quit(0)
	else:
		print("[MOUSE] FRACASO")
		get_tree().quit(1)