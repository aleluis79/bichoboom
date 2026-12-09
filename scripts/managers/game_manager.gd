## Control central: pantallas, puntuacion, combos y progresion.
extends Node

signal screen_changed

const COMBO_WINDOW := 2.2
const MAX_MULTIPLIER := 3.0

var root: Control
var _fade: ColorRect
var _fade_tween: Tween
var _transitioning := false

var current_level_index := 0
var run_score := 0
var combo := 0
var _combo_timer := 0.0
var stats := {"shots_used": 0, "blocks_destroyed": 0, "enemies_defeated": 0}


func _process(delta: float) -> void:
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo = 0


func setup(p_root: Control) -> void:
	root = p_root


func _ensure_fade() -> void:
	if not is_instance_valid(_fade):
		_fade = ColorRect.new()
		_fade.color = Color(0, 0, 0, 0)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade.process_mode = Node.PROCESS_MODE_ALWAYS
		_fade.z_index = 100
	if _fade.get_parent() != root:
		root.add_child(_fade)
	root.move_child(_fade, root.get_child_count() - 1)


func _fade_to_black() -> void:
	_ensure_fade()
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade.color = Color(0, 0, 0, 0)
	_fade_tween = root.create_tween()
	_fade_tween.tween_property(_fade, "color:a", 1.0, 0.22)
	await _fade_tween.finished


func _fade_from_black() -> void:
	_ensure_fade()
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = root.create_tween()
	_fade_tween.tween_property(_fade, "color:a", 0.0, 0.22)
	await _fade_tween.finished


func change_screen(ctrl: Control) -> void:
	# evita que dos transiciones solapadas dejen la pantalla en negro
	if _transitioning:
		return
	_transitioning = true
	await _fade_to_black()
	for c in root.get_children():
		if c != _fade:
			c.queue_free()
	ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ctrl)
	root.move_child(_fade, root.get_child_count() - 1)
	await _fade_from_black()
	_transitioning = false
	screen_changed.emit()


func show_menu() -> void:
	run_score = 0
	combo = 0
	var menu: Control = preload("res://scripts/ui/main_menu.gd").new()
	change_screen(menu)


func show_level_select() -> void:
	var ls: Control = preload("res://scripts/ui/level_select.gd").new()
	change_screen(ls)


func show_settings() -> void:
	var s: Control = preload("res://scripts/ui/settings_menu.gd").new()
	change_screen(s)


func start_level(index: int) -> void:
	current_level_index = index
	run_score = 0
	combo = 0
	_combo_timer = 0.0
	stats = {"shots_used": 0, "blocks_destroyed": 0, "enemies_defeated": 0}
	var screen: Control = preload("res://scripts/ui/game_screen.gd").new(index)
	change_screen(screen)


## Suma puntos con multiplicador de combo y muestra el popup flotante.
func add_score(base: int, world_pos: Vector2, kind: String = "") -> int:
	combo += 1
	_combo_timer = COMBO_WINDOW
	var mult := clampf(1.0 + 0.25 * float(combo - 1), 1.0, MAX_MULTIPLIER)
	var pts := int(round(base * mult))
	run_score += pts
	if combo >= 2:
		AudioManager.play("combo", 0.0, 1.0 + 0.06 * combo)
		Fx.popup("COMBO x%d" % combo, world_pos + Vector2(0, -46), Color(1, 0.667, 0.157), 30)
	Fx.popup("+%d" % pts, world_pos, Color.WHITE if kind == "" else Color(1, 0.922, 0.471), 34)
	return pts


func stars_for(level_index: int, score: int) -> int:
	var data := LevelsData.get_level(level_index)
	if score >= int(data.get("stars", [0, 0])[1]):
		return 3
	if score >= int(data.get("stars", [0, 0])[0]):
		return 2
	return 1


func level_completed(index: int, score: int, stars: int) -> void:
	SaveManager.record_result(index, score, stars)