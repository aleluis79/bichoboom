## Genera capturas del juego renderizado (ejecutar con xvfb-run).
extends Node

var frames := 0


func _ready() -> void:
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(2.0).timeout
	_snap("menu")
	GameManager.show_level_select()
	await get_tree().create_timer(1.5).timeout
	_snap("levels")
	GameManager.start_level(0)
	await get_tree().create_timer(2.5).timeout
	_snap("level")
	get_tree().quit()


func _snap(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/bb_%s.png" % name)
	print("[SHOT] /tmp/bb_%s.png %dx%d" % [name, img.get_width(), img.get_height()])