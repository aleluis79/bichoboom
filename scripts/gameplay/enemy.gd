## Enemigo caricaturesco con vida, animaciones y barra de salud.
class_name Enemy
extends RigidBody2D

const CRUSH_FACTOR := 0.00009
const DMG_FACTOR := 0.00010
## Ventana (ms) tras crear el enemigo en la que los impactos de escombros
## (no-proyectiles) se ignoran, para que no muera por el asiento inicial.
const SETTLE_GRACE_MS := 1500
## Limite superior del mundo (fijo y muy alto): los enemigos lanzados hacia
## arriba deben poder volver a caer, no se matan solo por salir por arriba.
const OOB_TOP := -2000.0
## Margen extra (px) fuera de la pantalla visible antes de dar al enemigo
## por muerto, para que no explote apenas rozando el borde.
const OFFSCREEN_MARGIN := 80.0
## Stats por tipo de enemigo.
const KINDS := {
	"purple": {"hp": 100.0, "radius": 34.0, "scale": 0.52, "score": 500},
	"bruto": {"hp": 230.0, "radius": 46.0, "scale": 0.7, "score": 1200},
	"mini": {"hp": 45.0, "radius": 22.0, "scale": 0.38, "score": 250},
	"golden": {"hp": 60.0, "radius": 26.0, "scale": 0.45, "score": 1500},
}

var kind := "purple"
var kind_data: Dictionary = KINDS["purple"]
var max_hp := 100.0
var hp := 100.0
var dead := false
var _spawn_ms := 0

var _sprite: AnimatedSprite2D
var _bar_y := -52.0


func _ready() -> void:
	kind_data = KINDS.get(kind, KINDS["purple"])
	max_hp = kind_data["hp"]
	hp = max_hp
	_sprite = SpriteFactory.enemy(kind, kind_data["scale"])
	_sprite.animation = &"idle"
	_sprite.play(&"idle")
	add_child(_sprite)
	_bar_y = -52.0 * kind_data["scale"] / KINDS["purple"]["scale"]
	var shape := CircleShape2D.new()
	shape.radius = kind_data["radius"]
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = 1.0
	pm.bounce = 0.0
	physics_material_override = pm
	angular_damp = 3.0
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	_spawn_ms = Time.get_ticks_msec()


func _physics_process(_delta: float) -> void:
	if dead:
		return
	var p := global_position
	if p.y < OOB_TOP:
		die()
		return
	var vp := get_viewport()
	if vp == null:
		return
	var cam := vp.get_camera_2d()
	if cam == null:
		return
	# Se muere al salirse de la pantalla visible (con margen), no de un
	# limite fijo: los limites del mundo quedan muy lejos del borde.
	var half := cam.get_viewport_rect().size * 0.5
	var c := cam.get_screen_center_position()
	var m: float = OFFSCREEN_MARGIN + kind_data["radius"]
	if p.x < c.x - half.x - m or p.x > c.x + half.x + m or p.y > c.y + half.y + m:
		die()


func impact_mass() -> float:
	# ~2200 para el purple de referencia (radio 34)
	return kind_data["radius"] * kind_data["radius"] * 1.9


func is_projectile() -> bool:
	return false


func _on_body_entered(body: Node) -> void:
	if dead or body == null or not body.has_method("impact_mass"):
		return
	# El asiento inicial de la estructura no debe danar al enemigo; salvo
	# impactos directos de proyectiles, se ignora durante la ventana de gracia.
	var is_proj: bool = body.has_method("is_projectile") and body.is_projectile()
	if not is_proj and Time.get_ticks_msec() - _spawn_ms < SETTLE_GRACE_MS:
		return
	var rel := (body as RigidBody2D).linear_velocity - linear_velocity
	var speed := rel.length()
	if speed < 120.0:
		return
	var dmg: float = body.impact_mass() * speed * (CRUSH_FACTOR if not body.has_method("is_projectile") else DMG_FACTOR)
	if body.has_method("is_projectile") and body.is_projectile():
		dmg *= 1.2
	if dmg < 6.0:
		return
	take_damage(dmg)


func _draw() -> void:
	if dead or hp >= max_hp:
		return
	var w := 64.0
	var h := 9.0
	var pos := Vector2(-w / 2.0, _bar_y)
	draw_rect(Rect2(pos - Vector2(1.5, 1.5), Vector2(w + 3, h + 3)), Color(0.08, 0.06, 0.12, 0.85))
	var t := clampf(hp / max_hp, 0.0, 1.0)
	var col := Color(0.35, 0.85, 0.3).lerp(Color(0.9, 0.25, 0.2), 1.0 - t)
	draw_rect(Rect2(pos, Vector2(w * t, h)), col)


func take_damage(dmg: float) -> void:
	if dead:
		return
	hp -= dmg
	AudioManager.play("enemy_hit", -4.0, randf_range(0.9, 1.15))
	# destello de daño
	_sprite.modulate = Color(0.01, 1.2, 1.2)
	var t := create_tween()
	t.tween_property(_sprite, "modulate", Color.WHITE, 0.25)
	# pequeño empujon visual
	if hp <= 0.0:
		die()
	queue_redraw()


func die() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	queue_redraw()
	_sprite.animation = &"dead"
	_sprite.play(&"dead")
	collision_layer = 0
	collision_mask = 0
	AudioManager.play("enemy_die")
	Fx.burst(global_position, "star", 16, Color(1, 0.9, 0.43) if kind != "golden" else Color(1, 0.85, 0.2))
	Fx.burst(global_position, "dust", 8, Color(1, 1, 1, 0.7))
	GameManager.add_score(kind_data["score"], global_position + Vector2(0, -30), "enemy")
	GameManager.stats["enemies_defeated"] += 1
	var lv := get_tree().get_first_node_in_group("level")
	if lv and lv.has_method("shake"):
		lv.shake(7.0)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.5).set_delay(0.35)
	t.tween_callback(queue_free)