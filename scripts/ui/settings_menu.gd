## Pantalla de configuracion: volumenes y video.
extends Control


func _ready() -> void:
	add_child(Ui.sky_background())
	var title := Ui.title_label("CONFIGURACION", 64)
	title.position = Vector2(0, 70)
	title.size = Vector2(1920, 90)
	add_child(title)
	var panel := Ui.panel(44)
	panel.position = Vector2(610, 230)
	panel.size = Vector2(700, 560)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 28)
	panel.add_child(vb)
	vb.add_child(Ui.label("Musica", 32))
	var music := _make_slider(SaveManager.music_volume, func(v: float): AudioManager.set_music_volume(v))
	vb.add_child(music)
	vb.add_child(Ui.label("Efectos de sonido", 32))
	var sfx := _make_slider(SaveManager.sfx_volume, func(v: float):
		AudioManager.set_sfx_volume(v)
		AudioManager.play("click"))
	vb.add_child(sfx)
	var fs := CheckButton.new()
	fs.text = "Pantalla completa"
	fs.add_theme_font_size_override("font_size", 28)
	fs.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fs.toggled.connect(func(on: bool):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
		SaveManager.fullscreen = on)
	vb.add_child(fs)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	vb.add_child(spacer)
	var reset := Ui.styled_button("BORRAR PROGRESO", 26, Color(0.75, 0.25, 0.25))
	reset.pressed.connect(func():
		SaveManager.reset_progress()
		var t := get_tree().create_timer(0.3)
		t.timeout.connect(func(): GameManager.show_menu()))
	vb.add_child(reset)
	var back := Ui.styled_button("VOLVER", 30, Ui.BTN_GREEN)
	back.pressed.connect(func(): GameManager.show_menu())
	back.position = Vector2(805, 830)
	add_child(back)


func _make_slider(value: float, callback: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(560, 32)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(callback)
	var pct := Label.new()
	pct.text = "%d%%" % int(value * 100)
	pct.custom_minimum_size = Vector2(90, 0)
	pct.add_theme_font_size_override("font_size", 26)
	s.value_changed.connect(func(v: float): pct.text = "%d%%" % int(v * 100))
	row.add_child(s)
	row.add_child(pct)
	return row