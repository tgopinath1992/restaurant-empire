extends Node
## Real gameplay pictures for the website and stores. Needs a window:
## BT_GALLERY=out_folder godot --path . res://tests/store_shots.tscn
const POPUPS := [4]
var main: BTShell

func _ready() -> void:
	var out := OS.get_environment("BT_GALLERY")
	seed(8)
	for s in [["desktop", Vector2i(1600, 1000)], ["phone", Vector2i(720, 1480)]]:
		DisplayServer.window_set_size(s[1])
		for i in 6:
			if main:
				main.queue_free()
				await get_tree().process_frame
			main = load("res://scenes/main.tscn").instantiate()
			add_child(main)
			await get_tree().process_frame
			await scene(i)
			if not (i in POPUPS):
				main._queue.clear()
				main.close_popup()
			main.game.achievements.check(main.game.stats)
			for c in main.hud.get_children():
				if c.get_meta("toast", false):
					c.free()
			await get_tree().create_timer(0.5).timeout
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png("%s/screen-%s%s.png" % [out, s[0], "" if i == 0 else "-%d" % (i + 1)])
	get_tree().quit()

func scene(i: int) -> void:
	var g: RestaurantGame = main.game
	g.place = [0, 1, 2, 3, 1, 0][i]
	g._set_seats()
	for d in g.cfg.dishes:
		if i < 5 and g.ingredients().has(d.items[0]) and g.ingredients().has(d.items[1]) and (i != 4 or d.id != "dosa"):
			g.known[d.id] = true
			g.menu.levels[d.id] = 4 + i * 5
	g.upgrades.levels = {"stove": i * 2, "crowd": i, "tips": 1, "cook": maxi(0, i - 1), "waiter": maxi(0, i - 2)} if i < 5 else {}
	g.branches = 3 if i == 3 else 0
	g.wallet.add("coins", [640.0, 48200.0, 1.7e6, 4.4e7, 9000.0, 0.0][i])
	g.stats.values.merge({"served": 240 if i < 5 else 0, "hearts": 20 if i < 5 else 0, "buys": 30}, true)
	g.upgrades.levels.merge({"cook": [0, 2, 3, 5, 2, 0][i], "waiter": [0, 1, 2, 4, 1, 0][i]}, true)
	g._next = 99.0
	var ids := g.known.keys()
	for k in g.seats.size():
		var st: int = [5, 2, 5, 3, 4, 2, 6, 0, 2, 5][(k + i) % 10]
		g.seats[k] = {"who": g.GUESTS[(k * 3 + i) % 8], "dish": ids[(k * 3 + i) % ids.size()], "state": st, "time": [0.7, 0.1, 1.3, 0.1, 0.8, 0.4, 0.9][st], "vip": k == 2, "happy": k % 3 == 0, "stove": k % g.cooks()}
	if i == 3:
		g.rush = 11.0
		main.view.party()
	main.open_tab(["kitchen", "menu", "discover", "empire", "discover", "kitchen"][i])
	if i == 4:
		main._pick = ["rice", "potato"]
		main._try_pair()
