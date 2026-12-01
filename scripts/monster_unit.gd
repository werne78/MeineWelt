class_name MonsterUnit
extends Node3D

var game: Node = null
var m_type: int = GameData.MonsterType.ZOMBIE
var hp: float = 56.0
var max_hp: float = 56.0
var damage: float = 7.5
var move_speed: float = 2.65
var attack_cd: float = 1.5
var _cd_timer: float = 0.0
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
	max_hp = meta["hp"] * day_scale
	hp = max_hp
	damage = meta["damage"] * lerpf(1.0, day_scale, 0.55)
	move_speed = meta["speed"]
	attack_cd = meta["attack_cd"]
	global_position = start_pos
	_rig = MeshFactory.create_monster_rig(m_type)
	add_child(_rig["root"])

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
	MeshFactory.update_hp_bar(_rig["hp_bar"], hp, max_hp)

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_rig["body"].scale = Vector3.ONE * (1.0 + _flash_timer * 0.45)
	else:
		_rig["body"].scale = Vector3.ONE

	if _lunge_timer > 0.0:
		_lunge_timer = maxf(0.0, _lunge_timer - delta * 4.5)
		_rig["body"].position.z = sin(_lunge_timer * PI) * 0.34
	else:
		_rig["body"].position.z = 0.0

	if retreating:
		if m_type in [GameData.MonsterType.ZOMBIE, GameData.MonsterType.SKELETON]:
			hp -= delta * 30.0
			if hp <= 0.0:
				_start_death()
				return
		var away := global_position.normalized()
		if away.length_squared() < 0.01:
			away = Vector3(1, 0, 0)
		var next_p := global_position + away * (move_speed * 1.35) * delta
		var c := terrain.world_to_grid(next_p)
		var cb = terrain.buildings[terrain.idx(c)] if terrain.is_valid(c) else null
		if cb == null or cb.b_type not in ["wall", "gate"]:
			global_position = Vector3(next_p.x, terrain.get_walk_y(c), next_p.z)
		if absf(global_position.x) > 52.0 or absf(global_position.z) > 52.0:
			if game != null:
				game.finalize_monster_removal(self)
		return

	var target_vil = game.find_nearest_villager(global_position, 13.0)
	var target_bldg = game.find_nearest_building(global_position)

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

	# Monsters CANNOT pass through Walls or Gates – they must stop and attack them!
	if forward_dir.length_squared() > 0.04:
		var probe_cell := terrain.world_to_grid(global_position + forward_dir.normalized() * 1.50)
		var blocking_b = terrain.buildings[terrain.idx(probe_cell)] if terrain.is_valid(probe_cell) else null
		if blocking_b != null and blocking_b.b_type in ["wall", "gate", "watchtower", "house", "smithy", "town_center"]:
			target_bldg = blocking_b
			target_pos = blocking_b.global_position
			attacking_villager = false
			dist_to_target = global_position.distance_to(target_pos)

	var reach := 1.65 if attacking_villager else 2.28
	if dist_to_target <= reach:
		_rig["body"].position.y = 0.0
		var look_t := Vector3(target_pos.x, global_position.y, target_pos.z)
		if look_t.distance_squared_to(global_position) > 0.01:
			look_at(look_t, Vector3.UP)
		if _cd_timer <= 0.0:
			_cd_timer = attack_cd
			_lunge_timer = 1.0
			_rig["arm_r"].rotation_degrees.x = -130.0
			if attacking_villager and is_instance_valid(target_vil):
				target_vil.take_damage(damage)
				game.spawn_burst_fx("combat", target_vil.global_position + Vector3(0, 0.75, 0))
				game.sfx.play_at("hit", global_position, game.cam_rig.global_position, 0.14)
			elif target_bldg != null and is_instance_valid(target_bldg):
				target_bldg.take_damage(damage)
				game.spawn_burst_fx("wood", target_bldg.global_position + Vector3(0, 0.65, 0))
				game.sfx.play_at("chop", global_position, game.cam_rig.global_position, 0.15)
		else:
			_rig["arm_r"].rotation_degrees.x = lerpf(_rig["arm_r"].rotation_degrees.x, -45.0, delta * 8.0)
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
		var spd := move_speed * terrain.get_tile_move_speed_mult(cell_now)
		var next_pos := global_position + dir * spd * delta
		var next_cell := terrain.world_to_grid(next_pos)
		var next_b = terrain.buildings[terrain.idx(next_cell)] if terrain.is_valid(next_cell) else null
		# Strictly forbid monsters from entering a Gate or Wall tile!
		if next_b != null and next_b.b_type in ["gate", "wall"]:
			_path.clear()
			target_bldg = next_b
			if _cd_timer <= 0.0:
				_cd_timer = attack_cd
				_lunge_timer = 1.0
				next_b.take_damage(damage)
				game.spawn_burst_fx("wood", next_b.global_position + Vector3(0, 0.65, 0))
				game.sfx.play_at("chop", global_position, game.cam_rig.global_position, 0.15)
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
		game.spawn_burst_fx("combat", global_position + Vector3(0, 0.5, 0))
		game.monsters.erase(self)

func get_title() -> String:
	return GameData.MONSTER_META[m_type]["name"]

func get_inspector_text() -> String:
	var state_str := "Flieht vor der Sonne!" if retreating else "Greift Siedlung an!"
	return "%s\nLebenspunkte: %d / %d\nAngriff: %.1f Schaden\nStatus: %s" % [get_title(), int(ceil(hp)), int(max_hp), damage, state_str]
