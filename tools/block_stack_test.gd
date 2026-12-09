extends Node2D
## Reproduce la torre completa del nivel 3 desde LevelsData (bloques + enemigos)
## SIN el sistema de nivel, para aislar la causa del colapso.

var _bodies: Array = []
var _frames := 0
var _blocks: Array = []
var _enemies: Array = []


func _mk_block(x: float, y: float, w: float, h: float, mat: int, nm: String) -> RigidBody2D:
	var block: RigidBody2D = load("res://scenes/structures/block.tscn").instantiate()
	block.setup(w, h, mat)
	block.position = Vector2(x, y)
	block.name = nm
	add_child(block)
	_blocks.append(block)
	return block


func _mk_enemy(x: float, y: float, nm: String) -> RigidBody2D:
	var enemy: RigidBody2D = load("res://scenes/enemies/enemy.tscn").instantiate()
	enemy.position = Vector2(x, y)
	enemy.name = nm
	add_child(enemy)
	_enemies.append(enemy)
	return enemy


func _ready() -> void:
	Fx.world = self
	# suelo estatico identico al nivel
	var ground := StaticBody2D.new()
	var gs := CollisionShape2D.new()
	var gsh := RectangleShape2D.new()
	gsh.size = Vector2(6000, 200)
	gs.shape = gsh
	gs.position = Vector2(960, 1040)
	ground.add_child(gs)
	add_child(ground)
	# construir nivel 3 desde datos
	var lvl: Dictionary = LevelsData.get_level(2)
	var bi := 0
	for bd in lvl.get("blocks", []):
		_mk_block(float(bd["x"]), float(bd["y"]), float(bd["w"]), float(bd["h"]),
			int(bd["mat"]), "B%d" % bi)
		bi += 1
	var ei := 0
	for ed in lvl.get("enemies", []):
		_mk_enemy(float(ed["x"]), float(ed["y"]), "E%d" % ei)
		ei += 1
	print("[ST] bloques=", _blocks.size(), " enemigos=", _enemies.size())


func _report(tag: String) -> void:
	var parts: Array = []
	var mov := 0
	for rb in _blocks:
		if not is_instance_valid(rb):
			parts.append("MUERTO")
			continue
		var v: Vector2 = rb.linear_velocity
		if v.length() > 1.0:
			mov += 1
		parts.append("%s(%.0f,%.0f,v%.0f,r%.2f)" % [rb.name, rb.global_position.x, rb.global_position.y, v.length(), rb.rotation])
	for rb in _enemies:
		if not is_instance_valid(rb):
			parts.append("MUERTO")
			continue
		var v2: Vector2 = rb.linear_velocity
		if v2.length() > 1.0:
			mov += 1
		parts.append("%s(%.0f,%.0f,v%.0f)" % [rb.name, rb.global_position.x, rb.global_position.y, v2.length()])
	print("[ST] ", tag, " mov=", mov, ": ", " | ".join(parts))


func _physics_process(_d: float) -> void:
	_frames += 1
	if _frames <= 10:
		_report("f%d" % _frames)
	elif _frames == 15 or _frames == 30 or _frames == 60 or _frames == 120 or _frames == 180:
		_report("f%d" % _frames)
	if _frames == 180:
		get_tree().quit(0)