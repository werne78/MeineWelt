class_name BuildingEntity
extends Node3D

var game: Node = null
var b_type: String = "house"
var grid_pos: Vector2i = Vector2i.ZERO
var grid_size: Vector2i = Vector2i.ONE

var level: int = 1
var is_built: bool = false
var build_progress: float = 0.0
var build_required: float = 5.0

var is_upgrading: bool = false
var upgrade_progress: float = 0.0
var upgrade_required: float = 4.5

var hp: float = 150.0
var max_hp: float = 150.0

var crop_growth: float = 0.12
var ready_to_harvest: bool = false
var auto_craft_swords: bool = true
var craft_progress: float = 0.0
var active_workers: int = 0
var tower_cooldown: float = 0.0
var well_trickle_timer: float = 0.0
var gate_open_ratio: float = 0.0
var _pulse_t: float = 0.0
var _anim_t: float = 0.0

var visual_root: Node3D = null
var scaffold_root: Node3D = null
var crops_node: Node3D = null
var _gate_door_l: Node3D = null
var _gate_door_r: Node3D = null
var _sail_pivot: Node3D = null
var _water_wheel: Node3D = null
var _rune_crystal: Node3D = null
var _hp_bar: Dictionary = {}
var conn_mask: int = -1

func setup(p_game: Node, p_type: String, p_cell: Vector2i, instant: bool = false) -> void:
	game = p_game
	b_type = p_type
	grid_pos = p_cell
	level = 1
	var meta: Dictionary = GameData.BUILDINGS[b_type]
	grid_size = meta.get("size", Vector2i.ONE)
	build_required = meta.get("build_time", 5.0)
	max_hp = _calc_max_hp_for_level(1)
	hp = max_hp if instant else max_hp * 0.25

	visual_root = MeshFactory.create_building_visual(b_type, level)
	add_child(visual_root)
	_cache_subnodes()
	var hp_y := 2.55
	if b_type == "watchtower":
		hp_y = 4.35
	elif b_type == "wonder_beacon":
		hp_y = 5.45
	elif b_type == "academy":
		hp_y = 3.55
	_hp_bar = MeshFactory.add_hp_bar(self, hp_y, 1.45 if grid_size.x > 1 else 1.05)

	if instant:
		is_built = true
		build_progress = build_required
		if b_type in ["wheat_field", "veg_garden"]:
			crop_growth = 0.45
			_update_crop_visual()
	else:
		is_built = false
		build_progress = 0.0
		visual_root.scale = Vector3(1.0, 0.15, 1.0)
		scaffold_root = MeshFactory.create_scaffolding(grid_size)
		add_child(scaffold_root)

func _calc_max_hp_for_level(lv: int) -> float:
	var base_hp: float = float(GameData.BUILDINGS[b_type].get("hp", 150.0))
	var mult := 1.0 if lv == 1 else (1.50 if lv == 2 else 2.15)
	var tech_mult := 1.35 if (game != null and game.has_tech("masonry")) else 1.0
	return round(base_hp * mult * tech_mult)

func refresh_tech_bonuses() -> void:
	var old_max := max_hp
	max_hp = _calc_max_hp_for_level(level)
	if max_hp > old_max and is_built:
		hp = minf(max_hp, hp + (max_hp - old_max))
	MeshFactory.update_hp_bar(_hp_bar, hp, max_hp)

func _cache_subnodes() -> void:
	crops_node = visual_root.get_node_or_null("CropsRoot") if visual_root != null else null
	_gate_door_l = visual_root.get_node_or_null("GateDoorL") if visual_root != null else null
	_gate_door_r = visual_root.get_node_or_null("GateDoorR") if visual_root != null else null
	_sail_pivot = visual_root.get_node_or_null("SailPivot") if visual_root != null else null
	_water_wheel = visual_root.get_node_or_null("WaterWheel") if visual_root != null else null
	_rune_crystal = visual_root.get_node_or_null("RuneCrystal") if visual_root != null else null
	_apply_gate_door_angles()

func _apply_gate_door_angles() -> void:
	if _gate_door_l != null:
		_gate_door_l.rotation_degrees.y = -84.0 * gate_open_ratio
	if _gate_door_r != null:
		_gate_door_r.rotation_degrees.y = 84.0 * gate_open_ratio

func get_housing_slots() -> int:
	if not is_built:
		return 0
	var base_h: int = int(GameData.BUILDINGS[b_type].get("housing", 0))
	if base_h <= 0:
		return 0
	return base_h + (level - 1) * 2

func get_storage_bonus() -> int:
	if not is_built:
		return 0
	var base_s: int = int(GameData.BUILDINGS[b_type].get("storage_bonus", 0))
	if base_s <= 0:
		return 0
	var mult := 1.0 if level == 1 else (1.73 if level == 2 else 2.66)
	return int(round(float(base_s) * mult))

func get_happiness_aura() -> float:
	if not is_built:
		return 0.0
	match b_type:
		"garden":
			return 0.0 if level == 1 else (3.0 if level == 2 else 6.0)
		"tavern":
			return 4.0 if level == 1 else (8.0 if level == 2 else 12.0)
		"wonder_beacon":
			return 12.0 if level == 1 else (18.0 if level == 2 else 25.0)
	return 0.0

func pulse_construction() -> void:
	_pulse_t = 1.0

func apply_build_work(amount: float) -> bool:
	if is_built:
		return true
	build_progress = minf(build_required, build_progress + amount)
	var ratio := clampf(build_progress / maxf(0.1, build_required), 0.0, 1.0)
	visual_root.scale = Vector3(1.0, lerpf(0.15, 1.0, ratio), 1.0)
	hp = lerpf(max_hp * 0.25, max_hp, ratio)
	if build_progress >= build_required:
		complete_building()
		return true
	return false

func complete_building() -> void:
	is_built = true
	build_progress = build_required
	max_hp = _calc_max_hp_for_level(level)
	hp = max_hp
	visual_root.scale = Vector3.ONE
	if scaffold_root != null:
		scaffold_root.queue_free()
		scaffold_root = null
	if b_type in ["wheat_field", "veg_garden"]:
		crop_growth = 0.15
		_update_crop_visual()
	MeshFactory.update_hp_bar(_hp_bar, hp, max_hp)
	if game != null:
		game.spawn_burst_fx("gold", global_position + Vector3(0, 1.0, 0))
		game.on_building_completed(self)

func start_upgrade() -> void:
	if not is_built or is_upgrading or level >= GameData.MAX_BUILDING_LEVEL:
		return
	is_upgrading = true
	upgrade_progress = 0.0
	upgrade_required = maxf(2.0, build_required * 0.72)
	if scaffold_root == null:
		scaffold_root = MeshFactory.create_scaffolding(grid_size)
		add_child(scaffold_root)

func apply_upgrade_work(amount: float) -> bool:
	if not is_upgrading:
		return true
	upgrade_progress = minf(upgrade_required, upgrade_progress + amount)
	if upgrade_progress >= upgrade_required:
		set_level(level + 1, true)
		return true
	return false

func set_level(new_lv: int, celebrate: bool = false) -> void:
	level = clampi(new_lv, 1, GameData.MAX_BUILDING_LEVEL)
	is_upgrading = false
	upgrade_progress = 0.0
	if scaffold_root != null and is_built:
		scaffold_root.queue_free()
		scaffold_root = null

	var prev_max := max_hp
	max_hp = _calc_max_hp_for_level(level)
	hp = clampf(hp + (max_hp - prev_max) + max_hp * 0.25, 1.0, max_hp)

	if b_type in ["wall", "gate", "road", "bridge"] and game != null:
		conn_mask = -1
		refresh_connections(game.terrain)
		game.terrain.update_navigation_for_rect(grid_pos, grid_size)
	else:
		var cur_scale := visual_root.scale if visual_root != null else Vector3.ONE
		if visual_root != null:
			visual_root.queue_free()
		visual_root = MeshFactory.create_building_visual(b_type, level)
		visual_root.scale = cur_scale
		add_child(visual_root)
		_cache_subnodes()
		if b_type in ["wheat_field", "veg_garden"]:
			_update_crop_visual()

	MeshFactory.update_hp_bar(_hp_bar, hp, max_hp)
	if celebrate and game != null:
		game.sfx.play("build_done")
		game.spawn_burst_fx("gold", global_position + Vector3(0, 1.3, 0))
		game.notify("%s auf Stufe %d aufgewertet!" % [GameData.BUILDINGS[b_type]["name"], level], ("b_" + b_type) if b_type != "town_center" else "btn_upgrade")
		if game.ui != null and game.selected_entity == self:
			game.ui.rebuild_inspector_buttons(self)

func refresh_connections(terrain: TerrainMap) -> void:
	if b_type not in ["wall", "gate", "road", "bridge"]:
		return
	var cur_scale := visual_root.scale if visual_root != null else Vector3.ONE

	if b_type == "wall":
		var cn := _links_wall(terrain, grid_pos + Vector2i(0, -1))
		var cs := _links_wall(terrain, grid_pos + Vector2i(0, 1))
		var ce := _links_wall(terrain, grid_pos + Vector2i(1, 0))
		var cw := _links_wall(terrain, grid_pos + Vector2i(-1, 0))
		var mask := int(cn) | (int(cs) << 1) | (int(ce) << 2) | (int(cw) << 3) | (level << 8)
		if mask == conn_mask:
			return
		conn_mask = mask
		if visual_root != null:
			visual_root.queue_free()
		visual_root = MeshFactory.create_wall_visual(cn, cs, ce, cw, level)
		visual_root.scale = cur_scale
		add_child(visual_root)
		_cache_subnodes()

	elif b_type == "gate":
		var ew_links := int(_links_wall(terrain, grid_pos + Vector2i(1, 0))) + int(_links_wall(terrain, grid_pos + Vector2i(-1, 0)))
		var ns_links := int(_links_wall(terrain, grid_pos + Vector2i(0, -1))) + int(_links_wall(terrain, grid_pos + Vector2i(0, 1)))
		var ew_wall_axis := (ew_links >= ns_links)
		var mask := (1 if ew_wall_axis else 0) | (level << 8)
		if mask == conn_mask:
			return
		conn_mask = mask
		if visual_root != null:
			visual_root.queue_free()
		visual_root = MeshFactory.create_gate_visual(ew_wall_axis, level)
		visual_root.scale = cur_scale
		add_child(visual_root)
		_cache_subnodes()

	elif b_type == "bridge":
		var score_ns := int(_links_bridge(terrain, grid_pos + Vector2i(0, -1))) + int(_links_bridge(terrain, grid_pos + Vector2i(0, 1)))
		var score_ew := int(_links_bridge(terrain, grid_pos + Vector2i(1, 0))) + int(_links_bridge(terrain, grid_pos - Vector2i(1, 0)))
		var ns_axis := (score_ns >= score_ew)
		var mask := (1 if ns_axis else 0) | (level << 8)
		if mask == conn_mask:
			return
		conn_mask = mask
		if visual_root != null:
			visual_root.queue_free()
		visual_root = MeshFactory.create_bridge_visual(ns_axis, level)
		visual_root.scale = cur_scale
		add_child(visual_root)
		_cache_subnodes()

	elif b_type == "road":
		var cn := _links_road(terrain, grid_pos + Vector2i(0, -1))
		var cs := _links_road(terrain, grid_pos + Vector2i(0, 1))
		var ce := _links_road(terrain, grid_pos + Vector2i(1, 0))
		var cw := _links_road(terrain, grid_pos - Vector2i(1, 0))
		var mask := int(cn) | (int(cs) << 1) | (int(ce) << 2) | (int(cw) << 3) | (level << 8)
		if mask == conn_mask:
			return
		conn_mask = mask
		if visual_root != null:
			visual_root.queue_free()
		visual_root = MeshFactory.create_road_visual(cn, cs, ce, cw, level)
		visual_root.scale = cur_scale
		add_child(visual_root)
		_cache_subnodes()

func _links_wall(terrain: TerrainMap, c: Vector2i) -> bool:
	if not terrain.is_valid(c):
		return false
	var nb = terrain.buildings[terrain.idx(c)]
	return nb != null and nb.b_type in ["wall", "gate", "watchtower"]

func _links_bridge(terrain: TerrainMap, c: Vector2i) -> bool:
	if not terrain.is_valid(c):
		return false
	var nb = terrain.buildings[terrain.idx(c)]
	if nb != null and nb.b_type in ["bridge", "road", "gate"]:
		return true
	return not terrain.is_water(c)

func _links_road(terrain: TerrainMap, c: Vector2i) -> bool:
	if not terrain.is_valid(c):
		return false
	var nb = terrain.buildings[terrain.idx(c)]
	return nb != null and nb.b_type not in ["wall"]

func tick_building(delta: float, is_night: bool, weather_ctrl: WorldEnvironmentController, terrain: TerrainMap) -> void:
	_anim_t += delta
	if _pulse_t > 0.0:
		_pulse_t = maxf(0.0, _pulse_t - delta * 5.0)
		if scaffold_root != null:
			var sc := 1.0 + sin(_pulse_t * PI) * 0.045
			scaffold_root.scale = Vector3(sc, 1.0, sc)

	if is_built:
		# Steinhaut Blessing gently regenerates damaged buildings
		if hp < max_hp and game != null and game.has_blessing("stone"):
			hp = minf(max_hp, hp + delta * 2.4)
		MeshFactory.update_hp_bar(_hp_bar, hp, max_hp)
	else:
		return

	# Animated 3D building parts (Windmill Sails, River Waterwheel, Academy Rune Crystal)
	if _sail_pivot != null:
		var wind_mult := 1.45 if weather_ctrl.current_weather == GameData.Weather.STORM else 1.0
		_sail_pivot.rotation_degrees.z -= delta * (68.0 + float(level - 1) * 14.0) * wind_mult
	if _water_wheel != null:
		_water_wheel.rotation_degrees.x += delta * 72.0
	if _rune_crystal != null:
		_rune_crystal.rotation_degrees.y += delta * 85.0
		_rune_crystal.position.y = 2.95 + sin(_anim_t * 2.4) * 0.11

	if b_type == "gate":
		var npc_near := false
		if game != null:
			for v in game.villagers:
				if is_instance_valid(v) and v.global_position.distance_squared_to(global_position) <= 8.2:
					npc_near = true
					break
		var target_open := 1.0 if npc_near else 0.0
		if target_open > 0.5 and gate_open_ratio <= 0.02 and game != null:
			game.sfx.play_at("click", global_position, game.cam_rig.global_position, 0.12)
		gate_open_ratio = move_toward(gate_open_ratio, target_open, delta * 4.5)
		_apply_gate_door_angles()
		return

	if b_type in ["wheat_field", "veg_garden"] and not ready_to_harvest:
		var is_veg := (b_type == "veg_garden")
		var day_mult := 0.22 if is_night else 1.0
		var sun_bless: bool = (game != null and game.has_blessing("sun"))
		var weather_mult := weather_ctrl.get_crop_weather_multiplier(is_veg, sun_bless)
		var water_bonus := 1.35 if (terrain.has_nearby_well(grid_pos, 5) or terrain.has_adjacent_water(grid_pos)) else 1.0
		var lv_speed_mult := 1.0 + float(level - 1) * 0.28
		var base_speed := 0.048 if is_veg else 0.036
		crop_growth = minf(1.0, crop_growth + delta * base_speed * day_mult * weather_mult * water_bonus * lv_speed_mult)
		_update_crop_visual()
		if crop_growth >= 1.0:
			ready_to_harvest = true

	elif b_type == "well":
		well_trickle_timer += delta
		var interval := 6.0 if weather_ctrl.current_weather in [GameData.Weather.RAIN, GameData.Weather.STORM] else 13.0
		if well_trickle_timer >= interval:
			well_trickle_timer = 0.0
			if game != null:
				game.add_resource("water", 2 * level)

	elif b_type == "watchtower":
		tower_cooldown = maxf(0.0, tower_cooldown - delta)
		if tower_cooldown <= 0.0 and game != null and game.monsters.size() > 0:
			var rng_dist := 18.0 + float(level - 1) * 3.0
			var target = game.find_nearest_monster(global_position, rng_dist)
			if target != null:
				tower_cooldown = 1.15 - float(level - 1) * 0.22
				var rune_arr: bool = game.has_tech("rune_arrows")
				var dmg := (20.0 + float(level - 1) * 11.0 + (5.0 if game.villagers.size() >= 5 else 0.0)) * (1.30 if rune_arr else 1.0)
				game.spawn_arrow_projectile(global_position + Vector3(0.0, 2.95, 0.0), target, dmg, true, rune_arr)

func _update_crop_visual() -> void:
	if crops_node != null:
		crops_node.scale = Vector3(1.0, lerpf(0.15, 1.05, crop_growth), 1.0)

func harvest_crops() -> Dictionary:
	ready_to_harvest = false
	crop_growth = 0.12
	_update_crop_visual()
	var agro_mult := 1.30 if (game != null and game.has_tech("agronomy")) else 1.0
	if b_type == "veg_garden":
		var amt_v := 6 if level == 1 else (9 if level == 2 else 13)
		return {"resource": "food", "amount": int(round(float(amt_v) * agro_mult)), "subtype": "veggies"}
	var amt_w := 8 if level == 1 else (12 if level == 2 else 16)
	return {"resource": "food", "amount": int(round(float(amt_w) * agro_mult)), "subtype": "grain"}

func switch_crop_type(new_type: String) -> void:
	if new_type not in ["wheat_field", "veg_garden"] or new_type == b_type:
		return
	b_type = new_type
	if visual_root != null:
		visual_root.queue_free()
	visual_root = MeshFactory.create_building_visual(b_type, level)
	add_child(visual_root)
	_cache_subnodes()
	crop_growth = 0.15
	ready_to_harvest = false
	_update_crop_visual()

func take_damage(amount: float) -> void:
	var final_dmg := amount
	if game != null and game.has_blessing("stone") and b_type in ["wall", "gate", "watchtower"]:
		final_dmg *= 0.75
	hp -= final_dmg
	MeshFactory.update_hp_bar(_hp_bar, hp, max_hp)
	if hp <= 0.0 and game != null:
		game.destroy_building(self)

func get_title() -> String:
	var base: String = GameData.BUILDINGS[b_type]["name"]
	if not is_built:
		return base + " (Baustelle)"
	return "%s (Stufe %d/%d)" % [base, level, GameData.MAX_BUILDING_LEVEL]

func get_inspector_text() -> String:
	var lines: Array[String] = []
	var meta: Dictionary = GameData.BUILDINGS[b_type]
	lines.append(get_title())
	lines.append("Zustand: %d / %d TP" % [int(ceil(hp)), int(max_hp)])
	if not is_built:
		var pct := int(round((build_progress / maxf(0.1, build_required)) * 100.0))
		lines.append("Baufortschritt: %d%%" % pct)
	else:
		if is_upgrading:
			var up_pct := int(round((upgrade_progress / maxf(0.1, upgrade_required)) * 100.0))
			lines.append("Ausbau auf Stufe %d: %d%%" % [level + 1, up_pct])
		if get_housing_slots() > 0:
			lines.append("Wohnraum: %d Schlafplätze" % get_housing_slots())
		if get_storage_bonus() > 0:
			lines.append("Lagerkapazität: +%d" % get_storage_bonus())
		if b_type == "gate":
			lines.append("Torstatus: %s (Blockiert Monster)" % ("Offen für Siedler" if gate_open_ratio > 0.3 else "Geschlossen"))
		elif b_type in ["wheat_field", "veg_garden"]:
			var crop_label := "Gemüse" if b_type == "veg_garden" else "Getreide"
			var frost_note := " [Winterruhe]" if (game != null and game.env_ctrl.current_season == GameData.Season.WINTER and not game.has_blessing("sun")) else ""
			lines.append("Anbau: %s (%d%%)%s" % [crop_label, int(crop_growth * 100.0), frost_note])
		elif b_type == "windmill":
			var fl_stock: int = game.resources.get("flour", 0) if game != null else 0
			lines.append("Mühlwerk: %s | Mehl im Lager: %d" % ["Aktiv" if auto_craft_swords else "Pausiert", fl_stock])
		elif b_type == "bakery":
			var fl_s: int = game.resources.get("flour", 0) if game != null else 0
			var br_s: int = game.food_stats.get("bread", 0) if game != null else 0
			lines.append("Steinofen: %s | Mehl: %d | Brot: %d" % ["Aktiv" if auto_craft_swords else "Pausiert", fl_s, br_s])
		elif b_type == "smithy":
			lines.append("Schmiede: %s (%d%%)" % ["Aktiv" if auto_craft_swords else "Pausiert", int(craft_progress * 100.0)])
		elif b_type == "bowyer":
			lines.append("Bogenbau: %s (%d%%)" % ["Aktiv" if auto_craft_swords else "Pausiert", int(craft_progress * 100.0)])
		elif b_type == "academy":
			var t_cnt: int = game.researched_techs.size() if game != null else 0
			lines.append("Erforschte Technologien: %d / %d (Klicke Icons rechts!)" % [t_cnt, GameData.TECH_META.size()])
		elif b_type == "watchtower":
			lines.append("Reichweite: %dm" % int(18 + (level - 1) * 3))
		lines.append(meta.get("desc", ""))
	return "\n".join(lines)
