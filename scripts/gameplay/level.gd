## Escena de nivel: construye el mundo desde los datos y gestiona el flujo de juego.
class_name Level
extends Node2D

signal projectiles_changed(remaining: int)
signal enemies_changed(remaining: int)
signal time_updated(seconds_left: float)
signal victory
signal defeat

const SLING_POS := Vector2(300, 940)
const BGL_PATH := "res://assets/backgrounds/levels/"
const BGF_PATH := "res://assets/backgrounds/fx/"

# decoracion animada por tema (data["bg_theme"] en LevelsData):
#   kind "drift": sprites que cruzan la pantalla (nubes, aves, hojas, niebla, avion)
#   kind "rain": lluvia de CPUParticles2D
#   kind "rise": particulas que suben (brasas, luciernagas, destellos)
# las y son coordenadas de mundo (la vista cubre 0..1080, suelo en 940)
const AMBIENT := {
	"pradera": {"kind": "drift", "tex": "bird", "count": 3, "v": [20.0, 38.0], "y0": 60.0, "y1": 260.0, "dir": 1.0, "alpha": 0.9},
	"cantera": {"kind": "drift", "tex": "cloud_p", "count": 4, "v": [10.0, 26.0], "y0": 60.0, "y1": 240.0, "dir": 1.0, "alpha": 0.8},
	"cristal": {"kind": "rise", "tex": "spark", "path": "res://assets/particles/spark.png", "count": 22, "col": Color(0.75, 0.95, 1.0)},
	"puente": {"kind": "drift", "tex": "bird", "count": 4, "v": [16.0, 32.0], "y0": 80.0, "y1": 300.0, "dir": -1.0, "alpha": 0.85},
	"niebla": {"kind": "drift", "tex": "fog", "count": 4, "v": [6.0, 14.0], "y0": 640.0, "y1": 880.0, "dir": 1.0, "alpha": 0.5},
	"otono": {"kind": "drift", "tex": "leaf", "count": 10, "v": [14.0, 30.0], "y0": 40.0, "y1": 520.0, "dir": -1.0, "alpha": 1.0},
	"noche": {"kind": "rise", "tex": "spark", "path": "res://assets/particles/spark.png", "count": 18, "col": Color(0.75, 1.0, 0.55)},
	"ciudad": {"kind": "drift", "tex": "plane", "count": 1, "v": [70.0, 70.0], "y0": 60.0, "y1": 200.0, "dir": 1.0, "alpha": 1.0},
	"tormenta": {"kind": "rain", "count": 80},
	"volcan": {"kind": "rise", "tex": "ember", "count": 26, "col": Color(1.0, 0.75, 0.5)},
}

# tono aplicado a la tierra del suelo segun el tema
const GROUND_TINT := {
	"noche": Color(0.72, 0.75, 0.98),
	"tormenta": Color(0.85, 0.87, 0.96),
	"volcan": Color(1.0, 0.82, 0.78),
	"puente": Color(0.98, 0.88, 1.0),
	"otono": Color(1.06, 0.97, 0.86),
	"niebla": Color(0.9, 0.93, 1.0),
}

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
	var theme: String = String(data.get("bg_theme", ""))
	_build_background(theme)
	_build_ground(theme)
	_build_camera()
	_build_structures()
	_build_ambient(theme)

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


func _build_background(theme: String) -> void:
	var pb := ParallaxBackground.new()
	pb.process_mode = Node.PROCESS_MODE_PAUSABLE
	# planos del tema: [archivo, motion_scale]; el cielo tiene 5760x3240 para
	# cubrir la vista al hacer zoom out, los demas 3840x2160 (diseno centrado)
	var layers := [
		[BGL_PATH + theme + "_sky.png", 0.0],
		[BGL_PATH + theme + "_far.png", 0.25],
		[BGL_PATH + theme + "_mid.png", 0.55],
	]
	if not ResourceLoader.exists(layers[0][0]):
		# respaldo: fondo simple si el tema no existe
		layers = [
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
		# las texturas tienen el contenido de diseño (1920x1080) centrado;
		# este offset lo devuelve a las coordenadas de mundo originales
		s.position = Vector2(-960, -540)
		pl.add_child(s)
		pb.add_child(pl)
	add_child(pb)


func _build_ground(theme: String) -> void:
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
	if GROUND_TINT.has(theme):
		dirt.color *= GROUND_TINT[theme]
	gb.add_child(dirt)
	var s := Sprite2D.new()
	s.texture = load("res://assets/backgrounds/ground.png")
	s.centered = false
	s.position = Vector2(-960, LevelsData.GROUND_Y)
	s.scale = Vector2(2.2, 1.0)
	if GROUND_TINT.has(theme):
		s.modulate = GROUND_TINT[theme]
	gb.add_child(s)
	add_child(gb)


# ------------------------------------------------------------ ambiente animado
func _build_ambient(theme: String) -> void:
	if not AMBIENT.has(theme):
		return
	var cfg: Dictionary = AMBIENT[theme]
	match String(cfg.get("kind", "drift")):
		"drift":
			for i in int(cfg.get("count", 1)):
				_spawn_drifter(String(cfg["tex"]), cfg)
		"rain":
			_add_rain(cfg)
		"rise":
			_add_rise(String(cfg.get("tex", "")), cfg)


func _spawn_drifter(tex_name: String, cfg: Dictionary) -> void:
	var s := Sprite2D.new()
	s.texture = load(BGF_PATH + tex_name + ".png")
	if s.texture == null:
		return
	var dir := float(cfg.get("dir", 1.0))
	var sc := randf_range(0.7, 1.5)
	s.scale = Vector2(sc * dir, sc)
	s.modulate.a = float(cfg.get("alpha", 1.0))
	add_child(s)
	_cycle_drifter(s, cfg, true)


func _cycle_drifter(s: Sprite2D, cfg: Dictionary, first: bool) -> void:
	var dir := float(cfg.get("dir", 1.0))
	var x_to := 2500.0 if dir > 0.0 else -600.0
	var x_from := -600.0 if dir > 0.0 else 2500.0
	if first:
		# la primera pasada arranca repartida para no dejar la zona vacia
		s.position.x = randf_range(-400.0, 2300.0)
	else:
		s.position.x = x_from
	s.position.y = randf_range(float(cfg["y0"]), float(cfg["y1"]))
	var speed := randf_range(float(cfg["v"][0]), float(cfg["v"][1]))
	var t := create_tween()
	t.tween_property(s, "position:x", x_to, abs(x_to - s.position.x) / maxf(speed, 1.0))
	t.tween_callback(func() -> void: _cycle_drifter(s, cfg, false))


func _add_rain(cfg: Dictionary) -> void:
	var p := CPUParticles2D.new()
	p.texture = load(BGF_PATH + "rain.png")
	p.amount = int(cfg.get("count", 70))
	p.lifetime = 2.2
	p.preprocess = 2.2
	p.direction = Vector2(0.08, 1.0)
	p.spread = 5.0
	p.gravity = Vector2(0, 650)
	p.initial_velocity_min = 520.0
	p.initial_velocity_max = 720.0
	p.scale_amount_min = 0.9
	p.scale_amount_max = 1.6
	p.position = Vector2(960, -300.0)
	# sin esto la forma de emisión sigue siendo POINT y las gotas salen todas
	# de un solo punto (columna estrecha); emission_rect_extents solo hace
	# efecto con forma RECTANGLE
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	# el emisor cubre un ancho amplio (-2640..4560 en x) para que la lluvia
	# llene toda la pantalla, incluso cuando el stretch "expand" muestra
	# mas mundo horizontal en ventanas muy anchas
	p.emission_rect_extents = Vector2(3600, 16)
	p.amount = int(p.amount * 3600.0 / 1250.0)
	p.modulate = Color(0.78, 0.85, 1.0, 0.55)
	add_child(p)


func _add_rise(tex_name: String, cfg: Dictionary) -> void:
	var p := CPUParticles2D.new()
	var path := String(cfg.get("path", ""))
	if path.is_empty():
		path = BGF_PATH + tex_name + ".png"
	p.texture = load(path)
	if p.texture == null:
		return
	p.amount = int(cfg.get("count", 20))
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, -14)
	p.initial_velocity_min = 12.0
	p.initial_velocity_max = 46.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.9
	p.position = Vector2(960, 900.0)
	p.emission_rect_extents = Vector2(1150, 260)
	p.modulate = cfg.get("col", Color(1, 1, 1, 0.9))
	add_child(p)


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
		enemy.kind = str(ed.get("type", "purple"))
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


