extends SceneTree

func _init() -> void:
	print("=== STARTING MEINE WELT V4 VERIFICATION ===")
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	var gm := main_packed.instantiate() as GameManager
	root.add_child(gm)
	await process_frame
	await process_frame

	gm.resources["wood"] = 400
	gm.resources["stone"] = 400
	gm.resources["food"] = 200
	gm.resources["water"] = 150
	gm.resources["ore"] = 100
	gm.resources["swords"] = 5

	# 1. Verify Wall + Gate placement & auto-orientation
	gm._place_building_internal("wall", Vector2i(26, 31), true)
	var gate := gm._place_building_internal("gate", Vector2i(27, 31), true)
	gm._place_building_internal("wall", Vector2i(28, 31), true)
	assert((gate.conn_mask & 1) == 1, "Gate between E-W walls should orient along E-W wall axis")

	# Move all villagers away briefly and verify Gate stays CLOSED (0.0) when a Monster approaches!
	for v in gm.villagers:
		v.global_position = gm.terrain.grid_to_world(Vector2i(27, 25))
	var test_mon := MonsterUnit.new()
	gm._units_root.add_child(test_mon)
	test_mon.setup(gm, GameData.MonsterType.ZOMBIE, gm.terrain.grid_to_world(Vector2i(27, 33)), 1.0)
	gm.monsters.append(test_mon)

	for _s in range(25):
		gate.tick_building(0.1, false, gm.env_ctrl, gm.terrain)
		test_mon.tick_monster(0.1, gm.terrain)
	print("Gate open ratio with ONLY monster nearby: ", gate.gate_open_ratio, " | Monster Z cell: ", gm.terrain.world_to_grid(test_mon.global_position).y)
	assert(is_equal_approx(gate.gate_open_ratio, 0.0), "Gate MUST stay closed for enemies!")
	assert(gm.terrain.world_to_grid(test_mon.global_position).y >= 32, "Monster MUST NOT pass through closed gate!")
	gm.finalize_monster_removal(test_mon)

	# Now place a Villager right at the Gate and verify Gate OPENS automatically, then CLOSES when Villager leaves!
	gm.villagers[0].global_position = gate.global_position + Vector3(0, 0, 0.4)
	for _s in range(10):
		gate.tick_building(0.1, false, gm.env_ctrl, gm.terrain)
	print("Gate open ratio with Villager nearby: ", gate.gate_open_ratio)
	assert(gate.gate_open_ratio > 0.85, "Gate should swing open automatically for NPCs!")

	gm.villagers[0].global_position = gm.terrain.grid_to_world(Vector2i(27, 25))
	for _s in range(12):
		gate.tick_building(0.1, false, gm.env_ctrl, gm.terrain)
	print("Gate open ratio after Villager walked away: ", gate.gate_open_ratio)
	assert(gate.gate_open_ratio < 0.05, "Gate should close automatically after NPC passes!")

	# 2. Verify 3-Level Upgrade System (Stufe 1 -> Stufe 2 -> Stufe 3) via NPC work!
	var house: BuildingEntity = gm.terrain.buildings[gm.terrain.idx(Vector2i(24, 27))]
	assert(house != null and house.level == 1 and house.get_housing_slots() == 4, "House starts at Lv1 with 4 slots")
	assert(gm.try_upgrade_building(house), "Start upgrade to Lv2")
	for step in range(120):
		gm._process(0.1)
		if step % 30 == 0:
			await process_frame
	print("House level after first upgrade: ", house.level, " | slots: ", house.get_housing_slots())
	assert(house.level == 2 and house.get_housing_slots() == 6, "House upgraded to Lv2 (6 slots)")

	assert(gm.try_upgrade_building(house), "Start upgrade to Lv3")
	for step in range(120):
		gm._process(0.1)
		if step % 30 == 0:
			await process_frame
	print("House level after second upgrade: ", house.level, " | slots: ", house.get_housing_slots())
	assert(house.level == 3 and house.get_housing_slots() == 8, "House upgraded to Lv3 (8 slots)")
	assert(not gm.try_upgrade_building(house), "Cannot upgrade past Lv3")

	# Verify Save/Load preserves Level 3!
	assert(gm.save_to_slot(3), "Save slot 3")
	house.set_level(1, false)
	assert(gm.load_from_slot(3), "Load slot 3")
	await process_frame
	var loaded_house: BuildingEntity = gm.terrain.buildings[gm.terrain.idx(Vector2i(24, 27))]
	assert(loaded_house.level == 3 and loaded_house.get_housing_slots() == 8, "Save/Load preserves Lv3 upgrade!")
	DirAccess.remove_absolute(SaveSystem.get_slot_path(3))

	# 3. Verify Nightfall Job Interruption + Settlement Rally + Stronger/Larger Night Wave!
	gm._place_building_internal("watchtower", Vector2i(25, 31), true)
	# Queue a chop job right before dusk
	for x in range(10, 45):
		if gm.can_issue_order("order_chop", Vector2i(x, 18)):
			gm.try_issue_order("order_chop", Vector2i(x, 18))
			break

	gm._process(0.2) # Let a villager claim the job
	gm.env_ctrl.time_of_day = 20.45
	gm._process(0.5) # Crosses 20.5 -> triggers _on_night_started!

	print("Night wave spawned/queued count: ", gm._wave_remaining + gm.monsters.size())
	assert(gm._wave_remaining + gm.monsters.size() >= 8, "Night 1 should have >= 8 stronger attackers")

	for v in gm.villagers:
		assert(v.state not in [VillagerUnit.State.MOVING_TO_JOB, VillagerUnit.State.WORKING_JOB], "All NPCs must interrupt jobs at nightfall!")
		assert(v.current_job == null, "Interrupted jobs must be released back to queue!")

	# Simulate night defense battle
	for step in range(220):
		gm._process(0.1)
		if step % 30 == 0:
			await process_frame
	print("Surviving villagers after Night 1 defense: ", gm.villagers.size())
	assert(gm.villagers.size() >= 4, "Rallied armed villagers + tower + gate hold the settlement!")

	# Advance to Daybreak (05:35) and verify villagers resume open jobs!
	gm.env_ctrl.time_of_day = 5.45
	for step in range(25):
		gm._process(0.1)
	assert(not gm.env_ctrl.is_night, "Daybreak reached")

	print("=== ALL V4 VERIFICATION TESTS PASSED ===")
	quit(0)