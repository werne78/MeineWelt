class_name IconFactory
extends RefCounted

static var _cache: Dictionary = {}

static func get_icon(key: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw_icon(img, key)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func _blend(img: Image, x: int, y: int, col: Color) -> void:
	if x < 0 or x >= 48 or y < 0 or y >= 48 or col.a <= 0.001:
		return
	var dst := img.get_pixel(x, y)
	var out_a := col.a + dst.a * (1.0 - col.a)
	if out_a <= 0.001:
		return
	var r := (col.r * col.a + dst.r * dst.a * (1.0 - col.a)) / out_a
	var g := (col.g * col.a + dst.g * dst.a * (1.0 - col.a)) / out_a
	var b := (col.b * col.a + dst.b * dst.a * (1.0 - col.a)) / out_a
	img.set_pixel(x, y, Color(r, g, b, out_a))

static func _circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var x0 := maxi(0, int(floor(cx - r - 1.0)))
	var x1 := mini(47, int(ceil(cx + r + 1.0)))
	var y0 := maxi(0, int(floor(cy - r - 1.0)))
	var y1 := mini(47, int(ceil(cy + r + 1.0)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := Vector2(float(x) + 0.5 - cx, float(y) + 0.5 - cy).length()
			var cov := clampf(r + 0.5 - d, 0.0, 1.0)
			if cov > 0.0:
				_blend(img, x, y, Color(col.r, col.g, col.b, col.a * cov))

static func _rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for y in range(maxi(0, y0), mini(48, y0 + h)):
		for x in range(maxi(0, x0), mini(48, x0 + w)):
			_blend(img, x, y, col)

static func _line(img: Image, a: Vector2, b: Vector2, radius: float, col: Color) -> void:
	var min_x := maxi(0, int(floor(minf(a.x, b.x) - radius - 1.0)))
	var max_x := mini(47, int(ceil(maxf(a.x, b.x) + radius + 1.0)))
	var min_y := maxi(0, int(floor(minf(a.y, b.y) - radius - 1.0)))
	var max_y := mini(47, int(ceil(maxf(a.y, b.y) + radius + 1.0)))
	var ab := b - a
	var ab_len2 := maxf(0.0001, ab.length_squared())
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var t := clampf((p - a).dot(ab) / ab_len2, 0.0, 1.0)
			var proj := a + ab * t
			var d := p.distance_to(proj)
			var cov := clampf(radius + 0.5 - d, 0.0, 1.0)
			if cov > 0.0:
				_blend(img, x, y, Color(col.r, col.g, col.b, col.a * cov))

static func _tri(img: Image, p0: Vector2, p1: Vector2, p2: Vector2, col: Color) -> void:
	var min_x := maxi(0, int(floor(minf(p0.x, minf(p1.x, p2.x)))))
	var max_x := mini(47, int(ceil(maxf(p0.x, maxf(p1.x, p2.x)))))
	var min_y := maxi(0, int(floor(minf(p0.y, minf(p1.y, p2.y)))))
	var max_y := mini(47, int(ceil(maxf(p0.y, maxf(p1.y, p2.y)))))
	var area := (p1.x - p0.x) * (p2.y - p0.y) - (p1.y - p0.y) * (p2.x - p0.x)
	if absf(area) < 0.001:
		return
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var w0 := (p1.x - p.x) * (p2.y - p.y) - (p1.y - p.y) * (p2.x - p.x)
			var w1 := (p2.x - p.x) * (p0.y - p.y) - (p2.y - p.y) * (p0.x - p.x)
			var w2 := (p0.x - p.x) * (p1.y - p.y) - (p0.y - p.y) * (p1.x - p.x)
			if (w0 >= 0.0 and w1 >= 0.0 and w2 >= 0.0) or (w0 <= 0.0 and w1 <= 0.0 and w2 <= 0.0):
				_blend(img, x, y, col)

static func _draw_icon(img: Image, key: String) -> void:
	var wood := Color(0.68, 0.45, 0.22)
	var wood_lt := Color(0.88, 0.72, 0.46)
	var wood_dk := Color(0.42, 0.26, 0.12)
	var stone := Color(0.68, 0.72, 0.78)
	var stone_dk := Color(0.45, 0.49, 0.55)
	var steel := Color(0.84, 0.88, 0.95)
	var gold := Color(0.98, 0.80, 0.24)
	var green := Color(0.28, 0.76, 0.32)
	var green_dk := Color(0.16, 0.48, 0.20)
	var red := Color(0.90, 0.28, 0.24)
	var blue := Color(0.28, 0.68, 0.98)
	var cyan := Color(0.32, 0.92, 1.0)
	var cream := Color(0.94, 0.90, 0.80)

	match key:
		"res_wood":
			_line(img, Vector2(10, 32), Vector2(36, 20), 6.5, wood_dk)
			_line(img, Vector2(10, 32), Vector2(36, 20), 5.0, wood)
			_circle(img, 10, 32, 5.2, wood_lt)
			_line(img, Vector2(13, 20), Vector2(38, 32), 5.8, wood_dk)
			_line(img, Vector2(13, 20), Vector2(38, 32), 4.5, wood)
			_circle(img, 38, 32, 4.6, wood_lt)

		"res_stone":
			_circle(img, 23, 27, 13.5, stone_dk)
			_circle(img, 21, 25, 11.0, stone)
			_circle(img, 31, 30, 8.5, stone_dk)
			_circle(img, 18, 21, 4.5, Color(0.86, 0.89, 0.93))

		"res_food":
			_circle(img, 24, 29, 12.0, Color(0.82, 0.54, 0.18))
			_circle(img, 24, 27, 10.5, gold)
			_line(img, Vector2(19, 23), Vector2(22, 29), 1.4, wood_dk)
			_line(img, Vector2(26, 23), Vector2(29, 29), 1.4, wood_dk)
			_line(img, Vector2(12, 16), Vector2(36, 12), 2.2, gold)

		"res_water":
			_tri(img, Vector2(24, 7), Vector2(11, 29), Vector2(37, 29), blue)
			_circle(img, 24, 29, 12.5, blue)
			_circle(img, 20, 26, 4.0, Color(0.78, 0.94, 1.0))

		"res_ore":
			_circle(img, 24, 27, 13.0, stone_dk)
			_circle(img, 19, 22, 4.5, Color(0.95, 0.54, 0.20))
			_circle(img, 29, 25, 4.2, Color(0.98, 0.66, 0.25))
			_circle(img, 23, 32, 3.8, Color(0.90, 0.46, 0.18))

		"res_swords", "cat_military":
			_circle(img, 21, 26, 11.5, wood_dk)
			_circle(img, 21, 26, 9.5, Color(0.24, 0.46, 0.82))
			_circle(img, 21, 26, 3.5, gold)
			_line(img, Vector2(13, 37), Vector2(39, 11), 2.8, steel)
			_line(img, Vector2(15, 29), Vector2(23, 37), 2.2, gold)

		"res_bows", "b_bowyer":
			_line(img, Vector2(16, 9), Vector2(31, 24), 2.8, wood_lt)
			_line(img, Vector2(31, 24), Vector2(16, 39), 2.8, wood_lt)
			_line(img, Vector2(16, 9), Vector2(16, 39), 1.2, cream)
			_line(img, Vector2(10, 24), Vector2(39, 24), 2.0, green)
			_tri(img, Vector2(35, 19), Vector2(35, 29), Vector2(43, 24), steel)

		"res_runes", "order_shrine":
			_tri(img, Vector2(24, 6), Vector2(12, 24), Vector2(36, 24), cyan)
			_tri(img, Vector2(12, 24), Vector2(36, 24), Vector2(24, 42), Color(0.18, 0.62, 0.92))
			_tri(img, Vector2(24, 10), Vector2(17, 24), Vector2(24, 24), Color(0.82, 0.98, 1.0))
			_circle(img, 24, 24, 3.2, gold)

		"res_flour":
			_rect(img, 14, 16, 20, 24, cream)
			_rect(img, 17, 11, 14, 5, wood_lt)
			_circle(img, 24, 28, 5.0, gold)

		"stat_pop":
			_circle(img, 24, 15, 7.5, cream)
			_tri(img, Vector2(24, 21), Vector2(10, 41), Vector2(38, 41), Color(0.28, 0.56, 0.86))

		"stat_happy":
			_circle(img, 24, 24, 14.5, gold)
			_circle(img, 19, 20, 2.2, wood_dk)
			_circle(img, 29, 20, 2.2, wood_dk)
			_line(img, Vector2(17, 28), Vector2(24, 32), 2.0, wood_dk)
			_line(img, Vector2(24, 32), Vector2(31, 28), 2.0, wood_dk)

		"stat_jobs":
			_rect(img, 12, 8, 24, 32, cream)
			_rect(img, 10, 6, 28, 5, wood)
			_rect(img, 10, 37, 28, 5, wood)
			_line(img, Vector2(16, 17), Vector2(31, 17), 1.6, wood_dk)
			_line(img, Vector2(16, 24), Vector2(31, 24), 1.6, wood_dk)
			_line(img, Vector2(16, 31), Vector2(26, 31), 1.6, green_dk)

		"stat_rank":
			# Royal Golden Crown
			_rect(img, 10, 28, 28, 8, gold)
			_tri(img, Vector2(10, 28), Vector2(18, 28), Vector2(12, 14), gold)
			_tri(img, Vector2(18, 28), Vector2(30, 28), Vector2(24, 11), gold)
			_tri(img, Vector2(30, 28), Vector2(38, 28), Vector2(36, 14), gold)
			_circle(img, 24, 32, 2.5, red)
			_circle(img, 15, 32, 2.0, cyan)
			_circle(img, 33, 32, 2.0, cyan)

		"stat_hp":
			_circle(img, 18, 19, 8.5, red)
			_circle(img, 30, 19, 8.5, red)
			_tri(img, Vector2(10, 22), Vector2(38, 22), Vector2(24, 40), red)

		"role_healer":
			_circle(img, 24, 24, 15.0, Color(0.16, 0.42, 0.24))
			_rect(img, 20, 11, 8, 26, Color(0.45, 0.98, 0.58))
			_rect(img, 11, 20, 26, 8, Color(0.45, 0.98, 0.58))

		"stat_sleep", "time_night":
			_circle(img, 24, 24, 13.5, Color(0.82, 0.88, 1.0))
			_circle(img, 30, 19, 11.5, Color(0.10, 0.12, 0.16))
			_circle(img, 35, 13, 2.4, gold)

		"time_blood_moon":
			_circle(img, 24, 24, 15.0, Color(0.45, 0.06, 0.08))
			_circle(img, 24, 24, 12.5, Color(0.95, 0.18, 0.16))
			_circle(img, 20, 20, 3.5, Color(1.0, 0.46, 0.35))

		"time_day", "weather_sunny":
			_circle(img, 24, 24, 10.5, gold)
			for i in range(8):
				var ang := float(i) * PI * 0.25
				var dir := Vector2(cos(ang), sin(ang))
				_line(img, Vector2(24, 24) + dir * 13.5, Vector2(24, 24) + dir * 18.5, 2.0, gold)

		"season_spring":
			for i in range(5):
				var ang := float(i) * TAU / 5.0
				var p := Vector2(24, 24) + Vector2(cos(ang), sin(ang)) * 9.0
				_circle(img, p.x, p.y, 6.5, Color(0.98, 0.54, 0.74))
			_circle(img, 24, 24, 5.0, gold)

		"season_summer":
			_circle(img, 24, 24, 11.5, Color(1.0, 0.72, 0.16))
			for i in range(8):
				var ang := float(i) * PI * 0.25
				var dir := Vector2(cos(ang), sin(ang))
				_line(img, Vector2(24, 24) + dir * 14.0, Vector2(24, 24) + dir * 19.5, 2.4, gold)
			_circle(img, 24, 24, 6.5, green)

		"season_autumn":
			_tri(img, Vector2(24, 7), Vector2(10, 29), Vector2(38, 29), Color(0.94, 0.44, 0.14))
			_circle(img, 18, 26, 7.0, Color(0.96, 0.62, 0.16))
			_circle(img, 30, 26, 7.0, Color(0.84, 0.26, 0.14))
			_line(img, Vector2(24, 16), Vector2(24, 41), 2.0, wood_dk)

		"season_winter":
			for i in range(6):
				var ang := float(i) * PI / 3.0
				var dir := Vector2(cos(ang), sin(ang))
				_line(img, Vector2(24, 24) - dir * 16.0, Vector2(24, 24) + dir * 16.0, 2.0, Color(0.76, 0.93, 1.0))
			_circle(img, 24, 24, 4.5, Color(0.92, 0.98, 1.0))

		"weather_rain":
			_circle(img, 20, 20, 8.5, stone)
			_circle(img, 29, 21, 7.5, stone)
			_rect(img, 16, 21, 16, 7, stone)
			_line(img, Vector2(17, 32), Vector2(14, 40), 1.8, blue)
			_line(img, Vector2(25, 32), Vector2(22, 40), 1.8, blue)
			_line(img, Vector2(33, 32), Vector2(30, 40), 1.8, blue)

		"weather_fog":
			_line(img, Vector2(10, 16), Vector2(38, 16), 2.8, stone)
			_line(img, Vector2(14, 25), Vector2(40, 25), 2.8, Color(0.80, 0.85, 0.90))
			_line(img, Vector2(8, 34), Vector2(34, 34), 2.8, stone)

		"weather_storm":
			_circle(img, 20, 18, 8.5, stone_dk)
			_circle(img, 29, 19, 7.5, stone_dk)
			_line(img, Vector2(26, 25), Vector2(20, 34), 2.4, gold)
			_line(img, Vector2(20, 34), Vector2(27, 34), 2.2, gold)
			_line(img, Vector2(27, 34), Vector2(22, 43), 2.4, gold)

		"speed_pause":
			_rect(img, 14, 12, 7, 24, gold)
			_rect(img, 27, 12, 7, 24, gold)

		"speed_1x":
			_tri(img, Vector2(16, 11), Vector2(16, 37), Vector2(36, 24), green)

		"speed_2x":
			_tri(img, Vector2(10, 13), Vector2(10, 35), Vector2(25, 24), gold)
			_tri(img, Vector2(24, 13), Vector2(24, 35), Vector2(39, 24), gold)

		"speed_3x":
			_tri(img, Vector2(7, 14), Vector2(7, 34), Vector2(19, 24), Color(1.0, 0.58, 0.22))
			_tri(img, Vector2(18, 14), Vector2(18, 34), Vector2(30, 24), Color(1.0, 0.58, 0.22))
			_tri(img, Vector2(29, 14), Vector2(29, 34), Vector2(41, 24), Color(1.0, 0.58, 0.22))

		"btn_alarm":
			_tri(img, Vector2(24, 9), Vector2(10, 34), Vector2(38, 34), gold)
			_circle(img, 24, 36, 4.5, red)
			_circle(img, 24, 9, 3.5, gold)

		"btn_world":
			_circle(img, 24, 24, 15.0, Color(0.18, 0.50, 0.84))
			_circle(img, 20, 20, 6.5, green)
			_circle(img, 30, 28, 5.5, green)
			_circle(img, 24, 12, 3.5, cream)

		"btn_dice":
			_rect(img, 10, 10, 28, 28, cream)
			_circle(img, 17, 17, 2.8, wood_dk)
			_circle(img, 31, 17, 2.8, wood_dk)
			_circle(img, 24, 24, 2.8, red)
			_circle(img, 17, 31, 2.8, wood_dk)
			_circle(img, 31, 31, 2.8, wood_dk)

		"btn_accept":
			_circle(img, 24, 24, 15.5, green_dk)
			_line(img, Vector2(14, 25), Vector2(21, 32), 3.2, Color(0.55, 1.0, 0.62))
			_line(img, Vector2(21, 32), Vector2(35, 16), 3.2, Color(0.55, 1.0, 0.62))

		"btn_decline":
			_circle(img, 24, 24, 15.5, Color(0.45, 0.14, 0.14))
			_line(img, Vector2(16, 16), Vector2(32, 32), 3.0, red)
			_line(img, Vector2(32, 16), Vector2(16, 32), 3.0, red)

		"btn_save":
			_rect(img, 10, 10, 28, 28, Color(0.24, 0.48, 0.78))
			_rect(img, 15, 10, 18, 10, cream)
			_line(img, Vector2(24, 21), Vector2(24, 34), 2.6, gold)
			_tri(img, Vector2(17, 29), Vector2(31, 29), Vector2(24, 37), gold)

		"btn_load":
			_rect(img, 9, 18, 30, 20, wood)
			_rect(img, 9, 14, 14, 5, wood_lt)
			_line(img, Vector2(24, 33), Vector2(24, 19), 2.6, gold)
			_tri(img, Vector2(17, 23), Vector2(31, 23), Vector2(24, 14), gold)

		"slot_1":
			_rect(img, 21, 12, 6, 24, gold)
			_rect(img, 17, 12, 14, 4, gold)
			_rect(img, 17, 32, 14, 4, gold)

		"slot_2":
			for ox in [16, 26]:
				_rect(img, ox, 12, 6, 24, gold)
			_rect(img, 13, 12, 22, 4, gold)
			_rect(img, 13, 32, 22, 4, gold)

		"slot_3":
			for ox in [12, 21, 30]:
				_rect(img, ox, 12, 5, 24, gold)
			_rect(img, 10, 12, 28, 4, gold)
			_rect(img, 10, 32, 28, 4, gold)

		"btn_audio_on":
			_circle(img, 17, 33, 5.5, gold)
			_circle(img, 32, 30, 5.5, gold)
			_rect(img, 20, 13, 3, 20, gold)
			_rect(img, 35, 10, 3, 20, gold)
			_line(img, Vector2(21, 14), Vector2(36, 11), 3.0, gold)

		"btn_audio_off":
			_circle(img, 17, 33, 5.5, stone)
			_circle(img, 32, 30, 5.5, stone)
			_rect(img, 20, 13, 3, 20, stone)
			_rect(img, 35, 10, 3, 20, stone)
			_line(img, Vector2(10, 10), Vector2(38, 38), 3.0, red)

		"btn_help":
			_circle(img, 24, 24, 15.0, Color(0.24, 0.36, 0.56))
			_circle(img, 24, 19, 6.5, gold)
			_circle(img, 24, 19, 3.2, Color(0.24, 0.36, 0.56))
			_rect(img, 22, 23, 4, 7, gold)
			_circle(img, 24, 34, 2.6, gold)

		"cat_select":
			_tri(img, Vector2(13, 9), Vector2(13, 36), Vector2(34, 26), cream)
			_line(img, Vector2(22, 27), Vector2(29, 39), 3.0, gold)

		"cat_settlement", "b_house":
			_rect(img, 12, 23, 24, 17, cream)
			_tri(img, Vector2(8, 24), Vector2(40, 24), Vector2(24, 9), red)
			_rect(img, 21, 30, 6, 10, wood_dk)
			_rect(img, 15, 26, 4, 4, gold)
			_rect(img, 29, 26, 4, 4, gold)

		"cat_economy", "b_wheat_field":
			for ox in [15, 24, 33]:
				_line(img, Vector2(ox, 39), Vector2(ox, 13), 2.2, gold)
				_circle(img, ox, 14, 3.5, gold)
				_circle(img, ox, 21, 3.2, gold)
			_rect(img, 9, 38, 30, 4, wood)

		"cat_orders":
			_line(img, Vector2(14, 39), Vector2(14, 10), 2.2, wood_lt)
			_tri(img, Vector2(15, 10), Vector2(37, 17), Vector2(15, 24), Color(0.32, 0.80, 0.98))

		"b_road":
			_tri(img, Vector2(18, 10), Vector2(30, 10), Vector2(40, 39), stone)
			_tri(img, Vector2(18, 10), Vector2(40, 39), Vector2(8, 39), stone_dk)
			_line(img, Vector2(24, 14), Vector2(24, 36), 1.6, cream)

		"b_bridge":
			_rect(img, 6, 30, 36, 10, blue)
			_line(img, Vector2(8, 28), Vector2(24, 18), 4.0, wood)
			_line(img, Vector2(24, 18), Vector2(40, 28), 4.0, wood)
			_rect(img, 12, 22, 3, 12, wood_dk)
			_rect(img, 33, 22, 3, 12, wood_dk)

		"b_well":
			_rect(img, 13, 27, 22, 12, stone)
			_rect(img, 16, 28, 16, 4, blue)
			_rect(img, 14, 16, 3, 12, wood_dk)
			_rect(img, 31, 16, 3, 12, wood_dk)
			_tri(img, Vector2(9, 17), Vector2(39, 17), Vector2(24, 8), wood_lt)

		"b_warehouse":
			_rect(img, 10, 22, 28, 18, wood)
			_tri(img, Vector2(7, 22), Vector2(41, 22), Vector2(24, 10), wood_lt)
			_rect(img, 16, 28, 7, 10, cream)
			_rect(img, 25, 28, 7, 10, wood_dk)

		"b_garden":
			_circle(img, 24, 33, 13.0, green)
			_circle(img, 24, 20, 6.0, Color(0.96, 0.42, 0.64))
			_circle(img, 15, 26, 4.5, gold)
			_circle(img, 33, 26, 4.5, blue)
			_circle(img, 24, 20, 2.5, gold)

		"b_tavern":
			_rect(img, 13, 17, 18, 23, wood)
			_rect(img, 13, 20, 18, 3, steel)
			_rect(img, 13, 33, 18, 3, steel)
			_line(img, Vector2(31, 21), Vector2(37, 24), 2.5, wood_lt)
			_line(img, Vector2(37, 24), Vector2(37, 31), 2.5, wood_lt)
			_line(img, Vector2(37, 31), Vector2(31, 34), 2.5, wood_lt)
			_circle(img, 18, 15, 5.0, cream)
			_circle(img, 25, 14, 5.5, cream)

		"b_wonder_beacon":
			_rect(img, 15, 22, 18, 20, stone)
			_rect(img, 12, 37, 24, 5, gold)
			_tri(img, Vector2(24, 5), Vector2(14, 22), Vector2(34, 22), Color(1.0, 0.52, 0.14))
			_circle(img, 24, 16, 5.5, gold)

		"b_veg_garden":
			_circle(img, 17, 28, 8.5, green)
			_tri(img, Vector2(27, 16), Vector2(39, 19), Vector2(29, 39), Color(0.96, 0.50, 0.14))
			_line(img, Vector2(33, 17), Vector2(35, 10), 2.2, green)

		"b_windmill":
			_tri(img, Vector2(24, 14), Vector2(16, 40), Vector2(32, 40), cream)
			_line(img, Vector2(10, 8), Vector2(38, 34), 2.8, wood_lt)
			_line(img, Vector2(38, 8), Vector2(10, 34), 2.8, wood_lt)
			_circle(img, 24, 21, 3.5, wood_dk)

		"b_bakery":
			_rect(img, 10, 22, 28, 18, Color(0.76, 0.36, 0.24))
			_circle(img, 24, 30, 7.5, Color(1.0, 0.56, 0.16))
			_circle(img, 24, 15, 8.0, gold)
			_line(img, Vector2(20, 12), Vector2(22, 17), 1.4, wood_dk)
			_line(img, Vector2(26, 12), Vector2(28, 17), 1.4, wood_dk)

		"b_lumber_hut", "order_chop":
			_circle(img, 20, 17, 9.5, green)
			_rect(img, 17, 24, 6, 15, wood_dk)
			_line(img, Vector2(24, 36), Vector2(38, 16), 2.4, wood_lt)
			_tri(img, Vector2(33, 13), Vector2(42, 19), Vector2(34, 24), steel)

		"b_mine", "order_mine":
			_circle(img, 22, 29, 12.0, stone_dk)
			_line(img, Vector2(14, 36), Vector2(34, 14), 2.5, wood_lt)
			_line(img, Vector2(25, 10), Vector2(40, 23), 2.8, steel)

		"b_hunter_hut", "order_hunt":
			_line(img, Vector2(15, 10), Vector2(28, 24), 2.4, wood)
			_line(img, Vector2(28, 24), Vector2(15, 38), 2.4, wood)
			_line(img, Vector2(15, 10), Vector2(15, 38), 1.2, cream)
			_line(img, Vector2(12, 24), Vector2(38, 24), 2.0, gold)
			_tri(img, Vector2(34, 19), Vector2(34, 29), Vector2(42, 24), steel)

		"b_fisher_dock", "order_fish":
			_rect(img, 8, 32, 32, 8, blue)
			_circle(img, 24, 23, 8.0, silver_col())
			_tri(img, Vector2(31, 23), Vector2(39, 17), Vector2(39, 29), silver_col())
			_line(img, Vector2(14, 8), Vector2(18, 22), 1.5, wood_lt)

		"b_smithy", "tech_steel":
			_rect(img, 10, 26, 26, 9, stone_dk)
			_tri(img, Vector2(34, 26), Vector2(43, 29), Vector2(34, 34), stone_dk)
			_rect(img, 16, 35, 14, 6, wood_dk)
			_line(img, Vector2(18, 10), Vector2(29, 21), 2.5, wood_lt)
			_rect(img, 25, 16, 9, 6, Color(1.0, 0.56, 0.16))

		"b_academy":
			_rect(img, 9, 22, 14, 17, cream)
			_rect(img, 25, 22, 14, 17, cream)
			_line(img, Vector2(24, 21), Vector2(24, 40), 2.0, wood_dk)
			_tri(img, Vector2(24, 6), Vector2(17, 17), Vector2(31, 17), cyan)
			_circle(img, 24, 15, 4.0, cyan)

		"tech_masonry", "b_wall":
			_rect(img, 8, 20, 32, 18, stone_dk)
			for bx in [8, 19, 31]:
				_rect(img, bx, 12, 9, 9, stone)

		"tech_agronomy":
			_circle(img, 24, 24, 14.0, green_dk)
			_line(img, Vector2(24, 37), Vector2(24, 11), 2.4, gold)
			_circle(img, 19, 19, 4.0, gold)
			_circle(img, 29, 23, 4.0, gold)

		"tech_rune_arrows":
			_line(img, Vector2(10, 38), Vector2(37, 11), 2.6, cyan)
			_tri(img, Vector2(39, 9), Vector2(29, 11), Vector2(37, 19), cyan)
			_circle(img, 24, 24, 4.5, gold)

		"order_raid":
			_circle(img, 24, 24, 14.5, Color(0.38, 0.10, 0.12))
			_line(img, Vector2(12, 36), Vector2(36, 12), 2.6, steel)
			_line(img, Vector2(12, 12), Vector2(36, 36), 2.6, steel)
			_circle(img, 24, 24, 4.5, red)

		"ev_merchant":
			_rect(img, 10, 22, 28, 10, wood)
			_circle(img, 24, 21, 12.0, cream)
			_circle(img, 16, 35, 5.0, wood_dk)
			_circle(img, 32, 35, 5.0, wood_dk)
			_circle(img, 24, 20, 3.8, gold)

		"ev_refugees":
			_circle(img, 18, 16, 6.0, cream)
			_tri(img, Vector2(18, 22), Vector2(8, 39), Vector2(28, 39), blue)
			_circle(img, 31, 19, 5.0, cream)
			_tri(img, Vector2(31, 24), Vector2(23, 39), Vector2(40, 39), green)

		"b_gate":
			_rect(img, 7, 11, 9, 29, stone)
			_rect(img, 32, 11, 9, 29, stone)
			_rect(img, 7, 10, 34, 8, stone_dk)
			_rect(img, 16, 18, 8, 22, wood)
			_rect(img, 24, 18, 8, 22, wood_dk)
			_circle(img, 21, 29, 1.8, gold)
			_circle(img, 27, 29, 1.8, gold)

		"btn_upgrade":
			_circle(img, 24, 24, 16.0, Color(0.18, 0.34, 0.22))
			_tri(img, Vector2(24, 8), Vector2(11, 23), Vector2(37, 23), gold)
			_rect(img, 19, 22, 10, 15, gold)
			_line(img, Vector2(14, 39), Vector2(34, 39), 2.2, cream)

		"b_watchtower":
			_rect(img, 16, 16, 16, 24, stone)
			_tri(img, Vector2(12, 17), Vector2(36, 17), Vector2(24, 6), red)
			_circle(img, 34, 19, 4.0, Color(1.0, 0.62, 0.16))

		"terra_raise":
			_tri(img, Vector2(8, 38), Vector2(40, 38), Vector2(24, 22), green)
			_line(img, Vector2(24, 24), Vector2(24, 10), 2.8, gold)
			_tri(img, Vector2(17, 15), Vector2(31, 15), Vector2(24, 7), gold)

		"terra_lower":
			_rect(img, 8, 31, 32, 9, blue)
			_line(img, Vector2(24, 9), Vector2(24, 24), 2.8, gold)
			_tri(img, Vector2(17, 21), Vector2(31, 21), Vector2(24, 29), gold)

		"terra_flatten":
			_rect(img, 8, 27, 32, 8, green)
			_line(img, Vector2(11, 18), Vector2(37, 18), 2.4, gold)
			_tri(img, Vector2(7, 18), Vector2(14, 13), Vector2(14, 23), gold)
			_tri(img, Vector2(41, 18), Vector2(34, 13), Vector2(34, 23), gold)

		"demolish", "o_demolish":
			_line(img, Vector2(12, 12), Vector2(36, 36), 3.6, red)
			_line(img, Vector2(36, 12), Vector2(12, 36), 3.6, red)

		_:
			_circle(img, 24, 24, 12.0, gold)

static func silver_col() -> Color:
	return Color(0.76, 0.86, 0.96)
