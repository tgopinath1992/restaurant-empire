extends BTTest

func _order(g: RestaurantGame, i := 0) -> void:
	g.seats[i] = {"dish": "coffee", "state": RestaurantGame.WAITING, "time": 0.0}

func test_cook_and_serve() -> void:
	var g := RestaurantGame.new()
	_order(g)
	ok(not g.serve(0), "raw food is not served")
	ok(g.touch(0), "starts")
	g._next = 99.0
	for i in 26:
		g.tick(0.1)
	eq(g.seats[0].state, RestaurantGame.READY)
	ok(g.touch(0), "serves")
	near(g.wallet.get_amount("coins"), 4.0 * 1.5 * 1.03, 0.01, "perfect tip")
	eq(g.streak, 1)

func test_cold_and_leaving() -> void:
	var g := RestaurantGame.new()
	g._next = 999.0
	g.streak = 5
	g.seats[0] = {"dish": "coffee", "state": RestaurantGame.READY, "time": 20.0}
	g.serve(0)
	near(g.wallet.get_amount("coins"), 2.4, 0.01)
	eq(g.streak, 0)
	_order(g)
	for i in 250:
		g.tick(0.1)
	ok(g.seats[0].is_empty(), "a hungry guest leaves")

func test_stoves_limit() -> void:
	var g := RestaurantGame.new()
	for i in 3:
		_order(g, i)
	ok(g.start(0) and g.start(1), "two stoves")
	ok(not g.start(2), "no third stove")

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

func test_staff() -> void:
	var g := RestaurantGame.new()
	near(g.away_rate(), 0.0, 0.001, "nobody works while away at first")
	g.upgrades.levels = {"cook": 1, "waiter": 1}
	ok(g.away_rate() > 0.0, "staff earn while away")
	for i in 600:
		g.tick(0.1)
	ok(g.stats.value("served") > 5, "staff serve without help")

func test_save() -> void:
	var g := RestaurantGame.new()
	g.wallet.add("coins", 90.0)
	g.combine("rice", "lentils")
	g.combine("rice", "coffee")
	g.place = 1
	var h := RestaurantGame.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	ok(h.known.has("idli") and h.was_tried("coffee", "rice"), "menu kept")
	eq(h.seats.size(), 4)
	var odd := RestaurantGame.new()
	odd.from_dict({"place": 50, "branches": -2, "known": ["nonsense"]})
	eq(odd.place, 3)
	eq(odd.branches, 0)
	eq(odd.known.size(), 1)

## A steady player: reacts in about half a second and buys sensibly.
func test_pacing() -> void:
	seed(7)
	var g := RestaurantGame.new()
	var t := 0.0
	var marks := []
	var last := 0
	while t < 9000.0 and g.branches < 8:
		t += 0.25
		g.tick(0.25)
		for i in g.seats.size():
			var s: Dictionary = g.seats[i]
			if not s.is_empty() and s.time >= 0.5 and randf() < 0.7:
				g.touch(i)
		for d in g.cfg.dishes:
			if g.ingredients().has(d.items[0]) and g.ingredients().has(d.items[1]) and not g.known.has(d.id) and fmod(t, 40.0) == 0.0:
				g.combine(d.items[0], d.items[1])
				break
		var goal: float = float(g.cfg.places[g.place + 1].cost) if g.can_move() else float(g.cfg.branches[g.branches].cost)
		for u in g.cfg.upgrades:
			if not g.upgrades.is_maxed(u.id) and g.upgrades.next_cost(u.id) < goal * 0.2:
				g.upgrades.buy(u.id, g.wallet)
		for id in g.known:
			if not g.menu.is_maxed(id) and g.menu.next_cost(id) < goal * 0.12:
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
