class_name IsometricCameraRig
extends Node3D

var camera: Camera3D
var target_pos: Vector3 = Vector3.ZERO
var yaw_deg: float = 45.0
var target_yaw_deg: float = 45.0
var zoom_size: float = 28.0
var target_zoom_size: float = 28.0
var ortho_mode: bool = true

var _dragging_pan: bool = false
var _dragging_rot: bool = false
var _last_mouse: Vector2 = Vector2.ZERO
var map_half_extent: float = 54.0

func _ready() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = zoom_size
	camera.near = 0.5
	camera.far = 260.0
	camera.current = true
	add_child(camera)
	_update_camera_transform()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			target_zoom_size = clampf(target_zoom_size * 0.88, 11.0, 66.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			target_zoom_size = clampf(target_zoom_size * 1.13, 11.0, 66.0)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging_rot = mb.pressed
			_last_mouse = mb.position
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging_pan = mb.pressed
			_last_mouse = mb.position
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var delta_m := mm.position - _last_mouse
		_last_mouse = mm.position
		if _dragging_rot:
			target_yaw_deg -= delta_m.x * 0.35
		elif _dragging_pan and delta_m.length() > 0.5:
			var scale_factor := zoom_size / 820.0
			var forward := _flat_forward()
			var right := _flat_right()
			target_pos -= (right * delta_m.x - forward * delta_m.y) * scale_factor
			_clamp_target()
	elif event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_Q:
			target_yaw_deg -= 45.0
		elif ke.keycode == KEY_E:
			target_yaw_deg += 45.0
		elif ke.keycode == KEY_HOME or ke.keycode == KEY_SPACE:
			target_pos = Vector3(0.0, 0.5, 0.0)
		elif ke.keycode == KEY_P:
			ortho_mode = not ortho_mode
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL if ortho_mode else Camera3D.PROJECTION_PERSPECTIVE
			camera.fov = 34.0

func _process(delta: float) -> void:
	var real_dt := clampf(delta / maxf(0.001, Engine.time_scale if Engine.time_scale > 0.0 else 1.0), 0.0, 0.1)
	if Engine.time_scale == 0.0:
		real_dt = 0.016
	var move_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_dir.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_dir.y -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_dir.x += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_dir.x -= 1.0

	if move_dir.length_squared() > 0.0:
		move_dir = move_dir.normalized()
		var pan_speed := (16.0 + zoom_size * 0.55) * real_dt
		target_pos += (_flat_right() * move_dir.x + _flat_forward() * move_dir.y) * pan_speed
		_clamp_target()

	yaw_deg = lerpf(yaw_deg, target_yaw_deg, clampf(real_dt * 10.0, 0.0, 1.0))
	zoom_size = lerpf(zoom_size, target_zoom_size, clampf(real_dt * 11.0, 0.0, 1.0))
	global_position = global_position.lerp(target_pos, clampf(real_dt * 12.0, 0.0, 1.0))
	_update_camera_transform()

func _clamp_target() -> void:
	target_pos.x = clampf(target_pos.x, -map_half_extent, map_half_extent)
	target_pos.z = clampf(target_pos.z, -map_half_extent, map_half_extent)

func _flat_forward() -> Vector3:
	var rad := deg_to_rad(yaw_deg)
	return Vector3(-sin(rad), 0.0, -cos(rad)).normalized()

func _flat_right() -> Vector3:
	var rad := deg_to_rad(yaw_deg)
	return Vector3(cos(rad), 0.0, -sin(rad)).normalized()

func _update_camera_transform() -> void:
	rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	var dist := 78.0 if ortho_mode else zoom_size * 1.85
	var pitch_rad := deg_to_rad(37.5)
	camera.position = Vector3(0.0, sin(pitch_rad) * dist, cos(pitch_rad) * dist)
	camera.look_at(global_position, Vector3.UP)
	if ortho_mode:
		camera.size = zoom_size

func get_mouse_ray(screen_pos: Vector2) -> Dictionary:
	return {
		"origin": camera.project_ray_origin(screen_pos),
		"normal": camera.project_ray_normal(screen_pos)
	}
