extends Node2D
## Previsualiza los 3 planos de un tema en assets/backgrounds/levels/.
## Uso: xvfb-run godot --path . res://tools/preview_bg.tscn -- tema

var theme_name := "pradera"
var layers := [
	["sky", 0.20],
	["far", 0.45],
	["mid", 0.70],
]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		theme_name = args[0]
	var pb := ParallaxBackground.new()
	pb.layer = -20
	pb.scroll_offset = Vector2(960 * 0.9, 540 * 0.9)
	add_child(pb)
	for L in layers:
		var pl := ParallaxLayer.new()
		pl.motion_scale = Vector2(L[1], L[1])
		pl.motion_mirroring = Vector2(3840, 2160)
		var sp := Sprite2D.new()
		var tex := load("res://assets/backgrounds/levels/%s_%s.png" % [theme_name, L[0]])
		if tex:
			sp.texture = tex
			sp.centered = false
			sp.position = Vector2(960, 540)
			pl.add_child(sp)
		pb.add_child(pl)
	# suelo del nivel para referencia
	var gs := ColorRect.new()
	gs.color = Color(0.55, 0.37, 0.20)
	gs.position = Vector2(0, 940)
	gs.size = Vector2(1920, 200)
	add_child(gs)
	var cam := Camera2D.new()
	cam.position = Vector2(960, 540)
	cam.limit_left = 0
	cam.limit_top = -420
	cam.limit_right = 1920
	cam.limit_bottom = 1500
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://tools/preview_%s.png" % theme_name)
	print("preview %s ok" % theme_name)
	get_tree().quit()