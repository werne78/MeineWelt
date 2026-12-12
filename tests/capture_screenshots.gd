extends SceneTree

func _init() -> void:
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	var gm := main_packed.instantiate() as GameManager
	root.add_child(gm)

	for _i in range(6):
		await process_frame

	gm.resources = {
		"wood": 124, "stone": 96, "food": 148, "water": 88,
		"ore": 42, "swords": 4, "bows": 5, "runes": 9, "flour": 8
	}
	gm.food_stats = {"grain": 42, "veggies": 26, "meat": 18, "fish": 22, "bread": 40}

	# Build a grand Königsburg showcasing all new v5 buildings, street lanterns, merchant wagon & shrine!
	var tc: BuildingEntity = gm.find_building_of_types(["town_center"], Vector3.ZERO)
	tc.set_level(3, false)
	gm.terrain.buildings[gm.terrain.idx(Vector2i(24, 27))].set_level(3, false)

	gm._place_building_internal("house", Vector2i(24, 25), true).set_level(2, false)
	gm._place_building_internal("tavern", Vector2i(26, 25), true).set_level(2, false)
	gm._place_building_internal("wonder_beacon", Vector2i(27, 24), true).set_level(2, false)
	gm._place_building_internal("windmill", Vector2i(23, 29), true).set_level(2, false)
	gm._place_building_internal("bakery", Vector2i(24, 29), true).set_level(2, false)
	gm._place_building_internal("wheat_field", Vector2i(23, 30), true).set_level(2, false)
	gm._place_building_internal("veg_garden", Vector2i(24, 30), true).set_level(2, false)
	gm._place_building_internal("smithy", Vector2i(30, 26), true).set_level(3, false)
	gm._place_building_internal("bowyer", Vector2i(30, 27), true).set_level(2, false)
	var acad := gm._place_building_internal("academy", Vector2i(30, 28), true)
	acad.set_level(3, false)
	gm._place_building_internal("fisher_dock", Vector2i(29, 33), true).set_level(2, false)

	# Fortified Castle Wall with Gate & Watchtowers
	gm._place_building_internal("watchtower", Vector2i(28, 31), true).set_level(3, false)
	gm._place_building_internal("watchtower", Vector2i(25, 31), true).set_level(2, false)
	var gate := gm._place_building_internal("gate", Vector2i(27, 31), true)
	gate.set_level(3, false)
	for wx in [22, 23, 24, 26, 29, 30, 31]:
		gm._place_building_internal("wall", Vector2i(wx, 31), true).set_level(2, false)
	for wz in [27, 28, 29, 30]:
		gm._place_building_internal("wall", Vector2i(22, wz), true).set_level(2, false)
		gm._place_building_internal("wall", Vector2i(31, wz), true).set_level(2, false)

	for z in range(30, 39):
		if z == 31:
			continue
		if gm.terrain.is_water(Vector2i(27, z)):
			gm._place_building_internal("bridge", Vector2i(27, z), true).set_level(2, false)
		else:
			gm._place_building_internal("road", Vector2i(27, z), true).set_level(3, false)

	gm.milestone_rank = 3
	gm.active_blessings = ["sun", "stone"]
	gm.spawn_merchant_caravan()

	# Equip Knights, Archers & Healer!
	gm.villagers[0].has_sword = true
	gm.villagers[1].has_bow = true
	gm.villagers[2].is_healer = true
	gm.villagers[3].has_bow = true
	gm.villagers[4].has_sword = true
	for v in gm.villagers:
		v._update_equipment_visuals()

	gm.villagers[0].global_position = gate.global_position + Vector3(0, 0, 0.2)
	gm.selected_entity = acad
	gm.ui.rebuild_inspector_buttons(acad)
	gm.cam_rig.zoom_size = 26.5
	gm.cam_rig.target_zoom_size = 26.5

	# SHOT 1: Golden Autumn Kingdom with Windmill, Bakery, Academy, Wonder & Merchant Caravan!
	gm.env_ctrl.day_number = 5
	gm.env_ctrl.time_of_day = 10.2
	gm.env_ctrl.set_season(GameData.Season.AUTUMN, true)
	gm.terrain.apply_season_visuals(GameData.Season.AUTUMN)

	for _i in range(18):
		await process_frame
	gm.ui._hovered_ctrl = null
	gm.ui._tooltip_panel.visible = false
	await process_frame
	root.get_texture().get_image().save_png("user://shot_autumn_v5.png")

	# SHOT 2: Crisp Snowy Winter Landscape with Snowfall & Blazing Royal Beacon!
	gm.env_ctrl.time_of_day = 14.0
	gm.env_ctrl.set_season(GameData.Season.WINTER, true)
	gm.terrain.apply_season_visuals(GameData.Season.WINTER)
	for _i in range(20):
		await process_frame
	root.get_texture().get_image().save_png("user://shot_winter_v5.png")

	# SHOT 3: Crimson Blood-Moon Boss Siege (Ogre Boss, Necromancer, Gargoyle, Goblin Archer vs Archers, Knights & Healer)!
	gm.env_ctrl.set_season(GameData.Season.AUTUMN, true)
	gm.terrain.apply_season_visuals(GameData.Season.AUTUMN)
	gm.env_ctrl.time_of_day = 22.2
	gm.env_ctrl.is_night = true
	gm.env_ctrl.is_blood_moon = true

	for idx_v in range(gm.villagers.size()):
		var rc := gm.get_villager_rally_cell(idx_v, gm.villagers[idx_v].has_bow)
		gm.villagers[idx_v].global_position = gm.terrain.grid_to_world(rc)
		gm.villagers[idx_v].on_nightfall_rally(gm.terrain)

	var siege_types: Array[int] = [
		GameData.MonsterType.BOSS_OGRE,
		GameData.MonsterType.BOSS_NECROMANCER,
		GameData.MonsterType.GARGOYLE,
		GameData.MonsterType.GOBLIN_ARCHER,
		GameData.MonsterType.SIEGE_TROLL,
		GameData.MonsterType.SKELETON
	]
	for idx_m in range(siege_types.size()):
		var m := MonsterUnit.new()
		gm._units_root.add_child(m)
		m.setup(gm, siege_types[idx_m], gm.terrain.grid_to_world(Vector2i(25 + (idx_m % 4), 33 + (idx_m / 4))), 1.0)
		gm.monsters.append(m)

	gm.selected_entity = gm.monsters[0]
	gm.ui.rebuild_inspector_buttons(gm.monsters[0])

	for _i in range(22):
		await process_frame
	root.get_texture().get_image().save_png("user://shot_bloodmoon_v5.png")
	print("Saved v5 expansion screenshots")
	quit(0)
