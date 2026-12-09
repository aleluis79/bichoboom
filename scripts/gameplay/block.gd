## Bloque destructible con propiedades fisicas segun su material.
class_name Block
extends RigidBody2D

const STATS := {
	LevelsData.Mat.WOOD: {"hp": 110.0, "tex": "wood", "score": 100, "sfx_hit": "hit_wood", "sfx_break": "break_wood", "color": Color(0.69, 0.463, 0.243), "kind": "wood"},
	LevelsData.Mat.STONE: {"hp": 260.0, "tex": "stone", "score": 150, "sfx_hit": "hit_stone", "sfx_break": "break_stone", "color": Color(0.588, 0.608, 0.647), "kind": "stone"},
	LevelsData.Mat.GLASS: {"hp": 45.0, "tex": "glass", "score": 60, "sfx_hit": "hit_glass", "sfx_break": "break_glass", "color": Color(0.745, 0.902, 1), "kind": "glass"},
}

const DMG_FACTOR := 0.00011
const MIN_IMPACT := 60.0
## Ventana (ms) tras crear el bloque en la que los impactos entre escombros
## (bloque-bloque / bloque-enemigo) se ignoran. Sirve para que la estructura
## se "asiente" fisicamente al cargar el nivel sin que el cristal se rompa
## por sus propios impactos de estabilizacion (causa del colapso en cadena).
const SETTLE_GRACE_MS := 1500

var material_id: int = LevelsData.Mat.WOOD
var hp := 100.0
var max_hp := 100.0
var block_w := 60.0
var block_h := 60.0
var dead := false
var _spawn_ms := 0
var _sprite: Sprite2D


func _ready() -> void:
	var stats: Dictionary = STATS[material_id]
	max_hp = stats["hp"]
	hp = max_hp
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/materials/%s.png" % stats["tex"])
	_sprite.scale = Vector2(block_w / 128.0, block_h / 128.0)
	add_child(_sprite)
	# Cada bloque necesita su PROPIA forma de colision: los sub-recursos de la
	# escena (RectangleShape2D) se COMPARTEN entre todas las instancias de
	# block.tscn, asi que redimensionar la existente corromperia el tamano de
	# todos los demas bloques (todos acabarian midiendo lo ultimo creado).
	# Se asigna una RectangleShape2D nueva e independiente por bloque.
	var cs := get_node_or_null("Shape") as CollisionShape2D
	if cs:
		var rs := RectangleShape2D.new()
		rs.size = Vector2(block_w, block_h)
		cs.shape = rs
	var pm := PhysicsMaterial.new()
	pm.friction = 0.9
	pm.bounce = 0.05
	physics_material_override = pm
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	_spawn_ms = Time.get_ticks_msec()


func setup(w: float, h: float, mat: int) -> void:
	block_w = w
	block_h = h
	material_id = mat


func impact_mass() -> float:
	return block_w * block_h


func _on_body_entered(body: Node) -> void:
	if dead or body == null:
		return
	if not body.has_method("impact_mass"):
		return
	# Durante la estabilizacion inicial solo cuentan los proyectiles: los
	# pequenos impactos de asiento entre escombros no deben infligir dano.
	var is_proj: bool = body.has_method("is_projectile") and body.is_projectile()
	if not is_proj and Time.get_ticks_msec() - _spawn_ms < SETTLE_GRACE_MS:
		return
	var rel := (body as RigidBody2D).linear_velocity - linear_velocity
	var speed := rel.length()
	if speed < MIN_IMPACT:
		return
	var dmg: float = body.impact_mass() * speed * DMG_FACTOR
	if dmg < 8.0:
		return
	if body.has_method("is_projectile") and body.is_projectile():
		dmg *= 1.3
	take_damage(dmg)
	if speed > 420.0:
		AudioManager.play(stats_hit_sfx(), -6.0, randf_range(0.9, 1.15))
		Fx.burst(global_position + (global_position - body.global_position).normalized() * 10.0, "dust", 4, Color(1, 1, 1, 0.5))


func stats_hit_sfx() -> String:
	return STATS[material_id]["sfx_hit"]


func take_damage(dmg: float) -> void:
	if dead:
		return
	hp -= dmg
	# oscurecer segun daño
	var t := clampf(hp / max_hp, 0.0, 1.0)
	_sprite.modulate = Color(1, 1, 1, 1).lerp(Color(0.65, 0.55, 0.55, 1), 1.0 - t)
	if hp <= 0.0:
		destroy()


func destroy() -> void:
	if dead:
		return
	dead = true
	var stats: Dictionary = STATS[material_id]
	AudioManager.play(stats["sfx_break"], 0.0, randf_range(0.9, 1.1))
	Fx.burst(global_position, stats["kind"], 14, Color.WHITE)
	Fx.burst(global_position, "dust", 6, Color(1, 1, 1, 0.6))
	GameManager.add_score(int(stats["score"]), global_position, "block")
	GameManager.stats["blocks_destroyed"] += 1
	var lv := get_tree().get_first_node_in_group("level")
	if lv and lv.has_method("shake"):
		lv.shake(4.0)
	# despertar cuerpos dormidos cercanos para que la estructura colapse con naturalidad
	if lv:
		for b in lv.get_children():
			if b is RigidBody2D and b != self:
				var rb := b as RigidBody2D
				if rb.sleeping and rb.global_position.distance_to(global_position) < 360.0:
					rb.sleeping = false
	queue_free()