class_name WildlifeAnimal
extends Node3D

var game: Node = null
var is_boar: bool = false
var hp: float = 32.0
var max_hp: float = 32.0
var marked_for_hunt: bool = false

var _rig: Dictionary = {}
var _marker: Node3D = null
var _target_pos: Vector3 = Vector3.ZERO
var _wait_timer: float = 1.5
var _anim_t: float = 0.0

func setup(p_game: Node, p_boar: bool, start_pos: Vector3) -> void:
	game = p_game
	is_boar = p_boar
	max_hp = 42.0 if is_boar else 30.0
	hp = max_hp
	global_position = start_pos
	_target_pos = start_pos
	_rig = MeshFactory.create_animal_rig(is_boar)
	add_child(_rig["root"])

func set_marked_for_hunt(marked: bool) -> void:
	marked_for_hunt = marked
	if marked and _marker == null:
		_marker = MeshFactory.create_job_marker(GameData.JobType.HUNT_ANIMAL)
		add_child(_marker)
	elif not marked and _marker != null:
		_marker.queue_free()
		_marker = null

func tick_animal(delta: float, terrain: TerrainMap) -> void:
	_anim_t += delta * 6.5
	if _marker != null:
		_marker.position.y = sin(_anim_t * 0.8) * 0.12

	var diff := _target_pos - global_position
	diff.y = 0.0
	if diff.length() > 0.25:
		var spd := 2.4 if is_boar else 3.1
		var step := diff.normalized() * spd * delta
		var next_p := global_position + step
		var cell := terrain.world_to_grid(next_p)
		if terrain.is_tile_walkable(cell):
			global_position = Vector3(next_p.x, terrain.get_walk_y(cell), next_p.z)
			var look_target := global_position + diff.normalized()
			look_at(Vector3(look_target.x, global_position.y, look_target.z), Vector3.UP)
			# Subtle bounding animation
			_rig["body"].position.y = absf(sin(_anim_t * 1.4)) * 0.09
		else:
			_target_pos = global_position
			_wait_timer = 0.5
	else:
		_rig["body"].position.y = 0.0
		_wait_timer -= delta
		if _wait_timer <= 0.0:
			_wait_timer = randf_range(2.2, 6.0)
			var cur := terrain.world_to_grid(global_position)
			var candidate := cur + Vector2i(randi_range(-4, 4), randi_range(-4, 4))
			if terrain.is_tile_walkable(candidate) and not terrain.is_water(candidate):
				_target_pos = terrain.grid_to_world(candidate)

func take_damage(amount: float) -> bool:
	hp -= amount
	# Flee slightly when struck
	if hp > 0.0 and game != null:
		var terrain: TerrainMap = game.terrain
		var cur := terrain.world_to_grid(global_position)
		var flee_cell := cur + Vector2i(randi_range(-3, 3), randi_range(-3, 3))
		if terrain.is_tile_walkable(flee_cell):
			_target_pos = terrain.grid_to_world(flee_cell)
	return hp <= 0.0

func get_title() -> String:
	return "Wildschwein" if is_boar else "Waldhirsch"

func get_inspector_text() -> String:
	var status := "Zur Jagd markiert!" if marked_for_hunt else "Streift friedlich durch den Wald."
	return "Lebenspunkte: %d / %d\nBeute: +7 Nahrung (Fleisch)\nStatus: %s" % [int(ceil(hp)), int(max_hp), status]
