class_name WorldEnvironmentController
extends Node3D

signal night_started(day_number: int)
signal dawn_started(day_number: int)
signal dusk_warning(day_number: int)
signal weather_changed(new_weather: int)
signal season_changed(new_season: int)
signal lightning_struck()

var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var sun_light: DirectionalLight3D
var moon_light: DirectionalLight3D
var rain_particles: CPUParticles3D
var snow_particles: CPUParticles3D
var firefly_particles: CPUParticles3D

var day_number: int = 1
var time_of_day: float = 8.5 # 0.0 .. 24.0; starts at bright 08:30 morning
var day_length_seconds: float = 150.0 # 2.5 minutes per full 24h cycle at 1x
var is_night: bool = false
var is_blood_moon: bool = false
var _dusk_warned: bool = false

var current_season: int = GameData.Season.SPRING
var _manual_season_override: int = -1
var current_weather: int = GameData.Weather.SUNNY
var _weather_timer: float = 52.0
var _lightning_flash: float = 0.0
var _lightning_cooldown: float = 6.0

func _ready() -> void:
	_setup_environment()
	_setup_lights()
	_setup_weather_particles()
	_apply_atmosphere(1.0)

func _setup_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.50, 0.85)
	sky_mat.sky_horizon_color = Color(0.68, 0.82, 0.94)
	sky_mat.ground_bottom_color = Color(0.14, 0.18, 0.13)
	sky_mat.ground_horizon_color = Color(0.55, 0.66, 0.60)
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.74)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.ssao_enabled = true
	env.ssao_radius = 1.15
	env.ssao_intensity = 1.65
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.06
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.78, 0.88)
	env.fog_density = 0.0016
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.07
	world_env.environment = env
	add_child(world_env)

func _setup_lights() -> void:
	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 135.0
	sun_light.shadow_bias = 0.04
	sun_light.shadow_normal_bias = 1.4
	sun_light.light_color = Color(1.0, 0.96, 0.86)
	sun_light.light_energy = 1.25
	add_child(sun_light)

	moon_light = DirectionalLight3D.new()
	moon_light.shadow_enabled = true
	moon_light.directional_shadow_max_distance = 120.0
	moon_light.light_color = Color(0.45, 0.60, 0.92)
	moon_light.light_energy = 0.0
	moon_light.rotation_degrees = Vector3(-48.0, -135.0, 0.0)
	add_child(moon_light)

func _setup_weather_particles() -> void:
	if DisplayServer.get_name() == "headless":
		return
	rain_particles = CPUParticles3D.new()
	rain_particles.emitting = false
	rain_particles.amount = 750
	rain_particles.lifetime = 1.05
	rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_particles.emission_box_extents = Vector3(34.0, 1.0, 34.0)
	rain_particles.direction = Vector3(-0.22, -1.0, 0.12).normalized()
	rain_particles.spread = 3.5
	rain_particles.gravity = Vector3.ZERO
	rain_particles.initial_velocity_min = 24.0
	rain_particles.initial_velocity_max = 30.0

	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.035, 0.65, 0.035)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.albedo_color = Color(0.72, 0.85, 1.0, 0.46)
	drop_mesh.material = drop_mat
	rain_particles.mesh = drop_mesh
	rain_particles.position = Vector3(0.0, 22.0, 0.0)

	snow_particles = CPUParticles3D.new()
	snow_particles.emitting = false
	snow_particles.amount = 420
	snow_particles.lifetime = 3.6
	snow_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow_particles.emission_box_extents = Vector3(34.0, 1.0, 34.0)
	snow_particles.direction = Vector3(-0.28, -1.0, 0.18).normalized()
	snow_particles.spread = 22.0
	snow_particles.gravity = Vector3(0.0, -0.45, 0.0)
	snow_particles.initial_velocity_min = 3.8
	snow_particles.initial_velocity_max = 6.2
	var flake_mesh := SphereMesh.new()
	flake_mesh.radius = 0.055
	flake_mesh.height = 0.11
	flake_mesh.radial_segments = 6
	flake_mesh.rings = 4
	var flake_mat := StandardMaterial3D.new()
	flake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake_mat.albedo_color = Color(0.95, 0.98, 1.0)
	flake_mesh.material = flake_mat
	snow_particles.mesh = flake_mesh
	snow_particles.position = Vector3(0.0, 19.0, 0.0)

	firefly_particles = CPUParticles3D.new()
	firefly_particles.emitting = false
	firefly_particles.amount = 65
	firefly_particles.lifetime = 3.6
	firefly_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	firefly_particles.emission_box_extents = Vector3(26.0, 1.8, 26.0)
	firefly_particles.direction = Vector3(0.0, 1.0, 0.0)
	firefly_particles.spread = 180.0
	firefly_particles.gravity = Vector3(0.0, 0.05, 0.0)
	firefly_particles.initial_velocity_min = 0.25
	firefly_particles.initial_velocity_max = 0.65
	var ff_mesh := SphereMesh.new()
	ff_mesh.radius = 0.045
	ff_mesh.height = 0.09
	var ff_mat := StandardMaterial3D.new()
	ff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ff_mat.albedo_color = Color(0.85, 1.0, 0.38)
	ff_mesh.material = ff_mat
	firefly_particles.mesh = ff_mesh
	firefly_particles.position = Vector3(0.0, 1.4, 0.0)

	add_child(rain_particles)
	add_child(snow_particles)
	add_child(firefly_particles)

func is_blood_moon_day(d: int) -> bool:
	return d > 0 and (d % 5 == 0)

func compute_season_for_day(d: int) -> int:
	if _manual_season_override >= 0:
		return _manual_season_override
	return posmod((maxi(1, d) - 1) / 2, 4)

func set_season(s: int, lock_override: bool = false) -> void:
	if lock_override:
		_manual_season_override = s
	if current_season != s:
		current_season = s
		_refresh_precipitation_particles()
		season_changed.emit(current_season)
	else:
		_refresh_precipitation_particles()

func _refresh_precipitation_particles() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var is_win := (current_season == GameData.Season.WINTER)
	var precip := (current_weather == GameData.Weather.RAIN or current_weather == GameData.Weather.STORM)
	rain_particles.emitting = precip and not is_win
	rain_particles.amount = 1100 if current_weather == GameData.Weather.STORM else 680
	snow_particles.emitting = is_win

func update_cycle(delta: float, focus_pos: Vector3) -> void:
	if rain_particles != null and rain_particles.is_inside_tree():
		rain_particles.global_position = focus_pos + Vector3(3.0, 22.0, -2.0)
	if snow_particles != null and snow_particles.is_inside_tree():
		snow_particles.global_position = focus_pos + Vector3(2.0, 19.0, -1.5)
	if firefly_particles != null and firefly_particles.is_inside_tree():
		firefly_particles.global_position = focus_pos + Vector3(0.0, 1.5, 0.0)
		firefly_particles.emitting = is_night and current_season != GameData.Season.WINTER and current_weather in [GameData.Weather.SUNNY, GameData.Weather.FOG]

	var prev_time := time_of_day
	time_of_day += (24.0 / day_length_seconds) * delta
	if time_of_day >= 24.0:
		time_of_day -= 24.0
		day_number += 1
		_dusk_warned = false
		var next_s := compute_season_for_day(day_number)
		if next_s != current_season:
			current_season = next_s
			_refresh_precipitation_particles()
			season_changed.emit(current_season)

	if not _dusk_warned and prev_time < 18.5 and time_of_day >= 18.5:
		_dusk_warned = true
		dusk_warning.emit(day_number)

	var night_now := (time_of_day >= 20.5 or time_of_day < 5.5)
	if night_now and not is_night:
		is_night = true
		var active_day := day_number if time_of_day >= 20.5 else maxi(1, day_number - 1)
		is_blood_moon = is_blood_moon_day(active_day)
		night_started.emit(day_number)
	elif not night_now and is_night:
		is_night = false
		is_blood_moon = false
		dawn_started.emit(day_number)

	_weather_timer -= delta
	if _weather_timer <= 0.0:
		_pick_next_weather()

	if current_weather == GameData.Weather.STORM:
		_lightning_cooldown -= delta
		if _lightning_cooldown <= 0.0:
			_lightning_flash = 1.0
			_lightning_cooldown = randf_range(6.5, 15.0)
			lightning_struck.emit()
	if _lightning_flash > 0.0:
		_lightning_flash = maxf(0.0, _lightning_flash - delta * 4.5)

	_apply_atmosphere(delta)

func _pick_next_weather() -> void:
	_weather_timer = randf_range(36.0, 64.0)
	var roll := randf()
	var next_w := GameData.Weather.SUNNY
	if roll < 0.46:
		next_w = GameData.Weather.SUNNY
	elif roll < 0.74:
		next_w = GameData.Weather.RAIN
	elif roll < 0.90:
		next_w = GameData.Weather.FOG
	else:
		next_w = GameData.Weather.STORM
	if next_w != current_weather:
		current_weather = next_w
		_refresh_precipitation_particles()
		weather_changed.emit(current_weather)

func set_weather(w: int) -> void:
	current_weather = w
	_weather_timer = 50.0
	_refresh_precipitation_particles()
	weather_changed.emit(current_weather)

func get_crop_weather_multiplier(is_vegetable: bool, has_sun_blessing: bool = false) -> float:
	var w_mult := 1.0
	match current_weather:
		GameData.Weather.SUNNY:
			w_mult = 1.05 if is_vegetable else 1.22
		GameData.Weather.RAIN:
			w_mult = 1.32 if is_vegetable else 1.12
		GameData.Weather.FOG:
			w_mult = 0.92
		GameData.Weather.STORM:
			w_mult = 1.15 if is_vegetable else 0.95

	var s_mult := 1.0
	match current_season:
		GameData.Season.SPRING:
			s_mult = 1.20
		GameData.Season.SUMMER:
			s_mult = 1.28 if not is_vegetable else 1.15
		GameData.Season.AUTUMN:
			s_mult = 1.10
		GameData.Season.WINTER:
			# Winter frost halts normal crop growth unless Sonnensegen warms the valley
			s_mult = 0.42 if has_sun_blessing else 0.05

	var bless_mult := 1.35 if has_sun_blessing and current_season != GameData.Season.WINTER else 1.0
	return w_mult * s_mult * bless_mult

func get_time_string() -> String:
	var h := int(floor(time_of_day)) % 24
	var m := int(floor((time_of_day - floor(time_of_day)) * 60.0))
	return "%02d:%02d" % [h, m]

func _apply_atmosphere(delta: float) -> void:
	var sun_phase := ((time_of_day - 6.0) / 12.0) * PI
	var sun_elev := sin(sun_phase)
	var day_factor := clampf((sun_elev + 0.18) / 0.55, 0.0, 1.0)
	var dusk_factor := clampf(1.0 - absf(sun_elev) * 3.4, 0.0, 1.0)

	var pitch := clampf(-sun_elev * 62.0 - 10.0, -72.0, -14.0)
	var yaw := lerpf(-65.0, 115.0, clampf((time_of_day - 5.0) / 15.0, 0.0, 1.0))
	sun_light.rotation_degrees = Vector3(pitch, yaw, 0.0)

	var weather_dim := 1.0
	var target_fog := 0.0016
	if current_weather == GameData.Weather.RAIN:
		weather_dim = 0.68
		target_fog = 0.0065
	elif current_weather == GameData.Weather.FOG:
		weather_dim = 0.76
		target_fog = 0.0155
	elif current_weather == GameData.Weather.STORM:
		weather_dim = 0.50
		target_fog = 0.0105
	if current_season == GameData.Season.WINTER:
		target_fog = maxf(target_fog, 0.0038)

	var day_sun_col := Color(1.0, 0.96, 0.86)
	if current_season == GameData.Season.AUTUMN:
		day_sun_col = Color(1.0, 0.90, 0.74)
	elif current_season == GameData.Season.WINTER:
		day_sun_col = Color(0.92, 0.96, 1.0)
	var dusk_sun_col := Color(1.0, 0.54, 0.26)
	sun_light.light_color = day_sun_col.lerp(dusk_sun_col, dusk_factor)
	sun_light.light_energy = day_factor * 1.05 * weather_dim + _lightning_flash * 2.0
	sun_light.visible = sun_light.light_energy > 0.02

	if is_blood_moon:
		moon_light.light_color = Color(0.98, 0.24, 0.20)
		moon_light.light_energy = (1.0 - day_factor) * 0.72 * weather_dim + _lightning_flash * 1.4
	else:
		moon_light.light_color = Color(0.45, 0.60, 0.92)
		moon_light.light_energy = (1.0 - day_factor) * 0.48 * weather_dim + _lightning_flash * 1.4
	moon_light.visible = moon_light.light_energy > 0.02

	var sky_day_top := Color(0.22, 0.49, 0.86)
	var sky_night_top := Color(0.24, 0.03, 0.05) if is_blood_moon else Color(0.03, 0.05, 0.13)
	var sky_dusk_hor := Color(0.92, 0.46, 0.25)
	var sky_day_hor := Color(0.66, 0.81, 0.93)
	var sky_night_hor := Color(0.48, 0.09, 0.11) if is_blood_moon else Color(0.07, 0.11, 0.22)

	var top_col := sky_night_top.lerp(sky_day_top, day_factor)
	var hor_col := sky_night_hor.lerp(sky_day_hor, day_factor).lerp(sky_dusk_hor, dusk_factor * 0.72)
	if current_weather != GameData.Weather.SUNNY and not is_blood_moon:
		var overcast := Color(0.36, 0.41, 0.47) * lerpf(0.28, 1.0, day_factor)
		top_col = top_col.lerp(overcast, 0.62)
		hor_col = hor_col.lerp(overcast, 0.68)

	sky_mat.sky_top_color = top_col
	sky_mat.sky_horizon_color = hor_col
	var env := world_env.environment
	env.fog_light_color = hor_col
	env.fog_density = lerpf(env.fog_density, target_fog, clampf(delta * 2.0, 0.05, 1.0))
	var night_amb := Color(0.36, 0.12, 0.14) if is_blood_moon else Color(0.18, 0.24, 0.38)
	env.ambient_light_color = night_amb.lerp(Color(0.66, 0.71, 0.76), day_factor)
	env.ambient_light_energy = lerpf(0.42 if is_blood_moon else 0.38, 0.62, day_factor) * weather_dim + _lightning_flash * 0.8
