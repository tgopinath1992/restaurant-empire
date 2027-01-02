extends BTTest

func _run(g: RestaurantGame, seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		g.tick(0.05)

func test_runs_by_itself() -> void:
	seed(3)
	var g := RestaurantGame.new()
	_run(g, 9.5)
	ok(g.stats.value("served") > 0, "the first guest pays within ten seconds, without a touch")
	_run(g, 50.0)
	ok(g.wallet.get_amount("coins") > 40.0, "a minute earns %.0f" % g.wallet.get_amount("coins"))

func test_cooks_and_waiters_limit() -> void:
	seed(4)
	var g := RestaurantGame.new()
	for i in 1200:
		g.tick(0.05)
		if g.count(RestaurantGame.COOKING) > g.cooks() or g.count(RestaurantGame.CARRIED) > g.waiters():
			ok(false, "more work than hands")
			return
	g.upgrades.levels["cook"] = 5
	eq(g.cooks(), g.stoves(), "never more cooks than stoves")

func test_lend_a_hand() -> void:
	var g := RestaurantGame.new()
	g._next = 99.0
	g.seats[0] = {"who": "cat", "dish": "coffee", "state": RestaurantGame.COOKING, "time": 0.0, "vip": false, "happy": false, "stove": 0}
	ok(g.hurry(0), "a tap hurries the cook")
	ok(g.seats[0].time > 0.5, "sooner")
	near(g.cheer(0), g.price("coffee") * 0.4, 0.01, "a smile is worth a tip")
	eq(g.cheer(0), 0.0, "once for each guest")
	ok(not g.hurry(1), "nothing to hurry at an empty table")

func test_rush_and_star_guest() -> void:
	var g := RestaurantGame.new()
	g._next = 99.0
	g.meter = int(g.cfg.rush_plates) - 1
	g.seats[0] = {"who": "cat", "dish": "coffee", "state": RestaurantGame.EATING, "time": 2.99, "vip": true, "happy": false, "stove": 0}
	g.tick(0.05)
	near(g.wallet.get_amount("coins"), g.price("coffee") * 5.0, 0.01, "a star pays five times")
	ok(g.rush > 0.0, "the festival hour begins")
	var every := g.order_every()
	_run(g, 20.0)
	ok(g.rush <= 0.0 and g.order_every() > every, "and ends")

func test_rate_is_honest() -> void:
	seed(5)
	for place in 4:
		var g := RestaurantGame.new()
		g.place = place
		g._set_seats()
		g.cfg.vip_chance = 0.0
		g.cfg.rush_plates = 1000000
		g.upgrades.levels = {"cook": place, "waiter": place, "crowd": place * 2}
		_run(g, 400.0)
		var real := g.wallet.get_amount("coins") / 400.0
		ok(real > g.rate() * 0.6 and real < g.rate() * 1.35, "place %d earns %.2f, says %.2f" % [place, real, g.rate()])

func test_every_dish_can_be_found() -> void:
	var g := RestaurantGame.new()
	g.place = 3
	eq(g.undiscovered(), 11)
	var pairs := {}
	for d in g.cfg.dishes:
		var key := g._pair(d.items[0], d.items[1])
		ok(not pairs.has(key), "one dish per pair: " + key)
		pairs[key] = true
		ok(g.ingredients().has(d.items[0]) and g.ingredients().has(d.items[1]), d.id + " has ingredients")
		if d.id != "coffee":
			eq(g.combine(d.items[1], d.items[0]).result, "new", d.id)
	eq(g.combine("rice", "rice").result, "no")
	eq(g.combine("coffee", "milk").result, "known")
	eq(g.undiscovered(), 0)

func test_early_dishes() -> void:
	var g := RestaurantGame.new()
	eq(g.undiscovered(), 3, "three dishes to find at the cart")

func test_save() -> void:
	var g := RestaurantGame.new()
	g.wallet.add("coins", 90.0)
	g.combine("rice", "lentils")
	g.combine("rice", "coffee")
	g.place = 1
	var h := RestaurantGame.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	ok(h.known.has("idli") and h.was_tried("coffee", "rice"), "menu kept")
	eq(h.seats.size(), 6)
	var odd := RestaurantGame.new()
	odd.from_dict({"place": 50, "branches": -2, "known": ["nonsense"]})
	eq(odd.place, 3)
	eq(odd.branches, 0)
	eq(odd.known.size(), 1)

## Only now and then a helping hand, and the big decisions: this is how fast a relaxed player gets on at normal speed.
func test_pacing() -> void:
	seed(7)
	var g := RestaurantGame.new()
	var t := 0.0
	var marks := []
	var last := 0
	while t < 9000.0 and g.branches < 8:
		t += 0.1
		g.tick(0.1)
		if fmod(t, 1.0) < 0.1:
			for i in g.seats.size():
				if g.cheer(i) > 0.0:
					break
			var own := g.wallet.get_amount("coins")
			for d in g.cfg.dishes:
				if fmod(t, 30.0) < 0.1 and g.ingredients().has(d.items[0]) and g.ingredients().has(d.items[1]) and not g.known.has(d.id):
					g.combine(d.items[0], d.items[1])
					break
			for u in g.cfg.upgrades:
				if not g.upgrades.is_maxed(u.id) and g.upgrades.next_cost(u.id) <= own * 0.35:
					g.upgrades.buy(u.id, g.wallet)
			for id in g.known:
				if not g.menu.is_maxed(id) and g.menu.next_cost(id) <= own * 0.2:
					g.menu.buy(id, g.wallet)
			g.move() or g.open_branch()
		if g.place + g.branches > last:
			last = g.place + g.branches
			marks.append(snappedf(t / 60.0, 0.1))
	print("     places and branches at minutes: ", marks)
	eq(marks.size(), 11, "finishes the empire")
	if marks.size() == 11:
		ok(marks[0] < 7.0 and marks[0] > 2.0, "first move at %.1f" % marks[0])
		ok(marks[10] > 25.0 and marks[10] < 75.0, "empire at %.1f" % marks[10])
		for i in range(1, 11):
			ok(marks[i] - marks[i - 1] < 16.0, "no long wait before step %d" % i)
