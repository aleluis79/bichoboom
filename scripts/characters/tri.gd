## Tri: proyectil que se divide en tres al activar su habilidad.
extends "res://scripts/characters/projectile_base.gd"


func _init() -> void:
	type = "tri"


func try_ability() -> bool:
	if ability_used or not launched or dead:
		return false
	ability_used = true
	AudioManager.play("split", 0.0, randf_range(0.95, 1.1))
	Fx.burst(global_position, "star", 14, Color(1, 0.627, 0.784))
	Fx.burst(global_position, "speed", 10, Color(1, 0.784, 0.863))
	var lv := get_tree().get_first_node_in_group("level")
	var base_speed := linear_velocity.length()
	for ang_deg in [-20.0, 20.0]:
		var frag: ProjectileBase = ProjectileFactory.create_fragment(type, lv)
		if frag == null:
			continue
		frag.global_position = global_position
		var a := linear_velocity.angle() + deg_to_rad(ang_deg)
		frag.linear_velocity = Vector2.from_angle(a) * base_speed * 0.95
		frag.launched = true
		frag.ability_used = true
		frag.freeze = false
		frag._sprite.animation = &"fly"
		frag._sprite.play(&"fly")
		spawned_fragment.emit(frag)
	return true