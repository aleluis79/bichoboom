## Escena de nivel: construye el mundo desde los datos y gestiona el flujo de juego.
class_name Level
extends Node2D

signal projectiles_changed(remaining: int)
signal enemies_changed(remaining: int)
signal time_updated(seconds_left: float)
signal victory
signal defeat

const SLING_POS := Vector2(300, 940)

var data: Dictionary = {}
var level_index := 0

var slingshot: Slingshot
var camera: Camera2D
var _shake_amount := 0.0

var projectile_queue: Array = []
var active_projectiles: Array = []
var enemies_alive := 0
var enemies_total := 0
var blocks_total := 0

var state := "loading"  # loading | ready | flying | settling | ended
var _settle_timer := 0.0
var _time_left := -1.0
var _time_label_pending := false


func setup(index: int) -> void:
	level_index = index
	data = LevelsData.get_level(index)
	projectile_queue = data.get("projectiles", []).duplicate()


func _ready() -> void:
	add_to_group("level")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	Fx.world = self
	_build_background()
	_build_ground()
	_build_camera()
	_build_structures()
	slingshot = preload("res://scenes/characters/slingshot.tscn").instantiate()
	slingshot.position = SLING_POS
	slingshot.projectile_launched.connect(_on_projectile_launched)
	add_child(slingshot)
	_time_left = float(data.get("time_limit", 0.0))
	state = "ready"
	_load_next_projectile()


func _process(delta: float) -> void:
	if _shake_amount > 0.0:
		_shake_amount = maxf(_shake_amount - delta * 22.0, 0.0)
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amount
		if _shake_amount <= 0.0:
			camera.offset = Vector2.ZERO
	if state == "ended":
		return
	# temporizador de limite
	if _time_left > 0.0:
		_time_left -= delta
		time_updated.emit(maxf(_time_left, 0.0))
		if _time_left <= 0.0:
			_end_game(false)
			return
	# fin de turno
	if state == "settling":
		_settle_timer -= delta
		if _settle_timer <= 0.0:
			_after_turn()


func shake(strength: float) -> void:
	_shake_amount = maxf(_shake_amount, strength)


func _build_background() -> void:
	var pb := ParallaxBackground.new()
	pb.process_mode = Node.PROCESS_MODE_PAUSABLE
	var layers := [
		["res://assets/backgrounds/bg_sky.png", 0.0],
		["res://assets/backgrounds/bg_hills.png", 0.25],
		["res://assets/backgrounds/bg_trees.png", 0.55],
	]
	for L in layers:
		var pl := ParallaxLayer.new()
		pl.motion_scale = Vector2(L[1], 0)
		var s := Sprite2D.new()
		s.texture = load(L[0])
		s.centered = false
		# las texturas son 3840x2160 con el contenido de diseño (1920x1080) centrado;
		# este offset lo devuelve a las coordenadas de mundo originales y cubre la vista al hacer zoom out
		s.position = Vector2(-960, -540)
		pl.add_child(s)
		pb.add_child(pl)
	add_child(pb)


func _build_ground() -> void:
	var gb := StaticBody2D.new()
	gb.collision_layer = 1
	gb.collision_mask = 3
	var shape := RectangleShape2D.new()
	shape.size = Vector2(6000, 200)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2(960, LevelsData.GROUND_Y + 100)
	gb.add_child(cs)
	# tierra solida bajo la franja visible: cubre la vista completa al hacer zoom out
	var dirt := Polygon2D.new()
	dirt.polygon = PackedVector2Array([Vector2(-2600, 1076), Vector2(4600, 1076), Vector2(4600, 2800), Vector2(-2600, 2800)])
	dirt.color = Color(146.0 / 255.0, 100.0 / 255.0, 58.0 / 255.0)
	gb.add_child(dirt)
	var s := Sprite2D.new()
	s.texture = load("res://assets/backgrounds/ground.png")
	s.centered = false
	s.position = Vector2(-960, LevelsData.GROUND_Y)
	s.scale = Vector2(2.2, 1.0)
	gb.add_child(s)
	add_child(gb)


func _build_camera() -> void:
	camera = Camera2D.new()
	camera.position = Vector2(960, 540)
	add_child(camera)
	camera.make_current()


func _build_structures() -> void:
	var bi := 0
	for bd in data.get("blocks", []):
		var block := preload("res://scenes/structures/block.tscn").instantiate()
		block.setup(float(bd["w"]), float(bd["h"]), int(bd["mat"]))
		block.position = Vector2(float(bd["x"]), float(bd["y"]))
		block.name = "B%d_%d_%d" % [bi, int(bd["x"]), int(bd["y"])]
		add_child(block)
		blocks_total += 1
		bi += 1
	var ei := 0
	for ed in data.get("enemies", []):
		var enemy := preload("res://scenes/enemies/enemy.tscn").instantiate()
		enemy.position = Vector2(float(ed["x"]), float(ed["y"]))
		enemy.name = "E%d_%d_%d" % [ei, int(ed["x"]), int(ed["y"])]
		enemy.tree_exiting.connect(_on_enemy_gone)
		add_child(enemy)
		enemies_alive += 1
		enemies_total += 1
		ei += 1
	enemies_changed.emit(enemies_alive)


func _on_enemy_gone() -> void:
	if not is_inside_tree() or state == "ended":
		return
	enemies_alive -= 1
	enemies_changed.emit(maxi(enemies_alive, 0))
	if enemies_alive <= 0 and state != "ended":
		if state == "flying":
			state = "settling"
			_settle_timer = 1.4
		else:
			_end_game(true)


func _load_next_projectile() -> void:
	if projectile_queue.is_empty():
		return
	var type: String = projectile_queue.pop_front()
	slingshot.load_projectile(type)
	projectiles_changed.emit(projectile_queue.size())


func _on_projectile_launched(proj: ProjectileBase) -> void:
	state = "flying"
	GameManager.stats["shots_used"] += 1
	active_projectiles.append(proj)
	proj.finished.connect(_on_active_finished.bind(proj))
	proj.spawned_fragment.connect(_on_fragment_spawned)


func _on_fragment_spawned(frag: ProjectileBase) -> void:
	active_projectiles.append(frag)
	frag.finished.connect(_on_active_finished.bind(frag))


func _on_active_finished(_proj: ProjectileBase) -> void:
	active_projectiles.erase(_proj)
	if state == "flying" and active_projectiles.is_empty():
		state = "settling"
		_settle_timer = 1.0


func _after_turn() -> void:
	if enemies_alive <= 0:
		_end_game(true)
		return
	if projectile_queue.is_empty():
		_end_game(false)
		return
	state = "ready"
	_load_next_projectile()


func _end_game(won: bool) -> void:
	if state == "ended":
		return
	state = "ended"
	if won:
		# bonificacion por proyectiles sobrantes
		var remaining := projectile_queue.size()
		if remaining > 0:
			GameManager.add_score(remaining * 300, Vector2(960, 300), "bonus")
		await get_tree().create_timer(0.8).timeout
		victory.emit()
	else:
		await get_tree().create_timer(0.8).timeout
		defeat.emit()


func _unhandled_input(event: InputEvent) -> void:
	# zoom con la rueda del raton (hacia donde apunta el cursor)
	if event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		_zoom_wheel(event)
		get_viewport().set_input_as_handled()
		return
	# habilidad especial del proyectil en vuelo (clic / toque / espacio)
	if state != "flying" or get_tree().paused:
		return
	var triggered := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		triggered = true
	elif event is InputEventScreenTouch and event.pressed:
		triggered = true
	elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		triggered = true
	if triggered:
		for p in active_projectiles:
			if is_instance_valid(p) and not p.ability_used:
				if p.try_ability():
					get_viewport().set_input_as_handled()
					break


const ZOOM_MIN := 0.55
const ZOOM_MAX := 1.8


func _zoom_wheel(event: InputEventMouseButton) -> void:
	if camera == null:
		return
	var dir := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
	var target := clampf(camera.zoom.x * (1.0 + 0.12 * dir), ZOOM_MIN, ZOOM_MAX)
	if is_equal_approx(target, camera.zoom.x):
		return
	# el punto bajo el cursor se mantiene fijo al hacer zoom
	var before := _screen_to_world(event.global_position)
	camera.zoom = Vector2(target, target)
	var after := _screen_to_world(event.global_position)
	camera.position += before - after
	_clamp_camera()


## Mantiene la camara dentro de la zona que el fondo y la tierra cubren.
func _clamp_camera() -> void:
	if camera == null:
		return
	var z := camera.zoom.x
	var vs := get_viewport().get_visible_rect().size
	var vw := vs.x / z
	var vh := vs.y / z
	var cx := clampf(camera.position.x, -960.0 + vw * 0.5, 2880.0 - vw * 0.5)
	var cy := clampf(camera.position.y, -540.0 + vh * 0.5, 1620.0 - vh * 0.5)
	camera.position = Vector2(cx, cy)


func _screen_to_world(s: Vector2) -> Vector2:
	var c := camera
	if c == null:
		return s
	return c.get_screen_center_position() + (s - get_viewport().get_visible_rect().size * 0.5) / c.zoom.x