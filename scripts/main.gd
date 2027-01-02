extends BTShell
## Screen and controls of Restaurant Empire.

var game: RestaurantGame
var view: RestaurantStage
var _money: PanelContainer
var _coins: Label
var _place: Label
var _where: PanelContainer
var _busy: Label
var _note: Label
var _pick: Array = []
var _message := ""

func _ready() -> void:
	tabs = ["kitchen", "menu", "discover", "empire", "more"]
	tab_icons = {"kitchen": "items/bell.webp", "menu": "dishes/dosa.webp", "discover": "items/coconut.webp", "empire": "items/coin.webp", "more": "dishes/coffee.webp"}
	save_name = "restaurant_empire"
	save_version = RestaurantGame.SAVE_VERSION
	stage_share = 0.55
	lively = true
	gift_icon = "items/bell.webp"
	goal_defs = [{"stat": "served", "step": 12, "growth": 1.7}, {"stat": "buys", "step": 4, "growth": 1.25}, {"stat": "hearts", "step": 6, "growth": 1.3}, {"stat": "dishes", "step": 1, "top": 12}, {"stat": "vips", "step": 1, "growth": 1.2}, {"stat": "rushes", "step": 1}]
	colors.merge({"paper": Color("f6e6c8"), "card": Color("fffaf0"), "ink": Color("3a1a12"), "soft": Color("7a5040"), "line": Color("e3c795"), "accent": Color("b93a1c"), "good": Color("2c7a45"), "night": Color("2a120c")}, true)
	for s in ["sizzle", "serve", "perfect", "buy", "good", "no"]:
		BT.audio.register(s, "res://audio/%s.wav" % s)
	BT.audio.register("air", "res://audio/air.wav")
	start()
	BT.audio.music("air")

func _new_game() -> void:
	game = RestaurantGame.new()
	_pick = []
	_message = ""
	game.paid.connect(func(i: int, v: float, vip: bool) -> void:
		var p := view.chair_at(i) + Vector3(0, 1.6, 0)
		view.say(p, "+" + BTNumber.short(v), Color("ffd84a") if vip or game.rush > 0.0 else Color.WHITE)
		fly_coins(view.spot(p), 14 if vip else 4)
		BT.audio.play("perfect" if vip else "serve", randf_range(0.95, 1.15), 0.45))
	game.cooked.connect(func(_i: int) -> void: BT.audio.play("sizzle", randf_range(0.94, 1.08), 0.3))
	game.rushed.connect(func() -> void:
		BT.audio.play("good")
		BT.haptics.pulse(40)
		view.party()
		toast(BT.t("rush.start")))
	game.achievement.connect(func(id: String) -> void:
		BT.audio.play("good")
		toast(BT.t("ach." + id)))

func _load_game(d: Dictionary) -> void:
	game.from_dict(d)

func _save_game() -> Dictionary:
	return game.to_dict()

func _make_stage() -> Control:
	view = RestaurantStage.new()
	view.game = game
	view.font = heading
	view.hurried.connect(func(_i: int, p: Vector3) -> void:
		view.say(p, BT.t("hud.hurry"), Color("ffcf8a"))
		BT.audio.play("sizzle", 1.2, 0.5)
		BT.haptics.pulse(8))
	view.cheered.connect(func(i: int, p: Vector3) -> void:
		var v := game.cheer(i)
		if v > 0.0:
			view.love(p)
			view.say(p, "+" + BTNumber.short(v), Color("ffb3c4"))
			fly_coins(view.spot(p), 2)
			BT.audio.play("serve", 1.35, 0.5)
			BT.haptics.pulse(8))
	return view

func _worth() -> float:
	return game.rate()

func _auto() -> void:
	if randf() < 0.35:
		view.lend_a_hand()
	var spent := auto_buy(game.upgrades, 0.35)
	if not spent:
		for id in game.known:
			if not game.menu.is_maxed(id) and game.menu.next_cost(id) <= game.wallet.get_amount("coins") * 0.2:
				spent = game.menu.buy(id, game.wallet)
				break
	if spent:
		game.stats.add("buys")

func _big() -> Callable:
	return _move if game.can_move() and game.wallet.get_amount("coins") >= float(game.cfg.places[game.place + 1].cost) else Callable()

func _make_hud() -> void:
	_money = dark_panel()
	hud.add_child(_money)
	var h := HBoxContainer.new()
	_money.add_child(h)
	h.add_child(BTUI.icon(load("res://assets/items/coin.webp"), 52))
	_coins = title("0", 38, Color.WHITE)
	h.add_child(_coins)
	_where = dark_panel()
	hud.add_child(_where)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -8)
	_where.add_child(v)
	_place = title("", 27, Color.WHITE)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_place)
	_busy = BTUI.label("", 20, Color("f3d6b4"))
	_busy.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_busy)
	_note = title("", 26, Color("ffe08a"))
	_note.add_theme_color_override("font_outline_color", col("night"))
	_note.add_theme_constant_override("outline_size", 12)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(_note)

func _layout_hud(inset: float) -> void:
	_money.position = Vector2(14, 14 + inset)
	_where.position = Vector2(hud.size.x - _where.size.x - 14, 14 + inset)
	_note.position = Vector2(20, 116 + inset)
	_note.size = Vector2(hud.size.x - 40, 40)

func _tick(delta: float) -> void:
	game.tick(delta)

func _update() -> void:
	var own := game.wallet.get_amount("coins")
	_coins.text = BTNumber.short(own)
	_money.reset_size()
	_place.text = BT.t("place." + game.cfg.places[game.place].id)
	_busy.text = BT.t("hud.rush", {"n": ceili(game.rush)}) if game.rush > 0.0 else BT.t("hud.rate", {"n": BTNumber.short(game.rate())})
	_where.reset_size()
	_where.position.x = hud.size.x - _where.size.x - 14
	air.kind = "petals" if game.rush > 0.0 else ("leaves" if game.place == 0 else "motes")
	air.color = Color("ff9f5a") if game.rush > 0.0 else (Color("e8a04a") if game.place == 0 else Color("fff0c2"))
	_note.text = BT.t("hud.hint") if game.stats.value("hearts") < 2 else ""
	badge("kitchen", game.cfg.upgrades.any(func(u: Dictionary) -> bool: return not game.upgrades.is_maxed(u.id) and own >= game.upgrades.next_cost(u.id)))
	badge("discover", game.undiscovered() > 0)
	badge("empire", (game.can_move() and own >= float(game.cfg.places[game.place + 1].cost)) or (game.can_branch() and own >= float(game.cfg.branches[game.branches].cost)))

func _fill_tab(id: String) -> void:
	match id:
		"kitchen": _tab_kitchen()
		"menu": _tab_menu()
		"discover": _tab_discover()
		"empire": _tab_empire()
		"more": _tab_more()

func _coin() -> Texture2D:
	return load("res://assets/items/coin.webp")

func _tab_kitchen() -> void:
	var art := {"stove": "rooms/pot", "crowd": "people/rabbit", "tips": "items/bell", "cook": "people/elephant", "waiter": "people/monkey"}
	for u in game.cfg.upgrades:
		var id: String = u.id
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/%s.webp" % art[id]), 80))
		var w := words(h, "")
		var b := side_button(h, "", col("accent"), func() -> void: pass, _coin())
		b.pressed.connect(func() -> void:
			if game.upgrades.buy(id, game.wallet):
				game.stats.add("buys")
				BT.audio.play("buy")
				bounce(b))
		live.append(func() -> void:
			var n := game.upgrades.level(id)
			var full := game.upgrades.is_maxed(id)
			w[0].text = "%s · %s" % [BT.t("up." + id), BT.t("ui.level", {"n": n})]
			var v := ""
			match id:
				"stove": v = str(n * 14)
				"crowd": v = str(snappedf(game.order_every(), 0.1))
				"tips": v = str(n * 15)
				"cook": v = str(game.cooks())
				"waiter": v = str(game.waiters())
			w[1].text = BT.t("up.cook.full", {"n": v}) if id == "cook" and 1 + n > game.stoves() else BT.t("up.%s.info" % id, {"n": v})
			b.text = BT.t("ui.max") if full else BTNumber.short(game.upgrades.next_cost(id))
			b.disabled = full or game.wallet.get_amount("coins") < game.upgrades.next_cost(id))

func _tab_menu() -> void:
	list.add_child(BTUI.label(BT.t("menu.bonus", {"a": game.known.size(), "b": game.cfg.dishes.size()}), 22, col("soft"), true))
	for i in range(game.cfg.dishes.size() - 1, -1, -1):
		var id: String = game.cfg.dishes[i].id
		if not game.known.has(id):
			continue
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/dishes/%s.webp" % id), 88))
		var w := words(h, "")
		var b := side_button(h, "", col("accent"), func() -> void: pass, _coin())
		b.pressed.connect(func() -> void:
			if game.menu.buy(id, game.wallet):
				game.stats.add("buys")
				BT.audio.play("buy")
				bounce(b))
		live.append(func() -> void:
			var full := game.menu.is_maxed(id)
			w[0].text = "%s · %s" % [BT.t("dish." + id), BT.t("ui.level", {"n": game.menu.level(id)})]
			w[1].text = BT.t("menu.info", {"n": BTNumber.short(game.price(id))})
			b.text = BT.t("ui.max") if full else BTNumber.short(game.menu.next_cost(id))
			b.disabled = full or game.wallet.get_amount("coins") < game.menu.next_cost(id))

func _tab_discover() -> void:
	list.add_child(title(BT.t("disc.title"), 27, col("ink"), true))
	var n := game.undiscovered()
	var sub := BT.t("disc.left", {"n": n}) if n > 0 else BT.t("disc.all" if game.known.size() == game.cfg.dishes.size() else "disc.none")
	list.add_child(BTUI.label(_message if _message != "" else sub, 22, col("soft"), true))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.mouse_filter = MOUSE_FILTER_PASS
	for side in ["h_separation", "v_separation"]:
		grid.add_theme_constant_override(side, 10)
	list.add_child(grid)
	for id in game.ingredients():
		var on := _pick.has(id)
		var b := Button.new()
		b.mouse_filter = MOUSE_FILTER_PASS
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 142)
		b.clip_text = true
		b.icon = load("res://assets/items/%s.webp" % id)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.text = BT.t("item." + id)
		b.add_theme_font_size_override("font_size", 19)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, BTUI.box(Color("ffe2a0") if on else col("card"), 20, 8, 5 if on else 2, col("accent") if on else col("line")))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, col("ink") if not on else Color("3a1a12"))
		if _pick.size() == 1 and not on and game.was_tried(_pick[0], id):
			b.modulate.a = 0.4
		b.pressed.connect(func() -> void:
			_message = ""
			if on:
				_pick.erase(id)
			else:
				if _pick.size() == 2:
					_pick.pop_front()
				_pick.append(id)
			open_tab("discover"))
		grid.add_child(b)
	var go := BTUI.button(BT.t("disc.try"), col("good"), Color.WHITE, 28)
	go.disabled = _pick.size() != 2
	go.add_theme_color_override("font_disabled_color", col("soft"))
	go.pressed.connect(_try_pair)
	list.add_child(go)

func _try_pair() -> void:
	if _pick.size() != 2:
		return
	var r := game.combine(_pick[0], _pick[1])
	match r.result:
		"new":
			BT.audio.play("good")
			BT.haptics.pulse(40)
			popup(load("res://assets/dishes/%s.webp" % r.dish), BT.t("disc.new"), BT.t("dish." + r.dish), BT.t("dish.%s.fact" % r.dish))
			_message = ""
			store()
		"known":
			_message = BT.t("disc.known", {"n": BT.t("dish." + r.dish)})
		_:
			BT.audio.play("no", 1.0, 0.6)
			_message = BT.t("disc.no", {"a": BT.t("item." + _pick[0]), "b": BT.t("item." + _pick[1]).to_lower()})
	_pick = []
	open_tab("discover")

func _tab_empire() -> void:
	list.add_child(title(BT.t("empire.now", {"n": BT.t("place." + game.cfg.places[game.place].id)}), 27, col("ink")))
	if game.can_move():
		var p: Dictionary = game.cfg.places[game.place + 1]
		var h := card()
		var names: Array = p.items.map(func(i: String) -> String: return BT.t("item." + i).to_lower())
		words(h, BT.t("empire.next", {"n": BT.t("place." + p.id)}), BT.t("empire.next.info", {"s": int(p.stoves), "q": int(p.seats), "i": ", ".join(names)}))
		var b := side_button(h, BTNumber.short(p.cost), col("good"), _move, _coin())
		live.append(func() -> void: b.disabled = game.wallet.get_amount("coins") < float(p.cost))
	list.add_child(title("%s  %d/%d" % [BT.t("empire.branches"), game.branches, game.cfg.branches.size()], 26, col("ink")))
	if game.place < game.cfg.places.size() - 1:
		list.add_child(BTUI.label(BT.t("empire.branches.locked"), 22, col("soft"), true))
		return
	for i in mini(game.branches + 1, game.cfg.branches.size()):
		var c: Dictionary = game.cfg.branches[i]
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/items/coin.webp"), 60))
		words(h, BT.t("city." + c.id), BT.t("empire.branch.info", {"n": BTNumber.short(c.pay)}))
		if i == game.branches:
			var b := side_button(h, BTNumber.short(c.cost), col("good"), _branch, _coin())
			live.append(func() -> void: b.disabled = game.wallet.get_amount("coins") < float(c.cost))

func _move() -> void:
	if game.move():
		BT.audio.play("good", 0.8)
		BT.haptics.pulse(50)
		store()
		open_tab("empire")
		popup(load("res://assets/places/%s.webp" % game.cfg.places[game.place].id), BT.t("empire.moved"), BT.t("place." + game.cfg.places[game.place].id), BT.t("disc.left", {"n": game.undiscovered()}), [], 300.0)

func _branch() -> void:
	if game.open_branch():
		BT.audio.play("good")
		store()
		open_tab("empire")
		if game.branches == game.cfg.branches.size():
			popup(load("res://assets/dishes/dosa.webp"), "", BT.t("win.title"), BT.t("win.info"))

func _tab_more() -> void:
	list.add_child(title("%s  %d/%d" % [BT.t("more.achievements"), game.achievements.count(), game.cfg.achievements.size()], 26, col("ink")))
	var flow := HFlowContainer.new()
	flow.mouse_filter = MOUSE_FILTER_PASS
	list.add_child(flow)
	for a in game.cfg.achievements:
		var got := game.achievements.done.has(a.id)
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_PASS
		p.add_theme_stylebox_override("panel", BTUI.box(col("good") if got else Color(col("line"), 0.6), 22, 12))
		p.add_child(BTUI.label(BT.t("ach." + a.id), 20, Color.WHITE if got else col("soft")))
		flow.add_child(p)
	fill_settings()

func _came_back(seconds: float) -> void:
	var v := game.apply_offline(seconds)
	if v > 0.0:
		later(popup.bind(load("res://assets/items/bell.webp"), "", BT.t("offline.title"), BT.t("offline.info", {"t": BTNumber.duration(seconds), "n": BTNumber.short(v)})))

func _key(code: Key) -> void:
	if code == KEY_SPACE:
		view.lend_a_hand()
