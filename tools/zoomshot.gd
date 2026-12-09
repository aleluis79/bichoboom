extends Node
## Captura pantallas del nivel 3 a zoom normal y al minimo (ZOOM_MIN) para
## verificar por pixeles que el fondo cubre toda la pantalla (sin franja gris).

var level: Level = null
var cam: Camera2D = null


func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await get_tree().process_frame
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	GameManager.start_level(2)  # nivel 3 (Torre de Cristal)
	await get_tree().create_timer(1.2).timeout
	var gs: Node = _find_screen(main)
	level = gs.level
	cam = level.camera
	# zoom normal
	_snap("n3_normal")
	# zoom minimo (donde antes aparecia la franja gris)
	cam.zoom = Vector2(Level.ZOOM_MIN, Level.ZOOM_MIN)
	level._clamp_camera()
	await get_tree().create_timer(0.2).timeout
	_snap("n3_zoomout")
	print("[ZS] capturas listas")
	get_tree().quit()


func _find_screen(n: Node) -> Node:
	if c_get_level(n) != null:
		return n
	for c in n.get_children():
		var r: Node = _find_screen(c)
		if r != null:
			return r
	return null


func c_get_level(n: Node) -> Variant:
	return n.get("level")


func _snap(tag: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("/tmp/bb_%s.png" % tag)
	print("[ZS] snap /tmp/bb_%s.png" % tag)
