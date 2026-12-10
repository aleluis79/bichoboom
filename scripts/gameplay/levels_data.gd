## Definicion de los niveles del juego (estructuras, enemigos y proyectiles).
class_name LevelsData
extends RefCounted

enum Mat { WOOD, STONE, GLASS }

const GROUND_Y := 940.0


static func _b(x: float, bottom: float, w: float, h: float, mat: int) -> Dictionary:
	return {"x": x, "y": bottom - h * 0.5, "w": w, "h": h, "mat": mat}


static func get_levels() -> Array:
	return [_level_1(), _level_2(), _level_3(), _level_4(), _level_5(),
		_level_6(), _level_7(), _level_8(), _level_9(), _level_10()]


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
		"bg_theme": "pradera",
		"subtitle": "¡Aprende a lanzar!",
		"projectiles": ["pelu", "pelu", "mascota", "turbo", "pelu"],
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
		"bg_theme": "cantera",
		"subtitle": "La piedra pesa... ¡busca el punto debil!",
		"projectiles": ["pelu", "turbo", "mascota", "tri", "pelu", "tri"],
		"blocks": blocks,
		"enemies": [
			{"x": 1220, "y": GROUND_Y - 34},
			{"x": 1220, "y": 514},
			{"x": 1550, "y": GROUND_Y - 34},
			{"x": 1805, "y": GROUND_Y - 46, "type": "bruto"},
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
		"bg_theme": "cristal",
		"subtitle": "¡Contra el tiempo!",
		"projectiles": ["tri", "turbo", "pelu", "mascota", "turbo", "tri", "pelu"],
		"blocks": blocks,
		"enemies": [
			{"x": 1350, "y": GROUND_Y - 34},
			{"x": 1350, "y": 700},
			{"x": 1350, "y": 526, "type": "mini"},
			{"x": 1350, "y": 394},
			{"x": 1670, "y": GROUND_Y - 46, "type": "bruto"},
		],
		"stars": [5200, 7800],
		"time_limit": 150.0,
	}


static func _level_4() -> Dictionary:
	var blocks: Array = []
	# Puente: dos torres de madera unidas por pasarelas con enemigos encima
	blocks.append(_b(1150, GROUND_Y, 26, 140, Mat.WOOD))
	blocks.append(_b(1290, GROUND_Y, 26, 140, Mat.WOOD))
	blocks.append(_b(1220, 800, 220, 26, Mat.WOOD))
	# Refugio de cristal en el medio (cavidad de 116px para el enemigo)
	blocks.append(_b(1370, GROUND_Y, 24, 110, Mat.GLASS))
	blocks.append(_b(1510, GROUND_Y, 24, 110, Mat.GLASS))
	blocks.append(_b(1440, 830, 200, 22, Mat.GLASS))
	blocks.append(_b(1620, GROUND_Y, 26, 140, Mat.WOOD))
	blocks.append(_b(1760, GROUND_Y, 26, 140, Mat.WOOD))
	blocks.append(_b(1690, 800, 220, 26, Mat.WOOD))
	return {
		"name": "El Puente",
		"bg_theme": "puente",
		"subtitle": "¡Derrumba la pasarela!",
		"projectiles": ["pelu", "turbo", "mascota", "tri", "pelu", "tri"],
		"blocks": blocks,
		"enemies": [
			{"x": 1220, "y": GROUND_Y - 34},
			{"x": 1220, "y": 740},
			{"x": 1440, "y": GROUND_Y - 26, "type": "golden"},
			{"x": 1690, "y": GROUND_Y - 34},
			{"x": 1690, "y": 740, "type": "mini"},
		],
		"stars": [6000, 9000],
		"time_limit": 0.0,
	}


static func _level_5() -> Dictionary:
	var blocks: Array = []
	# Muralla de piedra de guarda al frente
	blocks.append(_b(1120, GROUND_Y, 40, 120, Mat.STONE))
	blocks.append(_b(1200, GROUND_Y, 40, 120, Mat.STONE))
	blocks.append(_b(1160, 820, 160, 26, Mat.STONE))
	# Torre de cristal de dos pisos detras de la muralla
	blocks.append(_b(1350, GROUND_Y, 26, 160, Mat.GLASS))
	blocks.append(_b(1490, GROUND_Y, 26, 160, Mat.GLASS))
	blocks.append(_b(1420, 780, 200, 24, Mat.GLASS))
	blocks.append(_b(1350, 756, 24, 110, Mat.GLASS))
	blocks.append(_b(1490, 756, 24, 110, Mat.GLASS))
	blocks.append(_b(1420, 646, 180, 22, Mat.GLASS))
	# Cerco de madera con centinela encima
	blocks.append(_b(1650, GROUND_Y, 22, 90, Mat.WOOD))
	blocks.append(_b(1740, GROUND_Y, 22, 90, Mat.WOOD))
	blocks.append(_b(1695, 850, 130, 20, Mat.WOOD))
	return {
		"name": "Muralla Ruda",
		"bg_theme": "niebla",
		"subtitle": "Atravesala o rodeala",
		"projectiles": ["pelu", "tri", "turbo", "mascota", "pelu", "tri", "turbo"],
		"blocks": blocks,
		"enemies": [
			{"x": 1278, "y": GROUND_Y - 46, "type": "bruto"},
			{"x": 1420, "y": GROUND_Y - 34},
			{"x": 1420, "y": 722},
			{"x": 1420, "y": 590},
			{"x": 1695, "y": 796, "type": "golden"},
		],
		"stars": [6800, 10000],
		"time_limit": 0.0,
	}


static func _level_6() -> Dictionary:
	var blocks: Array = []
	# Torre izquierda de madera
	blocks.append(_b(1100, GROUND_Y, 26, 150, Mat.WOOD))
	blocks.append(_b(1220, GROUND_Y, 26, 150, Mat.WOOD))
	blocks.append(_b(1160, 790, 190, 24, Mat.WOOD))
	# Castillo central: base de piedra con dos pisos de madera y cristal
	blocks.append(_b(1330, GROUND_Y, 30, 170, Mat.STONE))
	blocks.append(_b(1470, GROUND_Y, 30, 170, Mat.STONE))
	blocks.append(_b(1400, 770, 220, 26, Mat.STONE))
	blocks.append(_b(1330, 744, 24, 110, Mat.GLASS))
	blocks.append(_b(1470, 744, 24, 110, Mat.GLASS))
	blocks.append(_b(1400, 634, 200, 24, Mat.WOOD))
	# Agujereta de cristal a la derecha con vigia arriba
	blocks.append(_b(1620, GROUND_Y, 24, 100, Mat.GLASS))
	blocks.append(_b(1700, GROUND_Y, 24, 100, Mat.GLASS))
	blocks.append(_b(1660, 840, 150, 22, Mat.GLASS))
	return {
		"name": "Castillo de Madera",
		"bg_theme": "otono",
		"subtitle": "¡Contra el tiempo!",
		"projectiles": ["tri", "turbo", "pelu", "mascota", "tri", "turbo", "tri"],
		"blocks": blocks,
		"enemies": [
			{"x": 1160, "y": GROUND_Y - 46, "type": "bruto"},
			{"x": 1160, "y": 732},
			{"x": 1400, "y": GROUND_Y - 34},
			{"x": 1400, "y": 710},
			{"x": 1400, "y": 576, "type": "golden"},
			{"x": 1660, "y": 784},
			{"x": 1790, "y": GROUND_Y - 34},
		],
		"stars": [8000, 12000],
		"time_limit": 160.0,
	}


static func _level_7() -> Dictionary:
	var blocks: Array = []
	# Muro de piedra al frente con guardia arriba
	blocks.append(_b(1080, GROUND_Y, 36, 130, Mat.STONE))
	blocks.append(_b(1180, GROUND_Y, 36, 130, Mat.STONE))
	blocks.append(_b(1130, 810, 180, 26, Mat.STONE))
	# Fortaleza central de piedra con piso de cristal
	blocks.append(_b(1300, GROUND_Y, 30, 160, Mat.STONE))
	blocks.append(_b(1440, GROUND_Y, 30, 160, Mat.STONE))
	blocks.append(_b(1370, 780, 210, 26, Mat.STONE))
	blocks.append(_b(1300, 754, 24, 100, Mat.GLASS))
	blocks.append(_b(1440, 754, 24, 100, Mat.GLASS))
	blocks.append(_b(1370, 654, 200, 24, Mat.GLASS))
	# Casa de madera a la derecha
	blocks.append(_b(1570, GROUND_Y, 26, 130, Mat.WOOD))
	blocks.append(_b(1710, GROUND_Y, 26, 130, Mat.WOOD))
	blocks.append(_b(1640, 810, 200, 24, Mat.WOOD))
	return {
		"name": "Fortaleza de Piedra",
		"bg_theme": "noche",
		"subtitle": "La piedra pesa... y hay mas de ella",
		"projectiles": ["tri", "pelu", "turbo", "mascota", "tri", "turbo", "pelu", "tri"],
		"blocks": blocks,
		"enemies": [
			{"x": 1130, "y": 750, "type": "mini"},
			{"x": 1370, "y": GROUND_Y - 34},
			{"x": 1370, "y": 720},
			{"x": 1370, "y": 596, "type": "golden"},
			{"x": 1640, "y": GROUND_Y - 46, "type": "bruto"},
			{"x": 1640, "y": 752},
		],
		"stars": [9000, 13500],
		"time_limit": 170.0,
	}


static func _level_8() -> Dictionary:
	var blocks: Array = []
	# Rascacielos de tres pisos: piedra, cristal y madera alternados
	blocks.append(_b(1250, GROUND_Y, 32, 150, Mat.STONE))
	blocks.append(_b(1430, GROUND_Y, 32, 150, Mat.STONE))
	blocks.append(_b(1340, 790, 260, 28, Mat.STONE))
	blocks.append(_b(1260, 762, 28, 130, Mat.GLASS))
	blocks.append(_b(1420, 762, 28, 130, Mat.GLASS))
	blocks.append(_b(1340, 632, 230, 26, Mat.GLASS))
	blocks.append(_b(1270, 606, 26, 110, Mat.WOOD))
	blocks.append(_b(1410, 606, 26, 110, Mat.WOOD))
	blocks.append(_b(1340, 496, 200, 24, Mat.WOOD))
	# almenas decorativas de cristal en la azotea
	blocks.append(_b(1280, 472, 22, 50, Mat.GLASS))
	blocks.append(_b(1400, 472, 22, 50, Mat.GLASS))
	# Caseta de guarda de cristal a la derecha
	blocks.append(_b(1630, GROUND_Y, 24, 110, Mat.GLASS))
	blocks.append(_b(1770, GROUND_Y, 24, 110, Mat.GLASS))
	blocks.append(_b(1700, 830, 200, 24, Mat.GLASS))
	return {
		"name": "Rascacielos",
		"bg_theme": "ciudad",
		"subtitle": "¡De arriba abajo!",
		"projectiles": ["tri", "turbo", "tri", "mascota", "pelu", "turbo", "tri", "turbo"],
		"blocks": blocks,
		"enemies": [
			{"x": 1150, "y": GROUND_Y - 46, "type": "bruto"},
			{"x": 1340, "y": GROUND_Y - 34},
			{"x": 1340, "y": 728},
			{"x": 1340, "y": 572},
			{"x": 1340, "y": 438, "type": "golden"},
			{"x": 1700, "y": GROUND_Y - 22, "type": "mini"},
		],
		"stars": [10000, 15000],
		"time_limit": 180.0,
	}


static func _level_9() -> Dictionary:
	var blocks: Array = []
	# Cerco de madera de exploracion
	blocks.append(_b(1060, GROUND_Y, 22, 90, Mat.WOOD))
	blocks.append(_b(1150, GROUND_Y, 22, 90, Mat.WOOD))
	blocks.append(_b(1105, 850, 140, 20, Mat.WOOD))
	# Ciudadela central: piedra, cristal y madera en tres pisos
	blocks.append(_b(1280, GROUND_Y, 32, 170, Mat.STONE))
	blocks.append(_b(1420, GROUND_Y, 32, 170, Mat.STONE))
	blocks.append(_b(1350, 770, 220, 26, Mat.STONE))
	blocks.append(_b(1280, 744, 26, 120, Mat.GLASS))
	blocks.append(_b(1420, 744, 26, 120, Mat.GLASS))
	blocks.append(_b(1350, 624, 210, 24, Mat.GLASS))
	blocks.append(_b(1285, 600, 24, 100, Mat.WOOD))
	blocks.append(_b(1415, 600, 24, 100, Mat.WOOD))
	blocks.append(_b(1350, 500, 180, 22, Mat.WOOD))
	blocks.append(_b(1285, 478, 22, 80, Mat.GLASS))
	blocks.append(_b(1415, 478, 22, 80, Mat.GLASS))
	# Torre de piedra gemela a la derecha
	blocks.append(_b(1580, GROUND_Y, 32, 150, Mat.STONE))
	blocks.append(_b(1720, GROUND_Y, 32, 150, Mat.STONE))
	blocks.append(_b(1650, 790, 210, 26, Mat.STONE))
	blocks.append(_b(1600, 764, 24, 100, Mat.GLASS))
	blocks.append(_b(1700, 764, 24, 100, Mat.GLASS))
	blocks.append(_b(1650, 664, 160, 22, Mat.GLASS))
	return {
		"name": "Ciudadela Final",
		"bg_theme": "tormenta",
		"subtitle": "¡El gran desafio!",
		"projectiles": ["tri", "turbo", "pelu", "tri", "mascota", "turbo", "tri", "turbo", "pelu"],
		"blocks": blocks,
		"enemies": [
			{"x": 980, "y": GROUND_Y - 22, "type": "mini"},
			{"x": 1105, "y": 796},
			{"x": 1350, "y": GROUND_Y - 46, "type": "bruto"},
			{"x": 1350, "y": 710},
			{"x": 1350, "y": 566},
			{"x": 1350, "y": 444},
			{"x": 1650, "y": GROUND_Y - 34},
			{"x": 1650, "y": 730, "type": "golden"},
		],
		"stars": [12000, 18000],
		"time_limit": 200.0,
	}


static func _level_10() -> Dictionary:
	var blocks: Array = []
	# Muro de piedra adelantado con centinela
	blocks.append(_b(1060, GROUND_Y, 40, 130, Mat.STONE))
	blocks.append(_b(1160, GROUND_Y, 40, 130, Mat.STONE))
	blocks.append(_b(1110, 810, 180, 28, Mat.STONE))
	# Torre de madera con el dorado arriba
	blocks.append(_b(1250, GROUND_Y, 26, 150, Mat.WOOD))
	blocks.append(_b(1350, GROUND_Y, 26, 150, Mat.WOOD))
	blocks.append(_b(1300, 790, 190, 24, Mat.WOOD))
	# Ciudadela central de tres pisos: piedra, cristal y madera
	blocks.append(_b(1450, GROUND_Y, 32, 180, Mat.STONE))
	blocks.append(_b(1590, GROUND_Y, 32, 180, Mat.STONE))
	blocks.append(_b(1520, 760, 220, 28, Mat.STONE))
	# Cavidad interior de ~94px para el enemigo del piso
	blocks.append(_b(1460, 732, 26, 110, Mat.GLASS))
	blocks.append(_b(1580, 732, 26, 110, Mat.GLASS))
	blocks.append(_b(1520, 622, 200, 24, Mat.GLASS))
	blocks.append(_b(1460, 598, 26, 100, Mat.WOOD))
	blocks.append(_b(1580, 598, 26, 100, Mat.WOOD))
	blocks.append(_b(1520, 498, 180, 22, Mat.WOOD))
	# Almenas de cristal en la azotea
	blocks.append(_b(1470, 476, 22, 60, Mat.GLASS))
	blocks.append(_b(1570, 476, 22, 60, Mat.GLASS))
	# Torre gemela de piedra a la derecha, con mini resguardado adentro
	blocks.append(_b(1700, GROUND_Y, 32, 150, Mat.STONE))
	blocks.append(_b(1840, GROUND_Y, 32, 150, Mat.STONE))
	blocks.append(_b(1770, 790, 210, 26, Mat.STONE))
	blocks.append(_b(1710, 764, 24, 100, Mat.GLASS))
	blocks.append(_b(1830, 764, 24, 100, Mat.GLASS))
	blocks.append(_b(1770, 664, 160, 22, Mat.GLASS))
	return {
		"name": "El Juicio Final",
		"bg_theme": "volcan",
		"subtitle": "¡Todo o nada!",
		"projectiles": ["tri", "turbo", "pelu", "tri", "mascota", "turbo", "pelu", "tri", "turbo", "tri"],
		"blocks": blocks,
		"enemies": [
			{"x": 1110, "y": 764, "type": "bruto"},
			{"x": 1300, "y": 740, "type": "golden"},
			{"x": 1520, "y": 906},
			{"x": 1520, "y": 572},
			{"x": 1520, "y": 448, "type": "golden"},
			{"x": 1770, "y": 918, "type": "mini"},
			{"x": 1770, "y": 618, "type": "bruto"},
			{"x": 980, "y": GROUND_Y - 22, "type": "mini"},
		],
		"stars": [14000, 20000],
		"time_limit": 210.0,
	}