class_name TerrainMap
extends Node3D

const MAP_SIZE: int = GameData.MAP_SIZE
const TILE_SIZE: float = GameData.TILE_SIZE
const CHUNK_SIZE: int = 8
const CHUNKS_PER_SIDE: int = MAP_SIZE / CHUNK_SIZE

# Per-cell arrays indexed by [z * MAP_SIZE + x]
var heights: PackedFloat32Array = PackedFloat32Array()
var prop_types: Array[String] = [] # "", "tree", "stone", "ore", "fish", "shrine"
var prop_nodes: Array = []
var buildings: Array = [] # Building node or null
var pending_jobs: Array = [] # Dictionary job or null
var soil_tinted: PackedByteArray = PackedByteArray()
var shrine_activated: Dictionary = {} # cell_idx (int) -> bool

var current_biome: int = GameData.Biome.RIVER_VALLEY
var world_seed: int = 4217
var current_season: int = GameData.Season.SPRING

var astar: AStar2D = AStar2D.new()
var _chunk_meshes: Array[MeshInstance3D] = []
var _terrain_mat: StandardMaterial3D
var _props_root: Node3D
var _water_mesh: MeshInstance3D
var _clutter_mmi: MultiMeshInstance3D
var _shore_flora_root: Node3D
var _color_noise: FastNoiseLite
var _sway_time: float = 0.0

func _ready() -> void:
	_color_noise = FastNoiseLite.new()
	_color_noise.seed = 31337
	_color_noise.frequency = 0.16

	_terrain_mat = StandardMaterial3D.new()
	_terrain_mat.vertex_color_use_as_albedo = true
	_terrain_mat.roughness = 0.90
	_terrain_mat.metallic = 0.0

	_props_root = Node3D.new()
	_props_root.name = "PropsRoot"
	add_child(_props_root)

	_shore_flora_root = Node3D.new()
	_shore_flora_root.name = "ShoreFloraRoot"
	add_child(_shore_flora_root)

	_init_arrays()
	_generate_world()
	_create_chunks()
	_create_water_plane()
	_setup_meadow_clutter()
	_populate_shore_flora()
	_rebuild_all_astar()
	MeshFactory.update_seasonal_foliage(current_season)

func _process(delta: float) -> void:
	_sway_time += delta * 1.6
	for i in range(prop_types.size()):
		if prop_types[i] == "tree" and prop_nodes[i] != null:
			var n: Node3D = prop_nodes[i]
			var phase := float(i % 19) * 0.5
			n.rotation_degrees.z = sin(_sway_time + phase) * 1.4
			n.rotation_degrees.x = cos(_sway_time * 0.8 + phase) * 1.1
		elif prop_types[i] == "shrine" and prop_nodes[i] != null and shrine_activated.get(i, false):
			var sn: Node3D = prop_nodes[i]
			var halo := sn.get_node_or_null("ShrineHalo") as Node3D
			if halo != null:
				halo.rotation_degrees.y += delta * 65.0

func regenerate_world(new_biome: int, new_seed: int, season: int = GameData.Season.SPRING) -> void:
	current_biome = new_biome
	world_seed = new_seed
	current_season = season
	shrine_activated.clear()
	for i in range(prop_nodes.size()):
		if prop_nodes[i] != null:
			prop_nodes[i].queue_free()
			prop_nodes[i] = null
		prop_types[i] = ""
		buildings[i] = null
		pending_jobs[i] = null
		soil_tinted[i] = 0
		heights[i] = 0.35

	_generate_world()
	for cz in range(CHUNKS_PER_SIDE):
		for cx in range(CHUNKS_PER_SIDE):
			_build_chunk_mesh(cx, cz)
	MeshFactory.update_seasonal_foliage(current_season)
	refresh_meadow_clutter()
	_populate_shore_flora()
	_rebuild_all_astar()

func apply_season_visuals(new_season: int) -> void:
	current_season = new_season
	MeshFactory.update_seasonal_foliage(current_season)
	for cz in range(CHUNKS_PER_SIDE):
		for cx in range(CHUNKS_PER_SIDE):
			_build_chunk_mesh(cx, cz)
	refresh_meadow_clutter()

func activate_shrine_at(cell: Vector2i) -> bool:
	if not is_valid(cell):
		return false
	var i := idx(cell)
	if prop_types[i] != "shrine" or shrine_activated.get(i, false):
		return false
	shrine_activated[i] = true
	if prop_nodes[i] != null:
		prop_nodes[i].queue_free()
	var node := MeshFactory.create_crystal_shrine(true)
	node.position = grid_to_world(cell)
	_props_root.add_child(node)
	prop_nodes[i] = node
	return true

func is_unactivated_shrine(cell: Vector2i) -> bool:
	if not is_valid(cell):
		return false
	var i := idx(cell)
	return prop_types[i] == "shrine" and not shrine_activated.get(i, false)

func get_shrine_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in range(prop_types.size()):
		if prop_types[i] == "shrine":
			out.append(Vector2i(i % MAP_SIZE, i / MAP_SIZE))
	return out

func _setup_meadow_clutter() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _clutter_mmi != null:
		_clutter_mmi.queue_free()
	_clutter_mmi = MultiMeshInstance3D.new()
	_clutter_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var blade := PrismMesh.new()
	blade.size = Vector3(0.14, 0.24, 0.14)
	var cmat := StandardMaterial3D.new()
	cmat.vertex_color_use_as_albedo = true
	cmat.roughness = 0.9
	blade.material = cmat
	mm.mesh = blade
	_clutter_mmi.multimesh = mm
	add_child(_clutter_mmi)
	refresh_meadow_clutter()

func refresh_meadow_clutter() -> void:
	if _clutter_mmi == null or _clutter_mmi.multimesh == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 88412 + world_seed
	var xforms: Array[Transform3D] = []
	var cols: Array[Color] = []

	var palette: Array[Color] = [
		Color(0.24, 0.56, 0.18), Color(0.28, 0.60, 0.22), Color(0.20, 0.50, 0.16),
		Color(0.95, 0.82, 0.24), Color(0.94, 0.44, 0.58), Color(0.56, 0.72, 0.98)
	]
	var flower_chance := 0.24
	if current_season == GameData.Season.SPRING:
		flower_chance = 0.38
	elif current_season == GameData.Season.AUTUMN:
		palette = [
			Color(0.58, 0.48, 0.18), Color(0.68, 0.44, 0.16), Color(0.46, 0.46, 0.18),
			Color(0.92, 0.46, 0.14), Color(0.84, 0.26, 0.16), Color(0.95, 0.68, 0.18)
		]
		flower_chance = 0.34
	elif current_season == GameData.Season.WINTER:
		palette = [
			Color(0.84, 0.90, 0.96), Color(0.76, 0.85, 0.93), Color(0.90, 0.95, 1.0),
			Color(0.68, 0.78, 0.88), Color(0.88, 0.93, 0.98), Color(0.74, 0.82, 0.90)
		]
		flower_chance = 0.12

	for z in range(1, MAP_SIZE - 1):
		for x in range(1, MAP_SIZE - 1):
			var i := z * MAP_SIZE + x
			var h := heights[i]
			if h < 0.14 or h > 1.25 or buildings[i] != null:
				continue
			var count_on_tile := rng.randi_range(0, 1 if current_season == GameData.Season.WINTER else 2)
			for _k in range(count_on_tile):
				var w := grid_to_world(Vector2i(x, z))
				w.x += rng.randf_range(-0.75, 0.75)
				w.z += rng.randf_range(-0.75, 0.75)
				w.y = h + 0.08
				var basis_t := Basis.from_euler(Vector3(0.0, rng.randf() * TAU, 0.0)).scaled(Vector3.ONE * rng.randf_range(0.75, 1.35))
				xforms.append(Transform3D(basis_t, w))
				var is_fl := rng.randf() < flower_chance
				cols.append(palette[rng.randi_range(3, 5) if is_fl else rng.randi_range(0, 2)])

	var mm := _clutter_mmi.multimesh
	mm.instance_count = xforms.size()
	for idx_m in range(xforms.size()):
		mm.set_instance_transform(idx_m, xforms[idx_m])
		mm.set_instance_color(idx_m, cols[idx_m])

func rebuild_all_from_loaded_state(h_arr: Array, s_arr: Array, loaded_props: Array, active_shrine_indices: Array = [], p_biome: int = GameData.Biome.RIVER_VALLEY, p_seed: int = 4217, p_season: int = GameData.Season.SPRING) -> void:
	current_biome = p_biome
	world_seed = p_seed
	current_season = p_season
	shrine_activated.clear()
	for si in active_shrine_indices:
		shrine_activated[int(si)] = true

	for i in range(mini(h_arr.size(), heights.size())):
		heights[i] = float(h_arr[i])
	for i in range(mini(s_arr.size(), soil_tinted.size())):
		soil_tinted[i] = int(s_arr[i])
	for i in range(prop_nodes.size()):
		if prop_nodes[i] != null:
			prop_nodes[i].queue_free()
			prop_nodes[i] = null
		prop_types[i] = ""
		buildings[i] = null
		pending_jobs[i] = null

	for entry in loaded_props:
		var cell_i := int(entry[0])
		var p_t := str(entry[1])
		var cell := Vector2i(cell_i % MAP_SIZE, cell_i / MAP_SIZE)
		_spawn_prop(cell, p_t, cell_i * 17 + 3)

	MeshFactory.update_seasonal_foliage(current_season)
	for cz in range(CHUNKS_PER_SIDE):
		for cx in range(CHUNKS_PER_SIDE):
			_build_chunk_mesh(cx, cz)
	refresh_meadow_clutter()
	_populate_shore_flora()
	_rebuild_all_astar()

func _populate_shore_flora() -> void:
	if DisplayServer.get_name() == "headless" or _shore_flora_root == null:
		return
	for ch in _shore_flora_root.get_children():
		ch.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 55109 + world_seed
	for z in range(2, MAP_SIZE - 2):
		for x in range(2, MAP_SIZE - 2):
			var c := Vector2i(x, z)
			var i := idx(c)
			if buildings[i] != null or prop_types[i] != "":
				continue
			var h := heights[i]
			if h < -0.04 and h > -0.52 and has_adjacent_land(c) and rng.randf() < 0.28:
				var fl := MeshFactory.create_shore_flora(rng.randi())
				var wp := grid_to_world(c)
				wp.y = GameData.WATER_LEVEL
				fl.position = wp
				fl.rotation_degrees.y = rng.randf() * 360.0
				_shore_flora_root.add_child(fl)

func has_adjacent_land(cell: Vector2i) -> bool:
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nb: Vector2i = cell + offset
		if is_valid(nb) and not is_water(nb):
			return true
	return false

func _init_arrays() -> void:
	var total := MAP_SIZE * MAP_SIZE
	heights.resize(total)
	soil_tinted.resize(total)
	prop_types.resize(total)
	prop_nodes.resize(total)
	buildings.resize(total)
	pending_jobs.resize(total)
	for i in range(total):
		heights[i] = 0.35
		soil_tinted[i] = 0
		prop_types[i] = ""
		prop_nodes[i] = null
		buildings[i] = null
		pending_jobs[i] = null

func idx(cell: Vector2i) -> int:
	return cell.y * MAP_SIZE + cell.x

func is_valid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < MAP_SIZE and cell.y >= 0 and cell.y < MAP_SIZE

func get_height(cell: Vector2i) -> float:
	if not is_valid(cell):
		return 0.35
	return heights[idx(cell)]

func is_water(cell: Vector2i) -> bool:
	return get_height(cell) < 0.0

func has_adjacent_water(cell: Vector2i) -> bool:
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nb: Vector2i = cell + offset
		if is_valid(nb) and is_water(nb):
			return true
	return false

func has_nearby_well(cell: Vector2i, radius: int = 5) -> bool:
	for dz in range(-9, 10):
		for dx in range(-9, 10):
			var nb := cell + Vector2i(dx, dz)
			if is_valid(nb):
				var b = buildings[idx(nb)]
				if b != null and b.b_type == "well" and b.is_built:
					var eff_r: int = maxi(radius, 3 + int(b.level) * 2)
					if maxi(absi(dx), absi(dz)) <= eff_r:
						return true
	return false

func grid_to_world(cell: Vector2i) -> Vector3:
	var wx := (float(cell.x) - float(MAP_SIZE) * 0.5 + 0.5) * TILE_SIZE
	var wz := (float(cell.y) - float(MAP_SIZE) * 0.5 + 0.5) * TILE_SIZE
	var wy := get_walk_y(cell)
	return Vector3(wx, wy, wz)

func get_walk_y(cell: Vector2i) -> float:
	if not is_valid(cell):
		return 0.35
	var h := heights[idx(cell)]
	var b = buildings[idx(cell)]
	if b != null and b.b_type == "bridge":
		return maxf(0.10, h)
	return maxf(GameData.WATER_LEVEL, h)

func world_to_grid(pos: Vector3) -> Vector2i:
	var gx := int(floor(pos.x / TILE_SIZE + float(MAP_SIZE) * 0.5))
	var gz := int(floor(pos.z / TILE_SIZE + float(MAP_SIZE) * 0.5))
	return Vector2i(clampi(gx, 0, MAP_SIZE - 1), clampi(gz, 0, MAP_SIZE - 1))

func sample_height_at_world(wx: float, wz: float) -> float:
	var cell := world_to_grid(Vector3(wx, 0.0, wz))
	return maxf(GameData.WATER_LEVEL, get_height(cell))

func raycast_ground(origin: Vector3, dir: Vector3) -> Vector3:
	if dir.y >= -0.01:
		return Vector3.ZERO
	var t_min := maxf(0.1, (4.5 - origin.y) / dir.y)
	var t_max := maxf(t_min + 0.5, (-1.5 - origin.y) / dir.y)
	var steps := 28
	var prev_t := t_min
	for i in range(1, steps + 1):
		var t := lerpf(t_min, t_max, float(i) / float(steps))
		var p := origin + dir * t
		var gh := sample_height_at_world(p.x, p.z)
		if p.y <= gh:
			var lo := prev_t
			var hi := t
			for _b in range(5):
				var mid := (lo + hi) * 0.5
				var mp := origin + dir * mid
				if mp.y <= sample_height_at_world(mp.x, mp.z):
					hi = mid
				else:
					lo = mid
			return origin + dir * ((lo + hi) * 0.5)
		prev_t = t
	var t_plane := (0.2 - origin.y) / dir.y
	return origin + dir * t_plane

func _generate_world() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = world_seed
	noise.frequency = 0.055
	noise.fractal_octaves = 3

	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = world_seed + 4886
	detail_noise.frequency = 0.13

	var center := Vector2(float(MAP_SIZE) * 0.5, float(MAP_SIZE) * 0.5)

	for z in range(MAP_SIZE):
		for x in range(MAP_SIZE):
			var pos2 := Vector2(float(x), float(z))
			var dist_center := pos2.distance_to(center)
			var n := noise.get_noise_2d(float(x), float(z))
			var d := detail_noise.get_noise_2d(float(x), float(z))
			var h := 0.36 + n * 0.65 + d * 0.16

			match current_biome:
				GameData.Biome.RIVER_VALLEY:
					if dist_center > 19.0:
						h += (dist_center - 19.0) * 0.11
					if dist_center < 8.5:
						var flat_blend := clampf((dist_center - 4.0) / 4.5, 0.0, 1.0)
						h = lerpf(0.38, h, flat_blend)

					var river_target_z := 35.5 + sin(float(x) * 0.13) * 3.8
					var dist_river := absf(float(z) - river_target_z)
					var dist_lake := pos2.distance_to(Vector2(40.0, 35.0))
					var water_carve := 0.0
					if dist_river < 2.6:
						water_carve = maxf(water_carve, (2.6 - dist_river) / 2.6)
					if dist_lake < 4.6:
						water_carve = maxf(water_carve, (4.6 - dist_lake) / 4.6)
					if water_carve > 0.0:
						h = lerpf(h, -0.78, pow(water_carve, 0.75))

					var dist_quarry := pos2.distance_to(Vector2(29.0, 13.0))
					if dist_quarry < 6.5:
						h += (6.5 - dist_quarry) * 0.24

				GameData.Biome.HIGHLAND_PASS:
					# Narrow defensive canyon passes N/S & E/W with towering rocky flanks
					var pass_ns := absf(float(x) - (28.0 + sin(float(z) * 0.11) * 3.2))
					var pass_ew := absf(float(z) - (28.0 + cos(float(x) * 0.11) * 2.8))
					var pass_dist := minf(pass_ns, pass_ew)
					if dist_center > 10.5 and pass_dist > 5.0:
						h += minf(2.4, (pass_dist - 5.0) * 0.30)
					if dist_center < 9.2:
						h = lerpf(0.42, h, clampf((dist_center - 4.5) / 4.7, 0.0, 1.0))
					# Clear alpine spring lake to the south-east of the keep
					var dist_spring := pos2.distance_to(Vector2(35.0, 34.0))
					if dist_spring < 4.2:
						h = lerpf(h, -0.72, pow((4.2 - dist_spring) / 4.2, 0.8))

				GameData.Biome.ISLAND_ARCHIPELAGO:
					# Central homeland island + 4 outer resource islands + narrow land causeways/channels
					h = -0.72 + n * 0.32
					var islands: Array[Vector3] = [
						Vector3(28.0, 28.0, 10.8),
						Vector3(14.0, 15.0, 8.2),
						Vector3(42.0, 15.0, 8.0),
						Vector3(14.0, 41.0, 8.4),
						Vector3(42.0, 41.0, 8.2),
						Vector3(28.0, 13.0, 5.8),
						Vector3(28.0, 43.0, 5.8)
					]
					for isl in islands:
						var di := pos2.distance_to(Vector2(isl.x, isl.y))
						if di < isl.z:
							var lift := pow(1.0 - (di / isl.z), 0.65)
							h = maxf(h, -0.45 + lift * (1.28 + d * 0.25))
					if dist_center < 7.5:
						h = lerpf(0.38, h, clampf((dist_center - 4.2) / 3.3, 0.0, 1.0))

			heights[z * MAP_SIZE + x] = clampf(h, -1.1, 3.2)

	var rng := RandomNumberGenerator.new()
	rng.seed = 202611 + world_seed
	var shrines_placed := 0

	for z in range(2, MAP_SIZE - 2):
		for x in range(2, MAP_SIZE - 2):
			var c := Vector2i(x, z)
			var dist_c := Vector2(x, z).distance_to(center)
			if dist_c < 5.5:
				continue
			var h := get_height(c)
			if h < -0.25:
				if rng.randf() < 0.085:
					_spawn_prop(c, "fish", rng.randi())
				continue
			if h < 0.12:
				continue

			var forest_val := detail_noise.get_noise_2d(float(x) * 1.4, float(z) * 1.4)
			if h > 1.12 and h < 2.25:
				if shrines_placed < 3 and dist_c > 11.0 and dist_c < 23.0 and rng.randf() < 0.065:
					_spawn_prop(c, "shrine", shrines_placed)
					shrines_placed += 1
				elif rng.randf() < 0.24:
					_spawn_prop(c, "ore", rng.randi())
				elif rng.randf() < 0.19:
					_spawn_prop(c, "stone", rng.randi())
			elif h <= 1.12:
				if dist_c >= 7.0 and dist_c <= 14.0 and rng.randf() < 0.048:
					_spawn_prop(c, "ore" if rng.randf() < 0.45 else "stone", rng.randi())
				elif (forest_val > 0.05 or dist_c > 15.0) and rng.randf() < 0.28:
					_spawn_prop(c, "tree", rng.randi())

	# Guarantee 3 Crystal Shrines exist on walkable hills across all seeds/biomes!
	var fallback_shrines: Array[Vector2i] = [Vector2i(17, 17), Vector2i(39, 18), Vector2i(18, 39)]
	for fc in fallback_shrines:
		if shrines_placed >= 3:
			break
		var best_c := _nearest_dry_land(fc, 6)
		if best_c.x >= 0 and prop_types[idx(best_c)] != "shrine":
			_spawn_prop(best_c, "shrine", shrines_placed)
			shrines_placed += 1

func _nearest_dry_land(center_c: Vector2i, max_r: int) -> Vector2i:
	for r in range(max_r + 1):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := center_c + Vector2i(dx, dz)
				if is_valid(c) and not is_water(c) and get_height(c) > 0.20 and get_height(c) < 2.15:
					return c
	return Vector2i(-1, -1)

func _spawn_prop(cell: Vector2i, p_type: String, variant: int) -> void:
	var i := idx(cell)
	if prop_nodes[i] != null:
		prop_nodes[i].queue_free()
	prop_types[i] = p_type
	var node: Node3D = null
	match p_type:
		"tree":
			node = MeshFactory.create_tree(variant)
			node.rotation_degrees.y = float((variant % 8) * 45)
			var s := 0.88 + float(variant % 5) * 0.07
			node.scale = Vector3(s, s, s)
		"stone":
			node = MeshFactory.create_rock(false, variant)
			node.rotation_degrees.y = float((variant % 8) * 45)
		"ore":
			node = MeshFactory.create_rock(true, variant)
			node.rotation_degrees.y = float((variant % 8) * 45)
		"fish":
			node = MeshFactory.create_fish_spot()
		"shrine":
			node = MeshFactory.create_crystal_shrine(shrine_activated.get(i, false))
	if node != null:
		node.position = grid_to_world(cell)
		if p_type == "fish":
			node.position.y = GameData.WATER_LEVEL + 0.01
		_props_root.add_child(node)
		prop_nodes[i] = node

func remove_prop(cell: Vector2i) -> void:
	if not is_valid(cell):
		return
	var i := idx(cell)
	if prop_nodes[i] != null:
		prop_nodes[i].queue_free()
		prop_nodes[i] = null
	prop_types[i] = ""
	_update_astar_cell(cell)

func try_regrow_tree() -> void:
	var cell := Vector2i(randi_range(3, MAP_SIZE - 4), randi_range(3, MAP_SIZE - 4))
	var center := Vector2(float(MAP_SIZE) * 0.5, float(MAP_SIZE) * 0.5)
	if Vector2(cell.x, cell.y).distance_to(center) < 9.0:
		return
	var i := idx(cell)
	if not is_water(cell) and get_height(cell) > 0.18 and get_height(cell) < 1.15 and prop_types[i] == "" and buildings[i] == null and pending_jobs[i] == null:
		_spawn_prop(cell, "tree", randi())
		_update_astar_cell(cell)

func apply_terraform(cell: Vector2i, mode: String) -> void:
	if not is_valid(cell):
		return
	var i := idx(cell)
	if prop_types[i] != "" and prop_types[i] != "shrine":
		remove_prop(cell)
	if mode == "raise":
		if heights[i] < 0.0:
			heights[i] = 0.34
		else:
			heights[i] = clampf(heights[i] + 0.42, -1.1, 3.0)
		soil_tinted[i] = 0
	elif mode == "lower":
		if heights[i] > 0.0 and heights[i] <= 0.48:
			heights[i] = -0.62
		else:
			heights[i] = clampf(heights[i] - 0.45, -1.1, 3.0)
		soil_tinted[i] = 0
	elif mode == "flatten":
		heights[i] = 0.38
		soil_tinted[i] = 1

	_rebuild_chunks_near(cell)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var nb := cell + Vector2i(dx, dz)
			if is_valid(nb):
				_update_astar_cell(nb)
				if prop_nodes[idx(nb)] != null and prop_types[idx(nb)] != "fish":
					prop_nodes[idx(nb)].position = grid_to_world(nb)

func _create_chunks() -> void:
	_chunk_meshes.clear()
	for cz in range(CHUNKS_PER_SIDE):
		for cx in range(CHUNKS_PER_SIDE):
			var mi := MeshInstance3D.new()
			mi.material_override = _terrain_mat
			_chunk_meshes.append(mi)
			_build_chunk_mesh(cx, cz)
			add_child(mi)

func _rebuild_chunks_near(cell: Vector2i) -> void:
	var cx0 := clampi((cell.x - 1) / CHUNK_SIZE, 0, CHUNKS_PER_SIDE - 1)
	var cx1 := clampi((cell.x + 1) / CHUNK_SIZE, 0, CHUNKS_PER_SIDE - 1)
	var cz0 := clampi((cell.y - 1) / CHUNK_SIZE, 0, CHUNKS_PER_SIDE - 1)
	var cz1 := clampi((cell.y + 1) / CHUNK_SIZE, 0, CHUNKS_PER_SIDE - 1)
	for cz in range(cz0, cz1 + 1):
		for cx in range(cx0, cx1 + 1):
			_build_chunk_mesh(cx, cz)

func _corner_height(vx: int, vz: int) -> float:
	var sum := 0.0
	var count := 0.0
	for dz in [-1, 0]:
		for dx in [-1, 0]:
			var cx: int = vx + dx
			var cz: int = vz + dz
			if cx >= 0 and cx < MAP_SIZE and cz >= 0 and cz < MAP_SIZE:
				sum += heights[cz * MAP_SIZE + cx]
				count += 1.0
	return sum / maxf(1.0, count)

func _tile_color(x: int, z: int, h: float) -> Color:
	var n := _color_noise.get_noise_2d(float(x), float(z)) * 0.045 if _color_noise != null else 0.0
	if h < -0.35:
		return Color(0.18, 0.26, 0.33)
	elif h < 0.12:
		if current_season == GameData.Season.WINTER:
			return Color(0.76 + n, 0.82 + n, 0.88)
		return Color(0.76 + n, 0.68 + n, 0.45)

	if current_season == GameData.Season.WINTER:
		if h < 1.35:
			return Color(0.86 + n, 0.90 + n, 0.95)
		elif h < 2.05:
			return Color(0.62 + n, 0.67 + n, 0.74)
		return Color(0.92 + n, 0.95 + n, 0.99)

	if soil_tinted[z * MAP_SIZE + x] == 1:
		return Color(0.28 + n, 0.55 + n, 0.21)

	if h < 1.15:
		var t := clampf((h - 0.12) / 1.03, 0.0, 1.0)
		var forest_tint := -0.035 if prop_types[z * MAP_SIZE + x] == "tree" else 0.0
		if current_season == GameData.Season.AUTUMN:
			return Color(0.46 + n + forest_tint, 0.47 + n + forest_tint, 0.18).lerp(Color(0.58 + n, 0.44 + n, 0.19), t)
		elif current_season == GameData.Season.SPRING:
			return Color(0.23 + n + forest_tint, 0.56 + n + forest_tint, 0.20).lerp(Color(0.32 + n, 0.52 + n, 0.22), t)
		return Color(0.22 + n + forest_tint, 0.49 + n + forest_tint, 0.18).lerp(Color(0.31 + n, 0.46 + n, 0.21), t)
	elif h < 2.05:
		return Color(0.46 + n, 0.48 + n, 0.45)
	else:
		return Color(0.74 + n, 0.77 + n, 0.80)

func _build_chunk_mesh(cx: int, cz: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var start_x := cx * CHUNK_SIZE
	var start_z := cz * CHUNK_SIZE
	var half_map := float(MAP_SIZE) * 0.5
	var inset := 0.16 * TILE_SIZE

	for z in range(start_z, start_z + CHUNK_SIZE):
		for x in range(start_x, start_x + CHUNK_SIZE):
			var h := heights[z * MAP_SIZE + x]
			var col := _tile_color(x, z, h)
			var skirt_col := col.darkened(0.11)

			var x0 := (float(x) - half_map) * TILE_SIZE
			var x1 := x0 + TILE_SIZE
			var z0 := (float(z) - half_map) * TILE_SIZE
			var z1 := z0 + TILE_SIZE

			var c00 := Vector3(x0, _corner_height(x, z), z0)
			var c10 := Vector3(x1, _corner_height(x + 1, z), z0)
			var c11 := Vector3(x1, _corner_height(x + 1, z + 1), z1)
			var c01 := Vector3(x0, _corner_height(x, z + 1), z1)

			var i00 := Vector3(x0 + inset, h, z0 + inset)
			var i10 := Vector3(x1 - inset, h, z0 + inset)
			var i11 := Vector3(x1 - inset, h, z1 - inset)
			var i01 := Vector3(x0 + inset, h, z1 - inset)

			_add_quad(st, i00, i10, i11, i01, col)
			_add_quad(st, c00, c10, i10, i00, skirt_col)
			_add_quad(st, c10, c11, i11, i10, skirt_col)
			_add_quad(st, c11, c01, i01, i11, skirt_col)
			_add_quad(st, c01, c00, i00, i01, skirt_col)

	st.generate_normals()
	var mi := _chunk_meshes[cz * CHUNKS_PER_SIDE + cx]
	mi.mesh = st.commit()

func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)

func _create_water_plane() -> void:
	_water_mesh = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(float(MAP_SIZE) * TILE_SIZE, float(MAP_SIZE) * TILE_SIZE)
	pm.subdivide_width = 64
	pm.subdivide_depth = 64
	_water_mesh.mesh = pm
	_water_mesh.position = Vector3(0.0, GameData.WATER_LEVEL, 0.0)
	_water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w1 = sin(VERTEX.x * 0.85 + TIME * 1.9) * 0.032;
	float w2 = cos(VERTEX.z * 1.05 + TIME * 1.5) * 0.028;
	VERTEX.y += w1 + w2;
}

void fragment() {
	float r1 = sin(v_world_pos.x * 2.4 + TIME * 2.3) * cos(v_world_pos.z * 2.4 - TIME * 1.7);
	float r2 = sin(v_world_pos.x * 5.2 - TIME * 1.4 + v_world_pos.z * 3.8);
	float shimmer = smoothstep(0.65, 0.98, (r1 + r2) * 0.5);
	vec3 deep_col = vec3(0.09, 0.38, 0.64);
	vec3 crest_col = vec3(0.24, 0.62, 0.86);
	vec3 foam_col = vec3(0.78, 0.93, 1.0);
	vec3 base_c = mix(deep_col, crest_col, clamp(r1 * 0.5 + 0.5, 0.0, 1.0));
	ALBEDO = mix(base_c, foam_col, shimmer * 0.38);
	ROUGHNESS = 0.10;
	METALLIC = 0.18;
	ALPHA = 0.85;
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = shader
	_water_mesh.material_override = smat
	add_child(_water_mesh)

func is_tile_walkable(cell: Vector2i) -> bool:
	if not is_valid(cell):
		return false
	var i := idx(cell)
	var b = buildings[i]
	if b != null:
		var meta: Dictionary = GameData.BUILDINGS.get(b.b_type, {})
		if b.b_type in ["bridge", "gate"]:
			return b.is_built
		return meta.get("walkable", false) or not b.is_built
	if is_water(cell):
		return false
	if get_height(cell) > 2.35:
		return false
	if prop_types[i] in ["stone", "ore", "shrine"]:
		return false
	return true

func get_tile_move_speed_mult(cell: Vector2i) -> float:
	if not is_valid(cell):
		return 1.0
	var b = buildings[idx(cell)]
	if b != null and b.is_built:
		var lv: int = int(b.level)
		if b.b_type == "road":
			return 1.55 if lv == 1 else (1.80 if lv == 2 else 2.10)
		elif b.b_type == "bridge":
			return 1.45 if lv == 1 else (1.70 if lv == 2 else 1.95)
		elif b.b_type == "gate":
			return 1.35
	return 0.90 if current_season == GameData.Season.WINTER else 1.0

func _rebuild_all_astar() -> void:
	astar.clear()
	var total := MAP_SIZE * MAP_SIZE
	if astar.get_point_capacity() < total:
		astar.reserve_space(total)
	for z in range(MAP_SIZE):
		for x in range(MAP_SIZE):
			var id := z * MAP_SIZE + x
			astar.add_point(id, Vector2(float(x), float(z)), 1.0)
	for z in range(MAP_SIZE):
		for x in range(MAP_SIZE):
			_update_astar_cell(Vector2i(x, z))

func update_navigation_for_rect(origin_cell: Vector2i, size: Vector2i) -> void:
	for dz in range(-1, size.y + 1):
		for dx in range(-1, size.x + 1):
			var c := origin_cell + Vector2i(dx, dz)
			if is_valid(c):
				_update_astar_cell(c)

func _update_astar_cell(cell: Vector2i) -> void:
	var id := idx(cell)
	if not astar.has_point(id):
		return
	var walkable := is_tile_walkable(cell)
	astar.set_point_disabled(id, not walkable)
	var b = buildings[id]
	var weight := 1.0
	if b != null and b.is_built and b.b_type in ["road", "bridge", "gate"]:
		weight = 0.55
	elif prop_types[id] == "tree":
		weight = 1.45
	astar.set_point_weight_scale(id, weight)

	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dz == 0:
				continue
			var nb := cell + Vector2i(dx, dz)
			if not is_valid(nb):
				continue
			var nb_id := idx(nb)
			if not astar.has_point(nb_id):
				continue
			var can_link := walkable and is_tile_walkable(nb)
			if can_link and dx != 0 and dz != 0:
				if not is_tile_walkable(Vector2i(cell.x + dx, cell.y)) or not is_tile_walkable(Vector2i(cell.x, cell.y + dz)):
					can_link = false
			if can_link:
				if not astar.are_points_connected(id, nb_id):
					astar.connect_points(id, nb_id, true)
			else:
				if astar.are_points_connected(id, nb_id):
					astar.disconnect_points(id, nb_id, true)

func find_world_path(from_pos: Vector3, target_cell: Vector2i, allow_adjacent: bool = true) -> Array[Vector3]:
	var start_cell := world_to_grid(from_pos)
	if not is_valid(target_cell):
		return []

	var best_start := _nearest_walkable_cell(start_cell, 3)
	var dest_cell := target_cell
	if not is_tile_walkable(dest_cell):
		if not allow_adjacent:
			return []
		dest_cell = _nearest_walkable_neighbor(target_cell, from_pos)
		if dest_cell.x < 0:
			return []

	if best_start.x < 0:
		return [grid_to_world(dest_cell)]
	if best_start == dest_cell:
		return [grid_to_world(dest_cell)]

	var raw := astar.get_point_path(idx(best_start), idx(dest_cell))
	var out: Array[Vector3] = []
	for pt in raw:
		out.append(grid_to_world(Vector2i(int(round(pt.x)), int(round(pt.y)))))
	if out.size() > 1:
		out.remove_at(0)
	return out

func _nearest_walkable_cell(center: Vector2i, max_r: int) -> Vector2i:
	if is_tile_walkable(center):
		return center
	for r in range(1, max_r + 1):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := center + Vector2i(dx, dz)
				if is_tile_walkable(c):
					return c
	return Vector2i(-1, -1)

func _nearest_walkable_neighbor(target_cell: Vector2i, seeker_pos: Vector3) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := 1e9
	var b = buildings[idx(target_cell)] if is_valid(target_cell) else null
	var min_x := target_cell.x - 1
	var max_x := target_cell.x + 1
	var min_z := target_cell.y - 1
	var max_z := target_cell.y + 1
	if b != null:
		min_x = b.grid_pos.x - 1
		max_x = b.grid_pos.x + b.grid_size.x
		min_z = b.grid_pos.y - 1
		max_z = b.grid_pos.y + b.grid_size.y

	for z in range(min_z, max_z + 1):
		for x in range(min_x, max_x + 1):
			var c := Vector2i(x, z)
			if is_tile_walkable(c):
				var d := grid_to_world(c).distance_squared_to(seeker_pos)
				if d < best_d:
					best_d = d
					best = c
	return best
