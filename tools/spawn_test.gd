extends Node
## Diagnostico: los bloques/enemigos se autodestruyen al iniciar cada nivel?
## Espera 3 s por nivel (fade 0.22 s + ventana de gracia 1.5 s + asentado).
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await get_tree().process_frame
	var root := Control.new()
	root.name = "UIScreen"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	GameManager.setup(root)
	for idx in range(3):
		GameManager.start_level(idx)
		await get_tree().create_timer(3.0).timeout
		print("[SPAWN] nivel=", idx + 1,
			" bloques_destruidos_antes_de_disparar= ", GameManager.stats["blocks_destroyed"],
			" enemigos_destruidos= ", GameManager.stats["enemies_defeated"])
	get_tree().quit(0)
