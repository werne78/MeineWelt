class_name MeshFactory
extends RefCounted

static var _mat_cache: Dictionary = {}

static func get_mat(key: String, color: Color, rough: float = 0.85, metal: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	_mat_cache[key] = m
	return m

static func add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if not cast_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, sides: int = 8, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func add_prism_roof(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.y = rot_y
	parent.add_child(mi)
	return mi

static func add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi

static func add_warm_light(parent: Node3D, pos: Vector3, color: Color = Color(1.0, 0.72, 0.34), energy: float = 1.6, rng: float = 8.5) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	l.add_to_group("night_lights")
	parent.add_child(l)
	return l

static func add_smoke_particles(parent: Node3D, pos: Vector3, dark: bool = false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 14
	p.lifetime = 2.5
	p.direction = Vector3(0.18, 1.0, 0.10).normalized()
	p.spread = 12.0
	p.gravity = Vector3(0.08, 0.25, 0.0)
	p.initial_velocity_min = 0.45
	p.initial_velocity_max = 0.85
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
	sm.radial_segments = 6
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.28, 0.28, 0.30, 0.42) if dark else Color(0.88, 0.88, 0.90, 0.36)
	sm.material = mat
	p.mesh = sm
	parent.add_child(p)

static func add_fire_particles(parent: Node3D, pos: Vector3, scale_amt: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 12
	p.lifetime = 0.65
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 18.0
	p.gravity = Vector3(0.0, 1.2, 0.0)
	p.initial_velocity_min = 0.5 * scale_amt
	p.initial_velocity_max = 1.2 * scale_amt
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, 0.07, 0.07) * scale_amt
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.62, 0.14)
	bm.material = mat
	p.mesh = bm
	parent.add_child(p)

static func add_hp_bar(parent: Node3D, y_offset: float, width: float = 0.68) -> Dictionary:
	var bar_root := Node3D.new()
	bar_root.position = Vector3(0, y_offset, 0)
	bar_root.visible = false
	parent.add_child(bar_root)

	var bg_mat := get_mat("hp_bg", Color(0.08, 0.08, 0.10), 0.9)
	var fg_mat := StandardMaterial3D.new()
	fg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fg_mat.albedo_color = Color(0.25, 0.92, 0.35)

	add_box(bar_root, Vector3(width, 0.07, 0.05), Vector3.ZERO, bg_mat, Vector3.ZERO, false)
	var fill_piv := Node3D.new()
	fill_piv.position = Vector3(-width * 0.5, 0, 0.01)
	bar_root.add_child(fill_piv)
	var fill_mi := add_box(fill_piv, Vector3(width - 0.04, 0.05, 0.06), Vector3((width - 0.04) * 0.5, 0, 0), fg_mat, Vector3.ZERO, false)
	return {"root": bar_root, "piv": fill_piv, "mat": fg_mat, "mi": fill_mi}

static func create_burst_particles(kind: String) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = 15
	p.lifetime = 0.52
	p.direction = Vector3(0, 1, 0)
	p.spread = 58.0
	p.gravity = Vector3(0, -9.5, 0)
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 4.6

	var col := Color(0.85, 0.68, 0.40)
	var sz := 0.08
	var unshaded := false
	match kind:
		"wood":
			col = Color(0.68, 0.46, 0.22)
		"stone":
			col = Color(0.68, 0.72, 0.76)
		"sparks":
			col = Color(1.0, 0.76, 0.20)
			unshaded = true
			sz = 0.065
		"combat":
			col = Color(1.0, 0.34, 0.18)
			unshaded = true
			sz = 0.075
		"splash":
			col = Color(0.55, 0.85, 1.0)
			unshaded = true
		"gold":
			col = Color(1.0, 0.88, 0.32)
			unshaded = true
			p.amount = 24
			p.lifetime = 0.78
		"heart":
			col = Color(1.0, 0.42, 0.68)
			unshaded = true
			p.gravity = Vector3(0, 1.5, 0)
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 1.6

	var bm := BoxMesh.new()
	bm.size = Vector3(sz, sz, sz)
	var mat := StandardMaterial3D.new()
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	bm.material = mat
	p.mesh = bm
	return p

static func create_tree(variant: int) -> Node3D:
	var root := Node3D.new()
	var trunk_mat := get_mat("trunk_oak", Color(0.36, 0.23, 0.12), 0.92)
	var birch_mat := get_mat("trunk_birch", Color(0.86, 0.84, 0.78), 0.88)
	var leaf_dark := get_mat("leaf_dark", Color(0.14, 0.38, 0.14), 0.86)
	var leaf_oak := get_mat("leaf_oak", Color(0.20, 0.48, 0.18), 0.84)
	var leaf_pine := get_mat("leaf_pine", Color(0.11, 0.33, 0.16), 0.88)
	var leaf_sun := get_mat("leaf_gold", Color(0.32, 0.58, 0.20), 0.82)
	var mush_red := get_mat("mush_red", Color(0.86, 0.20, 0.18), 0.75)

	# Subtle root flare at base
	add_cyl(root, 0.16, 0.28, 0.22, Vector3(0, 0.11, 0), trunk_mat, 6)

	if variant % 3 == 0:
		# Layered Spruce / Pine
		add_cyl(root, 0.10, 0.19, 1.0, Vector3(0, 0.50, 0), trunk_mat, 6)
		add_cyl(root, 0.05, 0.84, 1.12, Vector3(0, 1.22, 0), leaf_pine, 8)
		add_cyl(root, 0.04, 0.68, 1.02, Vector3(0, 1.90, 0), leaf_dark, 8)
		add_cyl(root, 0.03, 0.48, 0.86, Vector3(0, 2.50, 0), leaf_pine, 7)
		add_cyl(root, 0.01, 0.28, 0.64, Vector3(0, 2.98, 0), leaf_sun, 6)
	elif variant % 3 == 1:
		# Gnarled Fantasy Oak + forest mushroom at roots
		add_cyl(root, 0.13, 0.22, 1.24, Vector3(0, 0.62, 0), trunk_mat, 7)
		add_box(root, Vector3(0.08, 0.45, 0.08), Vector3(0.19, 1.0, 0.05), trunk_mat, Vector3(0, 0, -38))
		add_box(root, Vector3(0.07, 0.36, 0.07), Vector3(-0.16, 0.92, -0.06), trunk_mat, Vector3(0, 0, 34))
		add_sphere(root, 0.76, Vector3(0, 1.56, 0), leaf_dark, Vector3(1.10, 0.82, 1.10))
		add_sphere(root, 0.62, Vector3(0.05, 1.82, 0.04), leaf_oak, Vector3(1.02, 0.88, 1.02))
		add_sphere(root, 0.48, Vector3(0.38, 1.86, 0.18), leaf_sun)
		add_sphere(root, 0.46, Vector3(-0.34, 1.76, -0.22), leaf_oak)
		add_sphere(root, 0.38, Vector3(0.06, 2.22, -0.06), leaf_sun)
		if variant % 2 == 0:
			add_cyl(root, 0.025, 0.03, 0.12, Vector3(0.32, 0.06, 0.22), birch_mat, 5)
			add_sphere(root, 0.07, Vector3(0.32, 0.13, 0.22), mush_red, Vector3(1.1, 0.55, 1.1))
	else:
		# Silver Birch
		add_cyl(root, 0.09, 0.15, 1.38, Vector3(0, 0.69, 0), birch_mat, 6)
		add_cyl(root, 0.12, 0.125, 0.08, Vector3(0, 0.45, 0), trunk_mat, 6)
		add_cyl(root, 0.11, 0.115, 0.07, Vector3(0, 0.84, 0), trunk_mat, 6)
		add_sphere(root, 0.58, Vector3(0, 1.72, 0), leaf_oak, Vector3(0.96, 1.12, 0.96))
		add_sphere(root, 0.44, Vector3(0.24, 2.14, 0.12), leaf_sun)
		add_sphere(root, 0.38, Vector3(-0.22, 1.98, -0.16), leaf_sun)
	return root

static func create_shore_flora(variant: int) -> Node3D:
	var root := Node3D.new()
	var stem_mat := get_mat("reed_stem", Color(0.24, 0.50, 0.20), 0.88)
	var head_mat := get_mat("reed_head", Color(0.44, 0.26, 0.14), 0.92)
	var pad_mat := get_mat("lily_pad", Color(0.18, 0.54, 0.22), 0.72)
	var fl_mat := get_mat("lily_fl", Color(0.98, 0.68, 0.82), 0.60)

	if variant % 2 == 0:
		# Cluster of shoreline cattails / reeds (Schilf)
		for offset: Vector3 in [Vector3(-0.18, 0, 0.12), Vector3(0.14, 0, -0.10), Vector3(0.02, 0, 0.22), Vector3(-0.08, 0, -0.20)]:
			var h := 0.62 + absf(offset.x) * 0.8
			add_cyl(root, 0.02, 0.025, h, offset + Vector3(0, h * 0.5, 0), stem_mat, 5)
			add_cyl(root, 0.045, 0.045, 0.18, offset + Vector3(0, h - 0.10, 0), head_mat, 6)
	else:
		# Floating water lily pads with lotus blossom (Seerosen)
		add_cyl(root, 0.28, 0.28, 0.025, Vector3(-0.16, 0.015, 0.10), pad_mat, 8)
		add_cyl(root, 0.22, 0.22, 0.025, Vector3(0.22, 0.015, -0.14), pad_mat, 8)
		add_sphere(root, 0.085, Vector3(-0.16, 0.06, 0.10), fl_mat, Vector3(1.1, 0.7, 1.1))
	return root

static func create_rock(is_ore: bool, variant: int) -> Node3D:
	var root := Node3D.new()
	var rock_mat := get_mat("rock_grey", Color(0.50, 0.53, 0.57), 0.88)
	var rock_dark := get_mat("rock_dark", Color(0.36, 0.39, 0.43), 0.92)
	var moss_mat := get_mat("rock_moss", Color(0.24, 0.47, 0.20), 0.90)
	add_sphere(root, 0.62, Vector3(0, 0.32, 0), rock_mat, Vector3(1.20, 0.72, 0.96))
	add_sphere(root, 0.42, Vector3(0.35, 0.24, 0.22), rock_dark, Vector3(1.0, 0.75, 1.1))
	add_sphere(root, 0.30, Vector3(-0.15, 0.53, 0.05), moss_mat, Vector3(1.1, 0.35, 0.9))
	if variant % 2 == 0:
		add_sphere(root, 0.35, Vector3(-0.34, 0.22, -0.18), rock_mat, Vector3(0.92, 0.8, 0.92))
	if is_ore:
		var ore_mat := get_mat("iron_ore", Color(0.86, 0.50, 0.22), 0.34, 0.75, Color(0.78, 0.36, 0.10), 0.40)
		add_box(root, Vector3(0.26, 0.26, 0.26), Vector3(0.12, 0.59, 0.08), ore_mat, Vector3(25, 35, 15))
		add_box(root, Vector3(0.22, 0.22, 0.22), Vector3(-0.24, 0.47, 0.20), ore_mat, Vector3(12, -28, 40))
		add_box(root, Vector3(0.20, 0.20, 0.20), Vector3(0.30, 0.37, -0.18), ore_mat, Vector3(42, 10, -20))
	return root

static func create_crystal_shrine() -> Node3D:
	var root := Node3D.new()
	var stone_mat := get_mat("ancient_stone", Color(0.45, 0.48, 0.54), 0.85)
	var crys_mat := get_mat("mana_crystal", Color(0.32, 0.78, 1.0), 0.2, 0.3, Color(0.25, 0.68, 1.0), 1.8)
	add_cyl(root, 0.80, 0.90, 0.24, Vector3(0, 0.12, 0), stone_mat, 8)
	add_box(root, Vector3(0.25, 1.18, 0.18), Vector3(-0.48, 0.68, 0.0), stone_mat, Vector3(0, 0, -6))
	add_box(root, Vector3(0.25, 1.08, 0.18), Vector3(0.48, 0.62, 0.0), stone_mat, Vector3(0, 0, 6))
	add_box(root, Vector3(1.24, 0.18, 0.24), Vector3(0, 1.26, 0), stone_mat)
	add_cyl(root, 0.02, 0.24, 1.02, Vector3(0, 0.76, 0), crys_mat, 6)
	add_warm_light(root, Vector3(0, 1.0, 0), Color(0.35, 0.78, 1.0), 1.25, 7.2)
	return root

static func create_fish_spot() -> Node3D:
	var root := Node3D.new()
	var ring_mat := get_mat("water_ring", Color(0.82, 0.94, 1.0), 0.3, 0.0, Color(0.55, 0.82, 1.0), 0.45)
	var fish_mat := get_mat("silver_fish", Color(0.78, 0.86, 0.95), 0.30, 0.45)
	add_cyl(root, 0.56, 0.56, 0.03, Vector3(0, 0.02, 0), ring_mat, 12)
	add_box(root, Vector3(0.28, 0.09, 0.07), Vector3(0.12, 0.15, 0.0), fish_mat, Vector3(0, 25, 18), false)
	add_box(root, Vector3(0.22, 0.08, 0.05), Vector3(-0.18, 0.11, 0.15), fish_mat, Vector3(0, -40, -15), false)
	return root

static func create_job_marker(job_type: int) -> Node3D:
	var root := Node3D.new()
	var col := Color(1.0, 0.82, 0.22)
	if job_type == GameData.JobType.CHOP_TREE:
		col = Color(0.45, 0.92, 0.35)
	elif job_type == GameData.JobType.MINE_NODE:
		col = Color(0.95, 0.58, 0.22)
	elif job_type in [GameData.JobType.TERRA_RAISE, GameData.JobType.TERRA_LOWER, GameData.JobType.TERRA_FLATTEN]:
		col = Color(0.35, 0.85, 1.0)
	elif job_type in [GameData.JobType.HUNT_ANIMAL, GameData.JobType.FISH_SPOT]:
		col = Color(1.0, 0.45, 0.45)
	var mat := get_mat("marker_" + str(job_type), col, 0.4, 0.0, col, 1.2)
	add_cyl(root, 0.22, 0.02, 0.42, Vector3(0, 1.90, 0), mat, 6)
	add_sphere(root, 0.09, Vector3(0, 2.24, 0), mat)
	return root

static func create_scaffolding(size_tiles: Vector2i) -> Node3D:
	var root := Node3D.new()
	var wood := get_mat("scaf_wood", Color(0.70, 0.52, 0.28), 0.9)
	var rope := get_mat("scaf_base", Color(0.50, 0.40, 0.26), 0.95)
	var sx := float(size_tiles.x) * GameData.TILE_SIZE * 0.43
	var sz := float(size_tiles.y) * GameData.TILE_SIZE * 0.43
	add_box(root, Vector3(sx * 2.0, 0.10, sz * 2.0), Vector3(0, 0.05, 0), rope)
	for cx in [-sx, sx]:
		for cz in [-sz, sz]:
			add_box(root, Vector3(0.09, 1.35, 0.09), Vector3(cx, 0.67, cz), wood)
	for h_y in [0.55, 1.08]:
		add_box(root, Vector3(sx * 2.06, 0.06, 0.06), Vector3(0, h_y, -sz), wood)
		add_box(root, Vector3(sx * 2.06, 0.06, 0.06), Vector3(0, h_y, sz), wood)
		add_box(root, Vector3(0.06, 0.06, sz * 2.06), Vector3(-sx, h_y, 0), wood)
		add_box(root, Vector3(0.06, 0.06, sz * 2.06), Vector3(sx, h_y, 0), wood)
	add_box(root, Vector3(sx * 1.9, 0.05, 0.05), Vector3(0, 0.62, sz), wood, Vector3(0, 0, 28))
	return root

static func create_wall_visual(conn_n: bool, conn_s: bool, conn_e: bool, conn_w: bool, level: int = 1) -> Node3D:
	var root := Node3D.new()
	var stone := get_mat("b_stone_l" + str(level), Color(0.55, 0.57, 0.61) if level == 1 else (Color(0.64, 0.67, 0.72) if level == 2 else Color(0.76, 0.78, 0.83)), 0.84)
	var stone_dark := get_mat("b_stone_dk_l" + str(level), Color(0.39, 0.41, 0.46) if level == 1 else (Color(0.46, 0.49, 0.55) if level == 2 else Color(0.54, 0.57, 0.64)), 0.88)
	var timber := get_mat("b_timber", Color(0.32, 0.20, 0.11), 0.90)
	var wood_med := get_mat("b_wood_med", Color(0.55, 0.38, 0.21), 0.88)
	var gold_mat := get_mat("vil_gold", Color(0.96, 0.80, 0.22), 0.35, 0.68)
	var fire_glow := get_mat("b_fire", Color(1.0, 0.45, 0.12), 0.3, 0.0, Color(1.0, 0.42, 0.08), 2.6)
	var iron_mat := get_mat("b_iron", Color(0.32, 0.35, 0.40), 0.42, 0.78)
	var h_bonus := float(level - 1) * 0.16

	var count := int(conn_n) + int(conn_s) + int(conn_e) + int(conn_w)

	if count == 0:
		add_box(root, Vector3(1.94, 0.76 + h_bonus, 0.74), Vector3(0, 0.38 + h_bonus * 0.5, 0), stone_dark)
		add_box(root, Vector3(1.94, 0.08, 0.56), Vector3(0, 0.78 + h_bonus, 0), wood_med)
		for px in [-0.78, 0.78]:
			add_box(root, Vector3(0.42, 1.05 + h_bonus, 0.86), Vector3(px, 0.52 + h_bonus * 0.5, 0), stone)
		for i in range(-2, 3):
			add_cyl(root, 0.04, 0.12, 0.76, Vector3(float(i) * 0.28, 1.06 + h_bonus, 0), gold_mat if level == 3 and i == 0 else timber, 6)
		return root

	var straight_ew := conn_e and conn_w and not conn_n and not conn_s
	var straight_ns := conn_n and conn_s and not conn_e and not conn_w
	var is_corner_or_junction := (not straight_ew and not straight_ns)

	if is_corner_or_junction:
		add_box(root, Vector3(0.98, 0.24, 0.98), Vector3(0, 0.12, 0), stone)
		add_box(root, Vector3(0.86, 1.14 + h_bonus, 0.86), Vector3(0, 0.62 + h_bonus * 0.5, 0), stone_dark)
		add_box(root, Vector3(0.98, 0.16, 0.98), Vector3(0, 1.24 + h_bonus, 0), gold_mat if level == 3 else wood_med)
		for mx in [-0.34, 0.34]:
			for mz in [-0.34, 0.34]:
				add_box(root, Vector3(0.24, 0.26, 0.24), Vector3(mx, 1.42 + h_bonus, mz), stone)
		if count >= 2 or level >= 2:
			add_cyl(root, 0.18, 0.10, 0.14, Vector3(0, 1.38 + h_bonus, 0), iron_mat, 7)
			add_sphere(root, 0.12, Vector3(0, 1.48 + h_bonus, 0), fire_glow)
			add_warm_light(root, Vector3(0, 1.75 + h_bonus, 0), Color(1.0, 0.66, 0.26), 1.25, 8.5)
	elif straight_ew:
		add_box(root, Vector3(0.60, 0.76 + h_bonus, 0.74), Vector3(0, 0.38 + h_bonus * 0.5, 0), stone_dark)
		add_box(root, Vector3(0.60, 0.08, 0.56), Vector3(0, 0.78 + h_bonus, 0), wood_med)
		add_cyl(root, 0.04, 0.12, 0.76, Vector3(0, 1.06 + h_bonus, 0), gold_mat if level == 3 else timber, 6)
	elif straight_ns:
		add_box(root, Vector3(0.74, 0.76 + h_bonus, 0.60), Vector3(0, 0.38 + h_bonus * 0.5, 0), stone_dark)
		add_box(root, Vector3(0.56, 0.08, 0.60), Vector3(0, 0.78 + h_bonus, 0), wood_med)
		add_cyl(root, 0.04, 0.12, 0.76, Vector3(0, 1.06 + h_bonus, 0), gold_mat if level == 3 else timber, 6)

	if conn_n:
		_add_wall_wing(root, Vector3(0, 0, -0.52), true, stone, stone_dark, wood_med, timber, gold_mat, level, h_bonus)
	if conn_s:
		_add_wall_wing(root, Vector3(0, 0, 0.52), true, stone, stone_dark, wood_med, timber, gold_mat, level, h_bonus)
	if conn_e:
		_add_wall_wing(root, Vector3(0.52, 0, 0), false, stone, stone_dark, wood_med, timber, gold_mat, level, h_bonus)
	if conn_w:
		_add_wall_wing(root, Vector3(-0.52, 0, 0), false, stone, stone_dark, wood_med, timber, gold_mat, level, h_bonus)

	return root

static func _add_wall_wing(root: Node3D, center_offset: Vector3, along_z: bool, stone: Material, stone_dark: Material, wood_med: Material, timber: Material, gold_mat: Material, level: int, h_bonus: float) -> void:
	var body_sz := Vector3(0.74, 0.76 + h_bonus, 1.04) if along_z else Vector3(1.04, 0.76 + h_bonus, 0.74)
	var walk_sz := Vector3(0.56, 0.08, 1.04) if along_z else Vector3(1.04, 0.08, 0.56)
	var plinth_sz := Vector3(0.84, 0.16, 1.04) if along_z else Vector3(1.04, 0.16, 0.84)
	add_box(root, plinth_sz, center_offset + Vector3(0, 0.08, 0), stone)
	add_box(root, body_sz, center_offset + Vector3(0, 0.38 + h_bonus * 0.5, 0), stone_dark)
	add_box(root, walk_sz, center_offset + Vector3(0, 0.78 + h_bonus, 0), wood_med)
	for step_off in [-0.28, 0.0, 0.28]:
		var sp := center_offset + (Vector3(0, 1.06 + h_bonus, step_off) if along_z else Vector3(step_off, 1.06 + h_bonus, 0))
		add_cyl(root, 0.04, 0.12, 0.76, sp, timber, 6)
	var merlon_sz := Vector3(0.78, 0.24, 0.30) if along_z else Vector3(0.30, 0.24, 0.78)
	add_box(root, merlon_sz, center_offset + Vector3(0, 0.88 + h_bonus, 0), gold_mat if level == 3 else stone)

static func create_gate_visual(ew_wall_axis: bool, level: int = 1) -> Node3D:
	var root := Node3D.new()
	if not ew_wall_axis:
		root.rotation_degrees.y = 90.0

	var stone := get_mat("b_stone_l" + str(level), Color(0.55, 0.57, 0.61) if level == 1 else (Color(0.64, 0.67, 0.72) if level == 2 else Color(0.76, 0.78, 0.83)), 0.84)
	var stone_dark := get_mat("b_stone_dk_l" + str(level), Color(0.39, 0.41, 0.46) if level == 1 else (Color(0.46, 0.49, 0.55) if level == 2 else Color(0.54, 0.57, 0.64)), 0.88)
	var timber := get_mat("b_timber", Color(0.32, 0.20, 0.11), 0.90)
	var wood_door := get_mat("gate_door", Color(0.46, 0.29, 0.15), 0.86)
	var iron_mat := get_mat("b_iron", Color(0.32, 0.35, 0.40), 0.40, 0.80)
	var gold_mat := get_mat("vil_gold", Color(0.96, 0.80, 0.22), 0.35, 0.68)
	var win_glow := get_mat("b_win_glow", Color(1.0, 0.85, 0.44), 0.3, 0.0, Color(1.0, 0.74, 0.28), 1.9)
	var h_bonus := float(level - 1) * 0.16

	# Stone gateway passage floor
	add_box(root, Vector3(1.20, 0.07, 1.92), Vector3(0, 0.035, 0), stone_dark, Vector3.ZERO, false)

	# Left & Right Flanking Gatehouse Towers (locking into adjacent E-W walls at -1.0..+1.0)
	for side_x in [-0.74, 0.74]:
		add_box(root, Vector3(0.56, 1.72 + h_bonus, 0.94), Vector3(side_x, 0.86 + h_bonus * 0.5, 0), stone)
		add_box(root, Vector3(0.62, 0.20, 1.00), Vector3(side_x, 1.78 + h_bonus, 0), gold_mat if level == 3 else stone_dark)
		add_box(root, Vector3(0.13, 0.18, 0.13), Vector3(side_x * 0.82, 1.25, 0.50), win_glow)

	# Overhead Fortified Arch Bridge & Battlements
	add_box(root, Vector3(2.02, 0.36, 0.86), Vector3(0, 1.62 + h_bonus, 0), stone_dark)
	for mx in [-0.68, -0.22, 0.22, 0.68]:
		add_box(root, Vector3(0.24, 0.24, 0.26), Vector3(mx, 1.92 + h_bonus, 0.32), gold_mat if level == 3 and absf(mx) < 0.4 else stone)
		add_box(root, Vector3(0.24, 0.24, 0.26), Vector3(mx, 1.92 + h_bonus, -0.32), stone)

	add_warm_light(root, Vector3(0, 1.45, 0.65), Color(1.0, 0.74, 0.32), 1.35, 8.0)

	# Hinged Double Wooden & Iron-Banded Gate Doors!
	var door_l := Node3D.new()
	door_l.name = "GateDoorL"
	door_l.position = Vector3(-0.46, 0.0, 0.0)
	root.add_child(door_l)
	add_box(door_l, Vector3(0.46, 1.38, 0.12), Vector3(0.23, 0.70, 0), wood_door)
	add_box(door_l, Vector3(0.45, 0.07, 0.14), Vector3(0.23, 0.38, 0), iron_mat)
	add_box(door_l, Vector3(0.45, 0.07, 0.14), Vector3(0.23, 1.02, 0), iron_mat)
	add_sphere(door_l, 0.045, Vector3(0.39, 0.70, 0.08), gold_mat if level >= 2 else iron_mat)

	var door_r := Node3D.new()
	door_r.name = "GateDoorR"
	door_r.position = Vector3(0.46, 0.0, 0.0)
	root.add_child(door_r)
	add_box(door_r, Vector3(0.46, 1.38, 0.12), Vector3(-0.23, 0.70, 0), wood_door)
	add_box(door_r, Vector3(0.45, 0.07, 0.14), Vector3(-0.23, 0.38, 0), iron_mat)
	add_box(door_r, Vector3(0.45, 0.07, 0.14), Vector3(-0.23, 1.02, 0), iron_mat)
	add_sphere(door_r, 0.045, Vector3(-0.39, 0.70, 0.08), gold_mat if level >= 2 else iron_mat)

	return root

static func create_bridge_visual(ns_axis: bool, level: int = 1) -> Node3D:
	var root := Node3D.new()
	var timber := get_mat("b_timber", Color(0.32, 0.20, 0.11), 0.90)
	var wood_med := get_mat("b_wood_med", Color(0.55, 0.38, 0.21), 0.88)
	var stone := get_mat("b_stone", Color(0.62, 0.65, 0.70), 0.86)
	var gold_mat := get_mat("vil_gold", Color(0.96, 0.80, 0.22), 0.35, 0.68)
	var win_glow := get_mat("b_win_glow", Color(1.0, 0.85, 0.44), 0.3, 0.0, Color(1.0, 0.74, 0.28), 1.8)

	if not ns_axis:
		root.rotation_degrees.y = 90.0

	add_box(root, Vector3(1.86, 0.14, 2.02), Vector3(0, 0.10, 0), stone if level >= 2 else wood_med)
	for k in range(-2, 3):
		add_box(root, Vector3(1.80, 0.05, 0.30), Vector3(0, 0.18, float(k) * 0.40), stone if level == 3 else timber, Vector3.ZERO, false)
	for px in [-0.80, 0.80]:
		for pz in [-0.78, 0.78]:
			add_cyl(root, 0.12, 0.15, 1.65, Vector3(px, -0.65, pz), stone if level >= 2 else timber, 6)
			add_box(root, Vector3(0.13, 0.58, 0.13), Vector3(px, 0.40, pz), stone if level >= 2 else timber)
		add_box(root, Vector3(0.08, 0.08, 2.02), Vector3(px, 0.58, 0), gold_mat if level == 3 else timber)
		add_box(root, Vector3(0.06, 0.06, 2.02), Vector3(px, 0.36, 0), wood_med)
	add_box(root, Vector3(0.14, 0.18, 0.14), Vector3(0.80, 0.74, 0.0), win_glow)
	if level >= 2:
		add_box(root, Vector3(0.14, 0.18, 0.14), Vector3(-0.80, 0.74, 0.0), win_glow)
	return root

static func create_road_visual(conn_n: bool, conn_s: bool, conn_e: bool, conn_w: bool, level: int = 1) -> Node3D:
	var root := Node3D.new()
	var stone := get_mat("road_st_l" + str(level), Color(0.56, 0.58, 0.62) if level == 1 else (Color(0.66, 0.68, 0.73) if level == 2 else Color(0.78, 0.79, 0.84)), 0.84)
	var stone_dark := get_mat("b_stone_dark", Color(0.41, 0.43, 0.48), 0.92)
	var gravel := get_mat("road_gravel", Color(0.45, 0.42, 0.37) if level == 1 else Color(0.52, 0.50, 0.46), 0.92)
	var gold_mat := get_mat("vil_gold", Color(0.96, 0.80, 0.22), 0.35, 0.68)

	add_box(root, Vector3(1.38, 0.06, 1.38), Vector3(0, 0.03, 0), gravel, Vector3.ZERO, false)
	add_box(root, Vector3(0.64, 0.095, 0.64), Vector3(0, 0.047, 0), gold_mat if level == 3 else stone, Vector3(0, 12, 0), false)
	for ox in [-0.36, 0.36]:
		for oz in [-0.36, 0.36]:
			add_box(root, Vector3(0.42, 0.085, 0.42), Vector3(ox, 0.042, oz), stone if level >= 2 else stone_dark, Vector3.ZERO, false)

	if conn_n:
		add_box(root, Vector3(1.24, 0.06, 0.68), Vector3(0, 0.03, -0.68), gravel, Vector3.ZERO, false)
		add_box(root, Vector3(0.86, 0.085, 0.48), Vector3(0, 0.042, -0.76), stone, Vector3.ZERO, false)
	if conn_s:
		add_box(root, Vector3(1.24, 0.06, 0.68), Vector3(0, 0.03, 0.68), gravel, Vector3.ZERO, false)
		add_box(root, Vector3(0.86, 0.085, 0.48), Vector3(0, 0.042, 0.76), stone, Vector3.ZERO, false)
	if conn_e:
		add_box(root, Vector3(0.68, 0.06, 1.24), Vector3(0.68, 0.03, 0), gravel, Vector3.ZERO, false)
		add_box(root, Vector3(0.48, 0.085, 0.86), Vector3(0.76, 0.042, 0), stone, Vector3.ZERO, false)
	if conn_w:
		add_box(root, Vector3(0.68, 0.06, 1.24), Vector3(-0.68, 0.03, 0), gravel, Vector3.ZERO, false)
		add_box(root, Vector3(0.48, 0.085, 0.86), Vector3(-0.76, 0.042, 0), stone, Vector3.ZERO, false)
	return root

static func create_building_visual(b_type: String, level: int = 1) -> Node3D:
	if b_type == "wall":
		return create_wall_visual(false, false, false, false, level)
	elif b_type == "gate":
		return create_gate_visual(true, level)
	elif b_type == "bridge":
		return create_bridge_visual(true, level)
	elif b_type == "road":
		return create_road_visual(false, false, false, false, level)

	var root := Node3D.new()
	var plaster := get_mat("b_plaster", Color(0.92, 0.87, 0.76), 0.88)
	var timber := get_mat("b_timber", Color(0.32, 0.20, 0.11), 0.90)
	var wood_med := get_mat("b_wood_med", Color(0.55, 0.38, 0.21), 0.88)
	var stone := get_mat("b_stone", Color(0.55, 0.57, 0.61), 0.90)
	var stone_dark := get_mat("b_stone_dark", Color(0.39, 0.41, 0.46), 0.92)
	var roof_red := get_mat("b_roof_red", Color(0.69, 0.23, 0.17), 0.80)
	var roof_blue := get_mat("b_roof_blue", Color(0.20, 0.36, 0.60), 0.76)
	var roof_straw := get_mat("b_roof_straw", Color(0.80, 0.66, 0.28), 0.92)
	var win_glow := get_mat("b_win_glow", Color(1.0, 0.85, 0.44), 0.3, 0.0, Color(1.0, 0.74, 0.28), 1.8)
	var fire_glow := get_mat("b_fire", Color(1.0, 0.45, 0.12), 0.3, 0.0, Color(1.0, 0.42, 0.08), 2.6)
	var iron_mat := get_mat("b_iron", Color(0.32, 0.35, 0.40), 0.42, 0.78)
	var soil_mat := get_mat("b_soil", Color(0.35, 0.24, 0.14), 0.96)
	var water_mat := get_mat("b_well_water", Color(0.20, 0.58, 0.88), 0.2)
	var flower_red := get_mat("fl_red", Color(0.92, 0.24, 0.26), 0.75)

	match b_type:
		"town_center":
			add_box(root, Vector3(3.72, 0.24, 3.72), Vector3(0, 0.12, 0), stone)
			# Great Hall + Balcony + Gable Trim
			add_box(root, Vector3(2.28, 1.42, 1.62), Vector3(-0.45, 0.92, -0.65), plaster)
			add_box(root, Vector3(2.34, 0.10, 0.10), Vector3(-0.45, 0.92, 0.17), timber)
			add_prism_roof(root, Vector3(2.54, 1.02, 1.88), Vector3(-0.45, 2.10, -0.65), roof_blue)
			add_box(root, Vector3(0.12, 0.12, 1.92), Vector3(-0.45, 2.60, -0.65), timber)
			# Keep Tower + Stone Quoins + Battlements
			add_box(root, Vector3(1.22, 2.52, 1.22), Vector3(1.02, 1.38, -0.80), stone_dark)
			for bx in [-0.46, 0.0, 0.46]:
				for bz in [-0.46, 0.46]:
					add_box(root, Vector3(0.22, 0.24, 0.22), Vector3(1.02 + bx, 2.72, -0.80 + bz), stone)
			add_cyl(root, 0.04, 0.96, 1.12, Vector3(1.02, 3.20, -0.80), roof_blue, 4, Vector3(0, 45, 0))
			var gold_mat := get_mat("banner_gold", Color(0.96, 0.78, 0.18), 0.55)
			add_box(root, Vector3(0.05, 0.78, 0.05), Vector3(1.02, 3.88, -0.80), timber)
			add_box(root, Vector3(0.48, 0.26, 0.04), Vector3(1.26, 4.0, -0.80), gold_mat)
			# Stone Portal Archway + Mullioned Windows
			add_box(root, Vector3(0.56, 0.72, 0.14), Vector3(-0.45, 0.58, 0.16), stone)
			add_box(root, Vector3(0.38, 0.60, 0.16), Vector3(-0.45, 0.52, 0.17), timber)
			add_box(root, Vector3(0.30, 0.32, 0.08), Vector3(-1.08, 1.04, 0.17), win_glow)
			add_box(root, Vector3(0.30, 0.32, 0.08), Vector3(0.18, 1.04, 0.17), win_glow)
			add_box(root, Vector3(0.24, 0.36, 0.08), Vector3(1.02, 1.92, -0.18), win_glow)
			# Courtyard Supply Cart, Barrels & Benches
			add_box(root, Vector3(0.68, 0.18, 0.44), Vector3(-1.18, 0.42, 0.92), wood_med)
			add_cyl(root, 0.18, 0.18, 0.06, Vector3(-1.18, 0.34, 1.16), timber, 8, Vector3(90, 0, 0))
			add_cyl(root, 0.18, 0.18, 0.06, Vector3(-1.18, 0.34, 0.68), timber, 8, Vector3(90, 0, 0))
			add_cyl(root, 0.16, 0.16, 0.38, Vector3(-1.48, 0.42, 0.25), wood_med, 8)
			add_box(root, Vector3(0.65, 0.14, 0.20), Vector3(1.12, 0.30, 0.88), wood_med)
			# Blazing Campfire
			add_cyl(root, 0.45, 0.50, 0.16, Vector3(0.35, 0.28, 0.88), stone_dark, 8)
			add_cyl(root, 0.04, 0.28, 0.48, Vector3(0.35, 0.50, 0.88), fire_glow, 6)
			add_fire_particles(root, Vector3(0.35, 0.56, 0.88), 1.15)
			add_smoke_particles(root, Vector3(-1.10, 2.52, -0.85), false)
			add_warm_light(root, Vector3(0.35, 1.25, 0.88), Color(1.0, 0.68, 0.30), 2.2, 13.5)

		"house":
			add_box(root, Vector3(1.58, 0.24, 1.48), Vector3(0, 0.12, 0), stone)
			add_box(root, Vector3(1.42, 1.00, 1.32), Vector3(0, 0.73, 0), plaster)
			for cx in [-0.70, 0.70]:
				for cz in [-0.65, 0.65]:
					add_box(root, Vector3(0.09, 1.02, 0.09), Vector3(cx, 0.73, cz), timber)
			add_box(root, Vector3(1.46, 0.07, 0.07), Vector3(0, 1.19, 0.66), timber)
			add_box(root, Vector3(1.46, 0.07, 0.07), Vector3(0, 0.62, 0.66), timber)
			add_box(root, Vector3(0.46, 0.05, 0.05), Vector3(-0.44, 0.42, 0.66), timber, Vector3(0, 0, 32))
			add_box(root, Vector3(0.46, 0.05, 0.05), Vector3(0.44, 0.42, 0.66), timber, Vector3(0, 0, -32))
			add_prism_roof(root, Vector3(1.68, 0.84, 1.58), Vector3(0, 1.64, 0), roof_red)
			add_box(root, Vector3(0.11, 0.11, 1.62), Vector3(0, 2.06, 0), timber)
			# Chimney with stone cap + smoke
			add_box(root, Vector3(0.24, 0.80, 0.24), Vector3(0.42, 1.74, -0.28), stone_dark)
			add_box(root, Vector3(0.30, 0.07, 0.30), Vector3(0.42, 2.15, -0.28), stone)
			add_smoke_particles(root, Vector3(0.42, 2.20, -0.28), false)
			# Porch, Door, Mullioned Windows, Flower Box & Side Barrel
			add_box(root, Vector3(0.44, 0.10, 0.26), Vector3(0, 0.18, 0.78), stone_dark)
			add_box(root, Vector3(0.28, 0.55, 0.06), Vector3(0, 0.50, 0.67), wood_med)
			add_box(root, Vector3(0.25, 0.25, 0.06), Vector3(-0.42, 0.86, 0.67), win_glow)
			add_box(root, Vector3(0.03, 0.26, 0.08), Vector3(-0.42, 0.86, 0.68), timber)
			add_box(root, Vector3(0.28, 0.08, 0.12), Vector3(-0.42, 0.71, 0.71), wood_med)
			add_sphere(root, 0.07, Vector3(-0.46, 0.78, 0.72), flower_red)
			add_sphere(root, 0.065, Vector3(-0.37, 0.77, 0.72), roof_straw)
			add_box(root, Vector3(0.25, 0.25, 0.06), Vector3(0.42, 0.86, 0.67), win_glow)
			add_box(root, Vector3(0.06, 0.25, 0.25), Vector3(0.72, 0.86, 0.0), win_glow)
			add_cyl(root, 0.13, 0.12, 0.28, Vector3(-0.78, 0.26, 0.36), wood_med, 7)
			add_warm_light(root, Vector3(0, 1.1, 0.78), Color(1.0, 0.74, 0.34), 1.1, 6.8)

		"well":
			add_cyl(root, 0.68, 0.72, 0.12, Vector3(0, 0.06, 0), stone_dark, 12)
			add_cyl(root, 0.58, 0.62, 0.58, Vector3(0, 0.32, 0), stone, 10)
			add_cyl(root, 0.44, 0.44, 0.52, Vector3(0, 0.33, 0), water_mat, 10)
			add_box(root, Vector3(0.10, 1.14, 0.10), Vector3(-0.48, 0.98, 0), timber)
			add_box(root, Vector3(0.10, 1.14, 0.10), Vector3(0.48, 0.98, 0), timber)
			add_cyl(root, 0.05, 0.05, 1.06, Vector3(0, 1.22, 0), wood_med, 6, Vector3(0, 0, 90))
			add_box(root, Vector3(0.04, 0.22, 0.04), Vector3(0.56, 1.14, 0), iron_mat)
			add_prism_roof(root, Vector3(1.36, 0.60, 1.16), Vector3(0, 1.80, 0), roof_straw)
			add_cyl(root, 0.12, 0.10, 0.24, Vector3(0, 0.86, 0), wood_med, 7)

		"warehouse":
			add_box(root, Vector3(1.76, 0.22, 1.66), Vector3(0, 0.11, 0), stone)
			add_box(root, Vector3(1.60, 1.10, 1.24), Vector3(0, 0.75, -0.12), wood_med)
			add_prism_roof(root, Vector3(1.80, 0.74, 1.48), Vector3(0, 1.64, -0.12), roof_straw)
			# Crates, Grain Sacks & Handcart outside
			add_box(root, Vector3(0.36, 0.36, 0.36), Vector3(-0.48, 0.39, 0.58), plaster)
			add_sphere(root, 0.18, Vector3(-0.10, 0.34, 0.60), roof_straw, Vector3(1.0, 1.2, 0.85))
			add_cyl(root, 0.15, 0.15, 0.40, Vector3(0.44, 0.41, 0.58), timber, 8)
			add_box(root, Vector3(0.44, 0.14, 0.32), Vector3(0.62, 0.34, 0.55), wood_med)

		"garden":
			var grass_lush := get_mat("garden_grass", Color(0.22, 0.60, 0.24), 0.85)
			var fl_pink := get_mat("fl_pink", Color(0.95, 0.38, 0.58), 0.7)
			var fl_gold := get_mat("fl_gold", Color(1.0, 0.82, 0.22), 0.7)
			add_box(root, Vector3(1.84, 0.14, 1.84), Vector3(0, 0.07, 0), stone)
			add_box(root, Vector3(1.62, 0.17, 1.62), Vector3(0, 0.10, 0), grass_lush)
			add_cyl(root, 0.40, 0.46, 0.34, Vector3(0, 0.25, 0), stone_dark, 10)
			add_cyl(root, 0.32, 0.32, 0.37, Vector3(0, 0.27, 0), water_mat, 10)
			add_box(root, Vector3(0.18, 0.48, 0.18), Vector3(0, 0.58, 0), win_glow)
			# Wooden Garden Pergola Arch
			add_box(root, Vector3(0.08, 0.95, 0.08), Vector3(-0.62, 0.55, 0.68), timber)
			add_box(root, Vector3(0.08, 0.95, 0.08), Vector3(0.62, 0.55, 0.68), timber)
			add_box(root, Vector3(1.38, 0.09, 0.12), Vector3(0, 1.02, 0.68), wood_med)
			add_warm_light(root, Vector3(0, 0.95, 0), Color(1.0, 0.84, 0.48), 1.35, 8.2)
			for c: Vector3 in [Vector3(-0.56, 0.25, -0.56), Vector3(0.56, 0.25, -0.56), Vector3(-0.56, 0.25, 0.45), Vector3(0.56, 0.25, 0.45)]:
				add_sphere(root, 0.21, c, fl_pink if c.x < 0.0 else fl_gold)
			add_box(root, Vector3(0.68, 0.18, 0.22), Vector3(0, 0.24, -0.64), wood_med)

		"wheat_field":
			add_box(root, Vector3(1.86, 0.08, 1.86), Vector3(0, 0.04, 0), soil_mat, Vector3.ZERO, false)
			for z_idx in range(-2, 3):
				add_box(root, Vector3(1.68, 0.06, 0.16), Vector3(0, 0.09, float(z_idx) * 0.34), timber, Vector3.ZERO, false)
			add_cyl(root, 0.04, 0.04, 0.95, Vector3(0, 0.50, 0), timber, 5)
			add_box(root, Vector3(0.58, 0.06, 0.06), Vector3(0, 0.76, 0), timber)
			add_sphere(root, 0.11, Vector3(0, 0.92, 0), roof_straw)
			add_cyl(root, 0.02, 0.22, 0.16, Vector3(0, 1.04, 0), roof_red, 6)
			var crops := Node3D.new()
			crops.name = "CropsRoot"
			var wheat_mat := get_mat("crop_wheat", Color(0.95, 0.79, 0.20), 0.80)
			for x_i in range(-2, 3):
				for z_i in range(-2, 3):
					if x_i == 0 and z_i == 0:
						continue
					add_box(crops, Vector3(0.11, 0.65, 0.11), Vector3(float(x_i) * 0.34, 0.32, float(z_i) * 0.34), wheat_mat, Vector3.ZERO, false)
			crops.scale = Vector3(1.0, 0.15, 1.0)
			root.add_child(crops)

		"veg_garden":
			add_box(root, Vector3(1.84, 0.09, 1.84), Vector3(0, 0.045, 0), soil_mat, Vector3.ZERO, false)
			add_box(root, Vector3(1.84, 0.22, 0.07), Vector3(0, 0.14, -0.88), wood_med)
			add_box(root, Vector3(1.84, 0.22, 0.07), Vector3(0, 0.14, 0.88), wood_med)
			add_cyl(root, 0.14, 0.13, 0.32, Vector3(-0.74, 0.24, -0.70), wood_med, 7)
			var crops := Node3D.new()
			crops.name = "CropsRoot"
			var cab_mat := get_mat("crop_cabbage", Color(0.26, 0.72, 0.24), 0.78)
			var pump_mat := get_mat("crop_pumpkin", Color(0.95, 0.48, 0.12), 0.72)
			for x_i in range(-1, 2):
				for z_i in range(-1, 2):
					var is_p := ((x_i + z_i) % 2 == 0)
					add_sphere(crops, 0.21, Vector3(float(x_i) * 0.50, 0.20, float(z_i) * 0.50), pump_mat if is_p else cab_mat)
			crops.scale = Vector3(1.0, 0.2, 1.0)
			root.add_child(crops)

		"lumber_hut":
			add_box(root, Vector3(1.56, 0.16, 1.50), Vector3(0, 0.08, 0), stone)
			add_box(root, Vector3(1.18, 0.88, 1.08), Vector3(-0.16, 0.60, -0.10), wood_med)
			add_prism_roof(root, Vector3(1.38, 0.62, 1.28), Vector3(-0.16, 1.33, -0.10), roof_straw)
			# Chopping block + Sawbuck (Sägebock) + Firewood stack
			add_cyl(root, 0.19, 0.21, 0.32, Vector3(0.56, 0.31, 0.42), timber, 7)
			add_box(root, Vector3(0.04, 0.28, 0.16), Vector3(0.56, 0.54, 0.42), iron_mat, Vector3(25, 0, 0))
			add_box(root, Vector3(0.46, 0.06, 0.06), Vector3(0.56, 0.38, -0.25), timber)
			for i in range(4):
				add_cyl(root, 0.10, 0.10, 0.66, Vector3(-0.40 + float(i % 2) * 0.22, 0.24 + float(i / 2) * 0.18, 0.56), timber, 6, Vector3(0, 0, 90))

		"mine":
			add_sphere(root, 0.88, Vector3(0, 0.52, -0.22), stone_dark, Vector3(1.10, 0.88, 0.86))
			add_box(root, Vector3(0.15, 1.00, 0.15), Vector3(-0.44, 0.50, 0.32), timber)
			add_box(root, Vector3(0.15, 1.00, 0.15), Vector3(0.44, 0.50, 0.32), timber)
			add_box(root, Vector3(1.08, 0.18, 0.20), Vector3(0, 1.00, 0.32), timber)
			var shaft_black := get_mat("shaft_black", Color(0.04, 0.04, 0.06), 0.98)
			add_box(root, Vector3(0.72, 0.84, 0.22), Vector3(0, 0.43, 0.25), shaft_black)
			# Iron Rails + Wheeled Minecart + Ore Mound + Hanging Lantern
			add_box(root, Vector3(0.06, 0.05, 1.02), Vector3(-0.18, 0.05, 0.56), iron_mat)
			add_box(root, Vector3(0.06, 0.05, 1.02), Vector3(0.18, 0.05, 0.56), iron_mat)
			add_box(root, Vector3(0.44, 0.30, 0.50), Vector3(0, 0.26, 0.68), iron_mat)
			var ore_m := get_mat("iron_ore", Color(0.86, 0.50, 0.22), 0.34, 0.75)
			add_sphere(root, 0.20, Vector3(0, 0.43, 0.68), ore_m)
			add_box(root, Vector3(0.14, 0.18, 0.14), Vector3(0.44, 0.82, 0.44), win_glow)
			add_warm_light(root, Vector3(0.46, 0.96, 0.48), Color(1.0, 0.72, 0.30), 1.1, 6.0)

		"hunter_hut":
			add_box(root, Vector3(1.48, 0.16, 1.48), Vector3(0, 0.08, 0), stone)
			add_box(root, Vector3(1.20, 0.90, 1.10), Vector3(0, 0.61, -0.08), timber)
			add_prism_roof(root, Vector3(1.40, 0.66, 1.30), Vector3(0, 1.38, -0.08), roof_straw)
			add_box(root, Vector3(0.44, 0.08, 0.08), Vector3(0, 1.18, 0.50), plaster, Vector3(0, 0, 22))
			add_box(root, Vector3(0.44, 0.08, 0.08), Vector3(0, 1.18, 0.50), plaster, Vector3(0, 0, -22))
			add_cyl(root, 0.22, 0.22, 0.06, Vector3(0.54, 0.42, 0.56), roof_red, 10, Vector3(75, 0, 0))

		"fisher_dock":
			add_box(root, Vector3(1.76, 0.14, 1.76), Vector3(0, 0.16, 0), wood_med)
			for px in [-0.70, 0.70]:
				for pz in [-0.70, 0.70]:
					add_cyl(root, 0.09, 0.10, 1.0, Vector3(px, -0.22, pz), timber, 6)
			add_box(root, Vector3(0.78, 0.68, 0.78), Vector3(-0.35, 0.56, -0.35), wood_med)
			add_prism_roof(root, Vector3(0.95, 0.44, 0.95), Vector3(-0.35, 1.10, -0.35), roof_blue)
			add_cyl(root, 0.16, 0.13, 0.26, Vector3(0.42, 0.35, 0.40), roof_straw, 7)
			# Moored Wooden Rowboat beside dock!
			add_sphere(root, 0.34, Vector3(0.58, 0.02, -0.36), timber, Vector3(0.62, 0.38, 1.35))

		"smithy":
			add_box(root, Vector3(1.74, 0.22, 1.68), Vector3(0, 0.11, 0), stone_dark)
			add_box(root, Vector3(1.08, 1.12, 1.32), Vector3(-0.26, 0.77, -0.08), stone)
			add_prism_roof(root, Vector3(1.30, 0.62, 1.50), Vector3(-0.26, 1.60, -0.08), roof_red)
			add_box(root, Vector3(0.60, 1.76, 0.60), Vector3(0.46, 1.04, -0.38), stone_dark)
			add_box(root, Vector3(0.35, 0.32, 0.20), Vector3(0.46, 0.50, -0.08), fire_glow)
			add_fire_particles(root, Vector3(0.46, 0.52, -0.02), 0.78)
			add_smoke_particles(root, Vector3(0.46, 1.96, -0.38), true)
			# Anvil + Grindstone Wheel (Schleifstein) + Quench Tub + Weapon Rack
			add_cyl(root, 0.16, 0.18, 0.28, Vector3(0.46, 0.34, 0.42), timber, 7)
			add_box(root, Vector3(0.38, 0.18, 0.16), Vector3(0.46, 0.55, 0.42), iron_mat)
			add_cyl(root, 0.18, 0.18, 0.07, Vector3(-0.55, 0.42, 0.66), stone, 10, Vector3(0, 0, 90))
			add_cyl(root, 0.15, 0.14, 0.32, Vector3(0.05, 0.36, 0.58), wood_med, 8)
			add_warm_light(root, Vector3(0.46, 0.88, 0.20), Color(1.0, 0.52, 0.16), 1.85, 8.5)

		"watchtower":
			add_box(root, Vector3(1.44, 1.54, 1.44), Vector3(0, 0.77, 0), stone_dark)
			add_box(root, Vector3(1.28, 1.30, 1.28), Vector3(0, 2.12, 0), timber)
			add_box(root, Vector3(1.58, 0.24, 1.58), Vector3(0, 2.84, 0), wood_med)
			for bx in [-0.60, 0.60]:
				for bz in [-0.60, 0.60]:
					add_box(root, Vector3(0.24, 0.54, 0.24), Vector3(bx, 3.14, bz), timber)
			add_cyl(root, 0.05, 1.14, 1.14, Vector3(0, 3.58, 0), roof_red, 4, Vector3(0, 45, 0))
			add_box(root, Vector3(0.08, 0.44, 0.08), Vector3(0.74, 2.62, 0.74), timber, Vector3(20, 0, -20))
			add_sphere(root, 0.14, Vector3(0.82, 2.85, 0.82), fire_glow)
			add_fire_particles(root, Vector3(0.82, 2.90, 0.82), 0.88)
			add_warm_light(root, Vector3(0.85, 2.95, 0.85), Color(1.0, 0.68, 0.28), 2.1, 14.5)

	_add_upgrade_tier_ornaments(root, b_type, level)
	return root

static func _add_upgrade_tier_ornaments(root: Node3D, b_type: String, level: int) -> void:
	if level <= 1:
		return
	var gold_mat := get_mat("tier_gold", Color(0.98, 0.82, 0.22), 0.30, 0.75, Color(0.95, 0.76, 0.16), 0.35)
	var marble_mat := get_mat("tier_marble", Color(0.84, 0.85, 0.89), 0.65, 0.1)

	var crest_y := 2.15
	match b_type:
		"town_center": crest_y = 4.25
		"watchtower": crest_y = 4.25
		"wheat_field", "veg_garden": crest_y = 1.22
		"garden": crest_y = 1.20
		"fisher_dock": crest_y = 1.42
		"mine": crest_y = 1.32
		_: crest_y = 2.12

	if b_type not in ["wheat_field", "veg_garden", "fisher_dock", "town_center"]:
		add_box(root, Vector3(1.68, 0.08, 1.58), Vector3(0, 0.04, 0), marble_mat)

	# Visible golden tier stars/spires above upgraded buildings (2 stars for Lv2, 3 stars + royal banner for Lv3!)
	var star_count := level
	for i in range(star_count):
		var ox := (float(i) - float(star_count - 1) * 0.5) * 0.28
		var sz := 0.13 if (level == 3 and i == 1) else 0.095
		add_box(root, Vector3(sz, sz, sz), Vector3(ox, crest_y + (0.06 if i == 1 and level == 3 else 0.0), 0), gold_mat, Vector3(45, 45, 0))
	if level == 3 and b_type not in ["wheat_field", "veg_garden"]:
		add_cyl(root, 0.02, 0.14, 0.32, Vector3(0, crest_y - 0.16, 0), gold_mat, 6)

static func create_villager_rig(seed_id: int) -> Dictionary:
	var root := Node3D.new()
	var body_piv := Node3D.new()
	root.add_child(body_piv)

	var tunic_colors: Array[Color] = [
		Color(0.22, 0.46, 0.78), Color(0.76, 0.26, 0.22), Color(0.24, 0.58, 0.30),
		Color(0.72, 0.56, 0.20), Color(0.54, 0.30, 0.66), Color(0.22, 0.60, 0.64)
	]
	var c_idx := posmod(seed_id, tunic_colors.size())
	var tunic_mat := get_mat("vil_tunic_" + str(c_idx), tunic_colors[c_idx], 0.85)
	var skin_mat := get_mat("vil_skin", Color(0.94, 0.76, 0.62), 0.78)
	var pants_mat := get_mat("vil_pants", Color(0.28, 0.22, 0.16), 0.90)
	var belt_mat := get_mat("vil_belt", Color(0.20, 0.13, 0.08), 0.88)
	var gold_mat := get_mat("vil_gold", Color(0.95, 0.78, 0.22), 0.4, 0.6)
	var eye_mat := get_mat("vil_eye", Color(0.10, 0.10, 0.12), 0.5)
	var hair_mat := get_mat("vil_hair_" + str(seed_id % 3), [Color(0.32, 0.20, 0.10), Color(0.78, 0.62, 0.24), Color(0.16, 0.14, 0.13)][seed_id % 3], 0.88)
	var steel_mat := get_mat("vil_steel", Color(0.80, 0.84, 0.90), 0.28, 0.85)
	var wood_mat := get_mat("b_wood_med", Color(0.54, 0.37, 0.20), 0.88)

	add_box(body_piv, Vector3(0.35, 0.45, 0.23), Vector3(0, 0.64, 0), tunic_mat)
	add_box(body_piv, Vector3(0.37, 0.07, 0.25), Vector3(0, 0.52, 0), belt_mat)
	add_box(body_piv, Vector3(0.08, 0.08, 0.04), Vector3(0, 0.52, 0.12), gold_mat)

	var head := Node3D.new()
	head.position = Vector3(0, 0.99, 0)
	body_piv.add_child(head)
	add_sphere(head, 0.16, Vector3.ZERO, skin_mat)
	add_box(head, Vector3(0.035, 0.035, 0.03), Vector3(-0.055, 0.02, 0.145), eye_mat)
	add_box(head, Vector3(0.035, 0.035, 0.03), Vector3(0.055, 0.02, 0.145), eye_mat)
	add_sphere(head, 0.165, Vector3(0, 0.04, -0.02), hair_mat, Vector3(1.02, 0.82, 1.02))

	var helmet := Node3D.new()
	helmet.visible = false
	head.add_child(helmet)
	add_sphere(helmet, 0.175, Vector3(0, 0.05, 0), steel_mat, Vector3(1.05, 0.88, 1.05))
	add_cyl(helmet, 0.23, 0.25, 0.04, Vector3(0, 0.04, 0), steel_mat, 10)

	var leg_l := Node3D.new()
	leg_l.position = Vector3(-0.09, 0.42, 0)
	body_piv.add_child(leg_l)
	add_box(leg_l, Vector3(0.11, 0.34, 0.12), Vector3(0, -0.17, 0), pants_mat)
	add_box(leg_l, Vector3(0.12, 0.10, 0.16), Vector3(0, -0.36, 0.02), belt_mat)

	var leg_r := Node3D.new()
	leg_r.position = Vector3(0.09, 0.42, 0)
	body_piv.add_child(leg_r)
	add_box(leg_r, Vector3(0.11, 0.34, 0.12), Vector3(0, -0.17, 0), pants_mat)
	add_box(leg_r, Vector3(0.12, 0.10, 0.16), Vector3(0, -0.36, 0.02), belt_mat)

	var arm_l := Node3D.new()
	arm_l.position = Vector3(-0.23, 0.82, 0)
	body_piv.add_child(arm_l)
	add_box(arm_l, Vector3(0.10, 0.36, 0.10), Vector3(0, -0.16, 0), skin_mat)

	var shield := Node3D.new()
	shield.position = Vector3(-0.07, -0.18, 0.10)
	shield.visible = false
	arm_l.add_child(shield)
	add_cyl(shield, 0.22, 0.22, 0.05, Vector3.ZERO, tunic_mat, 10, Vector3(0, 0, 90))
	add_cyl(shield, 0.235, 0.235, 0.03, Vector3(0.01, 0, 0), wood_mat, 10, Vector3(0, 0, 90))
	add_cyl(shield, 0.07, 0.07, 0.08, Vector3(-0.02, 0, 0), steel_mat, 8, Vector3(0, 0, 90))

	var arm_r := Node3D.new()
	arm_r.position = Vector3(0.23, 0.82, 0)
	body_piv.add_child(arm_r)
	add_box(arm_r, Vector3(0.10, 0.36, 0.10), Vector3(0, -0.16, 0), skin_mat)

	var tool_axe := Node3D.new()
	tool_axe.position = Vector3(0, -0.30, 0.10)
	tool_axe.visible = false
	arm_r.add_child(tool_axe)
	add_box(tool_axe, Vector3(0.04, 0.04, 0.44), Vector3(0, 0, 0.14), wood_mat)
	add_box(tool_axe, Vector3(0.04, 0.20, 0.15), Vector3(0, -0.06, 0.30), steel_mat)

	var tool_hammer := Node3D.new()
	tool_hammer.position = Vector3(0, -0.30, 0.10)
	tool_hammer.visible = false
	arm_r.add_child(tool_hammer)
	add_box(tool_hammer, Vector3(0.04, 0.04, 0.36), Vector3(0, 0, 0.12), wood_mat)
	add_box(tool_hammer, Vector3(0.14, 0.12, 0.12), Vector3(0, 0, 0.28), steel_mat)

	var tool_pick := Node3D.new()
	tool_pick.position = Vector3(0, -0.30, 0.10)
	tool_pick.visible = false
	arm_r.add_child(tool_pick)
	add_box(tool_pick, Vector3(0.04, 0.04, 0.42), Vector3(0, 0, 0.14), wood_mat)
	add_box(tool_pick, Vector3(0.04, 0.34, 0.06), Vector3(0, 0, 0.32), steel_mat)

	var tool_rod := Node3D.new()
	tool_rod.position = Vector3(0, -0.28, 0.12)
	tool_rod.visible = false
	arm_r.add_child(tool_rod)
	add_box(tool_rod, Vector3(0.03, 0.03, 1.18), Vector3(0, 0.22, 0.48), wood_mat, Vector3(-24, 0, 0))
	var bob_mat := get_mat("bobber_red", Color(0.95, 0.22, 0.20), 0.5)
	add_sphere(tool_rod, 0.05, Vector3(0, -0.18, 1.02), bob_mat)

	var sword := Node3D.new()
	sword.position = Vector3(0, -0.30, 0.10)
	sword.visible = false
	arm_r.add_child(sword)
	add_box(sword, Vector3(0.20, 0.045, 0.045), Vector3(0, 0, 0.06), gold_mat)
	add_box(sword, Vector3(0.06, 0.03, 0.62), Vector3(0, 0, 0.38), steel_mat)

	var slash_arc := Node3D.new()
	slash_arc.position = Vector3(0, 0.68, 0.55)
	slash_arc.visible = false
	body_piv.add_child(slash_arc)
	var slash_mat := get_mat("slash_glow", Color(1.0, 0.92, 0.55), 0.2, 0.0, Color(1.0, 0.85, 0.35), 2.5)
	add_cyl(slash_arc, 0.58, 0.58, 0.03, Vector3.ZERO, slash_mat, 10, Vector3(12, 0, -22))

	var carry_box := Node3D.new()
	carry_box.position = Vector3(0, 0.68, 0.26)
	carry_box.visible = false
	body_piv.add_child(carry_box)
	add_box(carry_box, Vector3(0.28, 0.22, 0.24), Vector3.ZERO, wood_mat)

	var badge_mat := StandardMaterial3D.new()
	badge_mat.albedo_color = Color(0.3, 0.9, 0.4)
	badge_mat.emission_enabled = true
	badge_mat.emission = Color(0.3, 0.9, 0.4)
	badge_mat.emission_energy_multiplier = 0.9
	var badge := add_sphere(root, 0.085, Vector3(0, 1.48, 0), badge_mat)
	badge.visible = false

	var hp_ui := add_hp_bar(root, 1.65, 0.62)

	return {
		"root": root,
		"body": body_piv,
		"head": head,
		"helmet": helmet,
		"arm_l": arm_l,
		"arm_r": arm_r,
		"leg_l": leg_l,
		"leg_r": leg_r,
		"tool_axe": tool_axe,
		"tool_hammer": tool_hammer,
		"tool_pick": tool_pick,
		"tool_rod": tool_rod,
		"sword": sword,
		"slash_arc": slash_arc,
		"shield": shield,
		"carry_box": carry_box,
		"badge": badge,
		"badge_mat": badge_mat,
		"hp_bar": hp_ui
	}

static func create_animal_rig(is_boar: bool) -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	if is_boar:
		var boar_mat := get_mat("ani_boar", Color(0.32, 0.22, 0.16), 0.92)
		var tusk_mat := get_mat("ani_tusk", Color(0.94, 0.92, 0.84), 0.6)
		add_box(body, Vector3(0.36, 0.34, 0.62), Vector3(0, 0.34, 0), boar_mat)
		add_box(body, Vector3(0.26, 0.24, 0.26), Vector3(0, 0.34, 0.38), boar_mat)
		add_box(body, Vector3(0.05, 0.12, 0.05), Vector3(-0.12, 0.28, 0.50), tusk_mat, Vector3(25, 0, -15))
		add_box(body, Vector3(0.05, 0.12, 0.05), Vector3(0.12, 0.28, 0.50), tusk_mat, Vector3(25, 0, 15))
		for lx in [-0.12, 0.12]:
			for lz in [-0.20, 0.20]:
				add_box(body, Vector3(0.08, 0.22, 0.08), Vector3(lx, 0.11, lz), boar_mat)
	else:
		var deer_mat := get_mat("ani_deer", Color(0.66, 0.43, 0.22), 0.86)
		var antler_mat := get_mat("ani_antler", Color(0.88, 0.80, 0.64), 0.82)
		add_box(body, Vector3(0.30, 0.32, 0.68), Vector3(0, 0.52, 0), deer_mat)
		add_sphere(body, 0.08, Vector3(0, 0.58, -0.36), antler_mat)
		add_box(body, Vector3(0.16, 0.36, 0.16), Vector3(0, 0.76, 0.28), deer_mat, Vector3(-18, 0, 0))
		add_box(body, Vector3(0.18, 0.18, 0.28), Vector3(0, 0.94, 0.38), deer_mat)
		add_box(body, Vector3(0.36, 0.05, 0.05), Vector3(0, 1.12, 0.34), antler_mat)
		add_box(body, Vector3(0.05, 0.24, 0.05), Vector3(-0.16, 1.22, 0.34), antler_mat)
		add_box(body, Vector3(0.05, 0.24, 0.05), Vector3(0.16, 1.22, 0.34), antler_mat)
		for lx in [-0.11, 0.11]:
			for lz in [-0.24, 0.24]:
				add_box(body, Vector3(0.07, 0.42, 0.07), Vector3(lx, 0.21, lz), deer_mat)
	return {"root": root, "body": body}

static func create_monster_rig(m_type: int) -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var arm_l := Node3D.new()
	var arm_r := Node3D.new()
	var eye_red := get_mat("mon_eye_red", Color(1.0, 0.18, 0.12), 0.2, 0.0, Color(1.0, 0.15, 0.10), 2.8)
	var eye_yel := get_mat("mon_eye_yel", Color(1.0, 0.85, 0.15), 0.2, 0.0, Color(1.0, 0.80, 0.10), 2.5)
	var iron_mat := get_mat("b_iron", Color(0.70, 0.74, 0.80), 0.38, 0.80)

	match m_type:
		GameData.MonsterType.WOLF:
			var wolf_mat := get_mat("mon_wolf", Color(0.18, 0.20, 0.25), 0.88)
			add_box(body, Vector3(0.32, 0.32, 0.72), Vector3(0, 0.40, 0), wolf_mat)
			add_box(body, Vector3(0.26, 0.24, 0.34), Vector3(0, 0.48, 0.44), wolf_mat)
			add_box(body, Vector3(0.06, 0.12, 0.06), Vector3(-0.09, 0.64, 0.36), wolf_mat)
			add_box(body, Vector3(0.06, 0.12, 0.06), Vector3(0.09, 0.64, 0.36), wolf_mat)
			add_box(body, Vector3(0.05, 0.05, 0.05), Vector3(-0.07, 0.53, 0.61), eye_yel)
			add_box(body, Vector3(0.05, 0.05, 0.05), Vector3(0.07, 0.53, 0.61), eye_yel)
			add_box(body, Vector3(0.10, 0.10, 0.38), Vector3(0, 0.44, -0.46), wolf_mat, Vector3(-25, 0, 0))
			for lx in [-0.11, 0.11]:
				for lz in [-0.24, 0.24]:
					add_box(body, Vector3(0.08, 0.30, 0.08), Vector3(lx, 0.15, lz), wolf_mat)
			body.add_child(arm_l)
			body.add_child(arm_r)

		GameData.MonsterType.ZOMBIE:
			var z_skin := get_mat("mon_zombie_skin", Color(0.32, 0.56, 0.28), 0.88)
			var z_rags := get_mat("mon_zombie_rags", Color(0.26, 0.22, 0.28), 0.92)
			add_box(body, Vector3(0.36, 0.46, 0.24), Vector3(0, 0.64, 0), z_rags)
			add_box(body, Vector3(0.28, 0.28, 0.28), Vector3(0, 1.00, 0.05), z_skin)
			add_box(body, Vector3(0.05, 0.05, 0.05), Vector3(-0.07, 1.02, 0.20), eye_red)
			add_box(body, Vector3(0.05, 0.05, 0.05), Vector3(0.07, 1.02, 0.20), eye_red)
			add_box(body, Vector3(0.12, 0.40, 0.12), Vector3(-0.10, 0.20, 0), z_rags)
			add_box(body, Vector3(0.12, 0.40, 0.12), Vector3(0.10, 0.20, 0), z_rags)
			arm_l.position = Vector3(-0.24, 0.80, 0)
			arm_r.position = Vector3(0.24, 0.80, 0)
			arm_l.rotation_degrees.x = -78.0
			arm_r.rotation_degrees.x = -78.0
			add_box(arm_l, Vector3(0.10, 0.38, 0.10), Vector3(0, -0.18, 0), z_skin)
			add_box(arm_r, Vector3(0.10, 0.38, 0.10), Vector3(0, -0.18, 0), z_skin)
			body.add_child(arm_l)
			body.add_child(arm_r)

		GameData.MonsterType.SKELETON:
			var bone := get_mat("mon_bone", Color(0.90, 0.88, 0.80), 0.75)
			add_box(body, Vector3(0.08, 0.44, 0.08), Vector3(0, 0.64, 0), bone)
			for r_y in [0.54, 0.66, 0.78]:
				add_box(body, Vector3(0.30, 0.05, 0.16), Vector3(0, r_y, 0), bone)
			add_box(body, Vector3(0.25, 0.26, 0.25), Vector3(0, 1.02, 0), bone)
			add_box(body, Vector3(0.05, 0.05, 0.05), Vector3(-0.06, 1.03, 0.13), eye_red)
			add_box(body, Vector3(0.05, 0.05, 0.05), Vector3(0.06, 1.03, 0.13), eye_red)
			add_box(body, Vector3(0.07, 0.42, 0.07), Vector3(-0.09, 0.21, 0), bone)
			add_box(body, Vector3(0.07, 0.42, 0.07), Vector3(0.09, 0.21, 0), bone)
			arm_l.position = Vector3(-0.20, 0.82, 0)
			arm_r.position = Vector3(0.20, 0.82, 0)
			add_box(arm_l, Vector3(0.06, 0.36, 0.06), Vector3(0, -0.18, 0), bone)
			add_cyl(arm_l, 0.16, 0.16, 0.04, Vector3(-0.05, -0.22, 0.08), iron_mat, 8, Vector3(0, 0, 90))
			add_box(arm_r, Vector3(0.06, 0.36, 0.06), Vector3(0, -0.18, 0), bone)
			add_box(arm_r, Vector3(0.05, 0.05, 0.54), Vector3(0, -0.32, 0.26), iron_mat)
			body.add_child(arm_l)
			body.add_child(arm_r)

		GameData.MonsterType.RAIDER:
			var cloak := get_mat("mon_raider", Color(0.45, 0.11, 0.13), 0.86)
			var dark := get_mat("mon_leather", Color(0.18, 0.15, 0.14), 0.90)
			add_box(body, Vector3(0.38, 0.48, 0.26), Vector3(0, 0.66, 0), cloak)
			add_sphere(body, 0.18, Vector3(0, 1.02, 0), dark)
			add_cyl(body, 0.02, 0.05, 0.18, Vector3(-0.14, 1.16, 0), iron_mat, 5, Vector3(0, 0, 32))
			add_cyl(body, 0.02, 0.05, 0.18, Vector3(0.14, 1.16, 0), iron_mat, 5, Vector3(0, 0, -32))
			add_box(body, Vector3(0.05, 0.04, 0.05), Vector3(-0.06, 1.02, 0.16), eye_yel)
			add_box(body, Vector3(0.05, 0.04, 0.05), Vector3(0.06, 1.02, 0.16), eye_yel)
			add_box(body, Vector3(0.12, 0.42, 0.12), Vector3(-0.10, 0.21, 0), dark)
			add_box(body, Vector3(0.12, 0.42, 0.12), Vector3(0.10, 0.21, 0), dark)
			arm_l.position = Vector3(-0.25, 0.84, 0)
			arm_r.position = Vector3(0.25, 0.84, 0)
			add_box(arm_l, Vector3(0.11, 0.36, 0.11), Vector3(0, -0.18, 0), cloak)
			add_box(arm_r, Vector3(0.11, 0.36, 0.11), Vector3(0, -0.18, 0), cloak)
			add_box(arm_r, Vector3(0.05, 0.24, 0.48), Vector3(0, -0.32, 0.24), iron_mat)
			body.add_child(arm_l)
			body.add_child(arm_r)

	var hp_ui := add_hp_bar(root, 1.52, 0.58)
	return {"root": root, "body": body, "arm_l": arm_l, "arm_r": arm_r, "hp_bar": hp_ui}

static func update_hp_bar(hp_ui: Dictionary, hp: float, max_hp: float) -> void:
	if hp_ui.is_empty():
		return
	var root_n: Node3D = hp_ui["root"]
	var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	root_n.visible = ratio < 0.99 and ratio > 0.0
	if root_n.visible:
		var piv: Node3D = hp_ui["piv"]
		piv.scale.x = maxf(0.02, ratio)
		var mat: StandardMaterial3D = hp_ui["mat"]
		mat.albedo_color = Color(0.95, 0.24, 0.18).lerp(Color(0.25, 0.92, 0.35), ratio)