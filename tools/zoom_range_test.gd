extends Control
## Test 3: zoom con rueda + alcance real del lanzamiento.

var gs = null
var level = null


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	await get_tree().process_frame
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	GameManager.start_level(0)
	await get_tree().create_timer(2.0).timeout
	gs = _find_screen(self)
	if gs != null:
		level = gs.level
	if level == null:
		print("[ZR] sin nivel")
		get_tree().quit(1)
		return
	await _test_range()
	_test_zoom()


func _find_screen(n: Node):
	if n.get("level") != null:
		return n
	for c in n.get_children():
		var r = _find_screen(c)
		if r != null:
			return r
	return null


func _test_range() -> void:
	var sling: Node = level.get_node("Slingshot")
	var proj: Node2D = sling.projectile
	var p_screen: Vector2 = sling._project_screen_pos()
	print("[ZR] p_screen= ", p_screen)
	_click(p_screen + Vector2(0, -20))
	await get_tree().create_timer(0.1).timeout
	print("[ZR] aiming= ", sling.aiming)
	for i in range(1, 9):
		var t := float(i) / 8.0
		_move(p_screen + Vector2(-140, 70) * t)
		await get_tree().create_timer(0.03).timeout
	_release()
	var max_x := 0.0
	for i in 200:
		await get_tree().create_timer(0.05).timeout
		if proj == null or not is_instance_valid(proj):
			break
		max_x = max(max_x, proj.global_position.x)
		if level.state == "over":
			break
	print("[ZR] alcance_max_x= %.0f (sling x=300, recorrido= %.0f)" % [max_x, max_x - 300.0])


func _test_zoom() -> void:
	var cam: Camera2D = level.camera
	print("[ZR] zoom inicial= ", cam.zoom.x)
	for i in 4:
		_wheel(false)
		await get_tree().create_timer(0.05).timeout
	var z_in: float = cam.zoom.x
	print("[ZR] zoom tras 4 rueda-arriba= %.2f" % z_in)
	for i in 10:
		_wheel(true)
		await get_tree().create_timer(0.05).timeout
	var z_out: float = cam.zoom.x
	print("[ZR] zoom tras 10 rueda-abajo= %.2f" % z_out)
	if z_in > 1.05 and z_out < z_in - 0.2:
		print("[ZR] OK")
		get_tree().quit(0)
	else:
		print("[ZR] FRACASO zoom")
		get_tree().quit(1)


func _wheel(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
	e.pressed = true
	e.global_position = Vector2(960, 540)
	Input.parse_input_event(e)


func _click(pos: Vector2) -> void:
	var p := InputEventMouseButton.new()
	p.button_index = MOUSE_BUTTON_LEFT
	p.pressed = true
	p.position = pos
	p.global_position = pos
	Input.parse_input_event(p)


func _move(pos: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = pos
	m.global_position = pos
	Input.parse_input_event(m)


func _release() -> void:
	var pos := get_global_mouse_position()
	var p := InputEventMouseButton.new()
	p.button_index = MOUSE_BUTTON_LEFT
	p.pressed = false
	p.position = pos
	p.global_position = pos
	Input.parse_input_event(p)