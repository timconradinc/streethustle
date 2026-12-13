extends Control
## Retro terminal-style screen for Street Hustle. Every action works from the
## keyboard (letters in [brackets]) and with the mouse.

const GREEN := Color("33ff66")
const DIM := Color("1d8a3f")
const DARK := Color("0f3d1c")
const AMBER := Color("ffcc33")
const RED := Color("ff5f5f")
const BG := Color("040a05")
const SCORES_FILE := "user://street_hustle_scores.json"

var game := Game.new()
var mono: SystemFont
var status_labels: Dictionary = {}
var market_title: Label
var market_rows: VBoxContainer
var coat_title: Label
var coat_rows: VBoxContainer
var log_text: RichTextLabel
var prompt_label: Label
var cmd_buttons: Dictionary = {}
var overlay: Control
var dialog_box: VBoxContainer
var dialog_keys: Dictionary = {}
var dialog_cancel: Callable = Callable()
var dialog_open := false
var coat_art: NeonArt
var cop_art: NeonArt
var dialog_panel: PanelContainer
var dialog_margin: MarginContainer
var dialog_text_width := 600
var portrait := false
var layout_done := false
var status_grid: GridContainer
var mid: BoxContainer
var coat_box: PanelContainer
var subtitle: Label
var intro: Control
var intro_title: Label
var intro_body: Label
var intro_start: Button

var screenshot_path := ""
var selftest_path := ""
var frames := 0


func _ready() -> void:
	_parse_args()
	if screenshot_path != "" or selftest_path != "":
		get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	_enlarge_window()
	theme = _make_theme()
	_build_ui()
	_build_intro()
	game.new_game(12345 if selftest_path != "" or screenshot_path != "" else -1)
	_apply_layout()
	get_window().size_changed.connect(_apply_layout)
	if selftest_path != "":
		_run_self_test()


func _enlarge_window() -> void:
	# Show the whole screen bigger: scale the 1024x740 layout up to 1.35x, as far as the monitor allows.
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile"):
		return
	if get_window().size.y > get_window().size.x:
		return  # already a tall (phone-shaped) window: keep it
	var win := get_window()
	var scr := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(scr)
	var base := Vector2(1024, 740)
	var k := minf(1.35, minf(usable.size.x * 0.95 / base.x, (usable.size.y - 40) * 0.95 / base.y))
	k = maxf(k, 1.0)
	var new_size := Vector2i(base * k)
	win.size = new_size
	win.position = usable.position + (usable.size - new_size) / 2


func _parse_args() -> void:
	var args := PackedStringArray()
	args.append_array(OS.get_cmdline_args())
	args.append_array(OS.get_cmdline_user_args())
	for i in args.size():
		if args[i] == "--screenshot" and i + 1 < args.size():
			screenshot_path = args[i + 1]
		elif args[i].begins_with("--screenshot="):
			screenshot_path = args[i].substr(13)
		elif args[i] == "--self-test" and i + 1 < args.size():
			selftest_path = args[i + 1]
		elif args[i].begins_with("--self-test="):
			selftest_path = args[i].substr(12)


func _process(_delta: float) -> void:
	frames += 1
	if screenshot_path != "" and frames == 120:
		var img := get_viewport().get_texture().get_image()
		var path := screenshot_path
		if not path.is_absolute_path():
			path = OS.get_environment("PWD").path_join(path) if OS.get_environment("PWD") != "" else path
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var err := img.save_png(path)
		print("screenshot saved to %s (%s)" % [path, error_string(err)])
		get_tree().quit()


# ================================================================ look

func _flat(bg: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0, pad: int = 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = pad + 2
	s.content_margin_right = pad + 2
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	return s


func _make_theme() -> Theme:
	var t := Theme.new()
	mono = SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "Monaco", "Consolas", "Courier New", "DejaVu Sans Mono", "Liberation Mono", "monospace"])
	t.default_font = mono
	t.default_font_size = 17
	t.set_color("font_color", "Label", GREEN)
	t.set_color("font_color", "Button", GREEN)
	t.set_color("font_hover_color", "Button", BG)
	t.set_color("font_pressed_color", "Button", BG)
	t.set_color("font_focus_color", "Button", AMBER)
	t.set_color("font_hover_pressed_color", "Button", BG)
	t.set_color("font_disabled_color", "Button", Color("1f5a2e"))
	t.set_stylebox("normal", "Button", _flat(Color(0, 0, 0, 0)))
	t.set_stylebox("hover", "Button", _flat(GREEN))
	t.set_stylebox("pressed", "Button", _flat(AMBER))
	t.set_stylebox("hover_pressed", "Button", _flat(AMBER))
	t.set_stylebox("disabled", "Button", _flat(Color(0, 0, 0, 0)))
	var focus := _flat(Color(0, 0, 0, 0), AMBER, 1)
	focus.draw_center = false
	t.set_stylebox("focus", "Button", focus)
	var le := _flat(BG, GREEN, 1, 6)
	le.content_margin_top = 4
	le.content_margin_bottom = 4
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", _flat(BG, AMBER, 1, 6))
	t.set_color("font_color", "LineEdit", AMBER)
	t.set_color("caret_color", "LineEdit", AMBER)
	t.set_color("selection_color", "LineEdit", DARK)
	t.set_color("default_color", "RichTextLabel", GREEN)
	var panel := _flat(BG, DIM, 1, 8)
	panel.content_margin_top = 6
	panel.content_margin_bottom = 8
	t.set_stylebox("panel", "PanelContainer", panel)
	return t


func _label(text: String, color: Color = GREEN, size: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	return l


func _box(title: String) -> Array:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var t := _label(title, AMBER)
	v.add_child(t)
	return [p, v, t]


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("separation", 0)
	add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	scroll.add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 6)
	margin.add_child(main)

	var title_row := HBoxContainer.new()
	title_row.add_child(_label("STREET HUSTLE", AMBER, 26))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(spacer)
	subtitle = _label("Harbor City  -  %d days to pay off %s" % [Game.MAX_DAYS, Game.SHARK_NAME], DIM)
	title_row.add_child(subtitle)
	main.add_child(title_row)

	# status box
	var sb := _box("STATUS")
	main.add_child(sb[0])
	var grid := GridContainer.new()
	status_grid = grid
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	(sb[1] as VBoxContainer).add_child(grid)
	for key in ["day", "location", "cash", "bank", "debt", "health", "guns", "coat"]:
		var l := _label("")
		l.custom_minimum_size.x = 236
		grid.add_child(l)
		status_labels[key] = l

	# market + coat
	mid = BoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 8)
	main.add_child(mid)
	var mb := _box("MARKET")
	(mb[0] as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(mb[0])
	market_title = mb[2]
	(mb[1] as VBoxContainer).add_child(_label("  %-14s %12s" % ["Item", "Price"], DIM))
	market_rows = VBoxContainer.new()
	market_rows.add_theme_constant_override("separation", 0)
	(mb[1] as VBoxContainer).add_child(market_rows)

	var cb := _box("TRENCHCOAT")
	(cb[0] as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(cb[0])
	coat_box = cb[0]
	coat_art = NeonArt.new()
	coat_art.intensity = 0.6
	(cb[0] as PanelContainer).add_child(coat_art)
	(cb[0] as PanelContainer).move_child(coat_art, 0)
	coat_title = cb[2]
	(cb[1] as VBoxContainer).add_child(_label("  %-14s %6s %12s" % ["Item", "Qty", "Avg paid"], DIM))
	coat_rows = VBoxContainer.new()
	coat_rows.add_theme_constant_override("separation", 0)
	(cb[1] as VBoxContainer).add_child(coat_rows)

	# messages
	var lb := _box("MESSAGES")
	main.add_child(lb[0])
	log_text = RichTextLabel.new()
	log_text.custom_minimum_size.y = 96
	log_text.scroll_following = true
	log_text.bbcode_enabled = true
	log_text.focus_mode = Control.FOCUS_NONE
	(lb[1] as VBoxContainer).add_child(log_text)

	# command bar
	prompt_label = _label("", DIM)
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main.add_child(prompt_label)
	var cmds := HFlowContainer.new()
	cmds.add_theme_constant_override("h_separation", 6)
	cmds.add_theme_constant_override("v_separation", 6)
	var bar := MarginContainer.new()
	bar.add_theme_constant_override("margin_left", 12)
	bar.add_theme_constant_override("margin_right", 12)
	bar.add_theme_constant_override("margin_bottom", 10)
	outer.add_child(bar)
	bar.add_child(cmds)
	var defs := [
		["buy", "[B]uy", _cmd_buy], ["sell", "[S]ell", _cmd_sell], ["drop", "[D]rop", _cmd_drop],
		["jet", "[J]et", _cmd_jet], ["loan", "[L]oan shark", _cmd_loan], ["bank", "Ban[K]", _cmd_bank],
		["stash", "S[T]ash", _cmd_stash], ["guns", "[G]un shop", _cmd_guns], ["quit", "[Q]uit", _cmd_quit],
	]
	for d in defs:
		var b := Button.new()
		b.text = d[1]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(d[2])
		cmds.add_child(b)
		cmd_buttons[d[0]] = b

	# dialog overlay
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var dp := PanelContainer.new()
	var dstyle := _flat(BG, GREEN, 2, 14)
	dstyle.content_margin_top = 12
	dstyle.content_margin_bottom = 14
	dp.add_theme_stylebox_override("panel", dstyle)
	dp.custom_minimum_size.x = 640
	center.add_child(dp)
	dialog_panel = dp
	cop_art = NeonArt.new()
	cop_art.scene = NeonArt.COP
	cop_art.align_right = true
	cop_art.visible = false
	dp.add_child(cop_art)
	dialog_margin = MarginContainer.new()
	dp.add_child(dialog_margin)
	dialog_box = VBoxContainer.new()
	dialog_box.add_theme_constant_override("separation", 4)
	dialog_margin.add_child(dialog_box)


# ================================================================ intro + layout

func _build_intro() -> void:
	intro = Control.new()
	intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(intro)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro.add_child(bg)
	var art := NeonArt.new()
	art.scene = 3
	art.intensity = 0.35
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro.add_child(art)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 24)
	intro.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	var top := Control.new()
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(top)
	intro_title = _label("STREET HUSTLE", AMBER, 64)
	intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_title.add_theme_constant_override("outline_size", 10)
	intro_title.add_theme_color_override("font_outline_color", Color(AMBER, 0.25))
	v.add_child(intro_title)
	var tag := _label("30 days. One trenchcoat. A loan shark who wants his money.", GREEN, 18)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tag)
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st := _flat(Color(BG, 0.85), DIM, 1, 16)
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	box.add_theme_stylebox_override("panel", st)
	v.add_child(box)
	intro_body = _label("")
	intro_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_body.text = "HOW TO PLAY\n" + \
		"* You owe %s $%s. The debt grows 10%% a day.\n" % [Game.SHARK_NAME, Game.money(Game.START_DEBT)] + \
		"* Buy goods cheap in one neighbourhood, sell them high in another.\n" + \
		"* Each trip (Jet) takes a day. After %d days your money is counted.\n" % Game.MAX_DAYS + \
		"* Your coat holds %d items. Bank, loans and stash are at the Old Docks.\n" % Game.START_COAT + \
		"* Cops may chase you: run, or fight if you bought a gun.\n" + \
		"* Tap or click anything. Keys in [brackets] work too."
	box.add_child(intro_body)
	intro_start = Button.new()
	intro_start.text = "[Enter]  START"
	intro_start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	intro_start.custom_minimum_size = Vector2(240, 52)
	intro_start.add_theme_font_size_override("font_size", 24)
	intro_start.add_theme_stylebox_override("normal", _flat(BG, AMBER, 2, 12))
	intro_start.add_theme_color_override("font_color", AMBER)
	intro_start.focus_mode = Control.FOCUS_NONE
	intro_start.pressed.connect(_start_from_intro)
	v.add_child(intro_start)
	var bottom := Control.new()
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(bottom)
	var credit_box := PanelContainer.new()
	credit_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credit_box.add_theme_stylebox_override("panel", _flat(BG, Color(0, 0, 0, 0), 0, 10))
	v.add_child(credit_box)
	var credit := _label("Built by Godot and Claude", GREEN, 15)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit_box.add_child(credit)


func _start_from_intro() -> void:
	intro.visible = false
	refresh()
	_process_pending.call_deferred()


func _apply_layout() -> void:
	var ws := get_window().size
	var p := ws.y > ws.x
	if layout_done and p == portrait:
		return
	layout_done = true
	portrait = p
	get_window().content_scale_size = Vector2i(480, 860) if p else Vector2i(1024, 740)
	status_grid.columns = 2 if p else 4
	for l in status_labels.values():
		(l as Label).custom_minimum_size.x = 0 if p else 236
	mid.vertical = p
	coat_box.custom_minimum_size.y = 250 if p else 0
	subtitle.visible = not p
	log_text.custom_minimum_size.y = 120 if p else 96
	for b in cmd_buttons.values():
		(b as Button).custom_minimum_size = Vector2(104, 44) if p else Vector2.ZERO
	dialog_text_width = 410 if p else 600
	intro_title.add_theme_font_size_override("font_size", 44 if p else 64)
	intro_body.custom_minimum_size.x = 400 if p else 780
	refresh()


# ================================================================ refresh

func refresh() -> void:
	var g := game
	var pad := 7 if portrait else 10
	status_labels["day"].text = "Day".rpad(pad) + "%d of %d" % [g.day, Game.MAX_DAYS]
	status_labels["location"].text = "At".rpad(pad) + g.location_name()
	status_labels["cash"].text = "Cash".rpad(pad) + "$" + Game.money(g.cash)
	status_labels["bank"].text = "Bank".rpad(pad) + "$" + Game.money(g.bank)
	status_labels["debt"].text = "Debt".rpad(pad) + "$" + Game.money(g.debt)
	status_labels["health"].text = "Health".rpad(pad) + str(maxi(g.health, 0))
	status_labels["guns"].text = "Guns".rpad(pad) + "%d (power %d)" % [g.guns.size(), g.gun_damage()]
	status_labels["coat"].text = "Coat".rpad(pad) + "%d/%d used" % [g.space_used(), g.coat_size]
	(status_labels["debt"] as Label).add_theme_color_override("font_color", RED if g.debt > 0 else GREEN)
	(status_labels["health"] as Label).add_theme_color_override("font_color", RED if g.health < 50 else GREEN)

	market_title.text = "MARKET - %s" % g.location_name().to_upper()
	coat_art.scene = g.loc
	for c in market_rows.get_children():
		market_rows.remove_child(c)
		c.queue_free()
	for i in Game.GOODS.size():
		if g.prices[i] <= 0:
			continue
		var b := _row_button("  %-14s %12s" % [Game.GOODS[i]["name"], "$" + Game.money(g.prices[i])])
		b.pressed.connect(_buy_quantity.bind(i))
		b.tooltip_text = "Click to buy %s" % Game.GOODS[i]["name"]
		market_rows.add_child(b)

	coat_title.text = "TRENCHCOAT - %d free of %d" % [g.free_space(), g.coat_size]
	for c in coat_rows.get_children():
		coat_rows.remove_child(c)
		c.queue_free()
	var any := false
	for i in Game.GOODS.size():
		if g.inventory[i] <= 0:
			continue
		any = true
		var b := _row_button("  %-14s %6d %12s" % [Game.GOODS[i]["name"], g.inventory[i], "$" + Game.money(g.avg_paid(i))])
		b.pressed.connect(_sell_quantity.bind(i))
		b.tooltip_text = "Click to sell %s" % Game.GOODS[i]["name"]
		if g.prices[i] <= 0:
			b.add_theme_color_override("font_color", DIM)
		coat_rows.add_child(b)
	for gi in g.guns:
		any = true
		coat_rows.add_child(_label("  %-14s %6s %12s" % [Game.GUNS[gi]["name"], "gun", "dmg %d" % int(Game.GUNS[gi]["damage"])], AMBER))
	if not any:
		coat_rows.add_child(_label("  (empty - go buy something cheap)", DIM))

	var lines := PackedStringArray()
	var start := maxi(0, g.messages.size() - 30)
	for k in range(start, g.messages.size()):
		lines.append(g.messages[k])
	log_text.text = "\n".join(lines)

	cmd_buttons["loan"].disabled = not g.at_home()
	cmd_buttons["bank"].disabled = not g.at_home()
	cmd_buttons["stash"].disabled = not g.at_home()
	cmd_buttons["guns"].disabled = not g.at_gun_shop()
	cmd_buttons["jet"].text = "[J]et" if not g.is_last_day() else "[J] End game"
	var where := ""
	if g.at_home():
		where = "  Here: Sal, the bank, your stash."
	elif g.at_gun_shop():
		where = "  Here: Rusty's gun shop."
	prompt_label.text = ("Tap" if portrait else "Click") + " a price to buy, a coat item to sell." + where


func _row_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	if portrait:
		b.custom_minimum_size.y = 36
	return b


# ================================================================ dialogs

func _open_dialog(title: String, body: String = "", color: Color = AMBER) -> void:
	cop_art.visible = false
	dialog_panel.custom_minimum_size = Vector2(456 if portrait else 640, 0)
	dialog_margin.add_theme_constant_override("margin_right", 0)
	for c in dialog_box.get_children():
		dialog_box.remove_child(c)
		c.queue_free()
	dialog_keys.clear()
	dialog_cancel = Callable()
	dialog_box.add_child(_label(title, color, 22))
	if body != "":
		var l := _label(body)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = dialog_text_width
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		dialog_box.add_child(l)
	dialog_box.add_child(HSeparator.new())
	overlay.visible = true
	dialog_open = true


func _dialog_button(text: String, key: int, cb: Callable, enabled: bool = true) -> Button:
	var b := Button.new()
	b.text = "[%s] %s" % [OS.get_keycode_string(key), text]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not enabled
	b.pressed.connect(cb)
	if portrait:
		b.custom_minimum_size.y = 40
	dialog_box.add_child(b)
	if enabled:
		dialog_keys[key] = cb
	return b


func _focus_first() -> void:
	for c in dialog_box.get_children():
		if c is LineEdit:
			(c as LineEdit).grab_focus()
			return
	for c in dialog_box.get_children():
		if c is Button and not (c as Button).disabled:
			(c as Button).grab_focus()
			return


func _show() -> void:
	_focus_first.call_deferred()


func _close_dialog() -> void:
	overlay.visible = false
	dialog_open = false
	dialog_keys.clear()
	dialog_cancel = Callable()
	for c in dialog_box.get_children():
		dialog_box.remove_child(c)
		c.queue_free()
	refresh()
	_process_pending.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var k: int = ke.keycode
	if intro.visible:
		if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_viewport().set_input_as_handled()
			_start_from_intro()
		return
	if dialog_open:
		if k == KEY_ESCAPE and dialog_cancel.is_valid():
			get_viewport().set_input_as_handled()
			dialog_cancel.call()
		elif dialog_keys.has(k):
			get_viewport().set_input_as_handled()
			(dialog_keys[k] as Callable).call()
		return
	if game.game_over:
		return
	var actions := {
		KEY_B: _cmd_buy, KEY_S: _cmd_sell, KEY_D: _cmd_drop, KEY_J: _cmd_jet,
		KEY_L: _cmd_loan, KEY_K: _cmd_bank, KEY_T: _cmd_stash, KEY_G: _cmd_guns, KEY_Q: _cmd_quit,
	}
	if actions.has(k):
		get_viewport().set_input_as_handled()
		(actions[k] as Callable).call()


func _ask_quantity(title: String, body: String, maxv: int, cb: Callable, is_money: bool = false) -> void:
	_open_dialog(title, body)
	var qty: Array[int] = [maxv]
	var small := 1
	var big := 10
	if is_money:
		small = 100
		big = 1000
		if maxv > 100000:
			small = 1000
			big = 10000
	var shown := _label("", AMBER, 30)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shown.custom_minimum_size.x = 150 if is_money else 110
	var show_qty := func() -> void:
		shown.text = ("$" + Game.money(qty[0])) if is_money else str(qty[0])
	var change := func(d: int) -> void:
		qty[0] = clampi(qty[0] + d, 0, maxv)
		show_qty.call()
	var set_to := func(v: int) -> void:
		qty[0] = clampi(v, 0, maxv)
		show_qty.call()
	show_qty.call()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	dialog_box.add_child(row)
	for d in [-big, -small]:
		row.add_child(_qty_button(("-%s" % Game.money(-d)), change.bind(d)))
	row.add_child(shown)
	for d in [small, big]:
		row.add_child(_qty_button(("+%s" % Game.money(d)), change.bind(d)))
	var hint := _label("of %s%s" % ["$" if is_money else "", Game.money(maxv)], DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialog_box.add_child(hint)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 6)
	dialog_box.add_child(row2)
	row2.add_child(_qty_button("None", set_to.bind(0)))
	row2.add_child(_qty_button("Half", func() -> void: set_to.call(maxv / 2)))
	row2.add_child(_qty_button("All", set_to.bind(maxv)))
	var submit := func() -> void:
		var n: int = qty[0]
		_close_dialog()
		if n > 0:
			cb.call(n)
	var row3 := HBoxContainer.new()
	row3.alignment = BoxContainer.ALIGNMENT_CENTER
	row3.add_theme_constant_override("separation", 10)
	dialog_box.add_child(row3)
	var ok := _qty_button("[Enter] OK", submit)
	ok.focus_mode = Control.FOCUS_ALL
	ok.custom_minimum_size.x = 150
	row3.add_child(ok)
	var cancel := _qty_button("[Esc] Cancel", _close_dialog)
	cancel.custom_minimum_size.x = 150
	row3.add_child(cancel)
	dialog_keys[KEY_ENTER] = submit
	dialog_keys[KEY_KP_ENTER] = submit
	dialog_keys[KEY_RIGHT] = change.bind(small)
	dialog_keys[KEY_EQUAL] = change.bind(small)
	dialog_keys[KEY_KP_ADD] = change.bind(small)
	dialog_keys[KEY_LEFT] = change.bind(-small)
	dialog_keys[KEY_MINUS] = change.bind(-small)
	dialog_keys[KEY_KP_SUBTRACT] = change.bind(-small)
	dialog_keys[KEY_UP] = change.bind(big)
	dialog_keys[KEY_DOWN] = change.bind(-big)
	dialog_keys[KEY_A] = set_to.bind(maxv)
	dialog_keys[KEY_N] = set_to.bind(0)
	dialog_cancel = _close_dialog
	_show()
	ok.grab_focus.call_deferred()


func _qty_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(64, 44)
	var st := _flat(BG, DIM, 1, 6)
	b.add_theme_stylebox_override("normal", st)
	b.pressed.connect(cb)
	return b


func _choose_good(title: String, body: String, filter: Callable, cb: Callable) -> void:
	_open_dialog(title, body)
	var any := false
	for i in Game.GOODS.size():
		if filter.call(i):
			any = true
			_dialog_button(_good_line(i), KEY_A + i, func() -> void:
				_close_dialog()
				cb.call(i))
	if not any:
		dialog_box.add_child(_label("Nothing to choose here.", DIM))
	_dialog_button("Cancel", KEY_ESCAPE, _close_dialog)
	dialog_cancel = _close_dialog
	_show()


func _good_line(i: int) -> String:
	var price := game.prices[i]
	var p := ("$" + Game.money(price)) if price > 0 else "--"
	return "%-12s %10s   have %d" % [Game.GOODS[i]["name"], p, game.inventory[i]]


func _notice(title: String, text: String, after: Callable = Callable()) -> void:
	_open_dialog(title, text)
	var done := func() -> void:
		_close_dialog()
		if after.is_valid():
			after.call()
	_dialog_button("OK", KEY_O, done)
	dialog_cancel = done
	_show()


# ================================================================ commands

func _cmd_buy() -> void:
	_choose_good("Buy what?", "Cash $%s, room for %d more." % [Game.money(game.cash), game.free_space()],
		func(i: int) -> bool: return game.prices[i] > 0, _buy_quantity)


func _buy_quantity(i: int) -> void:
	if dialog_open or game.game_over:
		return
	var mx := game.max_buy(i)
	if mx <= 0:
		_notice("Can't buy", "You can't afford any %s, or your coat is full." % Game.GOODS[i]["name"])
		return
	_ask_quantity("Buy %s at $%s" % [Game.GOODS[i]["name"], Game.money(game.prices[i])],
		"You can afford and carry %d." % mx, mx, func(n: int) -> void:
			game.buy(i, n)
			refresh())


func _cmd_sell() -> void:
	_choose_good("Sell what?", "Only items with a price here can be sold.",
		func(i: int) -> bool: return game.prices[i] > 0 and game.inventory[i] > 0, _sell_quantity)


func _sell_quantity(i: int) -> void:
	if dialog_open or game.game_over:
		return
	if game.prices[i] <= 0:
		_notice("Can't sell", "Nobody is buying %s in %s today." % [Game.GOODS[i]["name"], game.location_name()])
		return
	var have := game.inventory[i]
	_ask_quantity("Sell %s at $%s" % [Game.GOODS[i]["name"], Game.money(game.prices[i])],
		"You have %d (paid about $%s each)." % [have, Game.money(game.avg_paid(i))], have, func(n: int) -> void:
			game.sell(i, n)
			refresh())


func _cmd_drop() -> void:
	_choose_good("Dump what?", "Dumped goods are gone for good, but free up space.",
		func(i: int) -> bool: return game.inventory[i] > 0, func(i: int) -> void:
			_ask_quantity("Dump %s" % Game.GOODS[i]["name"], "", game.inventory[i], func(n: int) -> void:
				game.drop(i, n)
				refresh()))


func _cmd_jet() -> void:
	if game.is_last_day():
		_open_dialog("Last day", "Day %d is your last. End the game now and count your money?" % Game.MAX_DAYS)
		_dialog_button("Yes, end it", KEY_Y, func() -> void:
			_close_dialog()
			game.jet(0)
			refresh())
		_dialog_button("Not yet", KEY_N, _close_dialog)
		dialog_cancel = _close_dialog
		_show()
		return
	_open_dialog("Where to?", "Each trip takes a day. Your loan grows 10%% a day, savings 5%%.")
	for i in Game.LOCATIONS.size():
		var extra := ""
		if Game.LOCATIONS[i]["home"]:
			extra = "  (Sal, bank, stash)"
		elif Game.LOCATIONS[i]["guns"]:
			extra = "  (gun shop)"
		_dialog_button("%s%s" % [Game.LOCATIONS[i]["name"], extra], KEY_1 + i, _jet_to.bind(i), i != game.loc)
	_dialog_button("Stay here", KEY_ESCAPE, _close_dialog)
	dialog_cancel = _close_dialog
	_show()


func _jet_to(dest: int) -> void:
	_close_dialog()
	game.jet(dest)
	refresh()


func _cmd_loan() -> void:
	if not game.at_home():
		return
	_open_dialog(Game.SHARK_NAME, "\"You owe me $%s. It grows 10%% every day, capisce?\"\nCash on hand: $%s." % [Game.money(game.debt), Game.money(game.cash)])
	var can_pay := mini(game.cash, game.debt)
	_dialog_button("Pay back", KEY_P, func() -> void:
		_ask_quantity("Pay back Sal", "", can_pay, func(n: int) -> void:
			game.repay(n)
			refresh(), true), can_pay > 0)
	_dialog_button("Borrow more (up to $%s)" % Game.money(game.max_borrow()), KEY_B, func() -> void:
		_ask_quantity("Borrow from Sal", "Total debt can't go over $%s." % Game.money(Game.MAX_DEBT), game.max_borrow(), func(n: int) -> void:
			game.borrow(n)
			refresh(), true), game.max_borrow() > 0)
	_dialog_button("Leave", KEY_ESCAPE, _close_dialog)
	dialog_cancel = _close_dialog
	_show()


func _cmd_bank() -> void:
	if not game.at_home():
		return
	_open_dialog("Harbor Savings & Loan", "Balance $%s, earning 5%% a day. Cash on hand $%s." % [Game.money(game.bank), Game.money(game.cash)])
	_dialog_button("Deposit", KEY_D, func() -> void:
		_ask_quantity("Deposit", "", game.cash, func(n: int) -> void:
			game.deposit(n)
			refresh(), true), game.cash > 0)
	_dialog_button("Withdraw", KEY_W, func() -> void:
		_ask_quantity("Withdraw", "", game.bank, func(n: int) -> void:
			game.withdraw(n)
			refresh(), true), game.bank > 0)
	_dialog_button("Leave", KEY_ESCAPE, _close_dialog)
	dialog_cancel = _close_dialog
	_show()


func _cmd_stash() -> void:
	if not game.at_home():
		return
	var lines := PackedStringArray()
	for i in Game.GOODS.size():
		if game.stash[i] > 0:
			lines.append("%-12s %6d" % [Game.GOODS[i]["name"], game.stash[i]])
	var body := "Your stash under the pier is safe from cops and muggers.\n" + ("\n".join(lines) if lines.size() > 0 else "(stash is empty)")
	_open_dialog("Your stash", body)
	_dialog_button("Put goods in the stash", KEY_P, func() -> void:
		_choose_good("Stash what?", "", func(i: int) -> bool: return game.inventory[i] > 0, func(i: int) -> void:
			_ask_quantity("Stash %s" % Game.GOODS[i]["name"], "", game.inventory[i], func(n: int) -> void:
				game.stash_put(i, n)
				refresh())))
	_dialog_button("Take goods from the stash", KEY_T, func() -> void:
		_choose_good("Take what?", "Room in coat: %d." % game.free_space(), func(i: int) -> bool: return game.stash[i] > 0, func(i: int) -> void:
			_ask_quantity("Take %s" % Game.GOODS[i]["name"], "", mini(game.stash[i], game.free_space()), func(n: int) -> void:
				game.stash_take(i, n)
				refresh())))
	_dialog_button("Leave", KEY_ESCAPE, _close_dialog)
	dialog_cancel = _close_dialog
	_show()


func _cmd_guns() -> void:
	if not game.at_gun_shop():
		return
	_open_dialog("Rusty's Pawn & Guns", "\"No questions asked.\" Each gun takes %d spaces in your coat. Cash $%s, room %d." % [int(Game.GUNS[0]["space"]), Game.money(game.cash), game.free_space()])
	for g in Game.GUNS.size():
		var gun: Dictionary = Game.GUNS[g]
		_dialog_button("Buy %-12s $%-6s dmg %d" % [gun["name"], Game.money(int(gun["price"])), int(gun["damage"])], KEY_A + g, func() -> void:
			game.buy_gun(g)
			_close_dialog(), game.can_buy_gun(g))
	_dialog_button("Sell a gun (half price)", KEY_S, func() -> void:
		_open_dialog("Sell which gun?")
		for slot in game.guns.size():
			_dialog_button("%s  for $%s" % [Game.GUNS[game.guns[slot]]["name"], Game.money(int(int(Game.GUNS[game.guns[slot]]["price"]) * Game.GUN_SELL_BACK))], KEY_1 + slot, func() -> void:
				game.sell_gun(slot)
				_close_dialog())
		_dialog_button("Cancel", KEY_ESCAPE, _close_dialog)
		dialog_cancel = _close_dialog
		_show(), not game.guns.is_empty())
	_dialog_button("Leave", KEY_ESCAPE, _close_dialog)
	dialog_cancel = _close_dialog
	_show()


func _cmd_quit() -> void:
	_open_dialog("Quit?", "Retire early and count your money now?")
	_dialog_button("Yes, retire", KEY_Y, func() -> void:
		_close_dialog()
		game.end_game("You retired early on day %d." % game.day)
		refresh()
		_process_pending())
	_dialog_button("No, keep hustling", KEY_N, _close_dialog)
	dialog_cancel = _close_dialog
	_show()


# ================================================================ encounters

func _process_pending() -> void:
	if dialog_open:
		return
	if game.game_over:
		_show_game_over()
		return
	if game.pending.is_empty():
		return
	var p: Dictionary = game.pending[0]
	match p["type"]:
		"notice":
			_notice(p.get("title", "News"), p["text"], func() -> void:
				game.decline()
				refresh())
		"coat":
			_offer("A bigger coat", "A guy in an alley offers you a bigger trenchcoat with %d more pockets for $%s. Buy it?" % [int(p["space"]), Game.money(int(p["price"]))], game.accept_coat)
		"gun":
			var gun: Dictionary = Game.GUNS[int(p["gun"])]
			_offer("Gun for sale", "A nervous guy offers you a %s (damage %d, takes %d spaces) for $%s. Buy it?" % [gun["name"], int(gun["damage"]), int(gun["space"]), Game.money(int(p["price"]))], game.accept_gun_offer)
		"doctor":
			_offer("Back-alley doc", "You're hurt (health %d). A doc will patch you up to %d for $%s. Pay?" % [game.health, Game.MAX_HEALTH, Game.money(int(p["price"]))], game.accept_doctor)
		"cops":
			_show_cops(p)


func _offer(title: String, text: String, accept: Callable) -> void:
	_open_dialog(title, text)
	_dialog_button("Yes", KEY_Y, func() -> void:
		accept.call()
		_close_dialog())
	var no := func() -> void:
		game.decline()
		_close_dialog()
	_dialog_button("No", KEY_N, no)
	dialog_cancel = no
	_show()


func _show_cops(c: Dictionary) -> void:
	var alive := game.cops_alive(c)
	var body := "\n".join(PackedStringArray(c["log"]))
	body += "\n\n%d cop%s still after you. Your health: %d. Your guns: %d." % [alive, "" if alive == 1 else "s", game.health, game.guns.size()]
	var keep := dialog_text_width
	if not portrait:
		dialog_text_width = 470
	_open_dialog("THE COPS!", body, RED)
	dialog_text_width = keep
	cop_art.visible = true
	if portrait:
		cop_art.align_right = false
		cop_art.pin_bottom = true
		cop_art.intensity = 0.35
		dialog_panel.custom_minimum_size = Vector2(456, 600)
	else:
		cop_art.align_right = true
		cop_art.pin_bottom = false
		cop_art.intensity = 1.0
		dialog_panel.custom_minimum_size = Vector2(900, 400)
		dialog_margin.add_theme_constant_override("margin_right", 330)
	var run := func() -> void:
		game.cop_run()
		_close_dialog()
	_dialog_button("Run for it", KEY_R, run)
	_dialog_button("Fight" if not game.guns.is_empty() else "Fight (you have no gun)", KEY_F, func() -> void:
		game.cop_fight()
		_close_dialog(), not game.guns.is_empty())
	dialog_cancel = run
	_show()


func _show_game_over() -> void:
	var scores := _save_score()
	var body := game.end_reason + "\n\n"
	if game.dead:
		body += "You're dead. Score: $0\n"
	else:
		body += "Cash $%s + bank $%s - debt $%s\nFinal score: $%s\n" % [Game.money(game.cash), Game.money(game.bank), Game.money(game.debt), Game.money(game.final_score)]
	body += "Rank: %s\n\nHIGH SCORES\n" % Game.rank_for(game.final_score)
	for k in scores.size():
		var s: Dictionary = scores[k]
		body += "%2d. $%-14s %s\n" % [k + 1, Game.money(int(s["score"])), s["date"]]
	_open_dialog("GAME OVER", body, RED if game.dead else AMBER)
	_dialog_button("New game", KEY_N, func() -> void:
		_close_dialog()
		game.new_game()
		refresh())
	_dialog_button("Quit to desktop", KEY_Q, func() -> void: get_tree().quit())
	_show()


var _score_saved_for := -1

func _save_score() -> Array:
	var scores: Array = []
	if FileAccess.file_exists(SCORES_FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SCORES_FILE))
		if parsed is Array:
			scores = parsed
	if _score_saved_for != game.get_instance_id() * 1000 + game.day and selftest_path == "":
		_score_saved_for = game.get_instance_id() * 1000 + game.day
		scores.append({"score": game.final_score, "date": Time.get_date_string_from_system()})
		scores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
		scores = scores.slice(0, 10)
		var f := FileAccess.open(SCORES_FILE, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(scores))
	return scores


# ================================================================ self-test

func _press(k: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k as Key
	ev.physical_keycode = k as Key
	ev.pressed = true
	get_viewport().push_input(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	get_viewport().push_input(up)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run_self_test() -> void:
	var steps: Array = []
	await _wait(10)
	_press(KEY_ENTER)
	await _wait(3)

	# act: buy then sell with the keyboard, like a player
	var gi := -1
	for i in Game.GOODS.size():
		if game.prices[i] > 0 and game.prices[i] <= game.cash:
			gi = i
			break
	var cash0 := game.cash
	var bought := 0
	var sold_ok := false
	if gi >= 0:
		_press(KEY_B)
		await _wait(3)
		_press(KEY_A + gi)
		await _wait(3)
		_press(KEY_ENTER)
		await _wait(3)
		bought = game.inventory[gi]
		var cash_after_buy := game.cash
		_press(KEY_S)
		await _wait(3)
		_press(KEY_A + gi)
		await _wait(3)
		_press(KEY_ENTER)
		await _wait(3)
		sold_ok = game.inventory[gi] == 0 and game.cash > cash_after_buy
	var act_detail := "bought %d %s and sold them back; cash $%s -> $%s" % [bought, Game.GOODS[gi]["name"] if gi >= 0 else "?", Game.money(cash0), Game.money(game.cash)]
	steps.append({"step": "act", "passed": bought > 0 and sold_ok, "detail": act_detail})

	# move: travel to another neighbourhood
	var from := game.loc
	var day0 := game.day
	_press(KEY_J)
	await _wait(3)
	_press(KEY_2 if from != 1 else KEY_3)
	await _wait(4)
	var tries := 0
	while dialog_open and tries < 40:
		_press(KEY_ESCAPE)
		await _wait(3)
		tries += 1
	steps.append({"step": "move", "passed": game.loc != from and game.day == day0 + 1,
		"detail": "jetted from %s to %s; day %d -> %d" % [Game.LOCATIONS[from]["name"], game.location_name(), day0, game.day]})

	# hud
	await _wait(2)
	var missing := []
	for key in status_labels:
		var l: Label = status_labels[key]
		if not l.is_visible_in_tree() or l.text.strip_edges() == "":
			missing.append(key)
	var hud_ok := missing.is_empty() and market_rows.get_child_count() > 0 and log_text.text != ""
	steps.append({"step": "hud", "passed": hud_ok,
		"detail": "day, location, cash, bank, debt, health, guns and coat space drawn; %d market prices listed%s" % [market_rows.get_child_count(), "" if missing.is_empty() else "; missing " + str(missing)]})

	var out := {"version": 1, "steps": steps}
	var path := selftest_path
	if not path.is_absolute_path() and OS.get_environment("PWD") != "":
		path = OS.get_environment("PWD").path_join(path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(out, "  "))
		f.close()
	print(JSON.stringify(out))
	get_tree().quit()
