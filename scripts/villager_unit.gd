class_name VillagerUnit
extends Node3D

enum State {
	IDLE,
	MOVING_TO_JOB,
	WORKING_JOB,
	HAULING,
	GOING_TO_EAT,
	EATING,
	GOING_TO_SLEEP,
	SLEEPING,
	GOING_TO_PLAY,
	PLAYING,
	EQUIPPING_SWORD,
	NIGHT_RALLY,
	FIGHTING
}

var game: Node = null
var villager_id: int = 0
var villager_name: String = "Alaric"

var hp: float = 100.0
var max_hp: float = 100.0
var hunger: float = 88.0
var energy: float = 88.0
var fun: float = 82.0

var has_sword: bool = false
var is_guard: bool = false

var state: int = State.IDLE
var status_text: String = "Bereit"
var current_job: Variant = null
var target_node: Node3D = null
var target_cell: Vector2i = Vector2i.ZERO

var carried_res: String = ""
var carried_amt: int = 0
var carried_subtype: String = ""

var _rig: Dictionary = {}
var _path: Array[Vector3] = []
var _action_timer: float = 0.0
var _fx_pulse_timer: float = 0.0
var _slash_vis_timer: float = 0.0
var _attack_cd: float = 0.0
var _anim_t: float = 0.0
var _repath_cd: float = 0.0

func setup(p_game: Node, p_id: int, p_name: String, start_pos: Vector3) -> void:
	game = p_game
	villager_id = p_id
	villager_name = p_name
	global_position = start_pos
	hunger = randf_range(76.0, 96.0)
	energy = randf_range(78.0, 98.0)
	fun = randf_range(74.0, 94.0)
	_rig = MeshFactory.create_villager_rig(p_id)
	add_child(_rig["root"])
	_update_equipment_visuals()

func get_happiness() -> float:
	return clampf(hunger * 0.40 + energy * 0.32 + fun * 0.28, 0.0, 100.0)

func on_nightfall_rally(terrain: TerrainMap) -> void:
	# Interrupt all active work/leisure jobs until dawn (re-queueing player jobs so none are lost!)
	if state in [State.MOVING_TO_JOB, State.WORKING_JOB, State.GOING_TO_PLAY, State.PLAYING, State.GOING_TO_SLEEP, State.SLEEPING]:
		_release_current_job(true)
		_set_badge(Color.WHITE, false)
		state = State.IDLE
	if state == State.IDLE:
		_start_night_rally(terrain)

func on_daybreak_resume() -> void:
	if state == State.NIGHT_RALLY:
		_set_badge(Color.WHITE, false)
		state = State.IDLE
		_update_equipment_visuals()

func _start_night_rally(terrain: TerrainMap) -> void:
	var rally_cell: Vector2i = game.get_villager_rally_cell(villager_id)
	target_cell = rally_cell
	status_text = "Sammelt sich zur Nachtverteidigung"
	_navigate_to_cell(terrain, rally_cell)
	state = State.NIGHT_RALLY
	_set_badge(Color(1.0, 0.68, 0.20), true)
	_update_equipment_visuals()

func tick_villager(delta: float, terrain: TerrainMap, is_night: bool, weather: int) -> void:
	_anim_t += delta * 8.5
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_repath_cd = maxf(0.0, _repath_cd - delta)
	MeshFactory.update_hp_bar(_rig["hp_bar"], hp, max_hp)

	if _slash_vis_timer > 0.0:
		_slash_vis_timer = maxf(0.0, _slash_vis_timer - delta)
		_rig["slash_arc"].visible = (_slash_vis_timer > 0.0)
		_rig["slash_arc"].rotation_degrees.y += delta * 540.0

	if state != State.EATING:
		hunger = maxf(0.0, hunger - delta * 0.42)
	if state != State.SLEEPING:
		var tire_rate := 0.26 if is_night else 0.34
		energy = maxf(0.0, energy - delta * tire_rate)
	if state != State.PLAYING:
		fun = maxf(0.0, fun - delta * 0.28)

	if hunger > 45.0 and energy > 35.0 and hp < max_hp:
		hp = minf(max_hp, hp + delta * 2.8)
	elif hunger <= 0.5:
		hp = maxf(20.0, hp - delta * 0.5)

	# Safety guarantee: if night is active, never remain in a work/leisure state!
	if is_night and state in [State.MOVING_TO_JOB, State.WORKING_JOB, State.GOING_TO_PLAY, State.PLAYING]:
		on_nightfall_rally(terrain)

	# Engage monsters threatening the settlement or nearby!
	if state != State.FIGHTING:
		var detect_range := 28.0 if (is_night or has_sword or is_guard or game.defense_alarm) else 12.5
		var search_origin: Vector3 = game.get_settlement_center_world() if is_night else global_position
		var threat = game.find_nearest_monster(search_origin, detect_range)
		if threat == null and is_night:
			threat = game.find_nearest_monster(global_position, 16.0)
		if threat != null and hp > 16.0:
			_release_current_job(true)
			state = State.FIGHTING
			target_node = threat
			_update_equipment_visuals()

	match state:
		State.IDLE:
			_decide_next_activity(terrain, is_night)
		State.NIGHT_RALLY:
			if not is_night:
				on_daybreak_resume()
				return
			if not _move_along_path(delta, terrain, weather, 1.15):
				status_text = "Eilt zur Siedlungs-Verteidigung"
			else:
				status_text = "Bereit zur Nachtverteidigung"
				_animate_idle_bob(1.2)
				if has_sword:
					_rig["arm_l"].rotation_degrees = Vector3(-35.0, 24.0, 0.0)
					_rig["arm_r"].rotation_degrees = Vector3(-25.0, 0.0, 0.0)
		State.MOVING_TO_JOB:
			if _move_along_path(delta, terrain, weather, 1.45):
				state = State.WORKING_JOB
				_action_timer = 0.0
				_fx_pulse_timer = 0.0
				_update_equipment_visuals()
		State.WORKING_JOB:
			_process_work_job(delta, terrain)
		State.HAULING:
			if _move_along_path(delta, terrain, weather, 1.75):
				_deposit_carried_resources()
		State.EQUIPPING_SWORD:
			if _move_along_path(delta, terrain, weather, 1.75):
				if game.claim_sword_for_villager():
					has_sword = true
					game.sfx.play_at("sword_craft", global_position, game.cam_rig.global_position, 0.06)
					game.spawn_burst_fx("gold", global_position + Vector3(0, 1.0, 0))
				state = State.IDLE
				_update_equipment_visuals()
		State.GOING_TO_EAT:
			if _move_along_path(delta, terrain, weather, 1.75):
				state = State.EATING
				_action_timer = 2.4
				status_text = "Isst & trinkt"
				game.sfx.play_at("eat", global_position, game.cam_rig.global_position, 0.1)
				_set_badge(Color(0.95, 0.78, 0.22), true)
		State.EATING:
			_animate_idle_bob(1.8)
			_rig["arm_r"].rotation_degrees.x = -75.0 + sin(_anim_t * 2.5) * 20.0
			_action_timer -= delta
			hunger = minf(100.0, hunger + delta * 25.0)
			if _action_timer <= 0.0:
				game.consume_meal_for_villager()
				hunger = minf(100.0, hunger + 25.0)
				_reset_limbs()
				_set_badge(Color.WHITE, false)
				state = State.IDLE
		State.GOING_TO_SLEEP:
			if _move_along_path(delta, terrain, weather, 1.65):
				state = State.SLEEPING
				_action_timer = 4.5
				status_text = "Schläft"
				game.sfx.play_at("sleep", global_position, game.cam_rig.global_position, 0.06)
				_rig["body"].visible = false
				_set_badge(Color(0.42, 0.68, 1.0), true)
		State.SLEEPING:
			var house_lv := 1
			if target_node is BuildingEntity and is_instance_valid(target_node):
				house_lv = (target_node as BuildingEntity).level
			var sleep_rate := 11.0 + float(house_lv) * 3.5
			energy = minf(100.0, energy + delta * sleep_rate)
			hp = minf(max_hp, hp + delta * 4.5)
			_action_timer -= delta
			if _action_timer <= 0.0 or energy >= 99.0:
				_rig["body"].visible = true
				_set_badge(Color.WHITE, false)
				state = State.IDLE
		State.GOING_TO_PLAY:
			if _move_along_path(delta, terrain, weather, 1.65):
				state = State.PLAYING
				_action_timer = 4.2
				status_text = "Spielt & feiert"
				game.sfx.play_at("play", global_position, game.cam_rig.global_position, 0.08)
				game.spawn_burst_fx("heart", global_position + Vector3(0, 1.25, 0))
				_set_badge(Color(0.98, 0.45, 0.75), true)
		State.PLAYING:
			_rig["body"].position.y = absf(sin(_anim_t * 1.5)) * 0.22
			_rig["body"].rotation_degrees.y += delta * 115.0
			_rig["arm_l"].rotation_degrees.x = -130.0 + sin(_anim_t * 2.0) * 25.0
			_rig["arm_r"].rotation_degrees.x = -130.0 - sin(_anim_t * 2.0) * 25.0
			var g_lv := 1
			if target_node is BuildingEntity and is_instance_valid(target_node) and target_node.b_type == "garden":
				g_lv = (target_node as BuildingEntity).level + 1
			fun = minf(100.0, fun + delta * (9.5 + float(g_lv) * 4.5))
			_action_timer -= delta
			if _action_timer <= 0.0 or fun >= 99.0:
				_rig["body"].position.y = 0.0
				_rig["body"].rotation_degrees.y = 0.0
				_reset_limbs()
				_set_badge(Color.WHITE, false)
				state = State.IDLE
		State.FIGHTING:
			_process_fighting(delta, terrain, weather, is_night)

func _decide_next_activity(terrain: TerrainMap, is_night: bool) -> void:
	_rig["body"].visible = true
	_reset_limbs()
	_update_equipment_visuals()

	# 1. Equip available sword right away (even at night!)
	if not has_sword and game.resources.get("swords", 0) > 0:
		var armory = game.find_building_of_types(["smithy", "town_center"], global_position)
		if armory != null:
			status_text = "Rüstet Schwert aus"
			_navigate_to_cell(terrain, armory.grid_pos)
			state = State.EQUIPPING_SWORD
			return

	# 2. Deposit carried items at storage
	if carried_amt > 0:
		_start_hauling(terrain)
		return

	# 3. AT NIGHT: All NPCs pause work orders until dawn and gather near the settlement for defense!
	if is_night:
		if hunger < 20.0 and game.resources.get("food", 0) > 0:
			var tc = game.find_building_of_types(["town_center", "house"], global_position)
			if tc != null:
				target_node = tc
				_navigate_to_cell(terrain, tc.grid_pos)
				state = State.GOING_TO_EAT
				return
		_start_night_rally(terrain)
		return

	# 4. Daytime Needs: Eat, Sleep, Play
	if hunger < 34.0 and (game.resources.get("food", 0) > 0 or game.resources.get("water", 0) > 0):
		var dining = game.find_building_of_types(["town_center", "warehouse", "house"], global_position)
		if dining != null:
			target_node = dining
			status_text = "Geht zum Essen"
			_navigate_to_cell(terrain, dining.grid_pos)
			state = State.GOING_TO_EAT
			return

	if energy < 26.0:
		var home = game.find_building_of_types(["house", "town_center"], global_position)
		if home != null:
			target_node = home
			status_text = "Geht schlafen"
			_navigate_to_cell(terrain, home.grid_pos)
			state = State.GOING_TO_SLEEP
			return

	if fun < 36.0:
		var park = game.find_building_of_types(["garden", "town_center"], global_position)
		if park != null:
			target_node = park
			status_text = "Geht spielen"
			_navigate_to_cell(terrain, park.grid_pos)
			state = State.GOING_TO_PLAY
			return

	# 5. Daytime Jobs & Upgrades
	var job = game.request_job_for_villager(self)
	if job != null:
		current_job = job
		target_cell = job["cell"]
		target_node = job.get("target_node", null)
		status_text = job.get("label", "Arbeitet")
		_navigate_to_cell(terrain, target_cell)
		state = State.MOVING_TO_JOB
		_update_equipment_visuals()
		return

	if fun < 82.0:
		var leisure_spot = game.find_building_of_types(["garden", "town_center"], global_position)
		if leisure_spot != null:
			target_node = leisure_spot
			status_text = "Entspannt sich"
			_navigate_to_cell(terrain, leisure_spot.grid_pos)
			state = State.GOING_TO_PLAY
			return

	status_text = "Patrouilliert" if (has_sword or is_guard) else "Spaziert"
	var wander := terrain.world_to_grid(global_position) + Vector2i(randi_range(-3, 3), randi_range(-3, 3))
	if terrain.is_tile_walkable(wander):
		_navigate_to_cell(terrain, wander)
		state = State.GOING_TO_PLAY

func _process_work_job(delta: float, terrain: TerrainMap) -> void:
	if current_job == null:
		state = State.IDLE
		return

	var j_type: int = current_job["type"]
	var work_world := terrain.grid_to_world(target_cell)
	var look_w := Vector3(work_world.x, global_position.y, work_world.z)
	if look_w.distance_squared_to(global_position) > 0.02:
		look_at(look_w, Vector3.UP)

	var swing_wave := sin(_anim_t * 2.5)
	_rig["arm_r"].rotation_degrees.x = -72.0 + swing_wave * 62.0
	_rig["body"].rotation_degrees.x = maxf(0.0, swing_wave) * 14.0
	_rig["body"].position.y = absf(swing_wave) * 0.05

	if j_type == GameData.JobType.HUNT_ANIMAL:
		var animal: WildlifeAnimal = current_job.get("target_node", null)
		if animal == null or not is_instance_valid(animal):
			_finish_current_job()
			return
		var dist_a := global_position.distance_to(animal.global_position)
		if dist_a > 2.2:
			target_cell = terrain.world_to_grid(animal.global_position)
			_navigate_to_cell(terrain, target_cell)
			state = State.MOVING_TO_JOB
			return
		_action_timer += delta
		if _action_timer >= 0.72:
			_action_timer = 0.0
			var hunt_dmg := 20.0 if has_sword else 14.0
			game.sfx.play_at("hit", global_position, game.cam_rig.global_position, 0.12)
			game.spawn_burst_fx("combat", animal.global_position + Vector3(0, 0.5, 0))
			if animal.take_damage(hunt_dmg):
				var hut_lv: int = game.get_highest_building_level("hunter_hut")
				var meat_yield := 7 + maxi(0, hut_lv - 1) * 3
				game.remove_animal(animal)
				_give_carry("food", meat_yield, "meat")
				_finish_current_job()
				_start_hauling(terrain)
		return

	if j_type in [GameData.JobType.BUILD, GameData.JobType.UPGRADE]:
		var b: BuildingEntity = current_job.get("target_node", null)
		if b == null or not is_instance_valid(b):
			_finish_current_job()
			return
		_action_timer += delta
		if _action_timer >= 0.55:
			_action_timer = 0.0
			b.pulse_construction()
			game.sfx.play_at("hammer", global_position, game.cam_rig.global_position, 0.12)
			game.spawn_burst_fx("wood", b.global_position + Vector3(randf_range(-0.4, 0.4), 0.45, randf_range(-0.4, 0.4)))
		if j_type == GameData.JobType.UPGRADE:
			if b.apply_upgrade_work(delta * 1.35):
				_finish_current_job()
		elif not b.is_built:
			if b.apply_build_work(delta * 1.30):
				_finish_current_job()
		else:
			b.hp = minf(b.max_hp, b.hp + delta * 34.0)
			if b.hp >= b.max_hp:
				_finish_current_job()
		return

	_fx_pulse_timer += delta
	if _fx_pulse_timer >= 0.72:
		_fx_pulse_timer = 0.0
		match j_type:
			GameData.JobType.CHOP_TREE:
				game.sfx.play_at("chop", global_position, game.cam_rig.global_position, 0.10)
				game.spawn_burst_fx("wood", work_world + Vector3(0, 0.55, 0))
			GameData.JobType.MINE_NODE:
				game.sfx.play_at("mine", global_position, game.cam_rig.global_position, 0.10)
				game.spawn_burst_fx("sparks", work_world + Vector3(0, 0.5, 0))
			GameData.JobType.TERRA_RAISE, GameData.JobType.TERRA_LOWER, GameData.JobType.TERRA_FLATTEN:
				game.sfx.play_at("shovel", global_position, game.cam_rig.global_position, 0.10)
				game.spawn_burst_fx("stone", work_world + Vector3(0, 0.25, 0))
			GameData.JobType.FISH_SPOT:
				game.sfx.play_at("splash", global_position, game.cam_rig.global_position, 0.12)
				game.spawn_burst_fx("splash", work_world + Vector3(0, 0.15, 0))
			GameData.JobType.WORK_BUILDING:
				var wb_p: BuildingEntity = current_job.get("target_node", null)
				if wb_p != null and is_instance_valid(wb_p):
					if wb_p.b_type == "smithy":
						game.sfx.play_at("mine", global_position, game.cam_rig.global_position, 0.08)
						game.spawn_burst_fx("sparks", wb_p.global_position + Vector3(0.45, 0.65, 0.42))
					elif wb_p.b_type == "mine":
						game.sfx.play_at("mine", global_position, game.cam_rig.global_position, 0.10)
						game.spawn_burst_fx("stone", wb_p.global_position + Vector3(0, 0.45, 0.5))

	var duration: float = current_job.get("duration", 3.2)
	_action_timer += delta
	if _action_timer < duration:
		return

	match j_type:
		GameData.JobType.CHOP_TREE:
			if terrain.prop_types[terrain.idx(target_cell)] == "tree":
				game.spawn_falling_tree_fx(target_cell)
				terrain.remove_prop(target_cell)
			var l_lv: int = game.get_highest_building_level("lumber_hut")
			var bonus := l_lv * 2 if l_lv > 0 else 0
			_give_carry("wood", 6 + bonus)
			_finish_current_job()
			_start_hauling(terrain)

		GameData.JobType.MINE_NODE:
			var p_t := terrain.prop_types[terrain.idx(target_cell)]
			if p_t in ["stone", "ore"]:
				terrain.remove_prop(target_cell)
			game.spawn_burst_fx("stone", work_world + Vector3(0, 0.4, 0))
			if p_t == "ore":
				_give_carry("ore", 5)
				game.add_resource("stone", 2)
			else:
				_give_carry("stone", 6)
				if randf() < 0.35:
					game.add_resource("ore", 1)
			_finish_current_job()
			_start_hauling(terrain)

		GameData.JobType.TERRA_RAISE:
			terrain.apply_terraform(target_cell, "raise")
			terrain.refresh_meadow_clutter()
			game.sfx.play_at("place", global_position, game.cam_rig.global_position, 0.1)
			_finish_current_job()

		GameData.JobType.TERRA_LOWER:
			terrain.apply_terraform(target_cell, "lower")
			terrain.refresh_meadow_clutter()
			game.sfx.play_at("splash", global_position, game.cam_rig.global_position, 0.1)
			game.spawn_burst_fx("splash", work_world + Vector3(0, 0.1, 0))
			_finish_current_job()

		GameData.JobType.TERRA_FLATTEN:
			terrain.apply_terraform(target_cell, "flatten")
			terrain.refresh_meadow_clutter()
			game.sfx.play_at("shovel", global_position, game.cam_rig.global_position, 0.1)
			_finish_current_job()

		GameData.JobType.FISH_SPOT:
			game.sfx.play_at("splash", global_position, game.cam_rig.global_position, 0.1)
			_give_carry("food", 6, "fish")
			game.add_resource("water", 2)
			_finish_current_job()
			_start_hauling(terrain)

		GameData.JobType.DEMOLISH:
			var b_dem: BuildingEntity = current_job.get("target_node", null)
			if b_dem != null and is_instance_valid(b_dem):
				game.spawn_burst_fx("wood", b_dem.global_position + Vector3(0, 0.5, 0))
				game.demolish_building_now(b_dem)
			_finish_current_job()

		GameData.JobType.WORK_BUILDING:
			var wb: BuildingEntity = current_job.get("target_node", null)
			if wb != null and is_instance_valid(wb) and wb.is_built:
				_complete_building_production(wb, terrain)
			else:
				_finish_current_job()

func _complete_building_production(wb: BuildingEntity, terrain: TerrainMap) -> void:
	var lv := wb.level
	match wb.b_type:
		"wheat_field", "veg_garden":
			if wb.ready_to_harvest:
				game.sfx.play_at("harvest", global_position, game.cam_rig.global_position, 0.1)
				var res := wb.harvest_crops()
				_give_carry(res["resource"], res["amount"], res["subtype"])
				_finish_current_job()
				_start_hauling(terrain)
				return
		"mine":
			game.sfx.play_at("mine", global_position, game.cam_rig.global_position, 0.1)
			if randf() < 0.54:
				_give_carry("ore", 2 + lv * 2)
				game.add_resource("stone", 1 + lv)
			else:
				_give_carry("stone", 3 + lv * 2)
				game.add_resource("ore", lv)
			_finish_current_job()
			_start_hauling(terrain)
			return
		"lumber_hut":
			game.sfx.play_at("chop", global_position, game.cam_rig.global_position, 0.1)
			_give_carry("wood", 3 + lv * 3)
			_finish_current_job()
			_start_hauling(terrain)
			return
		"fisher_dock":
			game.sfx.play_at("splash", global_position, game.cam_rig.global_position, 0.1)
			game.spawn_burst_fx("splash", wb.global_position + Vector3(0, 0.2, 0))
			_give_carry("food", 4 + lv * 3, "fish")
			game.add_resource("water", 2 + lv)
			_finish_current_job()
			_start_hauling(terrain)
			return
		"well":
			game.sfx.play_at("splash", global_position, game.cam_rig.global_position, 0.1)
			_give_carry("water", 4 + lv * 3)
			_finish_current_job()
			_start_hauling(terrain)
			return
		"smithy":
			if game.resources.get("ore", 0) >= 2 and game.resources.get("wood", 0) >= 1:
				wb.craft_progress += 0.52 + float(lv - 1) * 0.28
				if wb.craft_progress >= 1.0:
					wb.craft_progress = 0.0
					if game.spend_resources({"ore": 2, "wood": 1}):
						var forged_cnt := 2 if lv >= 3 else 1
						game.add_resource("swords", forged_cnt)
						game.sfx.play_at("sword_craft", global_position, game.cam_rig.global_position, 0.05)
						game.spawn_burst_fx("sparks", wb.global_position + Vector3(0.45, 0.7, 0.42))
						game.notify("Schmiede: +%d Eisenschwert geschmiedet!" % forged_cnt, "res_swords")
	_finish_current_job()

func _process_fighting(delta: float, terrain: TerrainMap, weather: int, is_night: bool) -> void:
	status_text = "Verteidigt Siedlung!"
	_set_badge(Color(1.0, 0.25, 0.20), true)
	var center_w: Vector3 = game.get_settlement_center_world()
	if target_node == null or not is_instance_valid(target_node) or (target_node is MonsterUnit and (target_node as MonsterUnit).is_dying):
		target_node = game.find_nearest_monster(center_w if is_night else global_position, 28.0)
		if target_node == null:
			_reset_limbs()
			_set_badge(Color.WHITE, false)
			state = State.IDLE
			_update_equipment_visuals()
			return

	var dist := global_position.distance_to(target_node.global_position)
	if dist <= 1.85:
		var look_p := Vector3(target_node.global_position.x, global_position.y, target_node.global_position.z)
		if look_p.distance_squared_to(global_position) > 0.01:
			look_at(look_p, Vector3.UP)
		if has_sword:
			_rig["arm_l"].rotation_degrees = Vector3(-48.0, 32.0, 0.0)
		if _attack_cd <= 0.0:
			_attack_cd = 0.76 if has_sword else 0.95
			var dmg := 28.0 if has_sword else 13.0
			_rig["arm_r"].rotation_degrees = Vector3(-135.0, -28.0, 18.0)
			_rig["body"].rotation_degrees.y = -26.0
			_slash_vis_timer = 0.18
			_rig["slash_arc"].rotation_degrees.y = -55.0
			target_node.take_damage(dmg)
			game.spawn_burst_fx("sparks" if has_sword else "combat", target_node.global_position + Vector3(0, 0.72, 0))
			game.sfx.play_at("sword_swing", global_position, game.cam_rig.global_position, 0.10)
			game.sfx.play_at("hit", target_node.global_position, game.cam_rig.global_position, 0.12)
		else:
			_rig["arm_r"].rotation_degrees = _rig["arm_r"].rotation_degrees.lerp(Vector3(-32.0, 10.0, 0.0), clampf(delta * 9.0, 0.0, 1.0))
			_rig["body"].rotation_degrees.y = lerpf(_rig["body"].rotation_degrees.y, 12.0, clampf(delta * 8.0, 0.0, 1.0))
	else:
		if _repath_cd <= 0.0:
			_repath_cd = 0.60
			_navigate_to_cell(terrain, terrain.world_to_grid(target_node.global_position))
		_move_along_path(delta, terrain, weather, 1.45)

func _give_carry(res: String, amt: int, subtype: String = "") -> void:
	carried_res = res
	carried_amt = amt
	carried_subtype = subtype
	_update_equipment_visuals()

func _start_hauling(terrain: TerrainMap) -> void:
	var drop = game.find_building_of_types(["warehouse", "town_center"], global_position)
	status_text = "Trägt %d %s ins Lager" % [carried_amt, GameData.RESOURCE_META.get(carried_res, {}).get("short", carried_res)]
	if drop != null:
		_navigate_to_cell(terrain, drop.grid_pos)
	state = State.HAULING
	_update_equipment_visuals()

func _deposit_carried_resources() -> void:
	if carried_amt > 0 and carried_res != "":
		game.add_resource(carried_res, carried_amt, carried_subtype)
	carried_res = ""
	carried_amt = 0
	carried_subtype = ""
	state = State.IDLE
	_update_equipment_visuals()

func _finish_current_job() -> void:
	if current_job != null:
		game.complete_job(current_job)
		current_job = null
	_reset_limbs()
	if carried_amt <= 0:
		state = State.IDLE
	_update_equipment_visuals()

func _release_current_job(requeue: bool) -> void:
	_rig["body"].visible = true
	if current_job != null:
		game.cancel_villager_job(current_job, requeue)
		current_job = null

func _navigate_to_cell(terrain: TerrainMap, dest_cell: Vector2i) -> void:
	_path = terrain.find_world_path(global_position, dest_cell, true)

func _move_along_path(delta: float, terrain: TerrainMap, weather: int, stop_dist: float) -> bool:
	if _path.is_empty():
		return true
	var final_wp := _path[_path.size() - 1]
	if Vector2(global_position.x, global_position.z).distance_to(Vector2(final_wp.x, final_wp.z)) <= stop_dist and _path.size() <= 1:
		_path.clear()
		_reset_limbs()
		return true

	var wp := _path[0]
	var diff := wp - global_position
	diff.y = 0.0
	if diff.length() < 0.32:
		_path.remove_at(0)
		if _path.is_empty():
			_reset_limbs()
			return true
		wp = _path[0]
		diff = wp - global_position
		diff.y = 0.0

	var cell_now := terrain.world_to_grid(global_position)
	var base_spd := 4.6 if state in [State.FIGHTING, State.NIGHT_RALLY] else 3.85
	var weather_mult := 0.88 if weather == GameData.Weather.STORM else 1.0
	var road_mult := terrain.get_tile_move_speed_mult(cell_now)
	var spd := base_spd * road_mult * weather_mult

	var dir := diff.normalized()
	var next_p := global_position + dir * spd * delta
	var next_c := terrain.world_to_grid(next_p)
	global_position = Vector3(next_p.x, terrain.get_walk_y(next_c), next_p.z)

	var look_p := global_position + dir
	look_at(Vector3(look_p.x, global_position.y, look_p.z), Vector3.UP)

	var swing := sin(_anim_t * 1.4) * 38.0
	_rig["leg_l"].rotation_degrees.x = swing
	_rig["leg_r"].rotation_degrees.x = -swing
	_rig["arm_l"].rotation_degrees = Vector3(-swing * 0.7, 0, 0)
	_rig["arm_r"].rotation_degrees = Vector3(swing * 0.7, 0, 0)
	_rig["body"].position.y = absf(sin(_anim_t * 1.4)) * 0.055
	return false

func _animate_idle_bob(mult: float = 1.0) -> void:
	_rig["body"].position.y = absf(sin(_anim_t * mult)) * 0.04

func _reset_limbs() -> void:
	_rig["leg_l"].rotation_degrees = Vector3.ZERO
	_rig["leg_r"].rotation_degrees = Vector3.ZERO
	_rig["arm_l"].rotation_degrees = Vector3.ZERO
	_rig["arm_r"].rotation_degrees = Vector3.ZERO
	_rig["body"].rotation_degrees = Vector3.ZERO
	_rig["body"].position = Vector3.ZERO
	_rig["slash_arc"].visible = false

func _set_badge(col: Color, vis: bool) -> void:
	var b: MeshInstance3D = _rig["badge"]
	b.visible = vis
	if vis:
		var m: StandardMaterial3D = _rig["badge_mat"]
		m.albedo_color = col
		m.emission = col

func _update_equipment_visuals() -> void:
	var show_fish := false
	var show_hammer := false
	var show_pick := false
	var show_axe := false

	if current_job != null and state in [State.MOVING_TO_JOB, State.WORKING_JOB]:
		var jt: int = current_job["type"]
		match jt:
			GameData.JobType.FISH_SPOT:
				show_fish = true
			GameData.JobType.BUILD, GameData.JobType.UPGRADE, GameData.JobType.DEMOLISH:
				show_hammer = true
			GameData.JobType.MINE_NODE, GameData.JobType.TERRA_RAISE, GameData.JobType.TERRA_LOWER, GameData.JobType.TERRA_FLATTEN:
				show_pick = true
			GameData.JobType.CHOP_TREE:
				show_axe = true
			GameData.JobType.WORK_BUILDING:
				var tb = current_job.get("target_node", null)
				if tb != null and is_instance_valid(tb):
					if tb.b_type == "fisher_dock":
						show_fish = true
					elif tb.b_type == "smithy":
						show_hammer = true
					elif tb.b_type == "mine":
						show_pick = true
					else:
						show_axe = true

	var any_work_tool := show_fish or show_hammer or show_pick or show_axe
	var show_sword := has_sword and (state in [State.FIGHTING, State.NIGHT_RALLY] or not any_work_tool)

	_rig["helmet"].visible = has_sword
	_rig["sword"].visible = show_sword
	_rig["shield"].visible = has_sword
	_rig["tool_rod"].visible = show_fish and not show_sword
	_rig["tool_hammer"].visible = show_hammer and not show_sword
	_rig["tool_pick"].visible = show_pick and not show_sword
	_rig["tool_axe"].visible = show_axe and not show_sword
	_rig["carry_box"].visible = (carried_amt > 0)

func take_damage(amount: float) -> void:
	var final_dmg := amount * (0.46 if has_sword else 0.85)
	hp -= final_dmg
	MeshFactory.update_hp_bar(_rig["hp_bar"], hp, max_hp)
	if hp <= 0.0 and game != null:
		_release_current_job(true)
		game.remove_villager(self)

func get_title() -> String:
	var role := " (Ritterwache)" if has_sword else ""
	return villager_name + role

func get_inspector_text() -> String:
	var w_str := "Eisenschwert, Helm & Schild" if has_sword else "Einfaches Werkzeug"
	return "%s\nTätigkeit: %s\nGesundheit: %d / %d\nSättigung (Essen): %d%%\nEnergie (Schlaf): %d%%\nLaune (Spielen): %d%%\nAusrüstung: %s" % [
		get_title(), status_text, int(ceil(hp)), int(max_hp), int(hunger), int(energy), int(fun), w_str
	]
