class_name GameUI
extends CanvasLayer

signal tool_selected(mode: String, id: String)
signal speed_selected(scale: float)
signal alarm_toggled()
signal inspector_action(action_id: String)
signal save_requested(slot: int)
signal load_requested(slot: int)
signal audio_toggled()
signal new_world_requested(biome: int, seed_val: int, diff: int)
signal refugee_decision(accepted: bool)

var game: Node = null

var _res_bars: Dictionary = {}
var _res_num_labels: Dictionary = {}
var _pop_bar: ProgressBar
var _happy_bar: ProgressBar
var _jobs_bar: ProgressBar
var _rank_bar: ProgressBar
var _season_icon: TextureRect
var _time_icon: TextureRect
var _time_bar: ProgressBar
var _weather_icon: TextureRect

var _speed_btns: Dictionary = {}
var _alarm_btn: Button
var _audio_btn: Button
var _save_popup: PanelContainer
var _load_popup: PanelContainer
var _world_popup: PanelContainer
var _biome_btns: Dictionary = {}
var _diff_btns: Dictionary = {}
var _pending_biome: int = GameData.Biome.RIVER_VALLEY
var _pending_diff: int = GameData.Difficulty.STANDARD
var _pending_seed: int = 4217

var _refugee_panel: PanelContainer
var _cat_bar: HBoxContainer
var _items_bar: HBoxContainer

var _inspector_panel: PanelContainer
var _insp_main_icon: TextureRect
var _insp_bars_box: VBoxContainer
var _insp_btn_box: HBoxContainer
var _insp_hp_bar: ProgressBar
var _insp_hunger_bar: ProgressBar
var _insp_energy_bar: ProgressBar
var _insp_fun_bar: ProgressBar
var _insp_villager_rows: VBoxContainer

var _toast_box: HBoxContainer
var _tooltip_panel: PanelContainer
var _tooltip_label: Label
var _hovered_ctrl: Control = null
var _hover_provider: Callable = Callable()

var _current_category: String = "settlement"
var _active_tool_id: String = ""

func setup(p_game: Node) -> void:
	game = p_game
	layer = 5
	_build_ui()
	_populate_category("settlement")

func _make_panel_style(bg: Color, border: Color, corner: int = 8, pad: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(corner)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb

func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _make_bar(fill_col: Color, width: float = 42.0, height: float = 6.0) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = 50.0
	pb.custom_minimum_size = Vector2(width, height)
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.08, 0.11, 0.95)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(3)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb

func _style_icon_button(btn: Button, active: bool = false, accent: Color = Color(0.95, 0.78, 0.28)) -> void:
	var bg := Color(0.30, 0.24, 0.13, 0.96) if active else Color(0.14, 0.17, 0.22, 0.94)
	var bd := accent if active else Color(0.38, 0.43, 0.50, 0.85)
	btn.add_theme_stylebox_override("normal", _make_btn_style(bg, bd))
	btn.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.16), accent))
	btn.add_theme_stylebox_override("pressed", _make_btn_style(bg.lightened(0.24), accent))

func _create_icon_btn(icon_key: String, min_sz: Vector2, tip_fn: Callable, active: bool = false) -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.icon = IconFactory.get_icon(icon_key)
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.custom_minimum_size = min_sz
	_style_icon_button(btn, active)
	_bind_hover(btn, tip_fn)
	return btn

func _create_resource_badge(icon_key: String, bar_col: Color, tip_fn: Callable) -> Dictionary:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.16, 0.21, 0.93), Color(0.36, 0.42, 0.50, 0.85), 6, 4))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(vbox)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 4)
	hrow.alignment = BoxContainer.ALIGNMENT_CENTER
	hrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hrow)

	var tr := TextureRect.new()
	tr.texture = IconFactory.get_icon(icon_key)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(22, 22)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hrow.add_child(tr)

	var num_lbl := Label.new()
	num_lbl.text = "0"
	num_lbl.custom_minimum_size = Vector2(24, 0)
	num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	num_lbl.add_theme_font_size_override("font_size", 13)
	num_lbl.add_theme_color_override("font_color", Color(0.97, 0.95, 0.88))
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hrow.add_child(num_lbl)

	var bar := _make_bar(bar_col, 50.0, 5.0)
	vbox.add_child(bar)
	_bind_hover(box, tip_fn)
	return {"panel": box, "icon": tr, "bar": bar, "num": num_lbl}

func _create_stat_badge(icon_key: String, bar_col: Color, tip_fn: Callable) -> Dictionary:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.16, 0.21, 0.92), Color(0.34, 0.39, 0.46, 0.8), 6, 4))
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(vbox)

	var tr := TextureRect.new()
	tr.texture = IconFactory.get_icon(icon_key)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(24, 24)
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(tr)

	var bar := _make_bar(bar_col, 32.0, 5.0)
	vbox.add_child(bar)
	_bind_hover(box, tip_fn)
	return {"panel": box, "icon": tr, "bar": bar}

func _bind_hover(ctrl: Control, provider: Callable) -> void:
	ctrl.mouse_entered.connect(func():
		_hovered_ctrl = ctrl
		_hover_provider = provider
	)
	ctrl.mouse_exited.connect(func():
		if _hovered_ctrl == ctrl:
			_hovered_ctrl = null
			_tooltip_panel.visible = false
	)

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 1. TOP HUD BAR
	var top_panel := PanelContainer.new()
	top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_left = 10
	top_panel.offset_right = -10
	top_panel.offset_top = 8
	top_panel.offset_bottom = 60
	top_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	top_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.11, 0.15, 0.94), Color(0.70, 0.56, 0.28), 9, 5))
	root.add_child(top_panel)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 5)
	top_panel.add_child(top_hbox)

	var res_keys := ["wood", "stone", "food", "water", "ore", "swords", "bows", "runes"]
	for r_key in res_keys:
		var rk: String = r_key
		var meta: Dictionary = GameData.RESOURCE_META[rk]
		var badge := _create_resource_badge("res_" + rk, meta["color"], func() -> String:
			return _get_resource_tooltip(rk)
		)
		top_hbox.add_child(badge["panel"])
		_res_bars[rk] = badge["bar"]
		_res_num_labels[rk] = badge["num"]

	top_hbox.add_child(VSeparator.new())

	var pop_b := _create_stat_badge("stat_pop", Color(0.38, 0.78, 1.0), func() -> String:
		return "Siedler: %d / %d Schlafplätze\nFreie Wohnhäuser ermöglichen Bevölkerungswachstum!" % [game.villagers.size(), game.get_housing_capacity()]
	)
	top_hbox.add_child(pop_b["panel"])
	_pop_bar = pop_b["bar"]

	var hap_b := _create_stat_badge("stat_happy", Color(0.42, 0.92, 0.45), func() -> String:
		return "Zufriedenheit: %d%%\nNachwuchs-Fortschritt: %d%%\n(Steigt durch Brot/Nahrungsvielfalt, Taverne, Häuser & Gärten)" % [int(game.settlement_happiness), int(game.reproduction_progress)]
	)
	top_hbox.add_child(hap_b["panel"])
	_happy_bar = hap_b["bar"]

	var job_b := _create_stat_badge("stat_jobs", Color(0.96, 0.78, 0.28), func() -> String:
		return "Offene Spieler-Aufträge: %d\nAlle Aufträge werden von Deinen Siedlern abgearbeitet." % game.get_open_job_count()
	)
	top_hbox.add_child(job_b["panel"])
	_jobs_bar = job_b["bar"]

	var rank_b := _create_stat_badge("stat_rank", Color(1.0, 0.84, 0.26), func() -> String:
		var r_idx: int = clampi(int(game.milestone_rank), 0, 3)
		var vic: String = "\n★ KÖNIGSBURG-SIEG ERRUNGEN (Endlosspiel aktiv)! ★" if bool(game.wonder_victory) else "\nBaue das Königs-Leuchtfeuer für den finalen Sieg!"
		var b_list: String = ", ".join(game.get_active_blessing_names())
		var bl_line: String = ("\nAktive Schrein-Segen: " + b_list) if b_list != "" else "\nSchrein-Segen: Noch keine geweiht"
		return "Siedlungsrang: %s (Stufe %d / 4)%s%s" % [GameData.MILESTONE_NAMES[r_idx], r_idx + 1, bl_line, vic]
	)
	top_hbox.add_child(rank_b["panel"])
	_rank_bar = rank_b["bar"]

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_child(spacer)

	var s_box := PanelContainer.new()
	s_box.mouse_filter = Control.MOUSE_FILTER_STOP
	s_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.16, 0.21, 0.92), Color(0.34, 0.39, 0.46, 0.8), 6, 4))
	_season_icon = TextureRect.new()
	_season_icon.texture = IconFactory.get_icon("season_spring")
	_season_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_season_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_season_icon.custom_minimum_size = Vector2(26, 26)
	_season_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s_box.add_child(_season_icon)
	_bind_hover(s_box, func() -> String:
		var sn: String = GameData.SEASON_NAMES[game.env_ctrl.current_season]
		var extra := "Felder wachsen prächtig."
		if game.env_ctrl.current_season == GameData.Season.WINTER:
			extra = "Winterfrost: Felder ruhen & Häuser verbrauchen Brennholz! (Jagd, Fischfang, Mühle & Bäckerei laufen weiter)"
		elif game.env_ctrl.current_season == GameData.Season.AUTUMN:
			extra = "Erntezeit: Lege Holz- und Getreidevorräte für den Winter an!"
		return "Jahreszeit: %s\n%s" % [sn, extra]
	)
	top_hbox.add_child(s_box)

	var time_b := _create_stat_badge("time_day", Color(1.0, 0.84, 0.30), func() -> String:
		var ph: String = "BLUTMOND-NACHT (Boss-Angriff!)" if bool(game.env_ctrl.is_blood_moon) else ("Nacht (Monstergefahr!)" if bool(game.env_ctrl.is_night) else "Tag")
		var cur_d: int = int(game.env_ctrl.day_number)
		var next_bm: int = 5 - ((cur_d - 1) % 5)
		var bm_info: String = ("\nNächster Blutmond: Tag %d" % (cur_d + next_bm - 1)) if not bool(game.env_ctrl.is_blood_moon) else ""
		return "Tag %d – %s Uhr (%s)%s" % [cur_d, game.env_ctrl.get_time_string(), ph, bm_info]
	)
	top_hbox.add_child(time_b["panel"])
	_time_icon = time_b["icon"]
	_time_bar = time_b["bar"]

	var w_box := PanelContainer.new()
	w_box.mouse_filter = Control.MOUSE_FILTER_STOP
	w_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.16, 0.21, 0.92), Color(0.34, 0.39, 0.46, 0.8), 6, 4))
	_weather_icon = TextureRect.new()
	_weather_icon.texture = IconFactory.get_icon("weather_sunny")
	_weather_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weather_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weather_icon.custom_minimum_size = Vector2(26, 26)
	_weather_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w_box.add_child(_weather_icon)
	_bind_hover(w_box, func() -> String:
		return "Wetter: %s\nBeeinflusst Erntewachstum, Windmühle, Brunnen und Sichtweite." % GameData.WEATHER_NAMES[game.env_ctrl.current_weather]
	)
	top_hbox.add_child(w_box)

	top_hbox.add_child(VSeparator.new())

	var speeds := [
		["speed_pause", 0.0, "Pause (Spiel anhalten)"],
		["speed_1x", 1.0, "Normale Geschwindigkeit (1x)"],
		["speed_2x", 2.0, "Doppelte Geschwindigkeit (2x)"],
		["speed_3x", 3.5, "Schneller Vorlauf (3.5x)"]
	]
	for sp in speeds:
		var ik: String = sp[0]
		var sc: float = sp[1]
		var desc_s: String = sp[2]
		var sb_btn := _create_icon_btn(ik, Vector2(34, 34), func() -> String: return desc_s, sc == 1.0)
		sb_btn.pressed.connect(func():
			speed_selected.emit(sc)
			for k_s in _speed_btns.keys():
				_style_icon_button(_speed_btns[k_s], is_equal_approx(float(k_s), sc))
		)
		top_hbox.add_child(sb_btn)
		_speed_btns[sc] = sb_btn

	_alarm_btn = _create_icon_btn("btn_alarm", Vector2(34, 34), func() -> String:
		return "Wachalarm: %s\nRuft alle Siedler sofort zur Verteidigung des Dorfes!" % ("AKTIV" if game.defense_alarm else "Aus")
	)
	_alarm_btn.pressed.connect(func(): alarm_toggled.emit())
	top_hbox.add_child(_alarm_btn)

	var world_btn := _create_icon_btn("btn_world", Vector2(34, 34), func() -> String:
		return "Welt & Karte: %s | %s (Seed: %d)\nKlicken für Neue Karte, Biom-Wahl, Seed & Schwierigkeitsgrad!" % [
			GameData.BIOME_NAMES[game.terrain.current_biome],
			GameData.DIFFICULTY_NAMES[game.difficulty],
			game.terrain.world_seed
		]
	)
	world_btn.pressed.connect(func():
		_save_popup.visible = false
		_load_popup.visible = false
		_pending_biome = game.terrain.current_biome
		_pending_diff = game.difficulty
		_pending_seed = game.terrain.world_seed
		_refresh_world_popup_styles()
		_world_popup.visible = not _world_popup.visible
	)
	top_hbox.add_child(world_btn)

	var save_btn := _create_icon_btn("btn_save", Vector2(34, 34), func() -> String:
		return "Spiel speichern (Klick für Slots I–III | Schnellspeichern: F5)"
	)
	save_btn.pressed.connect(func():
		_load_popup.visible = false
		_world_popup.visible = false
		_save_popup.visible = not _save_popup.visible
	)
	top_hbox.add_child(save_btn)

	var load_btn := _create_icon_btn("btn_load", Vector2(34, 34), func() -> String:
		return "Spielstand laden (Klick für Slots I–III | Schnellladen: F9)"
	)
	load_btn.pressed.connect(func():
		_save_popup.visible = false
		_world_popup.visible = false
		_load_popup.visible = not _load_popup.visible
	)
	top_hbox.add_child(load_btn)

	_audio_btn = _create_icon_btn("btn_audio_on", Vector2(34, 34), func() -> String:
		return "Musik & Soundeffekte: %s (Klicken zum Umschalten)" % ("Aus" if game.sfx.muted else "An")
	)
	_audio_btn.pressed.connect(func():
		audio_toggled.emit()
		_audio_btn.icon = IconFactory.get_icon("btn_audio_off" if game.sfx.muted else "btn_audio_on")
	)
	top_hbox.add_child(_audio_btn)

	var help_btn := _create_icon_btn("btn_help", Vector2(34, 34), func() -> String:
		return (
			"STEUERUNG & SPIELHILFE:\n" +
			"• Kamera: WASD / Pfeile / Rechtsklick-Ziehen | Drehen & Zoom: Q / E & Mausrad\n" +
			"• Schnellspeichern: F5 | Schnellladen: F9 | Welt/Biom wählen: Globus-Icon oben rechts\n" +
			"• Produktionskette: Getreidefeld -> Windmühle (Mehl) -> Bäckerei (Brot)\n" +
			"• Klassen: Schmiede (Ritter), Bogenmacherei (Bogenschützen), Taverne (Tapferkeit & Heiler)\n" +
			"• Kristallschreine weihen -> Segen & Runen | Runen-Akademie -> Technologien | Blutmond alle 5 Nächte!"
		)
	)
	top_hbox.add_child(help_btn)

	# 2. POPUPS (SAVE, LOAD, WORLD SETUP)
	_save_popup = _build_slot_popup(true)
	root.add_child(_save_popup)
	_load_popup = _build_slot_popup(false)
	root.add_child(_load_popup)
	_world_popup = _build_world_setup_popup()
	root.add_child(_world_popup)

	# 3. TOP-LEFT EVENT ICON BADGES + INTERACTIVE REFUGEE OFFER
	_toast_box = HBoxContainer.new()
	_toast_box.offset_left = 12
	_toast_box.offset_top = 68
	_toast_box.offset_right = 380
	_toast_box.offset_bottom = 108
	_toast_box.add_theme_constant_override("separation", 6)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_box)

	_refugee_panel = _build_refugee_panel()
	root.add_child(_refugee_panel)

	# 4. RIGHT-SIDE ICON INSPECTOR
	_inspector_panel = PanelContainer.new()
	_inspector_panel.anchor_left = 1.0
	_inspector_panel.anchor_right = 1.0
	_inspector_panel.offset_left = -222
	_inspector_panel.offset_right = -12
	_inspector_panel.offset_top = 68
	_inspector_panel.offset_bottom = 268
	_inspector_panel.visible = false
	_inspector_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_inspector_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.12, 0.16, 0.94), Color(0.72, 0.58, 0.30), 9, 8))
	_bind_hover(_inspector_panel, func() -> String:
		return game.get_selected_inspector_text()
	)
	root.add_child(_inspector_panel)

	var insp_vbox := VBoxContainer.new()
	insp_vbox.add_theme_constant_override("separation", 7)
	insp_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_panel.add_child(insp_vbox)

	_insp_main_icon = TextureRect.new()
	_insp_main_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_main_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_insp_main_icon.custom_minimum_size = Vector2(40, 40)
	_insp_main_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_insp_main_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	insp_vbox.add_child(_insp_main_icon)

	_insp_bars_box = VBoxContainer.new()
	_insp_bars_box.add_theme_constant_override("separation", 5)
	_insp_bars_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	insp_vbox.add_child(_insp_bars_box)

	var hp_row := _create_inspector_bar_row("stat_hp", Color(0.92, 0.28, 0.24))
	_insp_bars_box.add_child(hp_row["row"])
	_insp_hp_bar = hp_row["bar"]

	_insp_villager_rows = VBoxContainer.new()
	_insp_villager_rows.add_theme_constant_override("separation", 5)
	_insp_villager_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_insp_bars_box.add_child(_insp_villager_rows)

	var hu_row := _create_inspector_bar_row("res_food", Color(0.95, 0.78, 0.22))
	_insp_villager_rows.add_child(hu_row["row"])
	_insp_hunger_bar = hu_row["bar"]

	var en_row := _create_inspector_bar_row("stat_sleep", Color(0.42, 0.72, 1.0))
	_insp_villager_rows.add_child(en_row["row"])
	_insp_energy_bar = en_row["bar"]

	var fu_row := _create_inspector_bar_row("stat_happy", Color(0.96, 0.46, 0.74))
	_insp_villager_rows.add_child(fu_row["row"])
	_insp_fun_bar = fu_row["bar"]

	_insp_btn_box = HBoxContainer.new()
	_insp_btn_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_insp_btn_box.add_theme_constant_override("separation", 5)
	insp_vbox.add_child(_insp_btn_box)

	# 5. BOTTOM PURE ICON DOCK
	var bot_panel := PanelContainer.new()
	bot_panel.anchor_left = 0.5
	bot_panel.anchor_right = 0.5
	bot_panel.anchor_top = 1.0
	bot_panel.anchor_bottom = 1.0
	bot_panel.offset_left = -430
	bot_panel.offset_right = 430
	bot_panel.offset_top = -122
	bot_panel.offset_bottom = -8
	bot_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	bot_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.11, 0.15, 0.95), Color(0.70, 0.56, 0.28), 10, 7))
	root.add_child(bot_panel)

	var bot_vbox := VBoxContainer.new()
	bot_vbox.add_theme_constant_override("separation", 6)
	bot_panel.add_child(bot_vbox)

	_cat_bar = HBoxContainer.new()
	_cat_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_cat_bar.add_theme_constant_override("separation", 10)
	bot_vbox.add_child(_cat_bar)

	var cats := [
		["select", "cat_select", "Auswählen & Prüfen (Rechtsklick / ESC)\nKlicke auf Siedler, Bauwerke, Kristallschreine, Händler oder Monsterlager."],
		["settlement", "cat_settlement", "Kategorie: Siedlung, Wege, Brücken, Taverne & Königs-Leuchtfeuer"],
		["economy", "cat_economy", "Kategorie: Landwirtschaft, Windmühle, Bäckerei, Bergbau, Jagd & Fischfang"],
		["military", "cat_military", "Kategorie: Schmiede, Bogenmacherei, Mauern, Tore, Türme & Runen-Akademie"],
		["orders", "cat_orders", "Kategorie: NPC-Aufträge, Schrein-Weihe, Stoßtrupp & Terraforming"]
	]
	for c in cats:
		var cid: String = c[0]
		var cik: String = c[1]
		var ctip: String = c[2]
		var cb := _create_icon_btn(cik, Vector2(42, 38), func() -> String: return ctip, cid == _current_category)
		cb.set_meta("cat_id", cid)
		cb.pressed.connect(func():
			if cid == "select":
				_active_tool_id = ""
				tool_selected.emit("none", "")
				_refresh_cat_styles("select")
			else:
				_populate_category(cid)
		)
		_cat_bar.add_child(cb)

	_items_bar = HBoxContainer.new()
	_items_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_items_bar.add_theme_constant_override("separation", 7)
	bot_vbox.add_child(_items_bar)

	# 6. FLOATING MOUSE-OVER TOOLTIP PANEL
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.visible = false
	_tooltip_panel.z_index = 100
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.13, 0.97), Color(0.92, 0.74, 0.32), 7, 9))
	root.add_child(_tooltip_panel)

	_tooltip_label = Label.new()
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_label.add_theme_font_size_override("font_size", 13)
	_tooltip_label.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86))
	_tooltip_panel.add_child(_tooltip_label)

func _build_refugee_panel() -> PanelContainer:
	var pan := PanelContainer.new()
	pan.offset_left = 12
	pan.offset_top = 114
	pan.offset_right = 152
	pan.offset_bottom = 162
	pan.visible = false
	pan.mouse_filter = Control.MOUSE_FILTER_STOP
	pan.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.16, 0.22, 0.96), Color(0.45, 0.88, 0.98), 8, 5))

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	pan.add_child(hb)

	var ic := TextureRect.new()
	ic.texture = IconFactory.get_icon("ev_refugees")
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(32, 32)
	hb.add_child(ic)
	_bind_hover(pan, func() -> String:
		return "EREIGNIS – Hilfesuchende Flüchtlinge vor den Toren!\nAufnehmen (✓): Sofort +2 Siedler (kostet 6 Nahrung, lockt +2 Verfolger nachts an)\nAbweisen (✗): Weiterziehen lassen"
	)

	var acc_btn := _create_icon_btn("btn_accept", Vector2(34, 34), func() -> String:
		return "Flüchtlinge aufnehmen (+2 neue Siedler!)"
	, true)
	acc_btn.pressed.connect(func(): refugee_decision.emit(true))
	hb.add_child(acc_btn)

	var dec_btn := _create_icon_btn("btn_decline", Vector2(34, 34), func() -> String:
		return "Flüchtlinge abweisen"
	)
	dec_btn.pressed.connect(func(): refugee_decision.emit(false))
	hb.add_child(dec_btn)
	return pan

func _build_world_setup_popup() -> PanelContainer:
	var pop := PanelContainer.new()
	pop.z_index = 55
	pop.anchor_left = 1.0
	pop.anchor_right = 1.0
	pop.offset_left = -438
	pop.offset_right = -196
	pop.offset_top = 64
	pop.offset_bottom = 166
	pop.visible = false
	pop.mouse_filter = Control.MOUSE_FILTER_STOP
	pop.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.12, 0.17, 0.97), Color(0.38, 0.78, 0.98), 8, 7))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pop.add_child(vb)

	# Row 1: 3 Biomes + Random Seed Dice
	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 6)
	vb.add_child(row1)

	var biome_defs := [
		[GameData.Biome.RIVER_VALLEY, "b_fisher_dock", "Biom: Flusstal\nGrünes Tal mit Fluss, Ostsee & Steinbruch-Hügeln."],
		[GameData.Biome.HIGHLAND_PASS, "b_mine", "Biom: Gebirgspass\nStrategische Felspässe mit reichen Erz- & Runenadern!"],
		[GameData.Biome.ISLAND_ARCHIPELAGO, "b_bridge", "Biom: Inselgruppe\nMehrere Rohstoff-Inseln im See – ideal für Brücken & Stege!"]
	]
	for bd in biome_defs:
		var b_enum: int = bd[0]
		var b_icon: String = bd[1]
		var b_tip: String = bd[2]
		var btn := _create_icon_btn(b_icon, Vector2(40, 38), func() -> String: return b_tip)
		btn.pressed.connect(func():
			_pending_biome = b_enum
			_refresh_world_popup_styles()
		)
		row1.add_child(btn)
		_biome_btns[b_enum] = btn

	var dice_btn := _create_icon_btn("btn_dice", Vector2(40, 38), func() -> String:
		return "Zufälliger Welt-Seed: %d\n(Klicken zum Neu-Würfeln)" % _pending_seed
	)
	dice_btn.pressed.connect(func():
		_pending_seed = randi_range(1000, 99999)
	)
	row1.add_child(dice_btn)

	# Row 2: 3 Difficulties + Start New World Confirm
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 6)
	vb.add_child(row2)

	var diff_defs := [
		[GameData.Difficulty.PEACEFUL, "b_garden", "Schwierigkeit: Friedlicher Aufbau\nKeine nächtlichen Monsterwellen – entspanntes Bauen & Wirtschaften."],
		[GameData.Difficulty.STANDARD, "res_swords", "Schwierigkeit: Standard\nAusgewogene Nächte, Jahreszeiten, Monsterlager & Blutmond-Bosse."],
		[GameData.Difficulty.SIEGE, "time_blood_moon", "Schwierigkeit: Belagerungs-Modus\nGroße, starke Monsterwellen & harte Überlebenskämpfe!"]
	]
	for dd in diff_defs:
		var d_enum: int = dd[0]
		var d_icon: String = dd[1]
		var d_tip: String = dd[2]
		var dbtn := _create_icon_btn(d_icon, Vector2(40, 38), func() -> String: return d_tip)
		dbtn.pressed.connect(func():
			_pending_diff = d_enum
			_refresh_world_popup_styles()
		)
		row2.add_child(dbtn)
		_diff_btns[d_enum] = dbtn

	var go_btn := _create_icon_btn("btn_accept", Vector2(40, 38), func() -> String:
		return "NEUE WELT STARTEN!\nBiom: %s | Modus: %s | Seed: %d" % [
			GameData.BIOME_NAMES[_pending_biome],
			GameData.DIFFICULTY_NAMES[_pending_diff],
			_pending_seed
		]
	, true)
	go_btn.pressed.connect(func():
		pop.visible = false
		new_world_requested.emit(_pending_biome, _pending_seed, _pending_diff)
	)
	row2.add_child(go_btn)
	return pop

func _refresh_world_popup_styles() -> void:
	for k in _biome_btns.keys():
		_style_icon_button(_biome_btns[k], int(k) == _pending_biome, Color(0.38, 0.85, 1.0))
	for k in _diff_btns.keys():
		_style_icon_button(_diff_btns[k], int(k) == _pending_diff, Color(0.98, 0.66, 0.24))

func _create_inspector_bar_row(icon_key: String, col: Color) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := TextureRect.new()
	ic.texture = IconFactory.get_icon(icon_key)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(20, 20)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	var bar := _make_bar(col, 148.0, 9.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	return {"row": row, "bar": bar}

func _build_slot_popup(is_save: bool) -> PanelContainer:
	var pop := PanelContainer.new()
	pop.z_index = 50
	pop.anchor_left = 1.0
	pop.anchor_right = 1.0
	pop.offset_left = -356
	pop.offset_right = -206
	pop.offset_top = 64
	pop.offset_bottom = 116
	pop.visible = false
	pop.mouse_filter = Control.MOUSE_FILTER_STOP
	pop.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.13, 0.18, 0.96), Color(0.85, 0.68, 0.30), 8, 6))

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	pop.add_child(hbox)

	for s_idx in [1, 2, 3]:
		var slot_num: int = s_idx
		var btn := _create_icon_btn("slot_" + str(slot_num), Vector2(40, 38), func() -> String:
			var prefix := "Speichern auf " if is_save else "Laden von "
			return prefix + SaveSystem.get_slot_summary(slot_num)
		)
		btn.pressed.connect(func():
			pop.visible = false
			if is_save:
				save_requested.emit(slot_num)
			else:
				load_requested.emit(slot_num)
		)
		hbox.add_child(btn)
	return pop

func refresh_save_tooltips() -> void:
	pass

func _get_resource_tooltip(rk: String) -> String:
	var meta: Dictionary = GameData.RESOURCE_META[rk]
	var val: int = game.resources.get(rk, 0)
	var cap: int = game.get_storage_capacity()
	match rk:
		"food":
			return "Nahrung: %d / %d (Mehl-Vorrat: %d)\nBrot: %d | Getreide: %d | Gemüse: %d | Fleisch: %d | Fisch: %d" % [
				val, cap, game.resources.get("flour", 0), game.food_stats.get("bread", 0),
				game.food_stats["grain"], game.food_stats["veggies"], game.food_stats["meat"], game.food_stats["fish"]
			]
		"swords":
			var knights := 0
			for v in game.villagers:
				if v.has_sword:
					knights += 1
			return "Eisenschwerter im Lager: %d\nRitterwachen (Nahkampf): %d / %d" % [val, knights, game.villagers.size()]
		"bows":
			var archers := 0
			var healers := 0
			for v in game.villagers:
				if v.has_bow:
					archers += 1
				elif v.is_healer:
					healers += 1
			return "Kriegsbögen im Lager: %d\nBogenschützen: %d | Kräuterheiler: %d" % [val, archers, healers]
		"runes":
			return "Runensteine: %d\nFür Akademie-Technologien, Händler-Tausch & das Königs-Leuchtfeuer!" % val
	return "%s: %d / %d" % [meta["name"], val, cap]

func _refresh_cat_styles(active_cat: String) -> void:
	for child in _cat_bar.get_children():
		if child is Button:
			_style_icon_button(child, child.get_meta("cat_id") == active_cat)

func _populate_category(cat_id: String) -> void:
	_current_category = cat_id
	_refresh_cat_styles(cat_id)
	for ch in _items_bar.get_children():
		_items_bar.remove_child(ch)
		ch.queue_free()

	if cat_id == "orders":
		for o_id in GameData.ORDERS.keys():
			var oid: String = o_id
			var meta: Dictionary = GameData.ORDERS[oid]
			var btn := _create_icon_btn(oid, Vector2(48, 46), func() -> String:
				var c_str := _format_cost_inline(meta.get("cost", {}))
				var cost_line := ("\nKosten: " + c_str) if c_str != "" else "\nKeine Baukosten (NPC-Auftrag)"
				return "%s%s\n%s" % [meta["name"], cost_line, meta["desc"]]
			, _active_tool_id == oid)
			btn.pressed.connect(func():
				_active_tool_id = oid
				tool_selected.emit("order", oid)
				_populate_category(cat_id)
			)
			_items_bar.add_child(btn)
	else:
		for b_id in GameData.BUILDINGS.keys():
			var bid: String = b_id
			var meta: Dictionary = GameData.BUILDINGS[bid]
			if meta.get("category", "") != cat_id:
				continue
			var btn := _create_icon_btn("b_" + bid, Vector2(50, 48), func() -> String:
				var c_str := _format_cost_inline(meta.get("cost", {}))
				return "%s\nKosten: %s\n%s" % [meta["name"], c_str, meta["desc"]]
			, _active_tool_id == bid)
			btn.pressed.connect(func():
				_active_tool_id = bid
				tool_selected.emit("build", bid)
				_populate_category(cat_id)
			)
			_items_bar.add_child(btn)

func clear_active_tool_highlight() -> void:
	_active_tool_id = ""
	_refresh_cat_styles("select")
	for ch in _items_bar.get_children():
		if ch is Button:
			_style_icon_button(ch, false)

func _format_cost_inline(cost: Dictionary) -> String:
	if cost.is_empty():
		return ""
	var parts: Array[String] = []
	for k in cost.keys():
		var short_n: String = GameData.RESOURCE_META.get(k, {}).get("name", k)
		parts.append("%d %s" % [int(cost[k]), short_n])
	return ", ".join(parts)

func push_event_icon(msg: String, icon_key: String = "stat_happy") -> void:
	var badge := _create_icon_btn(icon_key, Vector2(36, 36), func() -> String: return msg, true)
	badge.set_meta("ttl", 9.0)
	_toast_box.add_child(badge)
	while _toast_box.get_child_count() > 6:
		var oldest := _toast_box.get_child(0)
		_toast_box.remove_child(oldest)
		oldest.queue_free()

func update_hud(delta: float) -> void:
	if game == null:
		return

	_refugee_panel.visible = game.refugee_offer_active

	for i in range(_toast_box.get_child_count() - 1, -1, -1):
		var ch := _toast_box.get_child(i)
		var ttl := float(ch.get_meta("ttl", 5.0)) - delta
		ch.set_meta("ttl", ttl)
		if ttl <= 0.0:
			if _hovered_ctrl == ch:
				_hovered_ctrl = null
				_tooltip_panel.visible = false
			_toast_box.remove_child(ch)
			ch.queue_free()

	var cap := float(max(1, game.get_storage_capacity()))
	for rk in _res_bars.keys():
		var val_i: int = int(game.resources.get(rk, 0))
		var num_lbl: Label = _res_num_labels[rk]
		num_lbl.text = str(val_i)
		var bar: ProgressBar = _res_bars[rk]
		if rk in ["swords", "bows", "runes"]:
			bar.value = clampf(float(val_i) * 18.0, 0.0, 100.0)
		else:
			bar.value = clampf((float(val_i) / cap) * 100.0, 0.0, 100.0)

	var beds := float(max(1, game.get_housing_capacity()))
	_pop_bar.value = clampf((float(game.villagers.size()) / beds) * 100.0, 0.0, 100.0)
	_happy_bar.value = clampf(game.settlement_happiness, 0.0, 100.0)
	_jobs_bar.value = clampf(float(game.get_open_job_count()) * 12.5, 0.0, 100.0)
	_rank_bar.value = clampf(float(game.milestone_rank + 1) * 25.0, 0.0, 100.0)

	var s_icons := {
		GameData.Season.SPRING: "season_spring",
		GameData.Season.SUMMER: "season_summer",
		GameData.Season.AUTUMN: "season_autumn",
		GameData.Season.WINTER: "season_winter"
	}
	_season_icon.texture = IconFactory.get_icon(s_icons.get(game.env_ctrl.current_season, "season_spring"))

	if game.env_ctrl.is_blood_moon:
		_time_icon.texture = IconFactory.get_icon("time_blood_moon")
	else:
		_time_icon.texture = IconFactory.get_icon("time_night" if game.env_ctrl.is_night else "time_day")
	_time_bar.value = (game.env_ctrl.time_of_day / 24.0) * 100.0

	var w_icons := {
		GameData.Weather.SUNNY: "weather_sunny",
		GameData.Weather.RAIN: "weather_rain",
		GameData.Weather.FOG: "weather_fog",
		GameData.Weather.STORM: "weather_storm"
	}
	_weather_icon.texture = IconFactory.get_icon(w_icons.get(game.env_ctrl.current_weather, "weather_sunny"))
	_style_icon_button(_alarm_btn, game.defense_alarm, Color(0.95, 0.28, 0.22))

	var sel = game.selected_entity
	if sel != null and is_instance_valid(sel):
		_inspector_panel.visible = true
		if sel is VillagerUnit:
			var v := sel as VillagerUnit
			var v_ic := "role_healer" if v.is_healer else ("res_bows" if v.has_bow else ("res_swords" if v.has_sword else "stat_pop"))
			_insp_main_icon.texture = IconFactory.get_icon(v_ic)
			_insp_hp_bar.value = (v.hp / maxf(1.0, v.max_hp)) * 100.0
			_insp_villager_rows.visible = true
			_insp_hunger_bar.value = v.hunger
			_insp_energy_bar.value = v.energy
			_insp_fun_bar.value = v.fun
		elif sel is BuildingEntity:
			var b := sel as BuildingEntity
			var ik := ("b_" + b.b_type) if b.b_type != "town_center" else "cat_settlement"
			_insp_main_icon.texture = IconFactory.get_icon(ik)
			_insp_hp_bar.value = (b.hp / maxf(1.0, b.max_hp)) * 100.0
			_insp_villager_rows.visible = false
		elif sel is WildlifeAnimal:
			var a := sel as WildlifeAnimal
			_insp_main_icon.texture = IconFactory.get_icon("order_hunt")
			_insp_hp_bar.value = (a.hp / maxf(1.0, a.max_hp)) * 100.0
			_insp_villager_rows.visible = false
		elif sel is MonsterUnit:
			var m := sel as MonsterUnit
			_insp_main_icon.texture = IconFactory.get_icon("time_blood_moon" if m.is_boss else "btn_alarm")
			_insp_hp_bar.value = (m.hp / maxf(1.0, m.max_hp)) * 100.0
			_insp_villager_rows.visible = false
		elif sel is MerchantWagon:
			var mw := sel as MerchantWagon
			_insp_main_icon.texture = IconFactory.get_icon("ev_merchant")
			_insp_hp_bar.value = clampf((mw.stay_timer / 75.0) * 100.0, 0.0, 100.0)
			_insp_villager_rows.visible = false
		elif sel is MonsterLair:
			var ml := sel as MonsterLair
			_insp_main_icon.texture = IconFactory.get_icon("order_raid")
			_insp_hp_bar.value = (ml.hp / maxf(1.0, ml.max_hp)) * 100.0
			_insp_villager_rows.visible = false
		elif sel.has_meta("shrine_cell"):
			_insp_main_icon.texture = IconFactory.get_icon("res_runes")
			_insp_hp_bar.value = 100.0
			_insp_villager_rows.visible = false
	else:
		_inspector_panel.visible = false

	if _hovered_ctrl != null and is_instance_valid(_hovered_ctrl) and _hovered_ctrl.is_visible_in_tree():
		var txt := str(_hover_provider.call())
		if txt != "":
			_tooltip_label.text = txt
			_tooltip_panel.reset_size()
			_tooltip_panel.visible = true
			var vp_sz := get_viewport().get_visible_rect().size
			var mpos := get_viewport().get_mouse_position()
			var p_sz := _tooltip_panel.get_combined_minimum_size()
			var px := mpos.x + 16.0
			var py := mpos.y + 18.0
			if px + p_sz.x > vp_sz.x - 10.0:
				px = mpos.x - p_sz.x - 14.0
			if py + p_sz.y > vp_sz.y - 10.0:
				py = mpos.y - p_sz.y - 14.0
			_tooltip_panel.position = Vector2(maxf(8.0, px), maxf(8.0, py))
		else:
			_tooltip_panel.visible = false
	else:
		_tooltip_panel.visible = false

func rebuild_inspector_buttons(sel: Node) -> void:
	for ch in _insp_btn_box.get_children():
		_insp_btn_box.remove_child(ch)
		ch.queue_free()
	if sel == null or not is_instance_valid(sel):
		return

	if sel is BuildingEntity:
		var b := sel as BuildingEntity
		if b.is_built and not b.is_upgrading and b.level < GameData.MAX_BUILDING_LEVEL:
			var up_btn := _create_icon_btn("btn_upgrade", Vector2(36, 36), func() -> String:
				var next_lv := b.level + 1
				var cost_txt := _format_cost_inline(GameData.get_upgrade_cost(b.b_type, next_lv))
				var ben_txt := GameData.get_upgrade_benefit_text(b.b_type, next_lv)
				return "Aufwerten auf Stufe %d / %d\nKosten: %s\nBonus: %s" % [next_lv, GameData.MAX_BUILDING_LEVEL, cost_txt, ben_txt]
			, true)
			up_btn.pressed.connect(func(): inspector_action.emit("upgrade_selected"))
			_insp_btn_box.add_child(up_btn)

		if b.is_built and b.b_type in ["wheat_field", "veg_garden"]:
			var next_icon := "b_veg_garden" if b.b_type == "wheat_field" else "b_wheat_field"
			var btn := _create_icon_btn(next_icon, Vector2(36, 36), func() -> String:
				return "Saatgut wechseln zu Gemüsegarten" if b.b_type == "wheat_field" else "Saatgut wechseln zu Getreidefeld"
			)
			btn.pressed.connect(func(): inspector_action.emit("toggle_crop"))
			_insp_btn_box.add_child(btn)
		elif b.is_built and b.b_type in ["smithy", "bowyer", "windmill", "bakery"]:
			var prod_icon := "res_swords" if b.b_type == "smithy" else ("res_bows" if b.b_type == "bowyer" else ("res_flour" if b.b_type == "windmill" else "res_food"))
			var btn := _create_icon_btn(prod_icon, Vector2(36, 36), func() -> String:
				return "Produktion: %s (Klicken zum Pausieren/Starten)" % ("Aktiv" if b.auto_craft_swords else "Pausiert")
			, b.auto_craft_swords)
			btn.pressed.connect(func(): inspector_action.emit("toggle_smithy"))
			_insp_btn_box.add_child(btn)
		elif b.is_built and b.b_type == "academy":
			for tid in GameData.TECH_META.keys():
				var tech_id: String = tid
				if game.has_tech(tech_id):
					continue
				var tmeta: Dictionary = GameData.TECH_META[tech_id]
				var tbtn := _create_icon_btn(str(tmeta["icon"]), Vector2(34, 34), func() -> String:
					return "Technologie erforschen: %s\nKosten: %s\nEffekt: %s" % [
						tmeta["name"], _format_cost_inline(tmeta["cost"]), tmeta["desc"]
					]
				, true)
				tbtn.pressed.connect(func(): inspector_action.emit("research_" + tech_id))
				_insp_btn_box.add_child(tbtn)

		if b.b_type != "town_center":
			var dem := _create_icon_btn("demolish", Vector2(36, 36), func() -> String:
				return "Bauwerk abreißen (50% Rohstoffe zurück)"
			)
			dem.pressed.connect(func(): inspector_action.emit("demolish_selected"))
			_insp_btn_box.add_child(dem)

	elif sel is VillagerUnit:
		var v := sel as VillagerUnit
		var gbtn := _create_icon_btn("res_swords", Vector2(36, 36), func() -> String:
			return "Von Stadtwache freistellen" if v.is_guard else "Als Stadtwache einteilen"
		, v.is_guard)
		gbtn.pressed.connect(func(): inspector_action.emit("toggle_guard"))
		_insp_btn_box.add_child(gbtn)

		var bbtn := _create_icon_btn("res_bows", Vector2(36, 36), func() -> String:
			return "Bereits Bogenschütze" if v.has_bow else "Als Bogenschütze ausrüsten (benötigt 1 Kriegsbogen im Lager)"
		, v.has_bow)
		bbtn.pressed.connect(func(): inspector_action.emit("equip_bow_selected"))
		_insp_btn_box.add_child(bbtn)

		var hbtn_v := _create_icon_btn("role_healer", Vector2(36, 36), func() -> String:
			return "Heiler-Dienst beenden" if v.is_healer else "Zum Kräuterheiler ernennen (heilt verwundete Siedler!)"
		, v.is_healer)
		hbtn_v.pressed.connect(func(): inspector_action.emit("toggle_healer"))
		_insp_btn_box.add_child(hbtn_v)

	elif sel is WildlifeAnimal:
		var hbtn := _create_icon_btn("order_hunt", Vector2(38, 38), func() -> String:
			return "Jagdauftrag auf dieses Tier erteilen"
		, true)
		hbtn.pressed.connect(func(): inspector_action.emit("hunt_selected"))
		_insp_btn_box.add_child(hbtn)

	elif sel is MerchantWagon:
		var t1 := _create_icon_btn("res_food", Vector2(36, 36), func() -> String:
			return "Handel 1: Gib 12 Holz -> Erhalte +16 Brot & +1 Runenstein"
		, true)
		t1.pressed.connect(func(): inspector_action.emit("trade_food"))
		_insp_btn_box.add_child(t1)

		var t2 := _create_icon_btn("res_bows", Vector2(36, 36), func() -> String:
			return "Handel 2: Gib 12 Stein -> Erhalte +1 Eisenschwert & +2 Kriegsbögen"
		, true)
		t2.pressed.connect(func(): inspector_action.emit("trade_weapons"))
		_insp_btn_box.add_child(t2)

		var t3 := _create_icon_btn("res_wood", Vector2(36, 36), func() -> String:
			return "Handel 3: Gib 1 Runenstein -> Erhalte +18 Holz, +14 Stein & +15 Nahrung"
		, true)
		t3.pressed.connect(func(): inspector_action.emit("trade_runes"))
		_insp_btn_box.add_child(t3)

	elif sel is MonsterLair:
		var rbtn := _create_icon_btn("order_raid", Vector2(38, 38), func() -> String:
			return "Stoßtrupp entsenden: Monsterlager stürmen & zerstören!"
		, true)
		rbtn.pressed.connect(func(): inspector_action.emit("raid_selected"))
		_insp_btn_box.add_child(rbtn)

	elif sel.has_meta("shrine_cell") and game.is_selected_unactivated_shrine():
		var sbtn := _create_icon_btn("order_shrine", Vector2(38, 38), func() -> String:
			return "Kristallschrein weihen (Kosten: 6 Stein, 2 Eisenerz)\nSchaltet antiken Segen & +2 Runensteine frei!"
		, true)
		sbtn.pressed.connect(func(): inspector_action.emit("consecrate_selected"))
		_insp_btn_box.add_child(sbtn)
