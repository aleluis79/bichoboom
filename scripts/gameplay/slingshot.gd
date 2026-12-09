## Resortera interactiva con bandas elasticas y trayectoria predictiva.
class_name Slingshot
extends Node2D

signal projectile_launched(proj: ProjectileBase)
signal aiming_changed(active: bool)

const MAX_STRETCH := 150.0
const LAUNCH_POWER := 12.0
const MAX_SPEED := 2200.0
const MIN_LAUNCH_DIST := 24.0

@onready var band_back: Line2D = $BandBack
@onready var band_front: Line2D = $BandFront

var anchor := Vector2(0, -58)
var tip_left := Vector2(-42, -70)
var tip_right := Vector2(42, -70)

var projectile: ProjectileBase = null
var aiming := false
var _last_stretch_sound := 0.0

var gravity: float = 1400.0


func _ready() -> void:
	gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
	z_index = 10


func has_projectile() -> bool:
	return projectile != null and is_instance_valid(projectile) and not projectile.launched


func load_projectile(type: String) -> void:
	if has_projectile():
		return
	projectile = ProjectileFactory.create(type, self)
	projectile.freeze = true
	projectile.global_position = to_global(anchor)
	projectile.z_index = 12
	projectile.finished.connect(_on_projectile_finished)
	_set_bands()


func _on_projectile_finished() -> void:
	projectile = null
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if has_projectile() and event.global_position.distance_to(_project_screen_pos()) < 170.0:
				aiming = true
				aiming_changed.emit(true)
				AudioManager.play("stretch")
				get_viewport().set_input_as_handled()
		else:
			if aiming:
				_release()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and aiming:
		_drag_to(event.global_position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed:
			if has_projectile() and _screen_to_world(event.position).distance_to(projectile.global_position) < 170.0:
				aiming = true
				aiming_changed.emit(true)
				AudioManager.play("stretch")
		else:
			if aiming:
				_release()
	elif event is InputEventScreenDrag and aiming:
		_drag_to(_screen_to_world(event.position))


func _screen_to_world(s: Vector2) -> Vector2:
	var cam := get_viewport().get_camera_2d()
	if cam:
		return cam.get_screen_center_position() + (s - get_viewport().get_visible_rect().size * 0.5) / cam.zoom.x
	return s


func _project_screen_pos() -> Vector2:
	if projectile == null:
		return Vector2.ZERO
	var cam := get_viewport().get_camera_2d()
	if cam:
		return (projectile.global_position - cam.get_screen_center_position()) * cam.zoom.x + get_viewport().get_visible_rect().size * 0.5
	return projectile.global_position


func _drag_to(world_pos: Vector2) -> void:
	if projectile == null:
		return
	var local := to_local(world_pos)
	var d := local.distance_to(anchor)
	if d > MAX_STRETCH:
		local = anchor + (local - anchor).normalized() * MAX_STRETCH
	projectile.global_position = to_global(local)
	_set_bands()
	queue_redraw()
	# crujido periodico al tensar
	if d > 40.0 and _last_stretch_sound <= 0.0:
		AudioManager.play("stretch", -8.0, 0.9 + randf() * 0.3)
		_last_stretch_sound = 0.25


func _release() -> void:
	aiming = false
	aiming_changed.emit(false)
	if projectile == null:
		return
	var local := to_local(projectile.global_position)
	var stretch := anchor - local
	if stretch.length() < MIN_LAUNCH_DIST:
		# cancelado: volver a la posicion inicial
		var t := create_tween()
		t.tween_property(projectile, "global_position", to_global(anchor), 0.12)
		t.tween_callback(_set_bands)
		queue_redraw()
		return
	var vel := stretch * LAUNCH_POWER
	vel = Vector2(clampf(vel.x, -MAX_SPEED, MAX_SPEED), clampf(vel.y, -MAX_SPEED, MAX_SPEED))
	var p := projectile
	projectile = null
	p.launch(vel)
	queue_redraw()
	projectile_launched.emit(p)


func _set_bands() -> void:
	if band_back == null:
		return
	if has_projectile():
		var pp := to_local(projectile.global_position)
		band_back.points = PackedVector2Array([tip_left, pp])
		band_front.points = PackedVector2Array([tip_right, pp])
	else:
		band_back.points = PackedVector2Array([tip_left, anchor, tip_right])
		band_front.points = PackedVector2Array()


func _process(delta: float) -> void:
	if _last_stretch_sound > 0.0:
		_last_stretch_sound -= delta


func _draw() -> void:
	# trayectoria predictiva mientras se apunta
	if not aiming or projectile == null:
		return
	var local := to_local(projectile.global_position)
	var stretch := anchor - local
	if stretch.length() < MIN_LAUNCH_DIST:
		return
	var vel := stretch * LAUNCH_POWER
	vel = Vector2(clampf(vel.x, -MAX_SPEED, MAX_SPEED), clampf(vel.y, -MAX_SPEED, MAX_SPEED))
	var p := local
	var v := vel
	var step := 1.0 / 60.0
	var ground_local := LevelsData.GROUND_Y - global_position.y
	for i in 90:
		p += v * step
		v += Vector2(0, gravity) * step
		# solo corta al DESCENDER bajo el suelo: al tensar mucho, la bola
		# arrancaria por debajo del nivel del suelo y la linea no se dibujaba
		if p.y > ground_local and v.y > 0:
			break
		if i % 3 == 0:
			var t := 1.0 - float(i) / 90.0
			# punto oscuro detras + punto claro delante: visible sobre cielo y suelo
			draw_circle(p, 5.0 * t + 3.5, Color(0.08, 0.06, 0.12, 0.35 + 0.45 * t))
			draw_circle(p, 5.0 * t + 1.5, Color(1, 0.95, 0.75, 0.55 + 0.45 * t))