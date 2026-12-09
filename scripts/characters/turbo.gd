## Turbo: proyectil rapido con impulso adicional en el aire.
extends "res://scripts/characters/projectile_base.gd"

var _trail_timer := 0.0


func _init() -> void:
	type = "turbo"
	damage_mult = 1.4


func try_ability() -> bool:
	if ability_used or not launched or dead:
		return false
	ability_used = true
	var dir := linear_velocity.normalized()
	var new_speed := minf(linear_velocity.length() * 1.5 + 350.0, 2200.0)
	linear_velocity = dir * new_speed
	AudioManager.play("dash", 0.0, randf_range(0.95, 1.1))
	Fx.burst(global_position - dir * 20.0, "speed", 16, Color(1, 0.863, 0.353))
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if dead or not launched:
		return
	# estela de velocidad despues del impulso
	if ability_used and linear_velocity.length() > 500.0:
		_trail_timer -= delta
		if _trail_timer <= 0.0:
			_trail_timer = 0.045
			Fx.burst(global_position, "speed", 3, Color(1, 0.824, 0.314, 0.9))