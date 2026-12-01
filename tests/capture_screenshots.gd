extends SceneTree

func _init() -> void:
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	var gm := main_packed.instantiate() as GameManager
	root.add_child(gm)

	for _i in range(6):
		await process_frame

	# Build upgraded settlement showcasing Lv2 & Lv3 buildings + Wall Gates opening for NPCs!
	var h2 := gm._place_building_internal("house", Vector2i(24, 25), true)
	h2.set_level(2, false)
	var h3: BuildingEntity = gm.terrain.buildings[gm.terrain.idx(Vector2i(24, 27))]
	h3.set_level(3, false)

	var tc: BuildingEntity = gm.find_building_of_types(["town_center"], Vector3.ZERO)
	tc.set_level(3, false)

	gm._place_building_internal("wheat_field", Vector2i(24, 29), true).set_level(2, false)
	gm._place_building_internal("veg_garden", Vector2i(25, 29), true)
	gm._place_building_internal("garden", Vector2i(30, 27), true).set_level(3, false)
	gm._place_building_internal("well", Vector2i(30, 28), true)
	gm._place_building_internal("smithy", Vector2i(29, 25), true).set_level(3, false)
	gm._place_building_internal("mine", Vector2i(26, 24), true).set_level(2, false)
	gm._place_building_internal("fisher_dock", Vector2i(29, 32), true)

	# Fortified Castle Wall with Mauertor (Gate) at (27, 31) + Watchtower at (28, 31)!
	var tower := gm._place_building_internal("watchtower", Vector2i(28, 31), true)
	tower.set_level(2, false)
	var gate := gm._place_building_internal("gate", Vector2i(27, 31), true)
	gate.set_level(2, false)

	for wx in [23, 24, 25, 26, 29, 30, 31]:
		var w := gm._place_building_internal("wall", Vector2i(wx, 31), true)
		if wx in [26, 29]:
			w.set_level(3, false)
		else:
			w.set_level(2, false)
	for wz in [28, 29, 30]:
		gm._place_building_internal("wall", Vector2i(23, wz), true).set_level(2, false)
		gm._place_building_internal("wall", Vector2i(31, wz), true).set_level(2, false)

	gm._place_building_internal("road", Vector2i(27, 30), true).set_level(2, false)
	for z in range(32, 39):
		if gm.terrain.is_water(Vector2i(27, z)):
			gm._place_building_internal("bridge", Vector2i(27, z), true).set_level(2, false)
		else:
			gm._place_building_internal("road", Vector2i(27, z), true).set_level(2, false)
	gm.terrain.refresh_meadow_clutter()
	gm.terrain._populate_shore_flora()

	for b in gm.buildings_list:
		if b.b_type in ["wheat_field", "veg_garden"]:
			b.crop_growth = 0.92
			b._update_crop_visual()

	for v in gm.villagers:
		v.has_sword = true
		v._update_equipment_visuals()

	# Place one villager walking right through the Gate so we see the doors swung open in Daytime!
	gm.villagers[0].global_position = gate.global_position + Vector3(0, 0, 0.2)
	gm.selected_entity = tower
	gm.ui.rebuild_inspector_buttons(tower)
	gm.cam_rig.zoom_size = 25.0
	gm.cam_rig.target_zoom_size = 25.0
	gm.env_ctrl.time_of_day = 10.0

	for _i in range(18):
		await process_frame

	gm.ui._hovered_ctrl = null
	gm.ui._tooltip_panel.visible = false
	await process_frame
	var img_day := root.get_texture().get_image()
	img_day.save_png("user://shot_day_v4.png")

	# Nighttime Siege: Villagers rallied inside near settlement, Gate CLOSED against 6 attacking monsters outside!
	for idx_v in range(gm.villagers.size()):
		var rc := gm.get_villager_rally_cell(idx_v)
		gm.villagers[idx_v].global_position = gm.terrain.grid_to_world(rc)
		gm.villagers[idx_v].on_nightfall_rally(gm.terrain)

	gm.env_ctrl.time_of_day = 22.3
	gm.env_ctrl.is_night = true
	for idx_m in range(6):
		var mt: int = [GameData.MonsterType.WOLF, GameData.MonsterType.ZOMBIE, GameData.MonsterType.SKELETON, GameData.MonsterType.RAIDER, GameData.MonsterType.ZOMBIE, GameData.MonsterType.WOLF][idx_m]
		var m := MonsterUnit.new()
		gm._units_root.add_child(m)
		m.setup(gm, mt, gm.terrain.grid_to_world(Vector2i(25 + (idx_m % 4), 33 + (idx_m / 4))), 1.0)
		gm.monsters.append(m)

	for _i in range(22):
		await process_frame

	var img_night := root.get_texture().get_image()
	img_night.save_png("user://shot_night_v4.png")
	print("Saved v4 screenshots")
	quit(0)