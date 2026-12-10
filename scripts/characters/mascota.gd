## Mascota: una bombita con alma. Al activar su habilidad detonan y dan
## dano a todo lo que este cerca.
extends "res://scripts/characters/projectile_base.gd"

const BLAST_RADIUS := 210.0
const BLAST_DAMAGE := 240.0
const BLAST_KNOCKBACK := 260.0


func _init() -> void:
	type = "mascota"
	radius = 22.0
	damage_mult = 1.15


func try_ability() -> bool:
	if ability_used or not launched or dead:
		return false
	ability_used = true
	_detonar()
	return true


func _detonar() -> void:
	AudioManager.play("break_stone", 0.0, randf_range(0.62, 0.75))
	AudioManager.play("thud", 0.0, 0.7)
	Fx.burst(global_position, "speed", 28, Color(1, 0.62, 0.18))
	Fx.burst(global_position, "star", 12, Color(1, 0.82, 0.35))
	Fx.burst(global_position, "dust", 10, Color(0.4, 0.37, 0.34))
	var lv := get_tree().get_first_node_in_group("level")
	if lv and lv.has_method("shake"):
		lv.shake(16.0)
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := CircleShape2D.new()
	shape.radius = BLAST_RADIUS
	query.shape = shape
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = 1
	var space := get_world_2d().direct_space_state
	for hit in space.intersect_shape(query, 32):
		var body: Node = hit.get("collider")
		if body == null or body == self or not body.has_method("take_damage"):
			continue
		body.take_damage(BLAST_DAMAGE)
		if body is RigidBody2D:
			var dir: Vector2 = body.global_position - global_position
			if dir.length() > 1.0:
				(body as RigidBody2D).apply_central_impulse(
					dir.normalized() * BLAST_KNOCKBACK * body.get_mass())
	_despawn(true)