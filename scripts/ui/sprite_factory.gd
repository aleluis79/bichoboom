## Construye AnimatedSprite2D a partir de los sprites procedurales.
class_name SpriteFactory
extends RefCounted


static func _build_frames(anim_paths: Dictionary, fps_map: Dictionary, loops: Dictionary) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for anim_name in anim_paths:
		frames.add_animation(anim_name)
		for p in anim_paths[anim_name]:
			frames.add_frame(anim_name, load(p))
		frames.set_animation_speed(anim_name, fps_map.get(anim_name, 6.0))
		frames.set_animation_loop(anim_name, loops.get(anim_name, true))
	return frames


static func character(type: String, sprite_scale: float = 0.6) -> AnimatedSprite2D:
	var base := "res://assets/characters/%s_" % type
	var anims := {
		"idle": [base + "idle_0.png", base + "idle_1.png"],
		"tense": [base + "tense.png"],
		"fly": [base + "fly.png"],
		"hit": [base + "hit.png"],
		"dead": [base + "dead.png"],
	}
	var s := AnimatedSprite2D.new()
	s.frames = _build_frames(anims, {"idle": 3.0}, {"idle": true, "fly": false})
	s.scale = Vector2.ONE * sprite_scale
	return s


static func enemy(type: String = "purple", sprite_scale: float = 0.52) -> AnimatedSprite2D:
	var base := "res://assets/enemies/%s_" % type
	var anims := {
		"idle": [base + "idle_0.png", base + "idle_1.png"],
		"hit": [base + "hit.png"],
		"dead": [base + "dead.png"],
	}
	var s := AnimatedSprite2D.new()
	s.frames = _build_frames(anims, {"idle": 3.0}, {"idle": true})
	s.scale = Vector2.ONE * sprite_scale
	return s


static func level_preview(index: int, target_size: Vector2) -> Node2D:
	## Miniatura simplified del nivel dibujada con formas.
	var node := Node2D.new()
	var data := LevelsData.get_level(index)
	var sx := target_size.x / 2200.0
	var sy := target_size.y / 1200.0
	var s: float = minf(sx, sy)
	node.scale = Vector2.ONE * s
	# el contenido vive en un hijo con el offset de mapeo; asi el nodo
	# devuelto tiene origen en (0,0) y el llamador puede posicionarlo libremente.
	# el borde izquierdo util (x=-200 del suelo decorativo) queda en 0
	# y el techo del nivel en y=0
	var content := Node2D.new()
	content.position = Vector2(200.0, 0.0)
	node.add_child(content)
	var colors := {LevelsData.Mat.WOOD: Color(0.72, 0.52, 0.3), LevelsData.Mat.STONE: Color(0.6, 0.62, 0.66), LevelsData.Mat.GLASS: Color(0.65, 0.9, 1)}
	for bd in data.get("blocks", []):
		var r := Polygon2D.new()
		var x := float(bd["x"]) - float(bd["w"]) * 0.5
		var y := float(bd["y"]) - float(bd["h"]) * 0.5
		r.polygon = PackedVector2Array([Vector2(x, y), Vector2(x + float(bd["w"]), y), Vector2(x + float(bd["w"]), y + float(bd["h"])), Vector2(x, y + float(bd["h"]))])
		r.color = colors.get(int(bd["mat"]), Color.GRAY)
		content.add_child(r)
	for ed in data.get("enemies", []):
		var etype: String = str(ed.get("type", "purple"))
		var e := SpriteFactory.enemy(etype, 0.45 * Enemy.KINDS[etype]["scale"] / Enemy.KINDS["purple"]["scale"])
		e.position = Vector2(float(ed["x"]), float(ed["y"]))
		e.frame = 0
		content.add_child(e)
	var g := Polygon2D.new()
	g.polygon = PackedVector2Array([Vector2(-200, LevelsData.GROUND_Y), Vector2(2400, LevelsData.GROUND_Y), Vector2(2400, 1200), Vector2(-200, 1200)])
	g.color = Color(0.41, 0.72, 0.33)
	content.add_child(g)
	return node


static func projectile_icon(type: String, size: float = 48.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/characters/%s_idle_0.png" % type)
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return t