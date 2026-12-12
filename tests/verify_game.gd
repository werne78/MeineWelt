extends SceneTree

func _init() -> void:
	print("=== STARTING MEINE WELT V5 FULL EXPANSION VERIFICATION ===")
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	var gm := main_packed.instantiate() as GameManager
	root.add_child(gm)
	await process_frame
	await process_frame

	# 1. Verify Biomes & World Regeneration (Highland Pass, Island Archipelago, River Valley)
	for b_test in [GameData.Biome.HIGHLAND_PASS, GameData.Biome.ISLAND_ARCHIPELAGO, GameData.Biome.RIVER_VALLEY]:
		gm.start_new_world(b_test, 7777 + b_test, GameData.Difficulty.STANDARD)
		await process_frame
		var shrines := gm.terrain.get_shrine_cells()
		print("Biome ", GameData.BIOME_NAMES[b_test], " generated | shrines: ", shrines.size(), " | villagers: ", gm.villagers.size())
		assert(shrines.size() >= 3, "Every biome must spawn at least 3 Crystal Shrines!")
		assert(gm.villagers.size() == 5, "Starting settlement spawns 5 villagers")

	# Stock up resources for thorough building, tech, shrine & siege testing
	gm.resources = {
		"wood": 500, "stone": 500, "food": 200, "water": 200,
		"ore": 200, "swords": 4, "bows": 4, "runes": 15, "flour": 3
	}
	gm.food_stats["grain"] = 40

	# 2. Verify Four Seasons & Winter Frost / Heating Mechanics
	gm.env_ctrl.set_season(GameData.Season.AUTUMN, true)
	assert(gm.env_ctrl.get_crop_weather_multiplier(false, false) > 0.8, "Autumn crops grow normally")
	gm.env_ctrl.set_season(GameData.Season.WINTER, true)
	var winter_mult_raw := gm.env_ctrl.get_crop_weather_multiplier(false, false)
	var winter_mult_blessed := gm.env_ctrl.get_crop_weather_multiplier(false, true)
	print("Winter crop mult (unblessed / sun-blessed): ", winter_mult_raw, " / ", winter_mult_blessed)
	assert(winter_mult_raw < 0.12 and winter_mult_blessed > 0.35, "Winter pauses crops unless Sonnensegen is active")
	var wood_before_heat: int = gm.resources["wood"]
	gm._winter_heat_timer = 0.05
	gm._tick_winter_heating_and_events(0.2)
	assert(gm.resources["wood"] < wood_before_heat, "Houses consume firewood in Winter!")
	gm.env_ctrl.set_season(GameData.Season.SPRING, false)
	gm.env_ctrl._manual_season_override = -1

	# 3. Verify Crystal Shrine Consecration & Blessing Unlock
	var shrine_c: Vector2i = gm.terrain.get_shrine_cells()[0]
	assert(gm.try_issue_order("order_shrine", shrine_c), "Should issue order_shrine on unactivated shrine")
	gm.complete_shrine_consecration(shrine_c)
	print("Active blessings after shrine consecration: ", gm.active_blessings)
	assert(gm.has_blessing("sun"), "First consecrated shrine unlocks Sonnensegen!")

	# 4. Verify New Buildings, Production Chains (Windmill -> Bakery), Bowyer, Tavern & Academy Techs
	var windmill := gm._place_building_internal("windmill", Vector2i(23, 28), true)
	var bakery := gm._place_building_internal("bakery", Vector2i(23, 29), true)
	var tavern := gm._place_building_internal("tavern", Vector2i(24, 25), true)
	var bowyer := gm._place_building_internal("bowyer", Vector2i(29, 25), true)
	var academy := gm._place_building_internal("academy", Vector2i(30, 25), true)
	var smithy := gm._place_building_internal("smithy", Vector2i(29, 26), true)
	assert(windmill != null and bakery != null and tavern != null and bowyer != null and academy != null and smithy != null, "All new buildings placed")

	# Research all 4 Academy technologies and verify Masonry boosts building Max HP by +35%!
	var wall_test := gm._place_building_internal("wall", Vector2i(26, 31), true)
	var gate := gm._place_building_internal("gate", Vector2i(27, 31), true)
	gm._place_building_internal("wall", Vector2i(28, 31), true)
	var hp_before_masonry := wall_test.max_hp
	for tid in ["steel", "masonry", "agronomy", "rune_arrows"]:
		assert(gm.try_research_tech(tid), "Research tech: " + tid)
	print("Wall Max HP before/after Masonry tech: ", hp_before_masonry, " -> ", wall_test.max_hp)
	assert(wall_test.max_hp > hp_before_masonry * 1.30, "Masonry technology increases building max HP by 35%!")

	# Test Windmill & Bakery production via Villager
	var worker := gm.villagers[0]
	var flour_before: int = gm.resources["flour"]
	worker._complete_building_production(windmill, gm.terrain)
	worker._deposit_carried_resources()
	assert(gm.resources["flour"] > flour_before, "Windmill mills grain into flour!")

	var bread_before: int = gm.food_stats["bread"]
	worker._complete_building_production(bakery, gm.terrain)
	worker._deposit_carried_resources()
	print("Bread stock before/after Bakery: ", bread_before, " -> ", gm.food_stats["bread"])
	assert(gm.food_stats["bread"] > bread_before, "Bakery bakes flour into bread!")

	# 5. Verify Combat Classes (Knight, Archer, Healer)
	gm.villagers[0].has_sword = true
	gm.villagers[1].equip_bow_preferentially()
	gm.villagers[2].toggle_healer_role()
	assert(gm.villagers[1].has_bow, "Villager 1 equipped Bow as Archer")
	assert(gm.villagers[2].is_healer, "Villager 2 became Herbal Healer")
	gm.villagers[0].hp = 50.0
	gm.villagers[2].global_position = gm.villagers[0].global_position + Vector3(1.0, 0.0, 0.0)
	gm.villagers[2].tick_villager(0.2, gm.terrain, false, GameData.Weather.SUNNY)
	print("Injured knight HP after Healer pulse: ", gm.villagers[0].hp)
	assert(gm.villagers[0].hp > 65.0, "Healer restores injured ally HP!")

	# 6. Verify Daytime Events: Merchant Trade, Refugees & Monster Lair Raid
	var wagon := gm.spawn_merchant_caravan()
	gm.selected_entity = wagon
	var bows_before: int = gm.resources["bows"]
	gm._on_inspector_action("trade_weapons")
	assert(gm.resources["bows"] == bows_before + 2, "Merchant weapon trade grants +2 bows!")

	var pop_before := gm.villagers.size()
	gm.trigger_refugee_event()
	gm._on_refugee_decision(true)
	assert(gm.villagers.size() == pop_before + 2, "Accepting refugees adds +2 villagers!")

	if gm.monster_lairs.is_empty():
		gm.spawn_monster_lair(Vector2i(12, 14))
	var lair: MonsterLair = gm.monster_lairs[0]
	var runes_before_lair: int = gm.resources["runes"]
	lair.take_damage(999.0)
	assert(gm.resources["runes"] == runes_before_lair + 2, "Destroying Monster Lair awards +2 Runes!")

	# 7. Verify Royal Wonder, Blood Moon Bosses & Tactical Monsters (Goblin Archer, Siege Troll, Gargoyle, Necromancer)
	var wonder := gm._place_building_internal("wonder_beacon", Vector2i(25, 23), true)
	gm.on_building_completed(wonder)
	assert(gm.milestone_rank == 3, "Wonder promotes settlement to Königsburg (Rank 3)!")

	gm._place_building_internal("watchtower", Vector2i(25, 31), true).set_level(3, false)
	for mt in [GameData.MonsterType.GOBLIN_ARCHER, GameData.MonsterType.SIEGE_TROLL, GameData.MonsterType.GARGOYLE, GameData.MonsterType.BOSS_NECROMANCER]:
		gm.spawn_night_monster(5, mt)

	# Trigger Day 5 Blood Moon nightfall
	gm.env_ctrl.day_number = 5
	gm.env_ctrl.time_of_day = 20.45
	gm._process(0.5)
	assert(gm.env_ctrl.is_blood_moon, "Day 5 triggers Blood Moon night!")

	for step in range(90):
		gm._process(0.1)
		if step % 30 == 0:
			await process_frame
	print("Surviving villagers during Blood Moon + Tactical Siege: ", gm.villagers.size())
	assert(gm.villagers.size() >= 4, "Knights, Archers, Healer & Watchtower hold against Blood Moon siege!")

	# 8. Verify Save/Load v3 preserves Techs, Blessings, Wonder, Bows, Runes & Classes
	assert(gm.save_to_slot(3), "Save v3 state to slot 3")
	gm.researched_techs.clear()
	gm.active_blessings.clear()
	assert(gm.load_from_slot(3), "Load v3 state from slot 3")
	await process_frame
	assert(gm.has_tech("rune_arrows") and gm.has_blessing("sun") and gm.milestone_rank == 3, "Save/Load v3 restores techs, blessings & milestone rank!")
	DirAccess.remove_absolute(SaveSystem.get_slot_path(3))

	print("=== ALL V5 FULL EXPANSION VERIFICATION TESTS PASSED ===")
	quit(0)
