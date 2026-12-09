## Proyectil base: vuelo, dano por impacto, animaciones y desaparicion.
class_name ProjectileBase
extends RigidBody2D

signal finished
signal spawned_fragment(frag: ProjectileBase)

var type := "pelu"
var is_fragment := false
var launched := false
var ability_used := false
var damage_mult := 1.0
var radius := 20.0
var dead := false

var _sprite: AnimatedSprite2D
var _rest_timer := 0.0
var _hit_anim_timer := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := CircleShape2D.new()
	shape.radius = radius
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.7
	pm.bounce = 0.18
	physics_material_override = pm
	contact_monitor = true
	max_contacts_reported = 6
	_sprite = SpriteFactory.character(type, 0.55 if not is_fragment else 0.36)
	_sprite.z_index = 5
	_sprite.animation = &"idle"
	_sprite.play(&"idle")
	add_child(_sprite)
	body_entered.connect(_on_body_entered)


func is_projectile() -> bool:
	return true


func impact_mass() -> float:
	return PI * radius * radius


func launch(vel: Vector2) -> void:
	launched = true
	freeze = false
	linear_velocity = vel
	_sprite.animation = &"fly"
	_sprite.play(&"fly")
	AudioManager.play("launch", 0.0, randf_range(0.95, 1.05))


func _on_body_entered(body: Node) -> void:
	if dead or not launched or body == null:
		return
	if not body.has_method("take_damage"):
		return
	var speed := linear_velocity.length()
	if speed < 80.0:
		return
	var dmg := impact_mass() * speed * 0.00012 * damage_mult
	body.take_damage(dmg)
	if speed > 500.0:
		_sprite.animation = &"hit"
		_sprite.play(&"hit")
		_hit_anim_timer = 0.3
		Fx.burst(global_position, "dust", 5, Color(1, 1, 1, 0.6))


func try_ability() -> bool:
	# Las subclases implementan la habilidad especial.
	return false


func _physics_process(delta: float) -> void:
	if dead or not launched:
		return
	if _hit_anim_timer > 0.0:
		_hit_anim_timer -= delta
		if _hit_anim_timer <= 0.0 and not dead:
			_sprite.animation = &"fly"
			_sprite.play(&"fly")
	var p := global_position
	if p.x > 2400.0 or p.x < -400.0 or p.y > 1600.0:
		_despawn(false)
		return
	if linear_velocity.length() < 18.0:
		_rest_timer += delta
		if _rest_timer > 1.1:
			_despawn(true)
	else:
		_rest_timer = 0.0


func _despawn(fade: bool) -> void:
	if dead:
		return
	dead = true
	if fade:
		_sprite.animation = &"dead"
		_sprite.play(&"dead")
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.35)
		t.tween_callback(finish_and_free)
	else:
		finish_and_free()


func finish_and_free() -> void:
	finished.emit()
	queue_free()