## Prueba automatizada: lanza todos los proyectiles de un nivel y reporta.
extends Node

var gs: Control


func _ready() -> void:
	var idx := 0
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		idx = int(args[0])
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	GameManager.setup(root)
	GameManager.start_level(idx)
	await get_tree().create_timer(1.2).timeout
	gs = null
	for c in root.get_children():
		if c.get("level") != null:
			gs = c
	var level: Level = gs.level
	print("[SMOKE] nivel=", level.data["name"], " enemigos=", level.enemies_total,
		" bloques=", level.blocks_total, " estado=", level.state)
	var shots := 0
	while shots < 8 and level.state != "ended":
		if level.slingshot.has_projectile():
			var p: ProjectileBase = level.slingshot.projectile
			p.global_position = level.slingshot.to_global(Vector2(-108, 22))
			level.slingshot._release()
			shots += 1
			print("[SMOKE] disparo ", shots, " tipo=", p.type, " vel=", p.linear_velocity)
			await get_tree().create_timer(0.8).timeout
			for q in level.active_projectiles:
				if is_instance_valid(q) and q.launched and not q.ability_used:
					print("[SMOKE] habilidad ", q.type, ": ", q.try_ability())
		await get_tree().create_timer(3.0).timeout
		print("[SMOKE] turno: estado=", level.state, " enemigos_vivos=", level.enemies_alive,
			" score=", GameManager.run_score, " desbloqueados=", SaveManager.unlocked_levels)
	print("[SMOKE] FINAL estado=", level.state, " score=", GameManager.run_score,
		" bloques=", GameManager.stats["blocks_destroyed"],
		" enemigos=", GameManager.stats["enemies_defeated"])
	await get_tree().create_timer(1.2).timeout
	var overlay_found := false
	for c in gs.get_children():
		if c.name == "ResultOverlay":
			overlay_found = true
	print("[SMOKE] overlay_resultados=", overlay_found)
	print("[SMOKE] OK")
	get_tree().quit()