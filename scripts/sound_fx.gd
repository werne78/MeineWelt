class_name SoundFX
extends Node

const SAMPLE_RATE: int = 22050

var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _sounds: Dictionary = {}
var _music_day: AudioStreamWAV
var _music_night: AudioStreamWAV
var _music_battle: AudioStreamWAV
var _rain_loop: AudioStreamWAV

var _next_idx: int = 0
var _cooldowns: Dictionary = {}
var _ambient_timer: float = 4.0
var _music_mode: int = 0 # 0 = day, 1 = night, 2 = battle

var muted: bool = false
var music_enabled: bool = true

func _ready() -> void:
	for i in range(14):
		var p := AudioStreamPlayer.new()
		p.volume_db = -9.0
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -14.5
	add_child(_music_player)

	_rain_player = AudioStreamPlayer.new()
	_rain_player.volume_db = -32.0
	add_child(_rain_player)

	if DisplayServer.get_name() == "headless":
		return

	_build_sfx_library()
	_music_day = _compose_medieval_music(false)
	_music_night = _compose_medieval_music(true)
	_music_battle = _compose_battle_music()
	_rain_loop = _synth_rain_loop(4.0)

	_rain_player.stream = _rain_loop
	_music_player.stream = _music_day
	_music_player.play()

func toggle_audio() -> bool:
	muted = not muted
	if muted:
		_music_player.stop()
		_rain_player.stop()
	else:
		if music_enabled and _music_day != null:
			_apply_music_stream(_music_mode)
	return not muted

func _apply_music_stream(mode: int) -> void:
	if not music_enabled or DisplayServer.get_name() == "headless":
		return
	match mode:
		2:
			_music_player.stream = _music_battle
			_music_player.volume_db = -13.5
		1:
			_music_player.stream = _music_night
			_music_player.volume_db = -15.5
		_:
			_music_player.stream = _music_day
			_music_player.volume_db = -14.5
	_music_player.play()

func update_environment_audio(delta: float, is_night: bool, weather: int, in_battle: bool = false) -> void:
	if DisplayServer.get_name() == "headless" or muted:
		return

	for k in _cooldowns.keys():
		_cooldowns[k] = maxf(0.0, float(_cooldowns[k]) - delta)

	var desired_mode := 2 if in_battle else (1 if is_night else 0)
	if desired_mode != _music_mode:
		_music_mode = desired_mode
		_apply_music_stream(_music_mode)
	elif music_enabled and not _music_player.playing:
		_music_player.play()

	var raining := (weather == GameData.Weather.RAIN or weather == GameData.Weather.STORM)
	if raining:
		if not _rain_player.playing:
			_rain_player.play()
		var target_db := -13.5 if weather == GameData.Weather.STORM else -18.0
		_rain_player.volume_db = lerpf(_rain_player.volume_db, target_db, clampf(delta * 2.5, 0.0, 1.0))
	else:
		if _rain_player.playing:
			_rain_player.volume_db = lerpf(_rain_player.volume_db, -40.0, clampf(delta * 3.0, 0.0, 1.0))
			if _rain_player.volume_db <= -38.0:
				_rain_player.stop()

	_ambient_timer -= delta
	if _ambient_timer <= 0.0:
		_ambient_timer = randf_range(4.5, 9.0)
		if is_night:
			play("owl" if randf() < 0.38 else "cricket", 0.08, -15.5)
		else:
			if weather == GameData.Weather.SUNNY:
				play("bird" if randf() < 0.72 else "wind", 0.11, -14.5)
			elif weather == GameData.Weather.FOG:
				play("wind", 0.09, -15.5)

func play(sound_name: String, pitch_var: float = 0.07, vol_db: float = -9.0) -> void:
	if muted or DisplayServer.get_name() == "headless" or not _sounds.has(sound_name):
		return
	if float(_cooldowns.get(sound_name, 0.0)) > 0.0:
		return
	_cooldowns[sound_name] = 0.06
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = _sounds[sound_name]
	p.volume_db = vol_db
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()

func play_at(sound_name: String, world_pos: Vector3, listener_pos: Vector3, pitch_var: float = 0.09) -> void:
	if muted or DisplayServer.get_name() == "headless" or not _sounds.has(sound_name):
		return
	if float(_cooldowns.get(sound_name, 0.0)) > 0.0:
		return
	var dist := Vector2(world_pos.x, world_pos.z).distance_to(Vector2(listener_pos.x, listener_pos.z))
	if dist > 40.0:
		return
	_cooldowns[sound_name] = 0.13
	var atten_db := lerpf(-8.5, -24.5, clampf(dist / 40.0, 0.0, 1.0))
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = _sounds[sound_name]
	p.volume_db = atten_db
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()

func _make_wav_mono(bytes: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav

func _build_sfx_library() -> void:
	_sounds["click"] = _synth_wood_knock(780.0, 0.04, 0.28)
	_sounds["place"] = _synth_wood_knock(215.0, 0.11, 0.44)
	_sounds["hammer"] = _synth_wood_knock(340.0, 0.085, 0.40)
	_sounds["chop"] = _synth_axe_chop()
	_sounds["tree_fall"] = _synth_tree_fall()
	_sounds["mine"] = _synth_metal_strike(1080.0, 0.18, 0.36)
	_sounds["coin_trade"] = _synth_metal_strike(1860.0, 0.22, 0.36)
	_sounds["sword_craft"] = _synth_anvil_double_ring()
	_sounds["shovel"] = _synth_granular_rustle(230.0, 0.15, 0.34)
	_sounds["harvest"] = _synth_granular_rustle(620.0, 0.16, 0.28)
	_sounds["splash"] = _synth_water_bubbles()
	_sounds["eat"] = _synth_eat_crunch()
	_sounds["sleep"] = _synth_chord([392.0, 329.63, 261.63], 0.34, 0.22)
	_sounds["play"] = _synth_chord([587.33, 739.99, 880.0, 1174.66], 0.30, 0.28)
	_sounds["magic_chime"] = _synth_chord([659.25, 987.77, 1318.5, 1567.98], 0.46, 0.32)
	_sounds["sword_swing"] = _synth_whoosh(0.12, 0.30)
	_sounds["hit"] = _synth_combat_clash()
	_sounds["arrow"] = _synth_bow_twang()
	_sounds["horn"] = _synth_war_horn()
	_sounds["wolf_howl"] = _synth_wolf_howl()
	_sounds["dawn"] = _synth_chord([440.0, 554.37, 659.25, 880.0], 0.65, 0.34)
	_sounds["build_done"] = _synth_chord([392.0, 493.88, 587.33, 783.99], 0.38, 0.34)
	_sounds["birth"] = _synth_chord([523.25, 659.25, 783.99, 1046.5], 0.44, 0.34)
	_sounds["save_load"] = _synth_chord([440.0, 659.25, 880.0], 0.30, 0.32)
	_sounds["bird"] = _synth_bird_chirp()
	_sounds["cricket"] = _synth_cricket_trill()
	_sounds["owl"] = _synth_owl_hoot()
	_sounds["wind"] = _synth_whoosh(0.65, 0.13)
	_sounds["thunder"] = _synth_thunder()

func _synth_wolf_howl() -> AudioStreamWAV:
	var duration := 1.05
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var tn := t / duration
		var curve := sin(minf(1.0, tn * 2.2) * PI * 0.5) * (1.0 - maxf(0.0, tn - 0.55) * 0.45)
		var f := lerpf(235.0, 445.0, curve) * (1.0 + sin(TAU * 5.2 * t) * 0.008)
		phase += TAU * f / float(SAMPLE_RATE)
		var env := sin(tn * PI)
		var sig := (sin(phase) * 0.68 + sin(phase * 2.0) * 0.22 + sin(phase * 3.0) * 0.08) * env * 0.28
		bytes.encode_s16(i * 2, clampi(int(sig * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_wood_knock(base_f: float, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(base_f * 17.0)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var click_env := exp(-t * 140.0)
		var body_env := exp(-t * 38.0)
		var sig := (
			sin(TAU * base_f * t) * 0.62 +
			sin(TAU * base_f * 1.56 * t) * 0.28 +
			sin(TAU * base_f * 2.38 * t) * 0.12
		) * body_env + rng.randf_range(-1.0, 1.0) * click_env * 0.45
		bytes.encode_s16(i * 2, clampi(int(sig * amp * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_axe_chop() -> AudioStreamWAV:
	var duration := 0.13
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4091
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		lp = lp * 0.55 + rng.randf_range(-1.0, 1.0) * 0.45
		var bite := lp * exp(-t * 65.0) * 0.85
		var trunk := (sin(TAU * 145.0 * t) + 0.5 * sin(TAU * 238.0 * t)) * exp(-t * 28.0) * 0.65
		bytes.encode_s16(i * 2, clampi(int((bite + trunk) * 0.48 * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_tree_fall() -> AudioStreamWAV:
	var duration := 0.52
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8821
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		lp = lp * 0.78 + rng.randf_range(-1.0, 1.0) * 0.22
		var creak := sin(TAU * (190.0 - t * 180.0) * t + sin(TAU * 28.0 * t) * 1.5) * exp(-t * 5.0) * 0.25
		var thud_t := maxf(0.0, t - 0.30)
		var thud := (sin(TAU * 68.0 * thud_t) + lp * 0.9) * (exp(-thud_t * 16.0) if t >= 0.30 else 0.0) * 0.65
		var leaves := lp * sin(clampf(t / duration, 0.0, 1.0) * PI) * 0.35
		bytes.encode_s16(i * 2, clampi(int((creak + thud + leaves) * 0.46 * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_metal_strike(base_f: float, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(base_f)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var ring := (
			sin(TAU * base_f * t) * exp(-t * 18.0) * 0.50 +
			sin(TAU * base_f * 1.53 * t) * exp(-t * 24.0) * 0.32 +
			sin(TAU * base_f * 2.19 * t) * exp(-t * 32.0) * 0.20 +
			sin(TAU * base_f * 2.87 * t) * exp(-t * 42.0) * 0.12
		)
		var clink := rng.randf_range(-1.0, 1.0) * exp(-t * 120.0) * 0.45
		bytes.encode_s16(i * 2, clampi(int((ring + clink) * amp * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_anvil_double_ring() -> AudioStreamWAV:
	var duration := 0.38
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var sig := 0.0
		for hit_t in [0.0, 0.13]:
			var ht: float = float(hit_t)
			if t >= ht:
				var dt: float = t - ht
				var f := 1180.0 if ht == 0.0 else 1480.0
				sig += (
					sin(TAU * f * dt) * exp(-dt * 12.0) * 0.55 +
					sin(TAU * f * 1.51 * dt) * exp(-dt * 18.0) * 0.30 +
					sin(TAU * f * 2.34 * dt) * exp(-dt * 26.0) * 0.18
				)
		bytes.encode_s16(i * 2, clampi(int(sig * 0.36 * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_granular_rustle(center_f: float, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(center_f * 3.0)
	var bp := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var tn := t / duration
		var env := sin(tn * PI) * (0.65 + 0.35 * sin(TAU * 26.0 * t))
		var n := rng.randf_range(-1.0, 1.0)
		bp = bp * 0.62 + n * 0.38
		var mod := bp * (0.55 + 0.45 * sin(TAU * center_f * t))
		bytes.encode_s16(i * 2, clampi(int(mod * env * amp * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_water_bubbles() -> AudioStreamWAV:
	var duration := 0.24
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6512
	var bubbles := [[0.0, 380.0, 720.0], [0.06, 510.0, 960.0], [0.12, 430.0, 840.0]]
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		lp = lp * 0.72 + rng.randf_range(-1.0, 1.0) * 0.28
		var sig := lp * exp(-t * 16.0) * 0.28
		for b in bubbles:
			var bt: float = float(b[0])
			if t >= bt and t < bt + 0.08:
				var dt := (t - bt) / 0.08
				var bf := lerpf(float(b[1]), float(b[2]), dt * dt)
				sig += sin(TAU * bf * (t - bt)) * sin(dt * PI) * 0.42
		bytes.encode_s16(i * 2, clampi(int(sig * 0.42 * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_eat_crunch() -> AudioStreamWAV:
	var duration := 0.20
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3319
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var bite1 := exp(-t * 45.0)
		var bite2 := exp(-maxf(0.0, t - 0.09) * 45.0) if t >= 0.09 else 0.0
		var sig := (rng.randf_range(-1.0, 1.0) * 0.45 + sin(TAU * 290.0 * t) * 0.55) * (bite1 + bite2 * 0.8)
		bytes.encode_s16(i * 2, clampi(int(sig * 0.28 * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_whoosh(duration: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9901
	var lp := 0.0
	for i in range(count):
		var tn := float(i) / float(count)
		var alpha := lerpf(0.88, 0.45, sin(tn * PI))
		lp = lp * alpha + rng.randf_range(-1.0, 1.0) * (1.0 - alpha)
		var env := pow(sin(tn * PI), 1.4)
		bytes.encode_s16(i * 2, clampi(int(lp * env * amp * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_combat_clash() -> AudioStreamWAV:
	var duration := 0.15
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7104
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var shield_thud := sin(TAU * 135.0 * t) * exp(-t * 34.0) * 0.55
		var blade_clang := (
			sin(TAU * 940.0 * t) * 0.4 +
			sin(TAU * 1490.0 * t) * 0.3 +
			sin(TAU * 2210.0 * t) * 0.2
		) * exp(-t * 26.0)
		var grit := rng.randf_range(-1.0, 1.0) * exp(-t * 90.0) * 0.35
		bytes.encode_s16(i * 2, clampi(int((shield_thud + blade_clang + grit) * 0.42 * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_bow_twang() -> AudioStreamWAV:
	var duration := 0.16
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5022
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var f := lerpf(165.0, 208.0, minf(1.0, t * 14.0))
		phase += TAU * f / float(SAMPLE_RATE)
		var string_sig := (sin(phase) + 0.45 * sin(phase * 2.0) + 0.22 * sin(phase * 3.0)) * exp(-t * 22.0)
		var air := rng.randf_range(-1.0, 1.0) * exp(-t * 45.0) * 0.35
		bytes.encode_s16(i * 2, clampi(int((string_sig * 0.6 + air) * 0.36 * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_war_horn() -> AudioStreamWAV:
	var duration := 0.85
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var tn := t / duration
		var env := clampf(t * 7.5, 0.0, 1.0) * pow(1.0 - tn, 0.85)
		var vib := 1.0 + sin(TAU * 4.8 * t) * 0.004
		var f := 146.83 * vib
		var brass := (
			sin(TAU * f * t) * 0.48 +
			sin(TAU * f * 2.0 * t) * 0.32 +
			sin(TAU * f * 3.0 * t) * 0.18 +
			sin(TAU * f * 1.5 * t) * 0.22
		)
		bytes.encode_s16(i * 2, clampi(int(brass * env * 0.36 * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_bird_chirp() -> AudioStreamWAV:
	var duration := 0.28
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var note2 := 1.18 if t > 0.48 else 1.0
		var f := lerpf(1720.0, 2480.0, sin(t * PI * 4.0) * 0.5 + 0.5) * note2
		phase += TAU * f / float(SAMPLE_RATE)
		var env := sin(t * PI) * 0.20
		bytes.encode_s16(i * 2, clampi(int(sin(phase) * env * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_cricket_trill() -> AudioStreamWAV:
	var duration := 0.22
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var pulse := maxf(0.0, sin(TAU * 34.0 * t))
		var sig := sin(TAU * 4120.0 * t) * pulse * sin((t / duration) * PI) * 0.11
		bytes.encode_s16(i * 2, clampi(int(sig * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_owl_hoot() -> AudioStreamWAV:
	var duration := 0.48
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var f := lerpf(385.0, 325.0, clampf(t / duration, 0.0, 1.0))
		phase += TAU * f / float(SAMPLE_RATE)
		var env := sin((t / duration) * PI) * (1.0 - 0.35 * sin(TAU * 3.0 * t))
		bytes.encode_s16(i * 2, clampi(int(sin(phase) * env * 0.18 * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_thunder() -> AudioStreamWAV:
	var duration := 1.15
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1209
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		lp = lp * 0.92 + rng.randf_range(-1.0, 1.0) * 0.08
		var crack := rng.randf_range(-1.0, 1.0) * exp(-t * 28.0) * 0.35
		var rumble := (lp * 2.4 + sin(TAU * 52.0 * t) * 0.35) * exp(-t * 2.4) * (0.7 + 0.3 * sin(TAU * 6.5 * t))
		bytes.encode_s16(i * 2, clampi(int((crack + rumble) * 0.48 * 32767.0), -32768, 32767))
	return _make_wav_mono(bytes)

func _synth_rain_loop(duration: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77123
	var lp := 0.0
	for i in range(count):
		var white := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.80 + white * 0.20
		var pat := 1.0 + (0.65 if rng.randf() < 0.004 else 0.0)
		var sample := clampi(int(lp * pat * 0.30 * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = bytes
	return wav

func _compose_battle_music() -> AudioStreamWAV:
	# 8-second driving medieval war-drum & Dorian siege ostinato loop
	var duration := 8.0
	var count := int(SAMPLE_RATE * duration)
	var buf_l := PackedFloat32Array()
	var buf_r := PackedFloat32Array()
	buf_l.resize(count)
	buf_r.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 5509
	# War drums every 0.5s with syncopated rim hits
	for beat in range(16):
		var t0 := float(beat) * 0.5
		var heavy := (beat % 2 == 0)
		var s_idx := int(t0 * float(SAMPLE_RATE))
		var d_len := int(0.34 * float(SAMPLE_RATE))
		for k in range(d_len):
			var idx_s := (s_idx + k) % count
			var tk := float(k) / float(SAMPLE_RATE)
			var df := lerpf(96.0 if heavy else 142.0, 52.0 if heavy else 78.0, minf(1.0, tk * 10.0))
			var env := exp(-tk * (11.0 if heavy else 18.0))
			var hit := (sin(TAU * df * tk) * 0.78 + rng.randf_range(-1.0, 1.0) * exp(-tk * 55.0) * 0.28) * env * (0.34 if heavy else 0.20)
			buf_l[idx_s] += hit * (1.05 if heavy else 0.85)
			buf_r[idx_s] += hit * (0.95 if heavy else 1.15)

	# Dorian minor string/horn motif (D2 - F2 - G2 - A2 - Bb2 - A2)
	var motif: Array = [
		[0.0, 146.83, 0.9], [1.0, 146.83, 0.45], [1.5, 174.61, 0.45],
		[2.0, 196.00, 0.9], [3.0, 220.00, 0.9],
		[4.0, 146.83, 0.9], [5.0, 233.08, 0.9],
		[6.0, 220.00, 0.9], [7.0, 164.81, 0.9]
	]
	for m in motif:
		var s_i := int(float(m[0]) * float(SAMPLE_RATE))
		var mf: float = float(m[1])
		var mdur: float = float(m[2])
		var mlen := int(mdur * float(SAMPLE_RATE))
		for k in range(mlen):
			var idx_s := (s_i + k) % count
			var tk := float(k) / float(SAMPLE_RATE)
			var tn := tk / mdur
			var env := clampf(tk * 28.0, 0.0, 1.0) * pow(1.0 - tn, 0.65)
			var sig := (sin(TAU * mf * tk) * 0.52 + sin(TAU * mf * 2.0 * tk) * 0.28 + sin(TAU * mf * 3.0 * tk) * 0.14) * env * 0.19
			buf_l[idx_s] += sig * 0.95
			buf_r[idx_s] += sig * 1.05

	var bytes := PackedByteArray()
	bytes.resize(count * 4)
	for i in range(count):
		bytes.encode_s16(i * 4, clampi(int(buf_l[i] * 0.68 * 32767.0), -32768, 32767))
		bytes.encode_s16(i * 4 + 2, clampi(int(buf_r[i] * 0.68 * 32767.0), -32768, 32767))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = true
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = bytes
	return wav

func _compose_medieval_music(night_mode: bool) -> AudioStreamWAV:
	var duration := 16.0
	var count := int(SAMPLE_RATE * duration)
	var buf_l := PackedFloat32Array()
	var buf_r := PackedFloat32Array()
	buf_l.resize(count)
	buf_r.resize(count)

	var notes: Array = []
	var chord_roots: Array = [146.83, 130.81, 196.00, 164.81] if not night_mode else [146.83, 110.00, 130.81, 146.83]
	var arps: Array = [
		[293.66, 349.23, 440.00, 523.25, 440.00, 349.23, 329.63, 440.00],
		[261.63, 329.63, 392.00, 523.25, 392.00, 329.63, 293.66, 392.00],
		[293.66, 392.00, 493.88, 587.33, 493.88, 392.00, 440.00, 392.00],
		[329.63, 440.00, 523.25, 440.00, 349.23, 329.63, 293.66, 440.00]
	]

	for bar in range(4):
		var bar_t := float(bar) * 4.0
		var root_f: float = float(chord_roots[bar])
		notes.append([bar_t, root_f, 0.24, -0.18])
		notes.append([bar_t, root_f * 1.5, 0.15, 0.18])
		if not night_mode:
			notes.append([bar_t + 2.0, root_f, 0.19, -0.12])

		var bar_arp: Array = arps[bar]
		for step in range(8):
			if night_mode and step % 2 == 1:
				continue
			var t0 := bar_t + float(step) * 0.5
			var f_note: float = float(bar_arp[step]) * (0.5 if night_mode and step >= 4 else 1.0)
			var pan := sin(float(step) * 0.9) * 0.28
			notes.append([t0, f_note, 0.19 if not night_mode else 0.16, pan])

	for n in notes:
		var start_i := int(float(n[0]) * float(SAMPLE_RATE))
		var freq: float = float(n[1])
		var amp: float = float(n[2])
		var pan_v: float = float(n[3])
		var gain_l := amp * clampf(1.0 - pan_v, 0.4, 1.2)
		var gain_r := amp * clampf(1.0 + pan_v, 0.4, 1.2)
		var note_len := int(SAMPLE_RATE * 1.75)
		for k in range(note_len):
			var idx_s := (start_i + k) % count
			var tk := float(k) / float(SAMPLE_RATE)
			var attack := minf(1.0, tk * 120.0)
			var env := attack * exp(-tk * 3.2)
			var p := TAU * freq * tk
			var sig := sin(p) + 0.38 * sin(p * 2.0) * exp(-tk * 5.2) + 0.14 * sin(p * 3.0) * exp(-tk * 8.5)
			buf_l[idx_s] += sig * env * gain_l
			buf_r[idx_s] += sig * env * gain_r

	if not night_mode:
		var flute_melody: Array = [
			[0.5, 587.33, 1.3], [2.0, 659.25, 0.9], [3.0, 523.25, 0.9],
			[4.5, 523.25, 1.4], [6.5, 587.33, 1.2],
			[8.5, 659.25, 1.2], [10.0, 587.33, 0.9], [11.0, 493.88, 0.9],
			[12.5, 440.00, 2.2]
		]
		for fm in flute_melody:
			var s_i := int(float(fm[0]) * float(SAMPLE_RATE))
			var ff: float = float(fm[1])
			var dur_f: float = float(fm[2])
			var fl_len := int(SAMPLE_RATE * dur_f)
			for k in range(fl_len):
				var idx_s := (s_i + k) % count
				var tk := float(k) / float(SAMPLE_RATE)
				var tn := tk / dur_f
				var env := sin(minf(1.0, tn * 5.0) * PI * 0.5) * sin(minf(1.0, (1.0 - tn) * 4.0) * PI * 0.5)
				var vib := 1.0 + sin(TAU * 5.1 * tk) * 0.0035
				var p := TAU * ff * vib * tk
				var fsig := (sin(p) + 0.14 * sin(p * 2.0)) * env * 0.105
				buf_l[idx_s] += fsig * 0.92
				buf_r[idx_s] += fsig * 1.08

	var d1 := int(0.18 * float(SAMPLE_RATE))
	var d2 := int(0.25 * float(SAMPLE_RATE))
	var bytes := PackedByteArray()
	bytes.resize(count * 4)
	for i in range(count):
		var out_l := buf_l[i] + buf_r[posmod(i - d1, count)] * 0.22
		var out_r := buf_r[i] + buf_l[posmod(i - d2, count)] * 0.22
		bytes.encode_s16(i * 4, clampi(int(out_l * 0.62 * 32767.0), -32768, 32767))
		bytes.encode_s16(i * 4 + 2, clampi(int(out_r * 0.62 * 32767.0), -32768, 32767))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = true
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	wav.data = bytes
	return wav

func _synth_chord(freqs: Array, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(max(1, count))
		var attack := clampf(t * 16.0, 0.0, 1.0)
		var env := attack * pow(1.0 - t, 1.5)
		var sig := 0.0
		for idx in range(freqs.size()):
			var f: float = float(freqs[idx])
			var delay := float(idx) * 0.045
			if t * duration >= delay:
				sig += sin(TAU * f * (float(i) / float(SAMPLE_RATE)))
		sig /= float(max(1, freqs.size()))
		var sample := clampi(int(sig * env * amp * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, sample)
	return _make_wav_mono(bytes)
