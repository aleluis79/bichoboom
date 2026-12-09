## Guardado local del progreso, puntuaciones y configuracion.
extends Node

const SAVE_PATH := "user://bichoboom_save.cfg"
const MAX_LEVELS := 32

var unlocked_levels: int = 1
var best_scores: Dictionary = {}   # indice_nivel -> puntaje maximo
var best_stars: Dictionary = {}    # indice_nivel -> estrellas (0..3)
var music_volume: float = 0.7
var sfx_volume: float = 0.8
var fullscreen: bool = false


func _ready() -> void:
	load_game()


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked_levels = int(cfg.get_value("progress", "unlocked", 1))
	music_volume = float(cfg.get_value("audio", "music", 0.7))
	sfx_volume = float(cfg.get_value("audio", "sfx", 0.8))
	fullscreen = bool(cfg.get_value("video", "fullscreen", false))
	for i in MAX_LEVELS:
		if cfg.has_section_key("progress", "score_%d" % i):
			best_scores[i] = int(cfg.get_value("progress", "score_%d" % i))
			best_stars[i] = int(cfg.get_value("progress", "stars_%d" % i))
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked_levels)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	for i in best_scores:
		cfg.set_value("progress", "score_%d" % i, best_scores[i])
		cfg.set_value("progress", "stars_%d" % i, best_stars[i])
	cfg.save(SAVE_PATH)


func is_unlocked(level: int) -> bool:
	return level < unlocked_levels


func best_score(level: int) -> int:
	return int(best_scores.get(level, 0))


func get_stars(level: int) -> int:
	return int(best_stars.get(level, 0))


func total_score() -> int:
	var total := 0
	for i in MAX_LEVELS:
		total += int(best_scores.get(i, 0))
	return total


func reset_progress() -> void:
	unlocked_levels = 1
	best_scores.clear()
	best_stars.clear()
	save_game()


func record_result(level: int, score: int, stars: int) -> void:
	if stars > int(best_stars.get(level, 0)):
		best_stars[level] = stars
	if score > int(best_scores.get(level, 0)):
		best_scores[level] = score
	if stars > 0:
		unlocked_levels = maxi(unlocked_levels, level + 2)
	save_game()