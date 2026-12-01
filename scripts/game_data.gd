class_name GameData
extends RefCounted

enum Weather { SUNNY, RAIN, FOG, STORM }
enum MonsterType { WOLF, ZOMBIE, SKELETON, RAIDER }
enum JobType {
	BUILD,
	UPGRADE,
	CHOP_TREE,
	MINE_NODE,
	TERRA_RAISE,
	TERRA_LOWER,
	TERRA_FLATTEN,
	HUNT_ANIMAL,
	FISH_SPOT,
	WORK_BUILDING,
	DEMOLISH
}

const TILE_SIZE: float = 2.0
const MAP_SIZE: int = 56
const WATER_LEVEL: float = -0.16
const MAX_BUILDING_LEVEL: int = 3

const VILLAGER_NAMES: Array[String] = [
	"Alaric", "Brunhilde", "Cedric", "Dorothea", "Ewald", "Freya",
	"Gunter", "Helena", "Konrad", "Mathilde", "Roland", "Sieglinde",
	"Dietrich", "Elsbeth", "Friedhelm", "Gertrud", "Hagen", "Isolde",
	"Leopold", "Mechtild", "Oswald", "Roswitha", "Ulrich", "Wilhelmine",
	"Bertram", "Klara", "Anselm", "Hedwig", "Winfried", "Adelheid"
]

const RESOURCE_META: Dictionary = {
	"wood": {"name": "Holz", "short": "Holz", "color": Color(0.76, 0.54, 0.30)},
	"stone": {"name": "Steine", "short": "Stein", "color": Color(0.72, 0.75, 0.79)},
	"food": {"name": "Nahrung", "short": "Nahrung", "color": Color(0.92, 0.76, 0.28)},
	"water": {"name": "Wasser", "short": "Wasser", "color": Color(0.35, 0.72, 0.96)},
	"ore": {"name": "Eisenerz", "short": "Erz", "color": Color(0.84, 0.48, 0.32)},
	"swords": {"name": "Schwerter", "short": "Waffen", "color": Color(0.85, 0.88, 0.95)}
}

const WEATHER_NAMES: Dictionary = {
	Weather.SUNNY: "Sonnig",
	Weather.RAIN: "Regen",
	Weather.FOG: "Nebel",
	Weather.STORM: "Gewitter"
}

# Stronger nocturnal monsters tuned for rallied settlement defense, gates, and 3-tier upgrades
const MONSTER_META: Dictionary = {
	MonsterType.WOLF: {
		"name": "Schattenwolf",
		"hp": 35.0,
		"damage": 5.8,
		"speed": 4.5,
		"attack_cd": 1.25
	},
	MonsterType.ZOMBIE: {
		"name": "Zombie",
		"hp": 58.0,
		"damage": 7.8,
		"speed": 2.65,
		"attack_cd": 1.48
	},
	MonsterType.SKELETON: {
		"name": "Skelettkrieger",
		"hp": 46.0,
		"damage": 9.0,
		"speed": 3.60,
		"attack_cd": 1.28
	},
	MonsterType.RAIDER: {
		"name": "Räuber",
		"hp": 70.0,
		"damage": 11.0,
		"speed": 3.85,
		"attack_cd": 1.22
	}
}

const BUILDINGS: Dictionary = {
	"town_center": {
		"name": "Dorfzentrum",
		"category": "none",
		"size": Vector2i(2, 2),
		"cost": {},
		"build_time": 1.0,
		"hp": 700.0,
		"housing": 4,
		"storage_bonus": 120,
		"desc": "Herz der Siedlung. Lagert Rohstoffe, dient nachts als Sammelpunkt und bietet Wohnraum."
	},
	"house": {
		"name": "Wohnhaus",
		"category": "settlement",
		"size": Vector2i(1, 1),
		"cost": {"wood": 10, "stone": 4},
		"build_time": 6.0,
		"hp": 190.0,
		"housing": 4,
		"desc": "Gemütliches Fachwerkhaus. Upgraden erhöht Schlafplätze (4 -> 6 -> 8) und Erholung!"
	},
	"road": {
		"name": "Straße",
		"category": "settlement",
		"size": Vector2i(1, 1),
		"cost": {"stone": 1},
		"build_time": 1.5,
		"hp": 100.0,
		"walkable": true,
		"desc": "Pflasterweg. Upgraden erhöht den Laufbonus (55% -> 80% -> 110%)!"
	},
	"bridge": {
		"name": "Brücke",
		"category": "settlement",
		"size": Vector2i(1, 1),
		"cost": {"wood": 4, "stone": 2},
		"build_time": 3.2,
		"hp": 170.0,
		"on_water": true,
		"walkable": true,
		"desc": "Brücke über Flüsse & Gräben. Upgraden verstärkt Stabilität und Lauftempo!"
	},
	"well": {
		"name": "Brunnen",
		"category": "settlement",
		"size": Vector2i(1, 1),
		"cost": {"stone": 8, "wood": 4},
		"build_time": 4.8,
		"hp": 170.0,
		"desc": "Fördert Trinkwasser & bewässert Felder. Upgraden steigert Wassermenge und Radius!"
	},
	"warehouse": {
		"name": "Lagerhaus",
		"category": "settlement",
		"size": Vector2i(1, 1),
		"cost": {"wood": 12, "stone": 6},
		"build_time": 5.5,
		"hp": 230.0,
		"storage_bonus": 150,
		"desc": "Erhöht das Rohstofflimit (+150 -> +260 -> +400) und dient als nahes Abgabelager."
	},
	"garden": {
		"name": "Festgarten",
		"category": "settlement",
		"size": Vector2i(1, 1),
		"cost": {"wood": 6, "stone": 6, "water": 4},
		"build_time": 5.0,
		"hp": 140.0,
		"desc": "Erholungsort zum Spielen & Feiern. Upgraden gewährt dauerhaften Zufriedenheits-Bonus!"
	},
	"wheat_field": {
		"name": "Getreidefeld",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 3, "water": 3},
		"build_time": 3.2,
		"hp": 90.0,
		"walkable": true,
		"desc": "Baut Getreide an. Upgraden beschleunigt Reife und steigert Ertrag (8 -> 12 -> 16)!"
	},
	"veg_garden": {
		"name": "Gemüsegarten",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 4, "water": 4},
		"build_time": 3.2,
		"hp": 95.0,
		"walkable": true,
		"desc": "Baut Gemüse an. Upgraden beschleunigt Ernte und steigert Ertrag (6 -> 9 -> 13)!"
	},
	"lumber_hut": {
		"name": "Holzfällerhütte",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 8, "stone": 2},
		"build_time": 4.8,
		"hp": 170.0,
		"desc": "Gewinnt Holz. Upgraden erhöht die Holzausbeute pro Arbeitsgang deutlich!"
	},
	"mine": {
		"name": "Bergwerk / Mine",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 12, "stone": 8},
		"build_time": 7.0,
		"hp": 250.0,
		"desc": "Fördert Steine & Eisenerz. Upgraden verdoppelt nahezu die Erz- & Steinausbeute!"
	},
	"hunter_hut": {
		"name": "Jagdhütte",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 9, "stone": 3},
		"build_time": 4.8,
		"hp": 160.0,
		"desc": "Jagt Wildtiere für Fleisch. Upgraden erhöht den Fleischertrag pro Jagd!"
	},
	"fisher_dock": {
		"name": "Fischersteg",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 8},
		"build_time": 4.2,
		"hp": 140.0,
		"near_water": true,
		"desc": "Ufersteg zum Angeln. Upgraden steigert Fischfang und geschöpftes Wasser!"
	},
	"smithy": {
		"name": "Waffenschmiede",
		"category": "military",
		"size": Vector2i(1, 1),
		"cost": {"wood": 12, "stone": 14, "ore": 4},
		"build_time": 7.5,
		"hp": 280.0,
		"desc": "Schmiedet Schwerter & Schilde. Upgraden schmiedet schneller (Stufe 3: +2 Schwerter)!"
	},
	"wall": {
		"name": "Verteidigungsmauer",
		"category": "military",
		"size": Vector2i(1, 1),
		"cost": {"wood": 3, "stone": 4},
		"build_time": 2.8,
		"hp": 380.0,
		"desc": "Richtet sich automatisch aus & bildet Ecken. Upgraden verstärkt das Mauerwerk massiv!"
	},
	"gate": {
		"name": "Mauertor",
		"category": "military",
		"size": Vector2i(1, 1),
		"cost": {"wood": 6, "stone": 6},
		"build_time": 4.2,
		"hp": 440.0,
		"walkable": true,
		"desc": "Wehrhaftes Tor in der Mauer: Öffnet & schließt sich automatisch für Siedler, blockiert Feinde!"
	},
	"watchtower": {
		"name": "Wachturm",
		"category": "military",
		"size": Vector2i(1, 1),
		"cost": {"wood": 10, "stone": 12},
		"build_time": 6.5,
		"hp": 340.0,
		"desc": "Feuert Pfeile auf Monster. Upgraden steigert Schaden, Feuerrate und Reichweite!"
	}
}

const ORDERS: Dictionary = {
	"order_chop": {
		"name": "Holz fällen",
		"cost": {},
		"desc": "Klicke auf Bäume (oder ziehe), damit Siedler dort Holz schlagen."
	},
	"order_mine": {
		"name": "Fels / Erz abbauen",
		"cost": {},
		"desc": "Klicke auf Felsen oder Erzadern, damit Siedler Stein & Erz abbauen."
	},
	"order_hunt": {
		"name": "Tiere jagen",
		"cost": {},
		"desc": "Befiehl Siedlern, ein Wildtier im Umfeld zu jagen."
	},
	"order_fish": {
		"name": "Fische angeln",
		"cost": {},
		"desc": "Klicke auf Fischgründe oder Ufer, damit ein Siedler dort angelt."
	},
	"terra_raise": {
		"name": "Land anheben",
		"cost": {"stone": 2},
		"desc": "Welt bearbeiten (2 Stein): Siedler schütten Erde & Gestein auf (auch im Wasser für Neuland!)."
	},
	"terra_lower": {
		"name": "Land absenken / Graben",
		"cost": {"wood": 1, "food": 1},
		"desc": "Welt bearbeiten (1 Holz, 1 Nahrung): Siedler heben Boden aus – erzeugt tiefe Wassergräben!"
	},
	"terra_flatten": {
		"name": "Land ebnen",
		"cost": {"stone": 1, "water": 1},
		"desc": "Welt bearbeiten (1 Stein, 1 Wasser): Ebnet unwegsames Gelände zu fruchtbarem Bauland."
	},
	"demolish": {
		"name": "Abreißen",
		"cost": {},
		"desc": "Entfernt ein Gebäude oder eine Baustelle und erstattet die Hälfte der Baukosten."
	}
}

static func get_upgrade_cost(b_type: String, next_level: int) -> Dictionary:
	if b_type == "town_center":
		if next_level == 2:
			return {"wood": 18, "stone": 16}
		return {"wood": 26, "stone": 24, "ore": 6}
	elif b_type == "road":
		return {"stone": 2} if next_level == 2 else {"stone": 3, "ore": 1}
	elif b_type in ["wall", "gate", "bridge"]:
		if next_level == 2:
			return {"wood": 3, "stone": 5}
		return {"stone": 8, "ore": 2}

	var base: Dictionary = BUILDINGS.get(b_type, {}).get("cost", {})
	var out: Dictionary = {}
	var mult := 0.9 if next_level == 2 else 1.4
	for k in base.keys():
		out[k] = maxi(2, int(ceil(float(base[k]) * mult)))
	if not out.has("stone"):
		out["stone"] = 4 if next_level == 2 else 8
	if next_level == 3:
		out["ore"] = int(out.get("ore", 0)) + 2
	return out

static func get_upgrade_benefit_text(b_type: String, next_level: int) -> String:
	match b_type:
		"town_center":
			return "+2 Schlafplätze, +90 Lagerplatz & stärkere Mauern"
		"house":
			return "+2 Schlafplätze (%d gesamt) & schnellere Erholung" % (2 + next_level * 2)
		"road":
			return "Höheres Lauftempo (+%d%%)" % (80 if next_level == 2 else 110)
		"bridge":
			return "Verstärkte Steinpfeiler & höheres Lauftempo"
		"well":
			return "Mehr Trinkwasser & größerer Bewässerungsradius"
		"warehouse":
			return "Lagerbonus steigt auf +%d" % (260 if next_level == 2 else 400)
		"garden":
			return "Schnellere Erholung & +%d%% Siedlungs-Laune" % (3 if next_level == 2 else 6)
		"wheat_field":
			return "Schnelleres Wachstum & %d Getreide pro Ernte" % (12 if next_level == 2 else 16)
		"veg_garden":
			return "Schnelleres Wachstum & %d Gemüse pro Ernte" % (9 if next_level == 2 else 13)
		"lumber_hut":
			return "Höhere Holzausbeute (+%d Holz)" % (3 if next_level == 2 else 6)
		"mine":
			return "Deutlich mehr Eisenerz & Stein pro Förderung"
		"hunter_hut":
			return "Mehr Fleischbeute pro Jagd (+%d)" % (3 if next_level == 2 else 6)
		"fisher_dock":
			return "Mehr Fisch & Wasser pro Fang"
		"smithy":
			return "Schnelleres Schmieden" if next_level == 2 else "Meisterschmiede: 2 Schwerter pro Schmiedevorgang!"
		"wall", "gate":
			return "Massiv verstärkte Trefferpunkte & edles Mauerwerk"
		"watchtower":
			return "Höherer Pfeilschaden, schnellere Schussfolge & +3m Reichweite"
	return "Verbesserte Qualität & Stabilität (Stufe %d)" % next_level
