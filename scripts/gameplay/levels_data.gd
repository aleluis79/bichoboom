## Definicion de los niveles del juego (estructuras, enemigos y proyectiles).
class_name LevelsData
extends RefCounted

enum Mat { WOOD, STONE, GLASS }

const GROUND_Y := 940.0


static func _b(x: float, bottom: float, w: float, h: float, mat: int) -> Dictionary:
	return {"x": x, "y": bottom - h * 0.5, "w": w, "h": h, "mat": mat}


static func get_levels() -> Array:
	return [_level_1(), _level_2(), _level_3()]


static func get_level(index: int) -> Dictionary:
	var levels := get_levels()
	if index < 0 or index >= levels.size():
		return levels[0]
	return levels[index]


static func level_count() -> int:
	return get_levels().size()


static func _level_1() -> Dictionary:
	var blocks: Array = []
	# Casa pequena con enemy adentro
	blocks.append(_b(1180, GROUND_Y, 26, 150, Mat.WOOD))
	blocks.append(_b(1320, GROUND_Y, 26, 150, Mat.WOOD))
	blocks.append(_b(1250, 790, 200, 24, Mat.WOOD))
	blocks.append(_b(1250, 766, 50, 70, Mat.GLASS))
	# Cabaña lateral
	blocks.append(_b(1500, GROUND_Y, 26, 120, Mat.WOOD))
	blocks.append(_b(1600, GROUND_Y, 26, 120, Mat.WOOD))
	blocks.append(_b(1550, 820, 150, 24, Mat.WOOD))
	blocks.append(_b(1550, 796, 40, 50, Mat.GLASS))
	return {
		"name": "Praderas Verdes",
		"subtitle": "¡Aprende a lanzar!",
		"projectiles": ["pelu", "pelu", "turbo", "pelu"],
		"blocks": blocks,
		"enemies": [
			{"x": 1250, "y": GROUND_Y - 34},
			{"x": 1250, "y": 662},
			{"x": 1550, "y": GROUND_Y - 34},
		],
		"stars": [2600, 4200],
		"time_limit": 0.0,
	}


static func _level_2() -> Dictionary:
	var blocks: Array = []
	# Estructura de piedra de dos pisos
	blocks.append(_b(1150, GROUND_Y, 34, 160, Mat.STONE))
	blocks.append(_b(1290, GROUND_Y, 34, 160, Mat.STONE))
	blocks.append(_b(1220, 780, 220, 30, Mat.STONE))
	blocks.append(_b(1170, 750, 24, 130, Mat.WOOD))
	blocks.append(_b(1270, 750, 24, 130, Mat.WOOD))
	blocks.append(_b(1220, 620, 180, 22, Mat.WOOD))
	blocks.append(_b(1220, 598, 40, 50, Mat.GLASS))
	# Muro de piedra con refugio
	blocks.append(_b(1500, GROUND_Y, 36, 140, Mat.STONE))
	blocks.append(_b(1600, GROUND_Y, 36, 140, Mat.STONE))
	blocks.append(_b(1550, 800, 180, 26, Mat.STONE))
	blocks.append(_b(1550, 774, 40, 50, Mat.GLASS))
	# Cerco de madera a la derecha
	blocks.append(_b(1760, GROUND_Y, 22, 90, Mat.WOOD))
	blocks.append(_b(1850, GROUND_Y, 22, 90, Mat.WOOD))
	blocks.append(_b(1805, 850, 130, 20, Mat.WOOD))
	return {
		"name": "Cantera Ruda",
		"subtitle": "La piedra pesa... ¡busca el punto debil!",
		"projectiles": ["pelu", "turbo", "tri", "pelu", "tri"],
		"blocks": blocks,
		"enemies": [
			{"x": 1220, "y": GROUND_Y - 34},
			{"x": 1220, "y": 514},
			{"x": 1550, "y": GROUND_Y - 34},
			{"x": 1805, "y": GROUND_Y - 34},
		],
		"stars": [4200, 6200],
		"time_limit": 0.0,
	}


static func _level_3() -> Dictionary:
	var blocks: Array = []
	# Gran torre de cristal y madera
	blocks.append(_b(1250, GROUND_Y, 28, 180, Mat.GLASS))
	blocks.append(_b(1450, GROUND_Y, 28, 180, Mat.GLASS))
	blocks.append(_b(1350, 760, 260, 26, Mat.GLASS))
	blocks.append(_b(1270, 734, 26, 150, Mat.WOOD))
	blocks.append(_b(1430, 734, 26, 150, Mat.WOOD))
	blocks.append(_b(1350, 584, 220, 24, Mat.WOOD))
	blocks.append(_b(1300, 560, 24, 110, Mat.GLASS))
	blocks.append(_b(1400, 560, 24, 110, Mat.GLASS))
	blocks.append(_b(1350, 450, 160, 22, Mat.GLASS))
	# Muro de piedra defendiendo a la derecha
	# (hueco interior ensanchado a ~104px para que el enemigo que resguarda
	#  quepa sin solaparse con los pilares; si se solapan el solver los empuja
	#  y la estructura colapsa sola al iniciar)
	blocks.append(_b(1600, GROUND_Y, 36, 130, Mat.STONE))
	blocks.append(_b(1740, GROUND_Y, 36, 130, Mat.STONE))
	blocks.append(_b(1670, 810, 200, 28, Mat.STONE))
	blocks.append(_b(1670, 782, 40, 50, Mat.GLASS))
	# Muro de vidrio de guarda a la izquierda
	blocks.append(_b(1020, GROUND_Y, 24, 70, Mat.GLASS))
	blocks.append(_b(1090, GROUND_Y, 24, 70, Mat.GLASS))
	return {
		"name": "Torre de Cristal",
		"subtitle": "¡Contra el tiempo!",
		"projectiles": ["tri", "turbo", "pelu", "turbo", "tri", "pelu"],
		"blocks": blocks,
		"enemies": [
			{"x": 1350, "y": GROUND_Y - 34},
			{"x": 1350, "y": 700},
			{"x": 1350, "y": 526},
			{"x": 1350, "y": 394},
			{"x": 1670, "y": GROUND_Y - 34},
		],
		"stars": [5200, 7800],
		"time_limit": 150.0,
	}