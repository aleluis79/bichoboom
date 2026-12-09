## Controlador de la escena principal: monta la raiz de UI y muestra el menu.
extends Node


func _ready() -> void:
	var root := Control.new()
	root.name = "UIScreen"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# no debe consumir clics: los menus y la rescate usa _unhandled_input
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	GameManager.setup(root)
	GameManager.show_menu()