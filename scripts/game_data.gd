class_name GameData
extends RefCounted

enum Weather { SUNNY, RAIN, FOG, STORM }
enum Season { SPRING, SUMMER, AUTUMN, WINTER }
enum Biome { RIVER_VALLEY, HIGHLAND_PASS, ISLAND_ARCHIPELAGO }
enum Difficulty { PEACEFUL, STANDARD, SIEGE }

enum MonsterType {
	WOLF,
	ZOMBIE,
	SKELETON,
	RAIDER,
	GOBLIN_ARCHER,
	SIEGE_TROLL,
	GARGOYLE,
	BOSS_OGRE,
	BOSS_NECROMANCER,
	BOSS_ALPHA_WOLF
}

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
	DEMOLISH,
	ACTIVATE_SHRINE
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
	"swords": {"name": "Schwerter", "short": "Schwerter", "color": Color(0.85, 0.88, 0.95)},
	"bows": {"name": "Kriegsbögen", "short": "Bögen", "color": Color(0.56, 0.86, 0.38)},
	"runes": {"name": "Runensteine", "short": "Runen", "color": Color(0.38, 0.88, 1.0)},
	"flour": {"name": "Mehl", "short": "Mehl", "color": Color(0.95, 0.92, 0.82)}
}

const WEATHER_NAMES: Dictionary = {
	Weather.SUNNY: "Sonnig",
	Weather.RAIN: "Regen",
	Weather.FOG: "Nebel",
	Weather.STORM: "Gewitter"
}

const SEASON_NAMES: Dictionary = {
	Season.SPRING: "Frühling",
	Season.SUMMER: "Sommer",
	Season.AUTUMN: "Herbst",
	Season.WINTER: "Winter"
}

const BIOME_NAMES: Dictionary = {
	Biome.RIVER_VALLEY: "Flusstal",
	Biome.HIGHLAND_PASS: "Gebirgspass",
	Biome.ISLAND_ARCHIPELAGO: "Inselgruppe"
}

const DIFFICULTY_NAMES: Dictionary = {
	Difficulty.PEACEFUL: "Friedlicher Aufbau",
	Difficulty.STANDARD: "Standard",
	Difficulty.SIEGE: "Belagerungs-Modus"
}

const MILESTONE_NAMES: Array[String] = [
	"Weiler",
	"Dorf",
	"Befestigte Stadt",
	"Königsburg"
]

const BLESSING_META: Array[Dictionary] = [
	{
		"id": "sun",
		"name": "Sonnensegen",
		"desc": "+35% Erntewachstum & schützt Felder teilweise vor Winterfrost."
	},
	{
		"id": "stone",
		"name": "Steinhaut",
		"desc": "+25% Rüstung für Mauern/Tore & langsame Selbstheilung aller Bauwerke."
	},
	{
		"id": "light",
		"name": "Lichtaura",
		"desc": "Verlangsamt Monster nahe der Siedlung (-22% Tempo) und schwächt Untote."
	}
]

const TECH_META: Dictionary = {
	"steel": {
		"name": "Stahlhärtung",
		"icon": "tech_steel",
		"cost": {"runes": 2, "ore": 6},
		"desc": "+25% Kampfschaden für alle Ritterwachen und Bogenschützen."
	},
	"masonry": {
		"name": "Maurermeister",
		"icon": "tech_masonry",
		"cost": {"runes": 2, "stone": 12},
		"desc": "+35% maximale Trefferpunkte für alle Gebäude, Mauern und Tore."
	},
	"agronomy": {
		"name": "Fruchtfolge & Vorrat",
		"icon": "tech_agronomy",
		"cost": {"runes": 2, "wood": 10},
		"desc": "+30% Ernte- & Bäckereiertrag sowie -40% Brennholzbedarf im Winter."
	},
	"rune_arrows": {
		"name": "Runenpfeile",
		"icon": "tech_rune_arrows",
		"cost": {"runes": 3, "ore": 6},
		"desc": "Wachtürme & Bogenschützen verschießen Runenpfeile (+30% Schaden & Frost-Verlangsamung)."
	}
}

const MONSTER_META: Dictionary = {
	MonsterType.WOLF: {
		"name": "Schattenwolf",
		"hp": 35.0,
		"damage": 5.8,
		"speed": 4.5,
		"attack_cd": 1.25,
		"ranged": false,
		"range": 1.65,
		"flying": false,
		"siege_mult": 1.0,
		"is_boss": false
	},
	MonsterType.ZOMBIE: {
		"name": "Zombie",
		"hp": 58.0,
		"damage": 7.8,
		"speed": 2.65,
		"attack_cd": 1.48,
		"ranged": false,
		"range": 1.65,
		"flying": false,
		"siege_mult": 1.0,
		"is_boss": false
	},
	MonsterType.SKELETON: {
		"name": "Skelettkrieger",
		"hp": 46.0,
		"damage": 9.0,
		"speed": 3.60,
		"attack_cd": 1.28,
		"ranged": false,
		"range": 1.65,
		"flying": false,
		"siege_mult": 1.0,
		"is_boss": false
	},
	MonsterType.RAIDER: {
		"name": "Räuber",
		"hp": 70.0,
		"damage": 11.0,
		"speed": 3.85,
		"attack_cd": 1.22,
		"ranged": false,
		"range": 1.70,
		"flying": false,
		"siege_mult": 1.15,
		"is_boss": false
	},
	MonsterType.GOBLIN_ARCHER: {
		"name": "Goblin-Bogenschütze",
		"hp": 38.0,
		"damage": 7.2,
		"speed": 3.70,
		"attack_cd": 1.65,
		"ranged": true,
		"range": 9.2,
		"flying": false,
		"siege_mult": 0.75,
		"is_boss": false
	},
	MonsterType.SIEGE_TROLL: {
		"name": "Belagerungs-Troll",
		"hp": 145.0,
		"damage": 14.5,
		"speed": 2.15,
		"attack_cd": 1.75,
		"ranged": false,
		"range": 2.15,
		"flying": false,
		"siege_mult": 2.35,
		"is_boss": false
	},
	MonsterType.GARGOYLE: {
		"name": "Schatten-Gargoyle",
		"hp": 52.0,
		"damage": 8.6,
		"speed": 4.25,
		"attack_cd": 1.35,
		"ranged": false,
		"range": 1.75,
		"flying": true,
		"siege_mult": 0.9,
		"is_boss": false
	},
	MonsterType.BOSS_OGRE: {
		"name": "Blutmond-Belagerungsoger (BOSS)",
		"hp": 320.0,
		"damage": 22.0,
		"speed": 2.35,
		"attack_cd": 1.70,
		"ranged": false,
		"range": 2.40,
		"flying": false,
		"siege_mult": 2.60,
		"is_boss": true
	},
	MonsterType.BOSS_NECROMANCER: {
		"name": "Knochen-Nekromant (BOSS)",
		"hp": 235.0,
		"damage": 14.0,
		"speed": 2.80,
		"attack_cd": 1.60,
		"ranged": true,
		"range": 10.5,
		"flying": false,
		"siege_mult": 1.0,
		"is_boss": true
	},
	MonsterType.BOSS_ALPHA_WOLF: {
		"name": "Schatten-Alphawolf (BOSS)",
		"hp": 250.0,
		"damage": 17.5,
		"speed": 4.95,
		"attack_cd": 1.12,
		"ranged": false,
		"range": 1.95,
		"flying": false,
		"siege_mult": 1.2,
		"is_boss": true
	}
}

const BUILDINGS: Dictionary = {
	"town_center": {
		"name": "Dorfzentrum",
		"category": "none",
		"size": Vector2i(2, 2),
		"cost": {},
		"build_time": 1.0,
		"hp": 750.0,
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
		"desc": "Gemütliches Fachwerkhaus (verbraucht im Winter Brennholz). Upgraden: 4 -> 6 -> 8 Betten!"
	},
	"road": {
		"name": "Straße",
		"category": "settlement",
		"size": Vector2i(1, 1),
		"cost": {"stone": 1},
		"build_time": 1.5,
		"hp": 100.0,
		"walkable": true,
		"desc": "Pflasterweg. Bildet ab Stufe 2 & an Kreuzungen Straßenlaternen! Tempo +55% -> +80% -> +110%."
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
	"tavern": {
		"name": "Taverne & Kräuterstube",
		"category": "settlement",
		"size": Vector2i(1, 1),
		"cost": {"wood": 14, "stone": 8, "food": 6},
		"build_time": 6.5,
		"hp": 240.0,
		"desc": "Stärkt Moral, verleiht Feiernden Tapferkeit (+20% Kampfkraft) und bildet Dorf-Heiler aus!"
	},
	"wonder_beacon": {
		"name": "Königs-Leuchtfeuer (Weltwunder)",
		"category": "settlement",
		"size": Vector2i(2, 2),
		"cost": {"wood": 35, "stone": 45, "ore": 16, "runes": 5},
		"build_time": 16.0,
		"hp": 1200.0,
		"desc": "Krönt Deine Siedlung zur Königsburg! Entfacht die finale Großbelagerung und spendet Ruhm."
	},
	"wheat_field": {
		"name": "Getreidefeld",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 3, "water": 3},
		"build_time": 3.2,
		"hp": 90.0,
		"walkable": true,
		"desc": "Baut Getreide an (ruht im Winter). Ideal zur Weiterverarbeitung in Windmühle & Bäckerei!"
	},
	"veg_garden": {
		"name": "Gemüsegarten",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 4, "water": 4},
		"build_time": 3.2,
		"hp": 95.0,
		"walkable": true,
		"desc": "Baut Gemüse an (ruht im Winter). Schnelle Ernte & Nahrungsvielfalt (6 -> 9 -> 13)!"
	},
	"windmill": {
		"name": "Windmühle",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 14, "stone": 8},
		"build_time": 6.0,
		"hp": 210.0,
		"desc": "Mahlt Getreide zu feinem Mehl für die Bäckerei (arbeitet auch im tiefsten Winter!)."
	},
	"bakery": {
		"name": "Bäckerei",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 10, "stone": 12, "water": 4},
		"build_time": 6.2,
		"hp": 220.0,
		"desc": "Backt aus Mehl & Wasser nahrhaftes Brot (+14 -> +20 -> +26 Nahrung), das die Laune hebt!"
	},
	"lumber_hut": {
		"name": "Holzfällerhütte",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 8, "stone": 2},
		"build_time": 4.8,
		"hp": 170.0,
		"desc": "Gewinnt Holz & Winter-Brennholz. Upgraden erhöht die Holzausbeute deutlich!"
	},
	"mine": {
		"name": "Bergwerk / Mine",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 12, "stone": 8},
		"build_time": 7.0,
		"hp": 250.0,
		"desc": "Fördert Steine & Eisenerz (ab Stufe 2 auch Chance auf funkelnde Runensteine!)."
	},
	"hunter_hut": {
		"name": "Jagdhütte",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 9, "stone": 3},
		"build_time": 4.8,
		"hp": 160.0,
		"desc": "Jagt Wildtiere für Fleisch – sichert Nahrung auch im Winter! Upgraden erhöht Beute."
	},
	"fisher_dock": {
		"name": "Fischersteg",
		"category": "economy",
		"size": Vector2i(1, 1),
		"cost": {"wood": 8},
		"build_time": 4.2,
		"hp": 140.0,
		"near_water": true,
		"desc": "Ufersteg mit Wasserrad & Boot zum Angeln (auch im Winter aktiv!)."
	},
	"smithy": {
		"name": "Waffenschmiede",
		"category": "military",
		"size": Vector2i(1, 1),
		"cost": {"wood": 12, "stone": 14, "ore": 4},
		"build_time": 7.5,
		"hp": 280.0,
		"desc": "Schmiedet Schwerter, Helme & Schilde für Ritterwachen (Stufe 3: +2 Schwerter)!"
	},
	"bowyer": {
		"name": "Bogenmacherei",
		"category": "military",
		"size": Vector2i(1, 1),
		"cost": {"wood": 14, "stone": 6, "ore": 2},
		"build_time": 6.2,
		"hp": 220.0,
		"desc": "Fertigt Kriegsbögen für Bogenschützen (schießen über Mauern & treffen fliegende Gargoyles!)."
	},
	"wall": {
		"name": "Verteidigungsmauer",
		"category": "military",
		"size": Vector2i(1, 1),
		"cost": {"wood": 3, "stone": 4},
		"build_time": 2.8,
		"hp": 380.0,
		"desc": "Richtet sich automatisch aus & bildet Ecken mit Feuerschalen. Schützt Bogenschützen dahinter!"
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
		"desc": "Feuert Pfeile auf Boden- & Flugmonster. Upgraden steigert Schaden, Feuerrate und Reichweite!"
	},
	"academy": {
		"name": "Runen-Akademie",
		"category": "military",
		"size": Vector2i(1, 1),
		"cost": {"wood": 14, "stone": 16, "ore": 6},
		"build_time": 8.0,
		"hp": 290.0,
		"desc": "Erforscht mächtige Dorf-Technologien (Stahlhärtung, Maurermeister, Fruchtfolge, Runenpfeile) & läutert Runen!"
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
	"order_shrine": {
		"name": "Kristallschrein weihen",
		"cost": {"stone": 6, "ore": 2},
		"desc": "Klicke auf einen antiken Kristallschrein: Schaltet mächtige Segen & +2 Runensteine frei!"
	},
	"order_raid": {
		"name": "Monsterlager stürmen",
		"cost": {},
		"desc": "Klicke auf ein Monsterlager am Kartenrand: Entsendet Kämpfer am Tag für Runen-Beute!"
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
	elif b_type == "wonder_beacon":
		if next_level == 2:
			return {"stone": 25, "ore": 10, "runes": 3}
		return {"stone": 35, "ore": 15, "runes": 5}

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
			return "+2 Schlafplätze (%d gesamt), bessere Wärmedämmung & Erholung" % (2 + next_level * 2)
		"road":
			return "Straßenlaternen & höheres Lauftempo (+%d%%)" % (80 if next_level == 2 else 110)
		"bridge":
			return "Verstärkte Steinpfeiler & höheres Lauftempo"
		"well":
			return "Mehr Trinkwasser & größerer Bewässerungsradius"
		"warehouse":
			return "Lagerbonus steigt auf +%d" % (260 if next_level == 2 else 400)
		"garden":
			return "Schnellere Erholung & +%d%% Siedlungs-Laune" % (3 if next_level == 2 else 6)
		"tavern":
			return "Stärkerer Tapferkeits-Buff, +%d%% Moral & schnellere Heilung" % (4 if next_level == 2 else 8)
		"wonder_beacon":
			return "Strahlende Königs-Aura (+%d%% Moral & +15%% Kampfkraft aller Siedler)" % (8 if next_level == 2 else 16)
		"wheat_field":
			return "Schnelleres Wachstum & %d Getreide pro Ernte" % (12 if next_level == 2 else 16)
		"veg_garden":
			return "Schnelleres Wachstum & %d Gemüse pro Ernte" % (9 if next_level == 2 else 13)
		"windmill":
			return "Mahlt schneller & erzeugt +%d Mehl pro Sack Getreide" % (2 if next_level == 2 else 3)
		"bakery":
			return "Großer Steinofen: +%d ofenfrisches Brot pro Backvorgang" % (20 if next_level == 2 else 26)
		"lumber_hut":
			return "Höhere Holzausbeute (+%d Holz)" % (3 if next_level == 2 else 6)
		"mine":
			return "Mehr Erz/Stein & höhere Chance auf Runensteine!"
		"hunter_hut":
			return "Mehr Fleischbeute pro Jagd (+%d)" % (3 if next_level == 2 else 6)
		"fisher_dock":
			return "Mehr Fisch & Wasser pro Fang"
		"smithy":
			return "Schnelleres Schmieden" if next_level == 2 else "Meisterschmiede: 2 Schwerter pro Schmiedevorgang!"
		"bowyer":
			return "Schnellerer Bogenbau" if next_level == 2 else "Meisterbogenmacher: 2 Kriegsbögen pro Arbeitsgang!"
		"academy":
			return "Schnellere Runen-Läuterung & +15% Heiler-Reichweite"
		"wall", "gate":
			return "Massiv verstärkte Trefferpunkte & edles Mauerwerk"
		"watchtower":
			return "Höherer Pfeilschaden, schnellere Schussfolge & +3m Reichweite"
	return "Verbesserte Qualität & Stabilität (Stufe %d)" % next_level
