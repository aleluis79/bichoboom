## Factoria de proyectiles por tipo.
class_name ProjectileFactory
extends RefCounted

const SCRIPTS := {
	"pelu": "res://scripts/characters/pelu.gd",
	"turbo": "res://scripts/characters/turbo.gd",
	"tri": "res://scripts/characters/tri.gd",
	"mascota": "res://scripts/characters/mascota.gd",
}


static func create(type: String, parent: Node) -> ProjectileBase:
	var p: ProjectileBase = load(SCRIPTS[type]).new()
	p.type = type
	parent.add_child(p)
	return p


static func create_fragment(base_type: String, parent: Node) -> ProjectileBase:
	var p: ProjectileBase = load(SCRIPTS[base_type]).new()
	p.type = base_type
	p.is_fragment = true
	p.radius = 13.0
	p.damage_mult = 0.55
	parent.add_child(p)
	return p