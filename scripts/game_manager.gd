class_name GameManager
extends Node3D

var env_ctrl: WorldEnvironmentController
var cam_rig: IsometricCameraRig
var terrain: TerrainMap
var sfx: SoundFX
var ui: GameUI

var difficulty: int = GameData.Difficulty.STANDARD

var resources: Dictionary = {
	"wood": 46,
	"stone": 30,
	"food": 38,
	"water": 28,
	"ore": 8,
	"swords": 1,
	"bows": 1,
	"runes": 1,
	"flour": 0
}

var food_stats: Dictionary = {
	"grain": 14,
	"veggies": 10,
	"meat": 6,
	"fish": 6,
	"bread": 2
}

var buildings_list: Array[BuildingEntity] = []
var villagers: Array[VillagerUnit] = []
var animals: Array[WildlifeAnimal] = []
var monsters: Array[MonsterUnit] = []
var monster_lairs: Array[MonsterLair] = []
var merchant_wagon: MerchantWagon = null
var projectiles: Array[Dictionary] = []
var transient_fx: Array[Dictionary] = []

var researched_techs: Dictionary = {}
var active_blessings: Array[String] = []
var milestone_rank: int = 0
var wonder_siege_triggered: bool = false
var wonder_siege_active: bool = false
var wonder_victory: bool = false

var refugee_offer_active: bool = false
var _refugee_timer: float = 0.0
var _bonus_next_wave: int = 0
var _event_timer: float = 42.0
var _winter_heat_timer: float = 15.0
var is_winter_unheated: bool = false

var job_queue: Array[Dictionary] = []
var _next_job_id: int = 1
var _next_villager_id: int = 0

var settlement_happiness: float = 82.0
var reproduction_progress: float = 0.0
var defense_alarm: bool = false

var tool_mode: String = "none"
var tool_id: String = ""
var selected_entity: Node = null

var _buildings_root: Node3D
var _units_root: Node3D
var _fx_root: Node3D
var _ghost_root: Node3D
var _ghost_box: MeshInstance3D
var _ghost_mat: StandardMaterial3D
var _selection_ring: MeshInstance3D

var _hovered_cell: Vector2i = Vector2i(28, 28)
var _left_drag_active: bool = false
var _last_drag_cell: Vector2i = Vector2i(-1, -1)
var _nature_timer: float = 8.0
var _wave_spawn_timer: float = 0.0
var _wave_remaining: int = 0
var _blood_moon_boss_pending: bool = false

func _ready() -> void:
	sfx = SoundFX.new()
	add_child(sfx)

	env_ctrl = WorldEnvironmentController.new()
	add_child(env_ctrl)
	env_ctrl.dusk_warning.connect(_on_dusk_warning)
	env_ctrl.night_started.connect(_on_night_started)
	env_ctrl.dawn_started.connect(_on_dawn_started)
	env_ctrl.weather_changed.connect(_on_weather_changed)
	env_ctrl.season_changed.connect(_on_season_changed)
	env_ctrl.lightning_struck.connect(func(): sfx.play("thunder", 0.1, -7.0))

	terrain = TerrainMap.new()
	add_child(terrain)

	_buildings_root = Node3D.new()
	_buildings_root.name = "BuildingsRoot"
	add_child(_buildings_root)

	_units_root = Node3D.new()
	_units_root.name = "UnitsRoot"
	add_child(_units_root)

	_fx_root = Node3D.new()
	_fx_root.name = "FXRoot"
	add_child(_fx_root)

	cam_rig = IsometricCameraRig.new()
	add_child(cam_rig)

	_setup_ghost_and_selection()
	_tag_shrine_props()
	_setup_starting_settlement()

	ui = GameUI.new()
	add_child(ui)
	ui.setup(self)
	ui.tool_selected.connect(_on_tool_selected)
	ui.speed_selected.connect(_on_speed_selected)
	ui.alarm_toggled.connect(_on_alarm_toggled)
	ui.inspector_action.connect(_on_inspector_action)
	ui.save_requested.connect(save_to_slot)
	ui.load_requested.connect(load_from_slot)
	ui.audio_toggled.connect(_on_audio_toggled)
	ui.new_world_requested.connect(start_new_world)
	ui.refugee_decision.connect(_on_refugee_decision)

func _tag_shrine_props() -> void:
	for sc in terrain.get_shrine_cells():
		var pn: Node3D = terrain.prop_nodes[terrain.idx(sc)]
		if pn != null:
			pn.set_meta("shrine_cell", sc)

func _setup_ghost_and_selection() -> void:
	_ghost_root = Node3D.new()
	_ghost_root.visible = false
	add_child(_ghost_root)

	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.albedo_color = Color(0.25, 0.95, 0.40, 0.42)

	_ghost_box = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(GameData.TILE_SIZE * 0.96, 0.16, GameData.TILE_SIZE * 0.96)
	_ghost_box.mesh = bm
	_ghost_box.material_override = _ghost_mat
	_ghost_root.add_child(_ghost_box)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color(1.0, 0.88, 0.25)
	_selection_ring = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.88
	cm.bottom_radius = 0.88
	cm.height = 0.06
	cm.radial_segments = 16
	_selection_ring.mesh = cm
	_selection_ring.material_override = ring_mat
	_selection_ring.visible = false
	add_child(_selection_ring)

func _setup_starting_settlement() -> void:
	var center_cell := Vector2i(27, 27)
	for dz in range(-3, 5):
		for dx in range(-4, 5):
			terrain.remove_prop(center_cell + Vector2i(dx, dz))

	_place_building_internal("town_center", center_cell, true)
	_place_building_internal("house", Vector2i(24, 27), true)
	_place_building_internal("road", Vector2i(25, 27), true)
	_place_building_internal("road", Vector2i(26, 27), true)
	_place_building_internal("road", Vector2i(27, 29), true)
	_place_building_internal("road", Vector2i(28, 29), true)
	terrain.refresh_meadow_clutter()

	cam_rig.target_pos = terrain.grid_to_world(Vector2i(27, 28))
	cam_rig.global_position = cam_rig.target_pos

	for i in range(5):
		var spawn_c := Vector2i(26 + (i % 3), 29 + (i / 3))
		spawn_villager(terrain.grid_to_world(spawn_c))

	for i in range(11):
		_spawn_random_wildlife()

	if difficulty != GameData.Difficulty.PEACEFUL:
		spawn_monster_lair()

func start_new_world(new_biome: int, new_seed: int, new_diff: int) -> void:
	selected_entity = null
	_cancel_active_tool()
	_clear_all_dynamic_entities()

	difficulty = new_diff
	resources = {
		"wood": 46, "stone": 30, "food": 38, "water": 28,
		"ore": 8, "swords": 1, "bows": 1, "runes": 1, "flour": 0
	}
	food_stats = {"grain": 14, "veggies": 10, "meat": 6, "fish": 6, "bread": 2}
	researched_techs.clear()
	active_blessings.clear()
	milestone_rank = 0
	wonder_siege_triggered = false
	wonder_siege_active = false
	wonder_victory = false
	refugee_offer_active = false
	_bonus_next_wave = 0
	_event_timer = 40.0
	is_winter_unheated = false
	settlement_happiness = 82.0
	reproduction_progress = 0.0
	defense_alarm = false
	_next_villager_id = 0
	_wave_remaining = 0

	env_ctrl._manual_season_override = -1
	env_ctrl.day_number = 1
	env_ctrl.time_of_day = 8.5
	env_ctrl.is_night = false
	env_ctrl.is_blood_moon = false
	env_ctrl.set_season(GameData.Season.SPRING, false)
	env_ctrl.set_weather(GameData.Weather.SUNNY)

	terrain.regenerate_world(new_biome, new_seed, GameData.Season.SPRING)
	_tag_shrine_props()
	_setup_starting_settlement()
	sfx.play("dawn")
	notify("Neue Welt gestartet: %s (%s)" % [GameData.BIOME_NAMES[new_biome], GameData.DIFFICULTY_NAMES[new_diff]], "btn_world")

func _clear_all_dynamic_entities() -> void:
	for j in job_queue:
		if j.has("marker") and is_instance_valid(j["marker"]):
			j["marker"].queue_free()
	job_queue.clear()

	for p in projectiles:
		if is_instance_valid(p["node"]):
			p["node"].queue_free()
	projectiles.clear()

	for tfx in transient_fx:
		if is_instance_valid(tfx["node"]):
			tfx["node"].queue_free()
	transient_fx.clear()

	for v in villagers:
		if is_instance_valid(v):
			v.queue_free()
	villagers.clear()

	for a in animals:
		if is_instance_valid(a):
			a.queue_free()
	animals.clear()

	for m in monsters:
		if is_instance_valid(m):
			m.queue_free()
	monsters.clear()

	for ml in monster_lairs:
		if is_instance_valid(ml):
			ml.queue_free()
	monster_lairs.clear()

	if merchant_wagon != null and is_instance_valid(merchant_wagon):
		merchant_wagon.queue_free()
	merchant_wagon = null

	for ch in _units_root.get_children():
		ch.queue_free()
	for ch in _buildings_root.get_children():
		ch.queue_free()
	buildings_list.clear()

func spawn_villager(world_pos: Vector3) -> VillagerUnit:
	var v := VillagerUnit.new()
	var v_name: String = GameData.VILLAGER_NAMES[_next_villager_id % GameData.VILLAGER_NAMES.size()]
	_units_root.add_child(v)
	v.setup(self, _next_villager_id, v_name, world_pos)
	_next_villager_id += 1
	villagers.append(v)
	return v

func _spawn_random_wildlife() -> void:
	for _attempt in range(25):
		var c := Vector2i(randi_range(4, TerrainMap.MAP_SIZE - 5), randi_range(4, TerrainMap.MAP_SIZE - 5))
		if Vector2(c.x, c.y).distance_to(Vector2(28, 28)) < 10.0:
			continue
		if terrain.is_tile_walkable(c) and not terrain.is_water(c):
			var a := WildlifeAnimal.new()
			_units_root.add_child(a)
			a.setup(self, randf() < 0.36, terrain.grid_to_world(c))
			animals.append(a)
			return

func spawn_monster_lair(specific_cell: Vector2i = Vector2i(-1, -1)) -> MonsterLair:
	var chosen := specific_cell
	if chosen.x < 0:
		for _i in range(40):
			var c := Vector2i(randi_range(5, TerrainMap.MAP_SIZE - 6), randi_range(5, TerrainMap.MAP_SIZE - 6))
			var dc := Vector2(c.x, c.y).distance_to(Vector2(28, 28))
			if dc >= 16.5 and dc <= 23.5 and terrain.is_tile_walkable(c) and not terrain.is_water(c):
				if terrain.prop_types[terrain.idx(c)] == "" and terrain.buildings[terrain.idx(c)] == null:
					chosen = c
					break
	if chosen.x < 0:
		return null
	var lair := MonsterLair.new()
	_units_root.add_child(lair)
	lair.setup(self, chosen, terrain.grid_to_world(chosen))
	monster_lairs.append(lair)
	return lair

func on_monster_lair_destroyed(lair: MonsterLair) -> void:
	monster_lairs.erase(lair)
	if selected_entity == lair:
		selected_entity = null
	add_resource("runes", 2)
	add_resource("wood", 12)
	add_resource("ore", 6)
	sfx.play("horn")
	spawn_burst_fx("gold", lair.global_position + Vector3(0, 1.0, 0))
	notify("Monsterlager ausgeräuchert! Beute: +2 Runensteine, +12 Holz, +6 Erz!", "res_runes")
	if is_instance_valid(lair):
		lair.queue_free()

func spawn_merchant_caravan() -> MerchantWagon:
	if merchant_wagon != null and is_instance_valid(merchant_wagon):
		return merchant_wagon
	var spot := Vector2i(29, 30)
	var tc := find_building_of_types(["town_center"], Vector3.ZERO)
	if tc != null:
		var cand := terrain._nearest_walkable_cell(tc.grid_pos + Vector2i(3, 2), 4)
		if cand.x >= 0:
			spot = cand
	merchant_wagon = MerchantWagon.new()
	_units_root.add_child(merchant_wagon)
	merchant_wagon.setup(self, terrain.grid_to_world(spot))
	sfx.play("coin_trade")
	spawn_burst_fx("gold", merchant_wagon.global_position + Vector3(0, 1.1, 0))
	notify("Fahrender Händler eingetroffen! Klicke den Planwagen zum Handeln.", "ev_merchant")
	return merchant_wagon

func trigger_refugee_event() -> void:
	if refugee_offer_active:
		return
	refugee_offer_active = true
	_refugee_timer = 45.0
	sfx.play("horn", 0.05, -13.0)
	notify("Hilfesuchende Flüchtlinge bitten um Aufnahme! (Siehe Banner oben links)", "ev_refugees")

func _on_refugee_decision(accepted: bool) -> void:
	if not refugee_offer_active:
		return
	refugee_offer_active = false
	if accepted:
		var food_take := mini(6, int(resources.get("food", 0)))
		if food_take > 0:
			resources["food"] -= food_take
		var sp := get_settlement_center_world() + Vector3(1.5, 0.0, 1.8)
		for i in range(2):
			spawn_villager(sp + Vector3(float(i) * 0.9, 0.0, 0.0))
		if difficulty != GameData.Difficulty.PEACEFUL:
			_bonus_next_wave += 2
		sfx.play("birth")
		spawn_burst_fx("heart", sp + Vector3(0, 1.2, 0))
		notify("2 Flüchtlinge aufgenommen! (Vorsicht: Verfolger könnten nachts angreifen)", "ev_refugees")
	else:
		sfx.play("click")
		notify("Die Flüchtlinge ziehen friedlich weiter.", "ev_refugees")

func save_to_slot(slot: int) -> bool:
	var ok := SaveSystem.save_game(self, slot)
	if ok:
		sfx.play("save_load")
		notify("Spielstand %d erfolgreich gespeichert!" % slot, "btn_save")
	if ui != null:
		ui.refresh_save_tooltips()
	return ok

func load_from_slot(slot: int) -> bool:
	if not SaveSystem.has_save(slot):
		sfx.play("click")
		notify("Spielstand %d ist noch leer." % slot, "btn_load")
		return false
	var ok := SaveSystem.load_game(self, slot)
	if ok:
		sfx.play("save_load")
		notify("Spielstand %d geladen!" % slot, "btn_load")
	if ui != null:
		ui.refresh_save_tooltips()
	return ok

func restore_from_save_dict(data: Dictionary) -> void:
	selected_entity = null
	_cancel_active_tool()
	_clear_all_dynamic_entities()

	var world_d: Dictionary = data.get("world", {})
	var loaded_biome := int(world_d.get("biome", GameData.Biome.RIVER_VALLEY))
	var loaded_seed := int(world_d.get("seed", 4217))
	difficulty = int(world_d.get("difficulty", GameData.Difficulty.STANDARD))

	var env_d: Dictionary = data.get("env", {})
	env_ctrl.day_number = int(env_d.get("day_number", 1))
	env_ctrl.time_of_day = float(env_d.get("time_of_day", 8.5))
	env_ctrl.is_night = bool(env_d.get("is_night", false))
	env_ctrl.is_blood_moon = bool(env_d.get("is_blood_moon", false))
	var loaded_season := int(env_d.get("season", env_ctrl.compute_season_for_day(env_ctrl.day_number)))
	env_ctrl.set_season(loaded_season, false)
	env_ctrl.set_weather(int(env_d.get("weather", GameData.Weather.SUNNY)))

	var cam_d: Dictionary = data.get("cam", {})
	cam_rig.target_pos = Vector3(float(cam_d.get("tx", 0.0)), float(cam_d.get("ty", 0.4)), float(cam_d.get("tz", 0.0)))
	cam_rig.global_position = cam_rig.target_pos
	cam_rig.target_yaw_deg = float(cam_d.get("yaw", 45.0))
	cam_rig.yaw_deg = cam_rig.target_yaw_deg
	cam_rig.target_zoom_size = float(cam_d.get("zoom", 28.0))
	cam_rig.zoom_size = cam_rig.target_zoom_size

	var r_in: Dictionary = data.get("resources", {})
	for k in resources.keys():
		resources[k] = int(r_in.get(k, 0))
	var f_in: Dictionary = data.get("food_stats", {})
	for k in food_stats.keys():
		food_stats[k] = int(f_in.get(k, 0))

	researched_techs.clear()
	for tk in data.get("researched_techs", []):
		researched_techs[str(tk)] = true

	active_blessings.clear()
	for bk in data.get("active_blessings", []):
		active_blessings.append(str(bk))

	milestone_rank = int(data.get("milestone_rank", 0))
	wonder_siege_triggered = bool(data.get("wonder_siege_triggered", false))
	wonder_victory = bool(data.get("wonder_victory", false))
	wonder_siege_active = false
	refugee_offer_active = false

	settlement_happiness = float(data.get("settlement_happiness", 80.0))
	reproduction_progress = float(data.get("reproduction_progress", 0.0))
	defense_alarm = bool(data.get("defense_alarm", false))
	_next_villager_id = int(data.get("next_villager_id", 5))
	_wave_remaining = int(data.get("wave_remaining", 0))

	terrain.rebuild_all_from_loaded_state(
		data.get("heights", []),
		data.get("soil", []),
		data.get("props", []),
		data.get("active_shrines", []),
		loaded_biome,
		loaded_seed,
		loaded_season
	)
	_tag_shrine_props()

	for bd in data.get("buildings", []):
		var b_type := str(bd["b_type"])
		var cell := Vector2i(int(bd["gx"]), int(bd["gy"]))
		var built := bool(bd.get("is_built", true))
		var b := _place_building_internal(b_type, cell, built)
		var saved_lv := int(bd.get("level", 1))
		if saved_lv > 1:
			b.set_level(saved_lv, false)
		b.hp = float(bd.get("hp", b.max_hp))
		b.crop_growth = float(bd.get("crop_growth", 0.15))
		b.ready_to_harvest = bool(bd.get("ready_to_harvest", false))
		b.auto_craft_swords = bool(bd.get("auto_craft_swords", true))
		b.craft_progress = float(bd.get("craft_progress", 0.0))
		b._update_crop_visual()
		if not built:
			b.build_progress = float(bd.get("build_progress", 0.0))
			var ratio := clampf(b.build_progress / maxf(0.1, b.build_required), 0.0, 1.0)
			b.visual_root.scale = Vector3(1.0, lerpf(0.15, 1.0, ratio), 1.0)
			_enqueue_job({
				"type": GameData.JobType.BUILD,
				"cell": cell,
				"target_node": b,
				"label": "Baut " + GameData.BUILDINGS[b_type]["name"],
				"priority": 10
			}, false)
		elif bool(bd.get("is_upgrading", false)):
			b.start_upgrade()
			b.upgrade_progress = float(bd.get("upgrade_progress", 0.0))
			_enqueue_job({
				"type": GameData.JobType.UPGRADE,
				"cell": cell,
				"target_node": b,
				"label": "Wertet " + GameData.BUILDINGS[b_type]["name"] + " auf",
				"priority": 10
			}, false)
	terrain.refresh_meadow_clutter()

	for od in data.get("orders", []):
		_enqueue_job({
			"type": int(od["type"]),
			"cell": Vector2i(int(od["gx"]), int(od["gy"])),
			"duration": float(od.get("duration", 3.0)),
			"label": str(od.get("label", "Auftrag")),
			"priority": int(od.get("priority", 8))
		}, true)

	for vd in data.get("villagers", []):
		var v := VillagerUnit.new()
		_units_root.add_child(v)
		var vpos := Vector3(float(vd["x"]), float(vd["y"]), float(vd["z"]))
		v.setup(self, int(vd["id"]), str(vd["name"]), vpos)
		v.hp = float(vd.get("hp", 100.0))
		v.hunger = float(vd.get("hunger", 85.0))
		v.energy = float(vd.get("energy", 85.0))
		v.fun = float(vd.get("fun", 80.0))
		v.has_sword = bool(vd.get("has_sword", false))
		v.has_bow = bool(vd.get("has_bow", false))
		v.is_healer = bool(vd.get("is_healer", false))
		v.is_guard = bool(vd.get("is_guard", false))
		v.valor_timer = float(vd.get("valor_timer", 0.0))
		v.carried_res = str(vd.get("carried_res", ""))
		v.carried_amt = int(vd.get("carried_amt", 0))
		v.carried_subtype = str(vd.get("carried_subtype", ""))
		v._update_equipment_visuals()
		villagers.append(v)

	for ad in data.get("animals", []):
		var a := WildlifeAnimal.new()
		_units_root.add_child(a)
		a.setup(self, bool(ad.get("is_boar", false)), Vector3(float(ad["x"]), float(ad["y"]), float(ad["z"])))
		a.hp = float(ad.get("hp", a.max_hp))
		animals.append(a)

	for md in data.get("monsters", []):
		var m := MonsterUnit.new()
		_units_root.add_child(m)
		m.setup(self, int(md["m_type"]), Vector3(float(md["x"]), float(md["y"]), float(md["z"])), 1.0)
		m.max_hp = float(md.get("max_hp", m.max_hp))
		m.hp = float(md.get("hp", m.hp))
		m.damage = float(md.get("damage", m.damage))
		m.retreating = bool(md.get("retreating", false))
		monsters.append(m)

	for ld in data.get("monster_lairs", []):
		var lc := Vector2i(int(ld["gx"]), int(ld["gy"]))
		var lair := spawn_monster_lair(lc)
		if lair != null:
			lair.hp = float(ld.get("hp", lair.max_hp))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ESCAPE:
			_cancel_active_tool()
			return
		elif ke.keycode == KEY_F5:
			save_to_slot(1)
			return
		elif ke.keycode == KEY_F9:
			load_from_slot(1)
			return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if tool_mode != "none":
				_cancel_active_tool()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_left_drag_active = mb.pressed
			if mb.pressed:
				_update_hovered_cell(mb.position)
				_handle_primary_click(mb.position)
			else:
				_last_drag_cell = Vector2i(-1, -1)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_update_hovered_cell(mm.position)
		if _left_drag_active and tool_mode != "none" and _hovered_cell != _last_drag_cell:
			if tool_id in ["road", "wall", "gate", "bridge", "order_chop", "order_mine"]:
				_handle_primary_click(mm.position)

func _cancel_active_tool() -> void:
	tool_mode = "none"
	tool_id = ""
	_ghost_root.visible = false
	if ui != null:
		ui.clear_active_tool_highlight()

func _update_hovered_cell(screen_pos: Vector2) -> void:
	var ray := cam_rig.get_mouse_ray(screen_pos)
	var hit := terrain.raycast_ground(ray["origin"], ray["normal"])
	_hovered_cell = terrain.world_to_grid(hit)
	_update_ghost_preview()

func _update_ghost_preview() -> void:
	if tool_mode == "none" or tool_id == "":
		_ghost_root.visible = false
		return
	_ghost_root.visible = true
	var sz := Vector2i.ONE
	var valid := false
	if tool_mode == "build":
		sz = GameData.BUILDINGS[tool_id].get("size", Vector2i.ONE)
		valid = can_place_building(tool_id, _hovered_cell)
	elif tool_mode == "order":
		valid = can_issue_order(tool_id, _hovered_cell)

	var wpos := terrain.grid_to_world(_hovered_cell)
	if sz == Vector2i(2, 2):
		wpos += Vector3(GameData.TILE_SIZE * 0.5, 0.0, GameData.TILE_SIZE * 0.5)
	_ghost_root.global_position = wpos + Vector3(0, 0.09, 0)
	var bm := _ghost_box.mesh as BoxMesh
	bm.size = Vector3(float(sz.x) * GameData.TILE_SIZE * 0.94, 0.16, float(sz.y) * GameData.TILE_SIZE * 0.94)
	_ghost_mat.albedo_color = Color(0.22, 0.95, 0.38, 0.45) if valid else Color(0.98, 0.24, 0.20, 0.45)

func _handle_primary_click(screen_pos: Vector2) -> void:
	_last_drag_cell = _hovered_cell
	if tool_mode == "build":
		if try_place_building(tool_id, _hovered_cell):
			sfx.play("place")
		else:
			sfx.play("click")
	elif tool_mode == "order":
		if try_issue_order(tool_id, _hovered_cell):
			sfx.play("click")
	else:
		_select_entity_near(screen_pos)

func _select_entity_near(screen_pos: Vector2) -> void:
	var ray := cam_rig.get_mouse_ray(screen_pos)
	var hit := terrain.raycast_ground(ray["origin"], ray["normal"])
	var best: Node = null
	var best_d := 2.35

	if merchant_wagon != null and is_instance_valid(merchant_wagon):
		var dm := merchant_wagon.global_position.distance_to(hit)
		if dm < 2.8:
			best_d = dm
			best = merchant_wagon

	for ml in monster_lairs:
		if is_instance_valid(ml) and not ml.is_dying:
			var dl := ml.global_position.distance_to(hit)
			if dl < best_d:
				best_d = dl
				best = ml

	for v in villagers:
		var d := v.global_position.distance_to(hit)
		if d < best_d:
			best_d = d
			best = v
	for m in monsters:
		var d := m.global_position.distance_to(hit)
		if d < best_d:
			best_d = d
			best = m
	for a in animals:
		var d := a.global_position.distance_to(hit)
		if d < best_d:
			best_d = d
			best = a

	if best == null:
		var c := terrain.world_to_grid(hit)
		if terrain.is_valid(c):
			var idx_c := terrain.idx(c)
			if terrain.buildings[idx_c] != null:
				best = terrain.buildings[idx_c]
			elif terrain.prop_types[idx_c] == "shrine" and terrain.prop_nodes[idx_c] != null:
				best = terrain.prop_nodes[idx_c]

	selected_entity = best
	sfx.play("click")
	if ui != null:
		ui.rebuild_inspector_buttons(selected_entity)

func get_selected_inspector_text() -> String:
	if selected_entity == null or not is_instance_valid(selected_entity):
		return ""
	if selected_entity.has_method("get_inspector_text"):
		return str(selected_entity.get_inspector_text())
	if selected_entity.has_meta("shrine_cell"):
		var sc: Vector2i = selected_entity.get_meta("shrine_cell")
		var active: bool = terrain.shrine_activated.get(terrain.idx(sc), false)
		if active:
			var b_names := ", ".join(get_active_blessing_names())
			return "Geweihter Kristallschrein\nStrahlt uralte Runenmacht aus!\nAktive Segen: %s" % b_names
		var next_idx := mini(active_blessings.size(), GameData.BLESSING_META.size() - 1)
		var next_b: Dictionary = GameData.BLESSING_META[next_idx]
		return "Antiker Kristallschrein (Ungeweiht)\nKosten zur Weihe: 6 Stein, 2 Eisenerz\nBelohnung: +2 Runensteine & Segen '%s'\n(%s)" % [
			next_b["name"], next_b["desc"]
		]
	return ""

func is_selected_unactivated_shrine() -> bool:
	if selected_entity != null and is_instance_valid(selected_entity) and selected_entity.has_meta("shrine_cell"):
		var sc: Vector2i = selected_entity.get_meta("shrine_cell")
		return terrain.is_unactivated_shrine(sc)
	return false

func can_place_building(b_type: String, cell: Vector2i) -> bool:
	if not GameData.BUILDINGS.has(b_type):
		return false
	if b_type == "wonder_beacon" and has_completed_building("wonder_beacon"):
		return false
	var meta: Dictionary = GameData.BUILDINGS[b_type]
	if not has_resources(meta.get("cost", {})):
		return false
	var sz: Vector2i = meta.get("size", Vector2i.ONE)
	var needs_water: bool = meta.get("on_water", false)
	var near_water: bool = meta.get("near_water", false)

	for dz in range(sz.y):
		for dx in range(sz.x):
			var c := cell + Vector2i(dx, dz)
			if not terrain.is_valid(c):
				return false
			var i := terrain.idx(c)
			if terrain.buildings[i] != null or terrain.pending_jobs[i] != null:
				return false
			if needs_water:
				if not terrain.is_water(c):
					return false
			else:
				if terrain.is_water(c) or terrain.get_height(c) > 2.15:
					return false
				if terrain.prop_types[i] in ["stone", "ore", "shrine"]:
					return false

	if near_water and not terrain.has_adjacent_water(cell):
		return false
	return true

func try_place_building(b_type: String, cell: Vector2i) -> bool:
	if not can_place_building(b_type, cell):
		return false
	var meta: Dictionary = GameData.BUILDINGS[b_type]
	if not spend_resources(meta.get("cost", {})):
		return false
	var b := _place_building_internal(b_type, cell, false)
	terrain.refresh_meadow_clutter()
	_enqueue_job({
		"type": GameData.JobType.BUILD,
		"cell": cell,
		"target_node": b,
		"label": "Baut " + meta["name"],
		"priority": 10
	}, false)
	return true

func _place_building_internal(b_type: String, cell: Vector2i, instant: bool) -> BuildingEntity:
	var meta: Dictionary = GameData.BUILDINGS[b_type]
	var sz: Vector2i = meta.get("size", Vector2i.ONE)
	for dz in range(sz.y):
		for dx in range(sz.x):
			var c := cell + Vector2i(dx, dz)
			if terrain.prop_types[terrain.idx(c)] == "tree":
				terrain.remove_prop(c)

	var b := BuildingEntity.new()
	_buildings_root.add_child(b)
	var wpos := terrain.grid_to_world(cell)
	if sz == Vector2i(2, 2):
		wpos += Vector3(GameData.TILE_SIZE * 0.5, 0.0, GameData.TILE_SIZE * 0.5)
	if b_type == "bridge":
		wpos.y = 0.02
	b.global_position = wpos
	b.setup(self, b_type, cell, instant)

	for dz in range(sz.y):
		for dx in range(sz.x):
			terrain.buildings[terrain.idx(cell + Vector2i(dx, dz))] = b

	buildings_list.append(b)
	terrain.update_navigation_for_rect(cell, sz)
	refresh_connections_around(cell, sz)
	return b

func refresh_connections_around(origin: Vector2i, sz: Vector2i) -> void:
	for dz in range(-1, sz.y + 1):
		for dx in range(-1, sz.x + 1):
			var c := origin + Vector2i(dx, dz)
			if terrain.is_valid(c):
				var nb = terrain.buildings[terrain.idx(c)]
				if nb != null and is_instance_valid(nb):
					nb.refresh_connections(terrain)

func on_building_completed(b: BuildingEntity) -> void:
	sfx.play("build_done")
	terrain.update_navigation_for_rect(b.grid_pos, b.grid_size)
	if b.b_type == "tavern":
		_auto_assign_first_healer()
	elif b.b_type == "wonder_beacon":
		add_resource("runes", 3)
		_evaluate_settlement_milestones()
		trigger_wonder_siege()
		return
	if b.b_type not in ["road", "wall"]:
		notify("%s fertiggestellt!" % GameData.BUILDINGS[b.b_type]["name"], "b_" + b.b_type)
	_evaluate_settlement_milestones()

func _auto_assign_first_healer() -> void:
	for v in villagers:
		if v.is_healer:
			return
	for v in villagers:
		if not v.has_sword and not v.has_bow:
			v.toggle_healer_role()
			notify("%s dient nun als Kräuterheiler der Siedlung!" % v.villager_name, "role_healer")
			return

func trigger_wonder_siege() -> void:
	if wonder_siege_triggered:
		return
	wonder_siege_triggered = true
	if difficulty == GameData.Difficulty.PEACEFUL:
		wonder_victory = true
		sfx.play("dawn")
		notify("KÖNIGSBURG VOLLENDET! Dein Königs-Leuchtfeuer erstrahlt über dem ganzen Land!", "stat_rank")
		return
	wonder_siege_active = true
	sfx.play("horn")
	notify("KÖNIGS-LEUCHTFEUER ENTFACHT! Halte die finale Großbelagerung zurück!", "b_wonder_beacon")
	spawn_night_monster(env_ctrl.day_number + 3, GameData.MonsterType.BOSS_OGRE)
	spawn_night_monster(env_ctrl.day_number + 3, GameData.MonsterType.BOSS_NECROMANCER)
	for _i in range(4):
		spawn_night_monster(env_ctrl.day_number + 2)

func can_issue_order(order_id: String, cell: Vector2i) -> bool:
	if not terrain.is_valid(cell):
		return false
	var meta: Dictionary = GameData.ORDERS.get(order_id, {})
	if not has_resources(meta.get("cost", {})):
		return false
	var i := terrain.idx(cell)
	match order_id:
		"order_chop":
			return terrain.prop_types[i] == "tree" and terrain.pending_jobs[i] == null
		"order_mine":
			return terrain.prop_types[i] in ["stone", "ore"] and terrain.pending_jobs[i] == null
		"order_hunt":
			return _find_animal_near_cell(cell, 5.5) != null
		"order_fish":
			return (terrain.is_water(cell) or terrain.has_adjacent_water(cell)) and terrain.pending_jobs[i] == null
		"order_shrine":
			var sc := _find_shrine_near_cell(cell, 2)
			return sc.x >= 0 and terrain.pending_jobs[terrain.idx(sc)] == null
		"order_raid":
			return _find_lair_near_cell(cell, 7.0) != null
		"terra_raise", "terra_lower", "terra_flatten":
			return terrain.buildings[i] == null and terrain.pending_jobs[i] == null and terrain.prop_types[i] != "shrine"
		"demolish":
			var b = terrain.buildings[i]
			return b != null and b.b_type != "town_center"
	return false

func try_issue_order(order_id: String, cell: Vector2i) -> bool:
	if not can_issue_order(order_id, cell):
		return false
	var meta: Dictionary = GameData.ORDERS.get(order_id, {})
	if not spend_resources(meta.get("cost", {})):
		return false

	match order_id:
		"order_chop":
			_enqueue_job({"type": GameData.JobType.CHOP_TREE, "cell": cell, "duration": 2.7, "label": "Fällt Holz", "priority": 8}, true)
		"order_mine":
			_enqueue_job({"type": GameData.JobType.MINE_NODE, "cell": cell, "duration": 3.2, "label": "Baut Stein/Erz ab", "priority": 8}, true)
		"order_hunt":
			var ani := _find_animal_near_cell(cell, 5.5)
			if ani == null:
				return false
			ani.set_marked_for_hunt(true)
			_enqueue_job({"type": GameData.JobType.HUNT_ANIMAL, "cell": terrain.world_to_grid(ani.global_position), "target_node": ani, "label": "Jagt " + ani.get_title(), "priority": 8}, false)
		"order_fish":
			var shore := _find_fishing_shore(cell)
			if shore.x < 0:
				return false
			_enqueue_job({"type": GameData.JobType.FISH_SPOT, "cell": shore, "duration": 3.6, "label": "Angelt Fische", "priority": 8}, true)
		"order_shrine":
			var sc := _find_shrine_near_cell(cell, 2)
			if sc.x < 0:
				return false
			_enqueue_job({"type": GameData.JobType.ACTIVATE_SHRINE, "cell": sc, "duration": 3.4, "label": "Weiht Kristallschrein", "priority": 11}, true)
		"order_raid":
			var lair := _find_lair_near_cell(cell, 7.0)
			if lair == null:
				return false
			dispatch_raid_on_lair(lair)
		"terra_raise":
			_enqueue_job({"type": GameData.JobType.TERRA_RAISE, "cell": cell, "duration": 3.0, "label": "Hebt Gelände an", "priority": 9}, true)
		"terra_lower":
			_enqueue_job({"type": GameData.JobType.TERRA_LOWER, "cell": cell, "duration": 3.0, "label": "Hebt Graben aus", "priority": 9}, true)
		"terra_flatten":
			_enqueue_job({"type": GameData.JobType.TERRA_FLATTEN, "cell": cell, "duration": 2.4, "label": "Ebnet Gelände", "priority": 9}, true)
		"demolish":
			var b: BuildingEntity = terrain.buildings[terrain.idx(cell)]
			if b != null and b.b_type != "town_center":
				_enqueue_job({"type": GameData.JobType.DEMOLISH, "cell": b.grid_pos, "target_node": b, "duration": 1.6, "label": "Reißt Bauwerk ab", "priority": 9}, false)
	return true

func dispatch_raid_on_lair(lair: MonsterLair) -> void:
	if lair == null or not is_instance_valid(lair) or lair.is_dying:
		return
	lair.set_raid_marked(true)
	var dispatched := 0
	for v in villagers:
		if (v.has_sword or v.has_bow or v.is_guard) and not v.is_healer:
			v.assign_raid_target(lair)
			dispatched += 1
	if dispatched == 0:
		for v in villagers:
			if not v.is_healer:
				v.assign_raid_target(lair)
				dispatched += 1
				if dispatched >= 2:
					break
	sfx.play("horn")
	notify("Stoßtrupp (%d Kämpfer) stürmt das Monsterlager!" % dispatched, "order_raid")

func _find_shrine_near_cell(cell: Vector2i, max_r: int) -> Vector2i:
	for r in range(max_r + 1):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := cell + Vector2i(dx, dz)
				if terrain.is_unactivated_shrine(c):
					return c
	return Vector2i(-1, -1)

func _find_lair_near_cell(cell: Vector2i, max_dist: float) -> MonsterLair:
	var w := terrain.grid_to_world(cell)
	var best: MonsterLair = null
	var best_d := max_dist
	for ml in monster_lairs:
		if is_instance_valid(ml) and not ml.is_dying:
			var d := ml.global_position.distance_to(w)
			if d < best_d:
				best_d = d
				best = ml
	return best

func complete_shrine_consecration(cell: Vector2i) -> void:
	if not terrain.activate_shrine_at(cell):
		return
	_tag_shrine_props()
	add_resource("runes", 2)
	var b_idx := mini(active_blessings.size(), GameData.BLESSING_META.size() - 1)
	var b_meta: Dictionary = GameData.BLESSING_META[b_idx]
	var bid: String = str(b_meta["id"])
	if bid not in active_blessings:
		active_blessings.append(bid)
	sfx.play("magic_chime")
	spawn_burst_fx("rune", terrain.grid_to_world(cell) + Vector3(0, 1.4, 0))
	notify("Kristallschrein geweiht! Segen '%s' & +2 Runensteine erhalten!" % b_meta["name"], "res_runes")
	if ui != null:
		ui.rebuild_inspector_buttons(selected_entity)

func has_blessing(blessing_id: String) -> bool:
	return blessing_id in active_blessings

func get_active_blessing_names() -> Array[String]:
	var out: Array[String] = []
	for bm in GameData.BLESSING_META:
		if str(bm["id"]) in active_blessings:
			out.append(str(bm["name"]))
	return out

func has_tech(tech_id: String) -> bool:
	return researched_techs.get(tech_id, false)

func try_research_tech(tech_id: String) -> bool:
	if has_tech(tech_id) or not GameData.TECH_META.has(tech_id):
		return false
	var tmeta: Dictionary = GameData.TECH_META[tech_id]
	if not spend_resources(tmeta["cost"]):
		notify("Nicht genügend Runensteine/Rohstoffe für %s!" % tmeta["name"], "b_academy")
		return false
	researched_techs[tech_id] = true
	if tech_id == "masonry":
		for b in buildings_list:
			if is_instance_valid(b):
				b.refresh_tech_bonuses()
	sfx.play("magic_chime")
	var acad := find_building_of_types(["academy"], Vector3.ZERO)
	if acad != null:
		spawn_burst_fx("rune", acad.global_position + Vector3(0, 2.2, 0))
	notify("Technologie erforscht: %s!" % tmeta["name"], str(tmeta["icon"]))
	if ui != null:
		ui.rebuild_inspector_buttons(selected_entity)
	return true

func _find_fishing_shore(cell: Vector2i) -> Vector2i:
	if terrain.is_tile_walkable(cell) and terrain.has_adjacent_water(cell):
		return cell
	for r in range(1, 4):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := cell + Vector2i(dx, dz)
				if terrain.is_tile_walkable(c) and terrain.has_adjacent_water(c):
					return c
	return Vector2i(-1, -1)

func _find_animal_near_cell(cell: Vector2i, max_dist: float) -> WildlifeAnimal:
	var w := terrain.grid_to_world(cell)
	var best: WildlifeAnimal = null
	var best_d := max_dist
	for a in animals:
		if not a.marked_for_hunt:
			var d := a.global_position.distance_to(w)
			if d < best_d:
				best_d = d
				best = a
	return best

func _enqueue_job(job: Dictionary, place_marker: bool) -> void:
	job["id"] = _next_job_id
	_next_job_id += 1
	job["assigned"] = false
	var c: Vector2i = job["cell"]
	if place_marker and terrain.is_valid(c):
		var marker := MeshFactory.create_job_marker(job["type"])
		_fx_root.add_child(marker)
		marker.global_position = terrain.grid_to_world(c)
		job["marker"] = marker
		terrain.pending_jobs[terrain.idx(c)] = job
	job_queue.append(job)

func try_upgrade_building(b: BuildingEntity) -> bool:
	if b == null or not is_instance_valid(b) or not b.is_built or b.is_upgrading:
		return false
	if b.level >= GameData.MAX_BUILDING_LEVEL:
		return false
	var next_lv := b.level + 1
	var cost := GameData.get_upgrade_cost(b.b_type, next_lv)
	if not spend_resources(cost):
		notify("Nicht genügend Rohstoffe für Stufe %d!" % next_lv, "btn_upgrade")
		return false
	b.start_upgrade()
	_enqueue_job({
		"type": GameData.JobType.UPGRADE,
		"cell": b.grid_pos,
		"target_node": b,
		"label": "Wertet %s auf Stufe %d auf" % [GameData.BUILDINGS[b.b_type]["name"], next_lv],
		"priority": 11
	}, false)
	if ui != null and selected_entity == b:
		ui.rebuild_inspector_buttons(b)
	return true

func get_settlement_center_world() -> Vector3:
	var tc := find_building_of_types(["town_center"], Vector3.ZERO)
	if tc != null:
		return tc.global_position
	return Vector3.ZERO

func get_villager_rally_cell(vid: int, prefer_wall: bool = false) -> Vector2i:
	if prefer_wall:
		var wall_spots: Array[Vector2i] = []
		var tc_pos := get_settlement_center_world()
		for b in buildings_list:
			if is_instance_valid(b) and b.is_built and b.b_type in ["wall", "watchtower", "gate"]:
				var inward := (tc_pos - b.global_position).normalized()
				var step := Vector2i(int(round(inward.x)), int(round(inward.z)))
				var stand_c := b.grid_pos + step
				if terrain.is_tile_walkable(stand_c):
					wall_spots.append(stand_c)
		if not wall_spots.is_empty():
			return wall_spots[posmod(vid, wall_spots.size())]

	var center := Vector2i(27, 28)
	var tc := find_building_of_types(["town_center"], Vector3.ZERO)
	if tc != null:
		center = tc.grid_pos + Vector2i(0, 2)
	var offsets := [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(2, 0),
		Vector2i(-2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1),
		Vector2i(0, -3), Vector2i(1, -3), Vector2i(-1, -3), Vector2i(2, -1)
	]
	var candidate: Vector2i = center + offsets[posmod(vid, offsets.size())]
	if terrain.is_tile_walkable(candidate):
		return candidate
	return center

func request_job_for_villager(v: VillagerUnit) -> Variant:
	if env_ctrl.is_night:
		return null

	var best_idx := -1
	var best_score := -1e9
	for i in range(job_queue.size()):
		var j: Dictionary = job_queue[i]
		if j.get("assigned", false):
			continue
		var c: Vector2i = j["cell"]
		var dist := v.global_position.distance_to(terrain.grid_to_world(c))
		var prio: float = float(j.get("priority", 5))
		var score := prio * 15.0 - dist
		if score > best_score:
			best_score = score
			best_idx = i

	if best_idx >= 0:
		job_queue[best_idx]["assigned"] = true
		return job_queue[best_idx]

	return _generate_dynamic_economy_job(v)

func _generate_dynamic_economy_job(_v: VillagerUnit) -> Variant:
	if not env_ctrl.is_night:
		for b in buildings_list:
			if b.is_built and b.hp < b.max_hp * 0.92 and b.active_workers == 0:
				b.active_workers = 1
				return {"id": -1, "type": GameData.JobType.BUILD, "cell": b.grid_pos, "target_node": b, "label": "Repariert " + GameData.BUILDINGS[b.b_type]["name"]}

	for b in buildings_list:
		if b.is_built and b.ready_to_harvest and b.active_workers == 0:
			b.active_workers = 1
			return {"id": -1, "type": GameData.JobType.WORK_BUILDING, "cell": b.grid_pos, "target_node": b, "duration": 2.4, "label": "Erntet " + ("Gemüse" if b.b_type == "veg_garden" else "Getreide")}

	# Multi-stage Bakery & Windmill production chain!
	for b in buildings_list:
		if b.is_built and b.b_type == "bakery" and b.auto_craft_swords and b.active_workers == 0:
			if resources.get("flour", 0) >= 1 and resources.get("food", 0) < get_storage_capacity():
				b.active_workers = 1
				return {"id": -1, "type": GameData.JobType.WORK_BUILDING, "cell": b.grid_pos, "target_node": b, "duration": 2.8, "label": "Backt Brot"}

	for b in buildings_list:
		if b.is_built and b.b_type == "windmill" and b.auto_craft_swords and b.active_workers == 0:
			if (food_stats.get("grain", 0) >= 3 or resources.get("food", 0) >= 10) and resources.get("flour", 0) < 18:
				b.active_workers = 1
				return {"id": -1, "type": GameData.JobType.WORK_BUILDING, "cell": b.grid_pos, "target_node": b, "duration": 2.8, "label": "Mahlt Mehl"}

	for b in buildings_list:
		if b.is_built and b.b_type == "smithy" and b.auto_craft_swords and b.active_workers == 0:
			if resources.get("ore", 0) >= 2 and resources.get("wood", 0) >= 1 and resources.get("swords", 0) < villagers.size() + 4:
				b.active_workers = 1
				return {"id": -1, "type": GameData.JobType.WORK_BUILDING, "cell": b.grid_pos, "target_node": b, "duration": 3.2, "label": "Schmiedet Schwert"}

	for b in buildings_list:
		if b.is_built and b.b_type == "bowyer" and b.auto_craft_swords and b.active_workers == 0:
			if resources.get("wood", 0) >= 2 and resources.get("ore", 0) >= 1 and resources.get("bows", 0) < villagers.size() + 3:
				b.active_workers = 1
				return {"id": -1, "type": GameData.JobType.WORK_BUILDING, "cell": b.grid_pos, "target_node": b, "duration": 3.0, "label": "Fertigt Kriegsbogen"}

	for b in buildings_list:
		if b.is_built and b.b_type == "academy" and b.active_workers == 0:
			if resources.get("stone", 0) >= 6 and resources.get("ore", 0) >= 2 and resources.get("runes", 0) < 12:
				b.active_workers = 1
				return {"id": -1, "type": GameData.JobType.WORK_BUILDING, "cell": b.grid_pos, "target_node": b, "duration": 3.5, "label": "Läutert Runen"}

	var candidates: Array[BuildingEntity] = []
	for b in buildings_list:
		if not b.is_built or b.active_workers > 0:
			continue
		if b.b_type in ["mine", "fisher_dock", "lumber_hut", "hunter_hut"]:
			candidates.append(b)
		elif b.b_type == "well" and resources.get("water", 0) < 55:
			candidates.append(b)

	if not candidates.is_empty():
		var chosen: BuildingEntity = candidates[randi() % candidates.size()]
		if chosen.b_type == "hunter_hut" and not animals.is_empty():
			var prey: WildlifeAnimal = animals[randi() % animals.size()]
			if not prey.marked_for_hunt:
				prey.set_marked_for_hunt(true)
				return {"id": -1, "type": GameData.JobType.HUNT_ANIMAL, "cell": terrain.world_to_grid(prey.global_position), "target_node": prey, "label": "Jagt " + prey.get_title()}
		chosen.active_workers = 1
		return {"id": -1, "type": GameData.JobType.WORK_BUILDING, "cell": chosen.grid_pos, "target_node": chosen, "duration": 3.4, "label": "Arbeitet in " + GameData.BUILDINGS[chosen.b_type]["name"]}

	return null

func complete_job(job: Dictionary) -> void:
	var tb = job.get("target_node", null)
	if tb is BuildingEntity and is_instance_valid(tb):
		tb.active_workers = maxi(0, tb.active_workers - 1)
	if job.has("marker") and is_instance_valid(job["marker"]):
		job["marker"].queue_free()
	var c: Vector2i = job.get("cell", Vector2i(-1, -1))
	if terrain.is_valid(c) and terrain.pending_jobs[terrain.idx(c)] == job:
		terrain.pending_jobs[terrain.idx(c)] = null
	job_queue.erase(job)

func cancel_villager_job(job: Dictionary, requeue: bool) -> void:
	var tb = job.get("target_node", null)
	if tb is BuildingEntity and is_instance_valid(tb):
		tb.active_workers = maxi(0, tb.active_workers - 1)
	if int(job.get("id", -1)) < 0:
		if tb is WildlifeAnimal and is_instance_valid(tb):
			tb.set_marked_for_hunt(false)
		return
	if requeue:
		job["assigned"] = false
	else:
		complete_job(job)

func get_open_job_count() -> int:
	return job_queue.size()

func _process(delta: float) -> void:
	env_ctrl.update_cycle(delta, cam_rig.global_position)
	var in_battle := (monsters.size() > 0) or env_ctrl.is_blood_moon or wonder_siege_active
	sfx.update_environment_audio(delta, env_ctrl.is_night, env_ctrl.current_weather, in_battle)
	_update_night_lights()

	for b in buildings_list:
		if is_instance_valid(b):
			b.tick_building(delta, env_ctrl.is_night, env_ctrl, terrain)

	for i in range(villagers.size() - 1, -1, -1):
		if is_instance_valid(villagers[i]):
			villagers[i].tick_villager(delta, terrain, env_ctrl.is_night, env_ctrl.current_weather)

	for i in range(animals.size() - 1, -1, -1):
		if is_instance_valid(animals[i]):
			animals[i].tick_animal(delta, terrain)

	for ch in _units_root.get_children():
		if ch is MonsterUnit and is_instance_valid(ch):
			(ch as MonsterUnit).tick_monster(delta, terrain)

	if merchant_wagon != null and is_instance_valid(merchant_wagon):
		if merchant_wagon.tick_merchant(delta) or env_ctrl.is_night:
			if selected_entity == merchant_wagon:
				selected_entity = null
			merchant_wagon.queue_free()
			merchant_wagon = null
			notify("Der fahrende Händler ist weitergezogen.", "ev_merchant")

	if refugee_offer_active:
		_refugee_timer -= delta
		if _refugee_timer <= 0.0:
			refugee_offer_active = false

	_tick_projectiles(delta)
	_tick_transient_fx(delta)
	_tick_settlement_growth_and_nature(delta)
	_tick_winter_heating_and_events(delta)
	_tick_night_wave_spawner(delta)
	_check_wonder_siege_completion()
	_update_selection_ring()

	if ui != null:
		ui.update_hud(delta)

func _check_wonder_siege_completion() -> void:
	if wonder_siege_active and monsters.is_empty() and _wave_remaining <= 0:
		wonder_siege_active = false
		wonder_victory = true
		sfx.play("dawn")
		var center := get_settlement_center_world()
		for ox in [-2.0, 0.0, 2.0]:
			spawn_burst_fx("gold", center + Vector3(ox, 2.6, 0.0))
		notify("TRIUMPH! Die Großbelagerung wurde abgewehrt – Deine Königsburg herrscht über das Tal!", "stat_rank")

func _tick_winter_heating_and_events(delta: float) -> void:
	if env_ctrl.current_season == GameData.Season.WINTER:
		_winter_heat_timer -= delta
		if _winter_heat_timer <= 0.0:
			_winter_heat_timer = 16.0
			var house_cnt := 1
			for b in buildings_list:
				if is_instance_valid(b) and b.is_built and b.b_type == "house":
					house_cnt += 1
			var wood_need := maxi(1, int(ceil(float(house_cnt) * (0.45 if has_tech("agronomy") else 0.75))))
			if resources.get("wood", 0) >= wood_need:
				resources["wood"] -= wood_need
				is_winter_unheated = false
			else:
				resources["wood"] = 0
				is_winter_unheated = true
				notify("Winterkälte! Kein Brennholz mehr für die Wohnhäuser!", "season_winter")
	else:
		is_winter_unheated = false

	if not env_ctrl.is_night:
		_event_timer -= delta
		if _event_timer <= 0.0:
			_event_timer = randf_range(52.0, 78.0)
			var roll := randf()
			if roll < 0.42 and merchant_wagon == null:
				spawn_merchant_caravan()
			elif roll < 0.72 and not refugee_offer_active:
				trigger_refugee_event()
			elif difficulty != GameData.Difficulty.PEACEFUL and monster_lairs.size() < 2:
				var lair := spawn_monster_lair()
				if lair != null:
					notify("Neues Monsterlager am Kartenrand entdeckt! Stürme es am Tag für Runen-Beute!", "order_raid")

func _evaluate_settlement_milestones() -> void:
	var pop := villagers.size()
	var built_cnt := 0
	var upgraded_cnt := 0
	for b in buildings_list:
		if is_instance_valid(b) and b.is_built:
			built_cnt += 1
			if b.level >= 2:
				upgraded_cnt += 1

	var new_rank := milestone_rank
	if has_completed_building("wonder_beacon"):
		new_rank = 3
	elif pop >= 8 and upgraded_cnt >= 3:
		new_rank = maxi(new_rank, 2)
	elif pop >= 6 and built_cnt >= 8:
		new_rank = maxi(new_rank, 1)

	if new_rank > milestone_rank:
		milestone_rank = new_rank
		sfx.play("dawn")
		add_resource("runes", 1)
		notify("Meilenstein erreicht: Deine Siedlung ist nun '%s' (+1 Runenstein)!" % GameData.MILESTONE_NAMES[milestone_rank], "stat_rank")

func _update_night_lights() -> void:
	var target_e := 1.85 if env_ctrl.is_night else 0.15
	for l in get_tree().get_nodes_in_group("night_lights"):
		if l is OmniLight3D:
			l.light_energy = lerpf(l.light_energy, target_e, 0.08)

func spawn_burst_fx(kind: String, world_pos: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := MeshFactory.create_burst_particles(kind)
	_fx_root.add_child(p)
	p.global_position = world_pos
	p.emitting = true
	transient_fx.append({"node": p, "kind": "particles", "ttl": 0.9})

func spawn_falling_tree_fx(cell: Vector2i) -> void:
	sfx.play_at("tree_fall", terrain.grid_to_world(cell), cam_rig.global_position, 0.08)
	spawn_burst_fx("wood", terrain.grid_to_world(cell) + Vector3(0, 0.6, 0))
	if DisplayServer.get_name() == "headless":
		return
	var falling := MeshFactory.create_tree(cell.x + cell.y)
	_fx_root.add_child(falling)
	falling.global_position = terrain.grid_to_world(cell)
	transient_fx.append({"node": falling, "kind": "tree_fall", "ttl": 0.75, "max_ttl": 0.75})

func _tick_transient_fx(delta: float) -> void:
	for i in range(transient_fx.size() - 1, -1, -1):
		var item: Dictionary = transient_fx[i]
		var n: Node3D = item["node"]
		if not is_instance_valid(n):
			transient_fx.remove_at(i)
			continue
		item["ttl"] = float(item["ttl"]) - delta
		if str(item["kind"]) == "tree_fall":
			var prog := 1.0 - clampf(float(item["ttl"]) / float(item["max_ttl"]), 0.0, 1.0)
			n.rotation_degrees.z = pow(prog, 1.7) * 88.0
		if float(item["ttl"]) <= 0.0:
			n.queue_free()
			transient_fx.remove_at(i)

func _tick_settlement_growth_and_nature(delta: float) -> void:
	var pop := villagers.size()
	var beds := get_housing_capacity()
	if pop == 0:
		settlement_happiness = 0.0
		reproduction_progress = 0.0
		return

	var avg_v := 0.0
	for v in villagers:
		avg_v += v.get_happiness()
	avg_v /= float(pop)

	var housing_mod := 10.0 if beds > pop else -18.0
	var building_aura := 0.0
	for b in buildings_list:
		if is_instance_valid(b):
			building_aura += b.get_happiness_aura()
	var food_variety := 0
	for k in food_stats.keys():
		if food_stats[k] > 0:
			food_variety += 1
	var bread_bonus := 6.0 if food_stats.get("bread", 0) > 0 else 0.0
	var cold_mod := -14.0 if is_winter_unheated else 0.0
	var food_mod := float(food_variety) * 3.0 + bread_bonus if resources["food"] >= pop * 2 else -15.0
	settlement_happiness = clampf(avg_v + housing_mod + food_mod + building_aura + cold_mod, 0.0, 100.0)

	if settlement_happiness >= 68.0 and beds > pop and resources["food"] >= 12 and resources["water"] >= 8 and not env_ctrl.is_night:
		reproduction_progress += delta * 3.6
		if reproduction_progress >= 100.0:
			reproduction_progress = 0.0
			spend_resources({"food": 6, "water": 4})
			var home := find_building_of_types(["house", "town_center"], Vector3.ZERO)
			var sp := home.global_position + Vector3(0.8, 0.0, 1.2) if home != null else Vector3.ZERO
			var baby := spawn_villager(sp)
			spawn_burst_fx("heart", sp + Vector3(0, 1.2, 0))
			sfx.play("birth")
			notify("Zuwachs! %s wurde in der Siedlung geboren!" % baby.villager_name, "stat_pop")
			_evaluate_settlement_milestones()
	else:
		reproduction_progress = maxf(0.0, reproduction_progress - delta * 0.5)

	_nature_timer -= delta
	if _nature_timer <= 0.0:
		_nature_timer = 9.0
		terrain.try_regrow_tree()
		if animals.size() < 10:
			_spawn_random_wildlife()

func _on_season_changed(new_season: int) -> void:
	terrain.apply_season_visuals(new_season)
	var s_icons := {
		GameData.Season.SPRING: "season_spring",
		GameData.Season.SUMMER: "season_summer",
		GameData.Season.AUTUMN: "season_autumn",
		GameData.Season.WINTER: "season_winter"
	}
	var msg := "Jahreszeit gewechselt: %s!" % GameData.SEASON_NAMES[new_season]
	if new_season == GameData.Season.WINTER:
		msg = "Der Winter bricht herein! Felder ruhen – Häuser heizen mit Brennholz."
	elif new_season == GameData.Season.AUTUMN:
		msg = "Goldener Herbst! Sammle Vorräte & Brennholz für den Winter."
	notify(msg, s_icons.get(new_season, "season_spring"))

func _on_dusk_warning(day_num: int) -> void:
	sfx.play("wolf_howl", 0.06, -11.0)
	if env_ctrl.is_blood_moon_day(day_num) and difficulty != GameData.Difficulty.PEACEFUL:
		notify("WARNUNG (Tag %d): Ein BLUTMOND steigt heute Nacht auf! Rüste alle Verteidiger!" % day_num, "time_blood_moon")
	else:
		notify("Abenddämmerung (Tag %d) – Wolfsgeheul kündet die Nacht an!" % day_num, "time_night")

func _on_night_started(day_num: int) -> void:
	if difficulty == GameData.Difficulty.PEACEFUL:
		env_ctrl.is_blood_moon = false
		_wave_remaining = 0
		notify("Friedliche Nacht %d bricht an." % day_num, "time_night")
		return

	sfx.play("horn")
	var lair_bonus := monster_lairs.size() * 2
	var diff_mult := 1.35 if difficulty == GameData.Difficulty.SIEGE else 1.0
	var base_cnt := int(round(float(5 + day_num * 3 + lair_bonus + _bonus_next_wave) * diff_mult))
	_bonus_next_wave = 0
	_wave_remaining = mini(base_cnt, 30)
	_wave_spawn_timer = 1.0
	_blood_moon_boss_pending = env_ctrl.is_blood_moon

	for v in villagers:
		if is_instance_valid(v):
			v.on_nightfall_rally(terrain)

	if env_ctrl.is_blood_moon:
		notify("BLUTMOND-NACHT %d! Ein mächtiger Boss & %d Kreaturen greifen an!" % [day_num, _wave_remaining], "time_blood_moon")
	else:
		notify("Nacht %d: Alle Siedler sammeln sich zur Verteidigung! (%d Angreifer)" % [day_num, _wave_remaining], "btn_alarm")

func _on_dawn_started(day_num: int) -> void:
	sfx.play("dawn")
	_wave_remaining = 0
	_blood_moon_boss_pending = false
	defense_alarm = false
	for m in monsters:
		if is_instance_valid(m):
			m.trigger_dawn_retreat()
	for v in villagers:
		if is_instance_valid(v):
			v.on_daybreak_resume()
	notify("Tagesanbruch (Tag %d)! Monster weichen zurück – Siedler nehmen Aufträge wieder auf!" % day_num, "time_day")

func _on_weather_changed(new_w: int) -> void:
	var w_icons := {
		GameData.Weather.SUNNY: "weather_sunny",
		GameData.Weather.RAIN: "weather_rain",
		GameData.Weather.FOG: "weather_fog",
		GameData.Weather.STORM: "weather_storm"
	}
	notify("Wetter: %s" % GameData.WEATHER_NAMES[new_w], w_icons.get(new_w, "weather_sunny"))

func _tick_night_wave_spawner(delta: float) -> void:
	if not env_ctrl.is_night or (_wave_remaining <= 0 and not _blood_moon_boss_pending):
		return
	_wave_spawn_timer -= delta
	if _wave_spawn_timer <= 0.0:
		_wave_spawn_timer = randf_range(2.1, 3.6)
		if _blood_moon_boss_pending:
			_blood_moon_boss_pending = false
			var bosses: Array[int] = [
				GameData.MonsterType.BOSS_OGRE,
				GameData.MonsterType.BOSS_NECROMANCER,
				GameData.MonsterType.BOSS_ALPHA_WOLF
			]
			var b_type: int = bosses[(maxi(1, env_ctrl.day_number) / 5) % bosses.size()]
			spawn_night_monster(env_ctrl.day_number, b_type)
			sfx.play("wolf_howl", 0.05, -9.0)
		var batch := mini(_wave_remaining, 2 if env_ctrl.day_number >= 2 else 1)
		for _b in range(batch):
			_wave_remaining -= 1
			spawn_night_monster(env_ctrl.day_number)

func spawn_night_monster(day_num: int, forced_type: int = -1) -> MonsterUnit:
	var chosen_type := forced_type
	if chosen_type < 0:
		var pool: Array[int] = [
			GameData.MonsterType.WOLF,
			GameData.MonsterType.ZOMBIE,
			GameData.MonsterType.SKELETON,
			GameData.MonsterType.GOBLIN_ARCHER
		]
		if day_num >= 2:
			pool.append(GameData.MonsterType.RAIDER)
			pool.append(GameData.MonsterType.GARGOYLE)
		if day_num >= 3 or difficulty == GameData.Difficulty.SIEGE:
			pool.append(GameData.MonsterType.SIEGE_TROLL)
		chosen_type = pool[randi() % pool.size()]

	var spawn_cell := Vector2i(4, 28)
	for _i in range(30):
		var edge := randi() % 4
		var c := Vector2i.ZERO
		match edge:
			0: c = Vector2i(randi_range(3, TerrainMap.MAP_SIZE - 4), 3)
			1: c = Vector2i(randi_range(3, TerrainMap.MAP_SIZE - 4), TerrainMap.MAP_SIZE - 4)
			2: c = Vector2i(3, randi_range(3, TerrainMap.MAP_SIZE - 4))
			3: c = Vector2i(TerrainMap.MAP_SIZE - 4, randi_range(3, TerrainMap.MAP_SIZE - 4))
		if terrain.is_tile_walkable(c) and not terrain.is_water(c):
			spawn_cell = c
			break

	var m := MonsterUnit.new()
	_units_root.add_child(m)
	var diff_s := 1.18 if difficulty == GameData.Difficulty.SIEGE else 1.0
	var scale_f := (1.0 + float(maxi(0, day_num - 1)) * 0.09) * diff_s
	m.setup(self, chosen_type, terrain.grid_to_world(spawn_cell), scale_f)
	monsters.append(m)
	return m

func summon_minion_near(pos: Vector3, m_type: int) -> MonsterUnit:
	var c := terrain._nearest_walkable_cell(terrain.world_to_grid(pos + Vector3(1.5, 0, 1.5)), 3)
	var spawn_w := terrain.grid_to_world(c) if c.x >= 0 else pos
	var m := MonsterUnit.new()
	_units_root.add_child(m)
	m.setup(self, m_type, spawn_w, 1.0)
	monsters.append(m)
	return m

func on_boss_defeated(boss: MonsterUnit) -> void:
	add_resource("runes", 3)
	sfx.play("dawn")
	notify("%s besiegt! Beute: +3 Runensteine!" % boss.get_title(), "res_runes")

func is_alpha_wolf_nearby(pos: Vector3, radius: float) -> bool:
	var r2 := radius * radius
	for m in monsters:
		if is_instance_valid(m) and not m.is_dying and m.m_type == GameData.MonsterType.BOSS_ALPHA_WOLF:
			if m.global_position.distance_squared_to(pos) <= r2:
				return true
	return false

func spawn_arrow_projectile(from_pos: Vector3, target: Node3D, dmg: float, from_player: bool = true, is_magic: bool = false) -> void:
	sfx.play_at("magic_chime" if (is_magic and not from_player) else "arrow", from_pos, cam_rig.global_position, 0.1)
	var mesh_i := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.08, 0.08, 0.64) if is_magic else Vector3(0.06, 0.06, 0.62)
	mesh_i.mesh = bm
	var mat_key := "arrow_glow"
	var col := Color(1.0, 0.85, 0.35)
	if from_player and is_magic:
		mat_key = "arrow_rune"
		col = Color(0.32, 0.95, 1.0)
	elif not from_player:
		mat_key = "arrow_necro" if is_magic else "arrow_goblin"
		col = Color(0.78, 0.25, 1.0) if is_magic else Color(1.0, 0.24, 0.18)
	mesh_i.material_override = MeshFactory.get_mat(mat_key, col, 0.25, 0.0, col, 2.5)
	_fx_root.add_child(mesh_i)
	mesh_i.global_position = from_pos
	var dist := maxf(1.0, from_pos.distance_to(target.global_position))
	projectiles.append({
		"node": mesh_i,
		"start": from_pos,
		"target": target,
		"dmg": dmg,
		"from_player": from_player,
		"is_magic": is_magic,
		"t": 0.0,
		"dur": clampf(dist / 22.0, 0.18, 0.85)
	})

func _tick_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var node: MeshInstance3D = p["node"]
		var target: Node3D = p["target"]
		var target_dead := (target == null or not is_instance_valid(target))
		if not target_dead and target is MonsterUnit and (target as MonsterUnit).is_dying:
			target_dead = true
		if not target_dead and target is MonsterLair and (target as MonsterLair).is_dying:
			target_dead = true
		if target_dead:
			node.queue_free()
			projectiles.remove_at(i)
			continue
		p["t"] = float(p["t"]) + delta / float(p["dur"])
		var prog := clampf(float(p["t"]), 0.0, 1.0)
		var start_p: Vector3 = p["start"]
		var y_off := 1.55 if (target is MonsterUnit and (target as MonsterUnit).is_flying) else 0.68
		var end_p := target.global_position + Vector3(0, y_off, 0)
		var pos_now := start_p.lerp(end_p, prog) + Vector3(0, sin(prog * PI) * 1.85, 0)
		var prev_pos := node.global_position
		node.global_position = pos_now
		if pos_now.distance_squared_to(prev_pos) > 0.0004:
			node.look_at(pos_now + (pos_now - prev_pos).normalized(), Vector3.UP)
		if prog >= 1.0:
			if target.has_method("take_damage"):
				target.take_damage(float(p["dmg"]))
			if bool(p["from_player"]) and bool(p["is_magic"]) and target is MonsterUnit:
				(target as MonsterUnit).apply_slow(3.5)
				spawn_burst_fx("rune", end_p)
			else:
				spawn_burst_fx("sparks" if bool(p["from_player"]) else "combat", end_p)
			sfx.play_at("hit", end_p, cam_rig.global_position, 0.12)
			node.queue_free()
			projectiles.remove_at(i)

func _update_selection_ring() -> void:
	if selected_entity != null and is_instance_valid(selected_entity) and selected_entity is Node3D:
		_selection_ring.visible = true
		_selection_ring.global_position = (selected_entity as Node3D).global_position + Vector3(0, 0.06, 0)
	else:
		_selection_ring.visible = false
		selected_entity = null

func has_resources(cost: Dictionary) -> bool:
	for k in cost.keys():
		if resources.get(k, 0) < int(cost[k]):
			return false
	return true

func spend_resources(cost: Dictionary) -> bool:
	if not has_resources(cost):
		return false
	for k in cost.keys():
		resources[k] = maxi(0, resources.get(k, 0) - int(cost[k]))
	return true

func add_resource(res: String, amount: int, subtype: String = "") -> void:
	var cap := get_storage_capacity()
	if res in ["swords", "bows", "runes", "flour"]:
		resources[res] = resources.get(res, 0) + amount
	else:
		resources[res] = mini(cap, resources.get(res, 0) + amount)
	if res == "food" and subtype != "" and food_stats.has(subtype):
		food_stats[subtype] += amount

func consume_grain_for_mill(amount: int) -> bool:
	if food_stats.get("grain", 0) >= amount and resources.get("food", 0) >= amount:
		food_stats["grain"] -= amount
		resources["food"] -= amount
		return true
	elif resources.get("food", 0) >= amount + 4:
		resources["food"] -= amount
		return true
	return false

func should_next_villager_equip_bow() -> bool:
	var swords_eq := 0
	var bows_eq := 0
	for v in villagers:
		if v.has_sword:
			swords_eq += 1
		elif v.has_bow:
			bows_eq += 1
	return bows_eq * 2 <= swords_eq

func claim_sword_for_villager() -> bool:
	if resources.get("swords", 0) > 0:
		resources["swords"] -= 1
		return true
	return false

func claim_bow_for_villager() -> bool:
	if resources.get("bows", 0) > 0:
		resources["bows"] -= 1
		return true
	return false

func consume_meal_for_villager() -> String:
	var eaten_kind := "grain"
	if resources.get("food", 0) > 0:
		resources["food"] -= 1
		for k in ["bread", "meat", "fish", "veggies", "grain"]:
			if food_stats.get(k, 0) > 0:
				food_stats[k] -= 1
				eaten_kind = k
				break
	if resources.get("water", 0) > 0:
		resources["water"] -= 1
	return eaten_kind

func get_housing_capacity() -> int:
	var total := 0
	for b in buildings_list:
		if is_instance_valid(b):
			total += b.get_housing_slots()
	return total

func get_storage_capacity() -> int:
	var total := 60
	for b in buildings_list:
		if is_instance_valid(b):
			total += b.get_storage_bonus()
	return total

func get_highest_building_level(b_type: String) -> int:
	var best := 0
	for b in buildings_list:
		if is_instance_valid(b) and b.is_built and b.b_type == b_type:
			best = maxi(best, b.level)
	return best

func has_completed_building(b_type: String) -> bool:
	for b in buildings_list:
		if is_instance_valid(b) and b.is_built and b.b_type == b_type:
			return true
	return false

func find_building_of_types(types: Array, near_pos: Vector3) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d := 1e9
	for b in buildings_list:
		if is_instance_valid(b) and b.is_built and b.b_type in types:
			var d := b.global_position.distance_squared_to(near_pos)
			if d < best_d:
				best_d = d
				best = b
	return best

func find_nearest_fortification(near_pos: Vector3, max_dist: float) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d := max_dist
	for b in buildings_list:
		if is_instance_valid(b) and b.b_type in ["gate", "wall", "watchtower"]:
			var d := b.global_position.distance_to(near_pos)
			if d < best_d:
				best_d = d
				best = b
	return best

func find_nearest_building(near_pos: Vector3) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d := 1e9
	for b in buildings_list:
		if not is_instance_valid(b) or b.b_type in ["road", "bridge"]:
			continue
		var d := b.global_position.distance_squared_to(near_pos)
		if d < best_d:
			best_d = d
			best = b
	return best

func find_nearest_monster(near_pos: Vector3, max_dist: float) -> MonsterUnit:
	var best: MonsterUnit = null
	var best_d := max_dist
	for m in monsters:
		if is_instance_valid(m) and not m.retreating and not m.is_dying:
			var d := m.global_position.distance_to(near_pos)
			if d < best_d:
				best_d = d
				best = m
	return best

func find_nearest_villager(near_pos: Vector3, max_dist: float) -> VillagerUnit:
	var best: VillagerUnit = null
	var best_d := max_dist
	for v in villagers:
		if is_instance_valid(v):
			var d := v.global_position.distance_to(near_pos)
			if d < best_d:
				best_d = d
				best = v
	return best

func find_injured_villager_near(near_pos: Vector3, max_dist: float) -> VillagerUnit:
	var best: VillagerUnit = null
	var lowest_ratio := 0.92
	for v in villagers:
		if is_instance_valid(v) and global_position_dist(v.global_position, near_pos) <= max_dist:
			var r := v.hp / maxf(1.0, v.max_hp)
			if r < lowest_ratio:
				lowest_ratio = r
				best = v
	return best

func global_position_dist(a: Vector3, b: Vector3) -> float:
	return a.distance_to(b)

func destroy_building(b: BuildingEntity) -> void:
	if not is_instance_valid(b):
		return
	if b.b_type == "town_center":
		b.hp = b.max_hp * 0.25
		return
	spawn_burst_fx("wood", b.global_position + Vector3(0, 0.6, 0))
	notify("%s wurde zerstört!" % GameData.BUILDINGS[b.b_type]["name"], "o_demolish")
	_remove_building_refs(b)

func demolish_building_now(b: BuildingEntity) -> void:
	if not is_instance_valid(b) or b.b_type == "town_center":
		return
	var cost: Dictionary = GameData.BUILDINGS[b.b_type].get("cost", {})
	for k in cost.keys():
		add_resource(k, maxi(1, int(cost[k]) / 2))
	sfx.play("place")
	_remove_building_refs(b)

func _remove_building_refs(b: BuildingEntity) -> void:
	for dz in range(b.grid_size.y):
		for dx in range(b.grid_size.x):
			var c := b.grid_pos + Vector2i(dx, dz)
			if terrain.is_valid(c) and terrain.buildings[terrain.idx(c)] == b:
				terrain.buildings[terrain.idx(c)] = null
	terrain.update_navigation_for_rect(b.grid_pos, b.grid_size)
	refresh_connections_around(b.grid_pos, b.grid_size)
	terrain.refresh_meadow_clutter()
	buildings_list.erase(b)
	if selected_entity == b:
		selected_entity = null
	b.queue_free()

func remove_monster(m: MonsterUnit) -> void:
	finalize_monster_removal(m)

func finalize_monster_removal(m: MonsterUnit) -> void:
	monsters.erase(m)
	if selected_entity == m:
		selected_entity = null
	if is_instance_valid(m):
		m.queue_free()

func remove_animal(a: WildlifeAnimal) -> void:
	animals.erase(a)
	if selected_entity == a:
		selected_entity = null
	if is_instance_valid(a):
		a.queue_free()

func remove_villager(v: VillagerUnit) -> void:
	notify("%s ist im Kampf gefallen!" % v.villager_name, "btn_alarm")
	villagers.erase(v)
	if selected_entity == v:
		selected_entity = null
	if is_instance_valid(v):
		v.queue_free()

func notify(msg: String, icon_key: String = "stat_happy") -> void:
	if ui != null:
		ui.push_event_icon(msg, icon_key)

func _on_tool_selected(mode: String, id: String) -> void:
	sfx.play("click")
	tool_mode = mode
	tool_id = id
	_update_ghost_preview()

func _on_speed_selected(scale: float) -> void:
	sfx.play("click")
	Engine.time_scale = scale

func _on_alarm_toggled() -> void:
	defense_alarm = not defense_alarm
	sfx.play("horn" if defense_alarm else "click")
	if defense_alarm:
		notify("Wachalarm aktiviert! Alle Siedler verteidigen das Dorf!", "btn_alarm")
	else:
		notify("Entwarnung: Siedler kehren an die Arbeit zurück.", "cat_settlement")

func _on_audio_toggled() -> void:
	var active := sfx.toggle_audio()
	if active:
		sfx.play("click")

func _execute_merchant_trade(trade_id: String) -> void:
	if merchant_wagon == null or not is_instance_valid(merchant_wagon):
		return
	match trade_id:
		"trade_food":
			if spend_resources({"wood": 12}):
				add_resource("food", 16, "bread")
				add_resource("runes", 1)
				sfx.play("coin_trade")
				spawn_burst_fx("gold", merchant_wagon.global_position + Vector3(0, 1.1, 0))
				notify("Handel abgeschlossen: +16 Brot & +1 Runenstein!", "ev_merchant")
			else:
				notify("Für diesen Handel benötigst Du 12 Holz!", "res_wood")
		"trade_weapons":
			if spend_resources({"stone": 12}):
				add_resource("swords", 1)
				add_resource("bows", 2)
				sfx.play("coin_trade")
				spawn_burst_fx("gold", merchant_wagon.global_position + Vector3(0, 1.1, 0))
				notify("Handel abgeschlossen: +1 Eisenschwert & +2 Kriegsbögen!", "res_bows")
			else:
				notify("Für diesen Handel benötigst Du 12 Stein!", "res_stone")
		"trade_runes":
			if spend_resources({"runes": 1}):
				add_resource("wood", 18)
				add_resource("stone", 14)
				add_resource("food", 15, "grain")
				sfx.play("coin_trade")
				spawn_burst_fx("gold", merchant_wagon.global_position + Vector3(0, 1.1, 0))
				notify("Runen-Handel: +18 Holz, +14 Stein & +15 Nahrung!", "res_runes")
			else:
				notify("Für diesen Handel benötigst Du 1 Runenstein!", "res_runes")

func _on_inspector_action(action_id: String) -> void:
	sfx.play("click")
	if selected_entity == null or not is_instance_valid(selected_entity):
		return
	if action_id.begins_with("research_"):
		try_research_tech(action_id.trim_prefix("research_"))
		return
	if action_id in ["trade_food", "trade_weapons", "trade_runes"]:
		_execute_merchant_trade(action_id)
		return

	match action_id:
		"upgrade_selected":
			if selected_entity is BuildingEntity:
				try_upgrade_building(selected_entity as BuildingEntity)
		"toggle_crop":
			if selected_entity is BuildingEntity:
				var b := selected_entity as BuildingEntity
				b.switch_crop_type("veg_garden" if b.b_type == "wheat_field" else "wheat_field")
				ui.rebuild_inspector_buttons(b)
		"toggle_smithy":
			if selected_entity is BuildingEntity:
				var b := selected_entity as BuildingEntity
				b.auto_craft_swords = not b.auto_craft_swords
				ui.rebuild_inspector_buttons(b)
		"demolish_selected":
			if selected_entity is BuildingEntity:
				var b := selected_entity as BuildingEntity
				try_issue_order("demolish", b.grid_pos)
		"toggle_guard":
			if selected_entity is VillagerUnit:
				var v := selected_entity as VillagerUnit
				v.is_guard = not v.is_guard
				ui.rebuild_inspector_buttons(v)
		"equip_bow_selected":
			if selected_entity is VillagerUnit:
				var v := selected_entity as VillagerUnit
				v.equip_bow_preferentially()
				ui.rebuild_inspector_buttons(v)
		"toggle_healer":
			if selected_entity is VillagerUnit:
				var v := selected_entity as VillagerUnit
				v.toggle_healer_role()
				ui.rebuild_inspector_buttons(v)
		"hunt_selected":
			if selected_entity is WildlifeAnimal:
				var a := selected_entity as WildlifeAnimal
				if not a.marked_for_hunt:
					a.set_marked_for_hunt(true)
					_enqueue_job({"type": GameData.JobType.HUNT_ANIMAL, "cell": terrain.world_to_grid(a.global_position), "target_node": a, "label": "Jagt " + a.get_title(), "priority": 9}, false)
		"raid_selected":
			if selected_entity is MonsterLair:
				dispatch_raid_on_lair(selected_entity as MonsterLair)
		"consecrate_selected":
			if selected_entity.has_meta("shrine_cell"):
				var sc: Vector2i = selected_entity.get_meta("shrine_cell")
				try_issue_order("order_shrine", sc)
				ui.rebuild_inspector_buttons(selected_entity)
