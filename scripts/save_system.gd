class_name SaveSystem
extends RefCounted

static func _get_save_dir() -> String:
	var base_dir := ""
	if OS.has_feature("editor"):
		base_dir = ProjectSettings.globalize_path("res://saves")
	else:
		base_dir = OS.get_executable_path().get_base_dir().path_join("saves")
	var err := DirAccess.make_dir_recursive_absolute(base_dir)
	if err == OK:
		return base_dir
	var user_dir := ProjectSettings.globalize_path("user://saves")
	DirAccess.make_dir_recursive_absolute(user_dir)
	return user_dir

static func get_slot_path(slot: int) -> String:
	return _get_save_dir().path_join("spielstand_%d.json" % slot)

static func has_save(slot: int) -> bool:
	return FileAccess.file_exists(get_slot_path(slot))

static func get_slot_summary(slot: int) -> String:
	var path := get_slot_path(slot)
	if not FileAccess.file_exists(path):
		return "Spielstand %d (Leer)" % slot
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return "Spielstand %d" % slot
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		var meta: Dictionary = parsed.get("meta", {})
		var s_name: String = str(meta.get("season_str", "Frühling"))
		var r_name: String = str(meta.get("rank_str", "Weiler"))
		return "Spielstand %d: Tag %d (%s), %s – %d Siedler [%s]" % [
			slot,
			int(meta.get("day", 1)),
			s_name,
			str(meta.get("time_str", "08:00")),
			int(meta.get("pop", 0)),
			r_name
		]
	return "Spielstand %d" % slot

static func save_game(game: Node, slot: int = 1) -> bool:
	var heights_arr: Array[float] = []
	var soil_arr: Array[int] = []
	var props_arr: Array = []
	var active_shrines_arr: Array[int] = []
	var total_cells: int = TerrainMap.MAP_SIZE * TerrainMap.MAP_SIZE
	for i in range(total_cells):
		heights_arr.append(game.terrain.heights[i])
		soil_arr.append(int(game.terrain.soil_tinted[i]))
		if game.terrain.prop_types[i] != "":
			props_arr.append([i, game.terrain.prop_types[i]])
		if game.terrain.shrine_activated.get(i, false):
			active_shrines_arr.append(i)

	var b_arr: Array = []
	for b in game.buildings_list:
		if is_instance_valid(b):
			b_arr.append({
				"b_type": b.b_type,
				"gx": b.grid_pos.x,
				"gy": b.grid_pos.y,
				"is_built": b.is_built,
				"build_progress": b.build_progress,
				"level": b.level,
				"is_upgrading": b.is_upgrading,
				"upgrade_progress": b.upgrade_progress,
				"hp": b.hp,
				"crop_growth": b.crop_growth,
				"ready_to_harvest": b.ready_to_harvest,
				"auto_craft_swords": b.auto_craft_swords,
				"craft_progress": b.craft_progress
			})

	var v_arr: Array = []
	for v in game.villagers:
		if is_instance_valid(v):
			v_arr.append({
				"id": v.villager_id,
				"name": v.villager_name,
				"x": v.global_position.x,
				"y": v.global_position.y,
				"z": v.global_position.z,
				"hp": v.hp,
				"hunger": v.hunger,
				"energy": v.energy,
				"fun": v.fun,
				"has_sword": v.has_sword,
				"has_bow": v.has_bow,
				"is_healer": v.is_healer,
				"is_guard": v.is_guard,
				"valor_timer": v.valor_timer,
				"carried_res": v.carried_res,
				"carried_amt": v.carried_amt,
				"carried_subtype": v.carried_subtype
			})

	var a_arr: Array = []
	for a in game.animals:
		if is_instance_valid(a):
			a_arr.append({
				"is_boar": a.is_boar,
				"x": a.global_position.x,
				"y": a.global_position.y,
				"z": a.global_position.z,
				"hp": a.hp
			})

	var m_arr: Array = []
	for m in game.monsters:
		if is_instance_valid(m):
			m_arr.append({
				"m_type": m.m_type,
				"x": m.global_position.x,
				"y": m.global_position.y,
				"z": m.global_position.z,
				"hp": m.hp,
				"max_hp": m.max_hp,
				"damage": m.damage,
				"retreating": m.retreating
			})

	var lairs_arr: Array = []
	for lair in game.monster_lairs:
		if is_instance_valid(lair) and not lair.is_dying:
			lairs_arr.append({
				"gx": lair.grid_pos.x,
				"gy": lair.grid_pos.y,
				"hp": lair.hp
			})

	var orders_arr: Array = []
	for j in game.job_queue:
		var jt: int = int(j.get("type", -1))
		if jt in [GameData.JobType.CHOP_TREE, GameData.JobType.MINE_NODE, GameData.JobType.TERRA_RAISE, GameData.JobType.TERRA_LOWER, GameData.JobType.TERRA_FLATTEN, GameData.JobType.FISH_SPOT, GameData.JobType.ACTIVATE_SHRINE]:
			var c: Vector2i = j["cell"]
			orders_arr.append({
				"type": jt,
				"gx": c.x,
				"gy": c.y,
				"duration": float(j.get("duration", 3.0)),
				"label": str(j.get("label", "Auftrag")),
				"priority": int(j.get("priority", 8))
			})

	var payload: Dictionary = {
		"version": 3,
		"meta": {
			"day": game.env_ctrl.day_number,
			"time_str": game.env_ctrl.get_time_string(),
			"pop": game.villagers.size(),
			"season_str": GameData.SEASON_NAMES.get(game.env_ctrl.current_season, "Frühling"),
			"rank_str": GameData.MILESTONE_NAMES[clampi(game.milestone_rank, 0, 3)]
		},
		"world": {
			"biome": game.terrain.current_biome,
			"seed": game.terrain.world_seed,
			"difficulty": game.difficulty
		},
		"env": {
			"day_number": game.env_ctrl.day_number,
			"time_of_day": game.env_ctrl.time_of_day,
			"is_night": game.env_ctrl.is_night,
			"is_blood_moon": game.env_ctrl.is_blood_moon,
			"season": game.env_ctrl.current_season,
			"weather": game.env_ctrl.current_weather
		},
		"cam": {
			"tx": game.cam_rig.target_pos.x,
			"ty": game.cam_rig.target_pos.y,
			"tz": game.cam_rig.target_pos.z,
			"yaw": game.cam_rig.target_yaw_deg,
			"zoom": game.cam_rig.target_zoom_size
		},
		"resources": game.resources.duplicate(),
		"food_stats": game.food_stats.duplicate(),
		"researched_techs": game.researched_techs.keys(),
		"active_blessings": game.active_blessings.duplicate(),
		"active_shrines": active_shrines_arr,
		"milestone_rank": game.milestone_rank,
		"wonder_siege_triggered": game.wonder_siege_triggered,
		"wonder_victory": game.wonder_victory,
		"settlement_happiness": game.settlement_happiness,
		"reproduction_progress": game.reproduction_progress,
		"defense_alarm": game.defense_alarm,
		"next_villager_id": game._next_villager_id,
		"wave_remaining": game._wave_remaining,
		"heights": heights_arr,
		"soil": soil_arr,
		"props": props_arr,
		"buildings": b_arr,
		"villagers": v_arr,
		"animals": a_arr,
		"monsters": m_arr,
		"monster_lairs": lairs_arr,
		"orders": orders_arr
	}

	var path := get_slot_path(slot)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload))
	f.close()
	return true

static func load_game(game: Node, slot: int = 1) -> bool:
	var path := get_slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return false
	game.restore_from_save_dict(parsed)
	return true
