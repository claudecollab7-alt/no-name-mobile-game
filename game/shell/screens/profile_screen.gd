extends AppScreen
## Profile tab: optional name and animal avatar (D47), totals, per-side record, badges.

const SettingsScreen := preload("res://shell/screens/settings_screen.gd")

var _col: VBoxContainer


func _ready() -> void:
	_col = page()


func on_show() -> void:
	for c in _col.get_children():
		c.queue_free()
	var top := Ui.vbox(8)
	var av := Ui.avatar(Store.avatar(), Store.avatar_colour(), 220)
	Ui.on_tap(av, _edit_profile)
	top.add_child(av)
	var n := Ui.heading(Store.player_name(), 58)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(n)
	var since := Ui.hbox(12)
	since.alignment = BoxContainer.ALIGNMENT_CENTER
	since.add_child(Ui.label(tr("Playing since %s") % Store.since_text(), 26, Ui.MUTED))
	var edit := Ui.label("Edit", 26, Ui.ACCENT, "bold")
	Ui.on_tap(edit, _edit_profile)
	since.add_child(edit)
	top.add_child(since)
	_col.add_child(top)

	var totals := Ui.hbox(16)
	for pair: Array in [[str(Store.stat("played")), "Games"], ["%d%%" % Store.win_rate(), "Wins vs computer"], [str(Store.stat("best_streak")), "Best streak"]]:
		totals.add_child(_number(pair[0], pair[1]))
	_col.add_child(totals)

	var record := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var rv := Ui.vbox(14)
	rv.add_child(Ui.heading("Tiger & Goat", 36))
	rv.add_child(_line("As tigers", "%d – %d" % [Store.stat("tiger_wins"), Store.stat("tiger_losses")]))
	rv.add_child(_line("As goats", "%d – %d" % [Store.stat("goat_wins"), Store.stat("goat_losses")]))
	rv.add_child(_line("Pass and play games", str(Store.stat("pass_games"))))
	var hardest := str(Store.data["stats"]["hardest"])
	rv.add_child(_line("Hardest level beaten", tr(hardest.capitalize()) if hardest != "" else "—"))
	record.add_child(rv)
	_col.add_child(record)

	var bagh := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var bv := Ui.vbox(14)
	bv.add_child(Ui.heading("Bagh-Chal", 36))
	bv.add_child(_line("As tigers", "%d – %d" % [Store.game_stat("baghchal", "tiger_wins"), Store.game_stat("baghchal", "tiger_losses")]))
	bv.add_child(_line("As goats", "%d – %d" % [Store.game_stat("baghchal", "goat_wins"), Store.game_stat("baghchal", "goat_losses")]))
	bagh.add_child(bv)
	_col.add_child(bagh)

	var four := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var fv := Ui.vbox(14)
	fv.add_child(Ui.heading("Four in a Row", 36))
	fv.add_child(_line("Moving first", "%d – %d" % [Store.game_stat("fourinrow", "first_wins"), Store.game_stat("fourinrow", "first_losses")]))
	fv.add_child(_line("Moving second", "%d – %d" % [Store.game_stat("fourinrow", "second_wins"), Store.game_stat("fourinrow", "second_losses")]))
	if Store.game_stat("fourinrow", "draws") > 0:
		fv.add_child(_line("Drawn", str(Store.game_stat("fourinrow", "draws"))))
	four.add_child(fv)
	_col.add_child(four)

	var rev := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var rvv := Ui.vbox(14)
	rvv.add_child(Ui.heading("Reversi", 36))
	rvv.add_child(_line("Moving first", "%d – %d" % [Store.game_stat("reversi", "first_wins"), Store.game_stat("reversi", "first_losses")]))
	rvv.add_child(_line("Moving second", "%d – %d" % [Store.game_stat("reversi", "second_wins"), Store.game_stat("reversi", "second_losses")]))
	if Store.game_stat("reversi", "draws") > 0:
		rvv.add_child(_line("Drawn", str(Store.game_stat("reversi", "draws"))))
	rev.add_child(rvv)
	_col.add_child(rev)

	var ck := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var ckv := Ui.vbox(14)
	ckv.add_child(Ui.heading("Checkers", 36))
	for id: String in ["checkers", "checkers_intl"]:
		var rec := "%d – %d" % [Store.game_stat(id, "wins"), Store.game_stat(id, "losses")]
		if Store.game_stat(id, "draws") > 0:
			rec += tr("  ·  %d drawn") % Store.game_stat(id, "draws")
		ckv.add_child(_line(str(Games.info(id)["rules_name"]), rec))
	ck.add_child(ckv)
	_col.add_child(ck)

	var mor := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var mv := Ui.vbox(14)
	mv.add_child(Ui.heading("Nine Men's Morris", 36))
	mv.add_child(_line("Moving first", "%d – %d" % [Store.game_stat("morris", "first_wins"), Store.game_stat("morris", "first_losses")]))
	mv.add_child(_line("Moving second", "%d – %d" % [Store.game_stat("morris", "second_wins"), Store.game_stat("morris", "second_losses")]))
	if Store.game_stat("morris", "draws") > 0:
		mv.add_child(_line("Drawn", str(Store.game_stat("morris", "draws"))))
	mor.add_child(mv)
	_col.add_child(mor)

	var fan := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var fnv := Ui.vbox(14)
	fnv.add_child(Ui.heading("Fanorona", 36))
	fnv.add_child(_line("Moving first", "%d – %d" % [Store.game_stat("fanorona", "first_wins"), Store.game_stat("fanorona", "first_losses")]))
	fnv.add_child(_line("Moving second", "%d – %d" % [Store.game_stat("fanorona", "second_wins"), Store.game_stat("fanorona", "second_losses")]))
	if Store.game_stat("fanorona", "draws") > 0:
		fnv.add_child(_line("Drawn", str(Store.game_stat("fanorona", "draws"))))
	fan.add_child(fnv)
	_col.add_child(fan)

	var dots := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var dv := Ui.vbox(14)
	dv.add_child(Ui.heading("Dots and Boxes", 36))
	for id: String in ["dots3", "dots5"]:
		dv.add_child(_line(str(Games.info(id)["rules_name"]), "%d – %d" % [Store.game_stat(id, "wins"), Store.game_stat(id, "losses")]))
	dots.add_child(dv)
	_col.add_child(dots)

	var tafl := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var tv := Ui.vbox(14)
	tv.add_child(Ui.heading("Hnefatafl", 36))
	for id: String in ["hnefatafl7", "hnefatafl11"]:
		var name := str(Games.info(id)["rules_name"])
		tv.add_child(_line(tr("%s attacking") % name, "%d – %d" % [Store.game_stat(id, "attack_wins"), Store.game_stat(id, "attack_losses")]))
		tv.add_child(_line(tr("%s king's side") % name, "%d – %d" % [Store.game_stat(id, "defend_wins"), Store.game_stat(id, "defend_losses")]))
		if Store.game_stat(id, "draws") > 0:
			tv.add_child(_line(tr("%s drawn") % name, str(Store.game_stat(id, "draws"))))
	tafl.add_child(tv)
	_col.add_child(tafl)

	var ludo := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var lv := Ui.vbox(14)
	lv.add_child(Ui.heading("Ludo", 36))
	lv.add_child(_line("Against the computer", "%d – %d" % [Store.game_stat("ludo", "wins"), Store.game_stat("ludo", "losses")]))
	var places: Array = Store.data["games"]["ludo"]["places"]
	var spread := []
	for i in 4:
		spread.append("%s %d" % [tr(["1st", "2nd", "3rd", "4th"][i]), int(places[i])])
	lv.add_child(_line("Places", "  ·  ".join(spread)))
	if Store.game_stat("ludo", "pass_games") > 0:
		lv.add_child(_line("Pass and play games", str(Store.game_stat("ludo", "pass_games"))))
	ludo.add_child(lv)
	_col.add_child(ludo)

	var snakes := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var snv := Ui.vbox(14)
	snv.add_child(Ui.heading("Snakes and Ladders", 36))
	for id: String in ["snakes", "paramapadham"]:
		var counts := []
		var p: Array = Store.data["games"][id]["places"]
		for i in 4:
			counts.append("%s %d" % [tr(["1st", "2nd", "3rd", "4th"][i]), int(p[i])])
		snv.add_child(_line(str(Games.info(id)["rules_name"]), "%d – %d" % [Store.game_stat(id, "wins"), Store.game_stat(id, "losses")]))
		snv.add_child(_line("Places", "  ·  ".join(counts)))
	snakes.add_child(snv)
	_col.add_child(snakes)

	var dk := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var dkv := Ui.vbox(14)
	dkv.add_child(Ui.heading("Dayakattam", 36))
	dkv.add_child(_line("Against the computer", "%d – %d" % [Store.game_stat("dayakattam", "wins"), Store.game_stat("dayakattam", "losses")]))
	var dk_places: Array = Store.data["games"]["dayakattam"]["places"]
	var dk_counts := []
	for i in 4:
		dk_counts.append("%s %d" % [tr(["1st", "2nd", "3rd", "4th"][i]), int(dk_places[i])])
	dkv.add_child(_line("Places", "  ·  ".join(dk_counts)))
	dk.add_child(dkv)
	_col.add_child(dk)

	var pc := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var pcv := Ui.vbox(14)
	pcv.add_child(Ui.heading("Pachisi", 36))
	pcv.add_child(_line("Partners", "%d – %d" % [Store.game_stat("pachisi", "partners_wins"), Store.game_stat("pachisi", "partners_losses")]))
	pcv.add_child(_line("Alone", "%d – %d" % [Store.game_stat("pachisi", "alone_wins"), Store.game_stat("pachisi", "alone_losses")]))
	var pc_places: Array = Store.data["games"]["pachisi"]["places"]
	var pc_counts := []
	for i in 4:
		pc_counts.append("%s %d" % [tr(["1st", "2nd", "3rd", "4th"][i]), int(pc_places[i])])
	pcv.add_child(_line("Places", "  ·  ".join(pc_counts)))
	pc.add_child(pcv)
	_col.add_child(pc)

	var seeds := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var sv := Ui.vbox(14)
	sv.add_child(Ui.heading("Seed games", 36))
	for id: String in ["kalah", "pallanguzhi", "oware"]:
		var rec := "%d – %d" % [Store.game_stat(id, "wins"), Store.game_stat(id, "losses")]
		if Store.game_stat(id, "draws") > 0:
			rec += tr("  ·  %d drawn") % Store.game_stat(id, "draws")
		sv.add_child(_line(Games.title(id), rec))
	seeds.add_child(sv)
	_col.add_child(seeds)

	_col.add_child(Ui.heading("Badges", 38))
	var badges := Ui.hbox(12)
	for b: Dictionary in Store.badges():
		var v := Ui.vbox(6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var circle := PanelContainer.new()
		circle.custom_minimum_size = Vector2(124, 124)
		circle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var earned: bool = b["earned"]
		circle.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT_TINT if earned else Color("#E9EEE0"), Ui.ACCENT_LINE if earned else Ui.LINE, 62, 3, 0))
		var ic := Ui.icon(b["icon"], 60, Ui.ACCENT if earned else Ui.FAINT)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		circle.add_child(ic)
		v.add_child(circle)
		var t := Ui.label(b["title"], 24, Ui.MUTED if earned else Ui.FAINT)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		badges.add_child(v)
	_col.add_child(badges)

	var settings := Ui.card(Ui.PANEL, Ui.LINE, 28)
	var srow := Ui.hbox(22)
	srow.add_child(Ui.icon("settings", 56, Ui.INK))
	var st := Ui.heading("Settings", 36)
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(st)
	srow.add_child(Ui.icon("chevron-right", 48, Ui.MUTED))
	settings.add_child(srow)
	Ui.on_tap(settings, func() -> void: app.push(SettingsScreen.new()))
	_col.add_child(settings)


func _number(value: String, caption: String) -> PanelContainer:
	var c := Ui.card(Ui.PANEL, Ui.LINE, 18, 30)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := Ui.vbox(0)
	var big := Ui.heading(value, 52)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big)
	var small := Ui.label(caption, 22, Ui.MUTED)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(small)
	c.add_child(v)
	return c


func _line(left: String, right: String) -> HBoxContainer:
	var row := Ui.hbox(12)
	var l := Ui.label(left, 30, Ui.INK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(Ui.label(right, 30, Ui.INK, "bold"))
	return row


func _edit_profile() -> void:
	var name_field := LineEdit.new()
	name_field.text = str(Store.data["profile"]["name"])
	name_field.placeholder_text = tr("Player")
	name_field.max_length = 16
	name_field.custom_minimum_size.y = 110
	var choice := {"avatar": Store.avatar(), "colour": Store.avatar_colour()}
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	var cells: Array = []
	var options: Array = []
	for kind in ["goat", "tiger"]:
		for colour in [1, 0, 2, 3]:
			options.append([kind, colour])
	for opt: Array in options:
		var cell := PanelContainer.new()
		var a := Ui.avatar(opt[0], opt[1], 170)
		cell.add_child(a)
		cells.append([cell, opt])
		Ui.on_tap(cell, func() -> void:
			choice["avatar"] = opt[0]
			choice["colour"] = opt[1]
			_mark(cells, choice))
		grid.add_child(cell)
	_mark(cells, choice)
	var center := CenterContainer.new()
	center.add_child(grid)
	Modal.show(app, "Your profile", [Ui.label("Name", 26, Ui.MUTED, "bold"), name_field, Ui.label("Avatar", 26, Ui.MUTED, "bold"), center], [
		["Cancel", func() -> void: pass],
		["Save", func() -> void:
			Store.set_profile(name_field.text, choice["avatar"], choice["colour"])
			on_show(), true],
	])


func _mark(cells: Array, choice: Dictionary) -> void:
	for pair: Array in cells:
		var opt: Array = pair[1]
		var on: bool = opt[0] == choice["avatar"] and opt[1] == choice["colour"]
		(pair[0] as PanelContainer).add_theme_stylebox_override("panel", Ui.box(Color(0, 0, 0, 0), Ui.ACCENT if on else Color(0, 0, 0, 0), 96, 6, 6))
