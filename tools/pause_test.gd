## Prueba de pausa: activar con el boton y desactivar con CONTINUAR / ESC.
extends Node

func _mk(pos: Vector2, pressed: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pos
	e.global_position = pos
	e.pressed = pressed
	return e

func _find_button(n: Node, txt: String) -> Button:
	if n is Button and (n as Button).text == txt:
		return n
	for c in n.get_children():
		var r := _find_button(c, txt)
		if r: return r
	return null

func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await get_tree().process_frame
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	GameManager.start_level(0)
	await get_tree().create_timer(1.5).timeout
	# clic en el boton de pausa
	Input.parse_input_event(_mk(Vector2(1858, 56), true))
	Input.parse_input_event(_mk(Vector2(1858, 56), false))
	await get_tree().create_timer(0.4).timeout
	print("[PAUSA] pausado tras clic boton: ", get_tree().paused)
	var cont := _find_button(self.get_tree().root, "CONTINUAR")
	print("[PAUSA] boton CONTINUAR encontrado: ", cont != null)
	if cont == null:
		print("[PAUSA] FRACASO: no existe el boton")
		get_tree().quit(1)
		return
	var c := cont.get_global_rect().get_center()
	print("[PAUSA] clic en CONTINUAR ", c)
	Input.parse_input_event(_mk(c, true))
	await get_tree().create_timer(0.05).timeout
	Input.parse_input_event(_mk(c, false))
	await get_tree().create_timer(0.4).timeout
	print("[PAUSA] pausado tras CONTINUAR: ", get_tree().paused)
	if get_tree().paused:
		print("[PAUSA] FRACASO")
		get_tree().quit(1)
		return
	# probar ESC: abrir y cerrar
	var k := InputEventKey.new()
	k.keycode = KEY_ESCAPE
	k.pressed = true
	Input.parse_input_event(k)
	await get_tree().create_timer(0.3).timeout
	print("[PAUSA] pausado con ESC: ", get_tree().paused)
	var k2 := InputEventKey.new()
	k2.keycode = KEY_ESCAPE
	k2.pressed = true
	Input.parse_input_event(k2)
	await get_tree().create_timer(0.3).timeout
	print("[PAUSA] despausado con ESC: ", not get_tree().paused)
	if get_tree().paused:
		print("[PAUSA] FRACASO ESC")
		get_tree().quit(1)
	else:
		print("[PAUSA] OK")
		get_tree().quit(0)
