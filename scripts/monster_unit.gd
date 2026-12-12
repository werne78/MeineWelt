class_name MonsterUnit
extends Node3D

var game: Node = null
var m_type: int = GameData.MonsterType.ZOMBIE
var hp: float = 56.0
var max_hp: float = 56.0
var damage: float = 7.5
var move_speed: float = 2.65
var attack_cd: float = 1.5
var is_ranged: bool = false
var attack_range: float = 1.65
var is_flying: bool = false
var siege_mult: float = 1.0
var is_boss: bool = false

var _cd_timer: float = 0.0
var _summon_timer: float = 5.5
var slow_timer: float = 0.0
var retreating: bool = false
var is_dying: bool = false

var _rig: Dictionary = {}
var _anim_t: float = 0.0
var _retarget_timer: float = 0.0
var _path: Array[Vector3] = []
var _flash_timer: float = 0.0
var _lunge_timer: float = 0.0
var _death_timer: float = 0.0

func setup(p_game: Node, p_type: int, start_pos: Vector3, day_scale: float = 1.0) -> void:
	game = p_game
	m_type = p_type
	var meta: Dictionary = GameData.MONSTER_META[m_type]
	max_hp = float(meta["hp"]) * day_scale
	hp = max_hp
	damage = float(meta["damage"]) * lerpf(1.0, day_scale, 0.55)
	move_speed = float(meta["speed"])
	attack_cd = float(meta["attack_cd"])
	is_ranged = bool(meta.get("ranged", false))
	attack_range = float(meta.get("range", 1.65))
	is_flying = bool(meta.get("flying", false))
	siege_mult = float(meta.get("siege_mult", 1.0))
	is_boss = bool(meta.get("is_boss", false))
	global_position = start_pos
	_rig = MeshFactory.create_monster_rig(m_type)
	add_child(_rig["root"])

func apply_slow(duration: float) -> void:
	slow_timer = maxf(slow_timer, duration)

func trigger_dawn_retreat() -> void:
	retreating = true
	_path.clear()

func tick_monster(delta: float, terrain: TerrainMap) -> void:
	if is_dying:
		_death_timer += delta * 3.2
		_rig["root"].rotation_degrees.x = lerpf(0.0, 88.0, minf(1.0, _death_timer))
		_rig["root"].position.y = lerpf(0.0, -0.25, minf(1.0, _death_timer))
		if _death_timer >= 1.0 and game != null:
			game.finalize_monster_removal(self)
		return

	_anim_t += delta * 8.0
	_cd_timer = maxf(0.0, _cd_timer - delta)
	slow_timer = maxf(0.0, slow_timer - delta)
	MeshFactory.update_hp_bar(_rig["hp_bar"], hp, max_hp)

	# Gargoyle wing-flap animation
	if is_flying and _rig.get("wing_l", null) != null:
		var flap := sin(_anim_t * 2.2) * 32.0
		(_rig["wing_l"] as Node3D).rotation_degrees.z = flap
		(_rig["wing_r"] as Node3D).rotation_degrees.z = -flap

	# Lichtaura Shrine Blessing slows & burns undead near the settlement!
	var light_slow := 1.0
	if game != null and game.has_blessing("light"):
		var dist_tc: float = global_position.distance_to(game.get_settlement_center_world())
		if dist_tc < 22.0:
			light_slow = 0.78
			if m_type in [GameData.MonsterType.ZOMBIE, GameData.MonsterType.SKELETON, GameData.MonsterType.BOSS_NECROMANCER]:
				hp -= delta * 2.0
				if hp <= 0.0:
					_start_death()
					return

	# Necromancer Boss summons Skeleton Warriors periodically!
	if m_type == GameData.MonsterType.BOSS_NECROMANCER and not retreating and game != null:
		_summon_timer -= delta
		if _summon_timer <= 0.0:
			_summon_timer = 7.5
			if game.monsters.size() < 26:
				game.summon_minion_near(global_position, GameData.MonsterType.SKELETON)
				game.spawn_burst_fx("rune", global_position + Vector3(0, 1.2, 0))
				game.sfx.play_at("magic_chime", global_position, game.cam_rig.global_position, 0.12)

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_rig["body"].scale = Vector3.ONE * (1.0 + _flash_timer * 0.35)
	else:
		_rig["body"].scale = Vector3.ONE

	if _lunge_timer > 0.0:
		_lunge_timer = maxf(0.0, _lunge_timer - delta * 4.5)
		_rig["body"].position.z = sin(_lunge_timer * PI) * 0.34
	else:
		_rig["body"].position.z = 0.0

	if retreating:
		if m_type in [GameData.MonsterType.ZOMBIE, GameData.MonsterType.SKELETON, GameData.MonsterType.BOSS_NECROMANCER]:
			hp -= delta * 35.0
			if hp <= 0.0:
				_start_death()
				return
		var away := global_position.normalized()
		if away.length_squared() < 0.01:
			away = Vector3(1, 0, 0)
		var next_p := global_position + away * (move_speed * 1.35) * delta
		var c := terrain.world_to_grid(next_p)
		var cb = terrain.buildings[terrain.idx(c)] if terrain.is_valid(c) else null
		if is_flying or cb == null or cb.b_type not in ["wall", "gate"]:
			global_position = Vector3(next_p.x, terrain.get_walk_y(c), next_p.z)
		if absf(global_position.x) > 52.0 or absf(global_position.z) > 52.0:
			if game != null:
				game.finalize_monster_removal(self)
		return

	# Target Selection: Siege Trolls & Siege Ogres prioritize Gates & Walls!
	var target_vil: VillagerUnit = null
	var target_bldg: BuildingEntity = null
	if siege_mult >= 2.0:
		target_bldg = game.find_nearest_fortification(global_position, 24.0)
	if target_bldg == null:
		target_vil = game.find_nearest_villager(global_position, 14.5 if (is_ranged or is_flying) else 13.0)
		target_bldg = game.find_nearest_building(global_position)

	var target_pos := Vector3.ZERO
	var attacking_villager := false
	if target_vil != null:
		target_pos = target_vil.global_position
		attacking_villager = true
	elif target_bldg != null:
		target_pos = target_bldg.global_position

	var forward_dir := (target_pos - global_position)
	forward_dir.y = 0.0
	var dist_to_target := forward_dir.length()

	# Ground melee monsters CANNOT pass through Walls or Gates – they stop and attack them!
	if not is_flying and not is_ranged and forward_dir.length_squared() > 0.04:
		var probe_cell := terrain.world_to_grid(global_position + forward_dir.normalized() * 1.50)
		var blocking_b = terrain.buildings[terrain.idx(probe_cell)] if terrain.is_valid(probe_cell) else null
		if blocking_b != null and blocking_b.b_type in ["wall", "gate", "watchtower", "house", "smithy", "town_center", "wonder_beacon"]:
			target_bldg = blocking_b
			target_pos = blocking_b.global_position
			attacking_villager = false
			dist_to_target = global_position.distance_to(target_pos)

	var reach := attack_range if is_ranged else (attack_range if attacking_villager else maxf(2.28, attack_range + 0.45))
	if dist_to_target <= reach:
		_rig["body"].position.y = 0.0
		var look_t := Vector3(target_pos.x, global_position.y, target_pos.z)
		if look_t.distance_squared_to(global_position) > 0.01:
			look_at(look_t, Vector3.UP)
		if _cd_timer <= 0.0:
			_cd_timer = attack_cd
			_lunge_timer = 1.0
			_rig["arm_r"].rotation_degrees.x = -115.0
			var target_obj: Node3D = target_vil if (attacking_villager and is_instance_valid(target_vil)) else target_bldg
			if is_ranged and target_obj != null and is_instance_valid(target_obj):
				var proj_dmg := damage * (1.0 if attacking_villager else siege_mult)
				game.spawn_arrow_projectile(global_position + Vector3(0, 1.15, 0), target_obj, proj_dmg, false, is_boss)
			elif attacking_villager and is_instance_valid(target_vil):
				target_vil.take_damage(damage)
				game.spawn_burst_fx("combat", target_vil.global_position + Vector3(0, 0.75, 0))
				game.sfx.play_at("hit", global_position, game.cam_rig.global_position, 0.14)
			elif target_bldg != null and is_instance_valid(target_bldg):
				target_bldg.take_damage(damage * siege_mult)
				game.spawn_burst_fx("stone" if siege_mult >= 2.0 else "wood", target_bldg.global_position + Vector3(0, 0.65, 0))
				game.sfx.play_at("place" if siege_mult >= 2.0 else "chop", global_position, game.cam_rig.global_position, 0.15)
		else:
			_rig["arm_r"].rotation_degrees.x = lerpf(_rig["arm_r"].rotation_degrees.x, -45.0, delta * 8.0)
		return

	var eff_speed := move_speed * light_slow * (0.65 if slow_timer > 0.0 else 1.0)
	if game != null and not is_boss and game.is_alpha_wolf_nearby(global_position, 9.5):
		eff_speed *= 1.22

	# Flying Gargoyles soar straight over moats, rivers, and castle walls!
	if is_flying:
		if forward_dir.length_squared() > 0.01:
			var fdir := forward_dir.normalized()
			var next_fp := global_position + fdir * eff_speed * delta
			var fc := terrain.world_to_grid(next_fp)
			global_position = Vector3(next_fp.x, maxf(0.25, terrain.get_walk_y(fc)), next_fp.z)
			var look_fp := global_position + fdir
			look_at(Vector3(look_fp.x, global_position.y, look_fp.z), Vector3.UP)
			_rig["body"].position.y = sin(_anim_t * 1.5) * 0.12
		return

	_retarget_timer -= delta
	if _retarget_timer <= 0.0 or _path.is_empty():
		_retarget_timer = randf_range(0.8, 1.4)
		var dest_cell := terrain.world_to_grid(target_pos)
		_path = terrain.find_world_path(global_position, dest_cell, true)

	var wp := target_pos
	if not _path.is_empty():
		wp = _path[0]
		if Vector2(global_position.x, global_position.z).distance_to(Vector2(wp.x, wp.z)) < 0.45:
			_path.remove_at(0)
			if not _path.is_empty():
				wp = _path[0]

	var move_vec := wp - global_position
	move_vec.y = 0.0
	if move_vec.length_squared() > 0.01:
		var dir := move_vec.normalized()
		var cell_now := terrain.world_to_grid(global_position)
		var spd := eff_speed * terrain.get_tile_move_speed_mult(cell_now)
		var next_pos := global_position + dir * spd * delta
		var next_cell := terrain.world_to_grid(next_pos)
		var next_b = terrain.buildings[terrain.idx(next_cell)] if terrain.is_valid(next_cell) else null
		if next_b != null and next_b.b_type in ["gate", "wall"]:
			_path.clear()
			target_bldg = next_b
			if _cd_timer <= 0.0:
				_cd_timer = attack_cd
				_lunge_timer = 1.0
				next_b.take_damage(damage * siege_mult)
				game.spawn_burst_fx("stone" if siege_mult >= 2.0 else "wood", next_b.global_position + Vector3(0, 0.65, 0))
				game.sfx.play_at("place" if siege_mult >= 2.0 else "chop", global_position, game.cam_rig.global_position, 0.15)
			return
		if terrain.is_tile_walkable(next_cell):
			global_position = Vector3(next_pos.x, terrain.get_walk_y(next_cell), next_pos.z)
		var look_p := global_position + dir
		look_at(Vector3(look_p.x, global_position.y, look_p.z), Vector3.UP)
		_rig["body"].position.y = absf(sin(_anim_t)) * 0.09
		_rig["body"].rotation_degrees.z = sin(_anim_t * 0.5) * 4.5

func take_damage(amount: float) -> void:
	if is_dying:
		return
	hp -= amount
	_flash_timer = 0.22
	MeshFactory.update_hp_bar(_rig["hp_bar"], hp, max_hp)
	if hp <= 0.0:
		_start_death()

func _start_death() -> void:
	if is_dying:
		return
	is_dying = true
	_rig["hp_bar"]["root"].visible = false
	if game != null:
		game.spawn_burst_fx("gold" if is_boss else "combat", global_position + Vector3(0, 0.6, 0))
		if is_boss:
			game.on_boss_defeated(self)
		game.monsters.erase(self)

func get_title() -> String:
	return GameData.MONSTER_META[m_type]["name"]

func get_inspector_text() -> String:
	var traits: Array[String] = []
	if is_boss:
		traits.append("BLUTMOND-BOSS (Beute: +3 Runensteine)")
	if is_flying:
		traits.append("Fliegend (Überfliegt Mauern & Gräben!)")
	if is_ranged:
		traits.append("Fernkampf (Schießt über Mauern!)")
	if siege_mult >= 2.0:
		traits.append("Belagerer (%.1fx Schaden an Mauern & Toren!)" % siege_mult)
	var trait_line := ("\n" + " | ".join(traits)) if not traits.is_empty() else ""
	var state_str := "Flieht vor der Sonne!" if retreating else "Greift Siedlung an!"
	return "%s%s\nLebenspunkte: %d / %d\nAngriff: %.1f Schaden\nStatus: %s" % [get_title(), trait_line, int(ceil(hp)), int(max_hp), damage, state_str]
