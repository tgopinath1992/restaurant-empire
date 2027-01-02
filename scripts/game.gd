class_name RestaurantGame
## All rules of Restaurant Empire. No drawing and no input here, so tests can play it.

signal served(slot: int, coins: float, quality: int)
signal left(slot: int)
signal achievement(id: String)

const SAVE_VERSION := 1
enum { WAITING, COOKING, READY }
enum { COLD, GOOD, PERFECT }
var cfg: Dictionary
var wallet := BTWallet.new()
var menu: BTLevels
var upgrades: BTLevels
var stats := BTStats.new()
var achievements: BTAchievements
var known := {}
var tried := {}
var place := 0
var branches := 0
## One entry per seat: {} when empty, or dish, state, time.
var seats: Array = []
var streak := 0
var _next := 0.8
var _dishes := {}

func _init() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://configurations/game.json"))
	for d in cfg.dishes:
		_dishes[d.id] = d
	menu = BTLevels.new(cfg.dishes)
	upgrades = BTLevels.new(cfg.upgrades)
	achievements = BTAchievements.new(cfg.achievements)
	achievements.unlocked.connect(func(id: String) -> void: achievement.emit(id))
	known["coffee"] = true
	stats.raise_to("dishes", 1)
	_set_seats()

func _set_seats() -> void:
	while seats.size() < int(cfg.places[place].seats):
		seats.append({})

func stoves() -> int:
	return int(cfg.places[place].stoves)

func busy_stoves() -> int:
	return seats.filter(func(s: Dictionary) -> bool: return not s.is_empty() and s.state == COOKING).size()

func ingredients() -> Array:
	var r := []
	for i in place + 1:
		r.append_array(cfg.places[i].items)
	return r

func price(id: String) -> float:
	return float(_dishes[id].price) * (1.0 + 0.3 * menu.level(id)) * BTEconomy.milestone_multiplier(menu.level(id), [10, 20, 30]) * float(cfg.places[place].mult) * (1.0 + float(cfg.menu_bonus) * (known.size() - 1))

func cook_time(id: String) -> float:
	return float(_dishes[id].cook) / (1.0 + 0.12 * upgrades.level("stove"))

func order_every() -> float:
	return float(cfg.order_every) / ((1.0 + 0.16 * upgrades.level("crowd")) * (1.0 + 0.3 * place))

func fresh_time() -> float:
	return float(cfg.fresh) + 0.4 * upgrades.level("tips")

## How long a hired cook or waiter takes, or INF when there is none.
func staff_delay(id: String) -> float:
	var n := upgrades.level(id)
	return 3.2 * pow(0.68, n - 1) if n > 0 else INF

func streak_bonus() -> float:
	return minf(streak, 20) * 0.03

func start(slot: int) -> bool:
	var s: Dictionary = seats[slot]
	if s.is_empty() or s.state != WAITING or busy_stoves() >= stoves():
		return false
	s.state = COOKING
	s.time = 0.0
	return true

func serve(slot: int, by_hand := true) -> bool:
	var s: Dictionary = seats[slot]
	if s.is_empty() or s.state != READY:
		return false
	var q := GOOD
	if s.time <= fresh_time():
		q = PERFECT
	elif s.time > float(cfg.cold):
		q = COLD
	# Waiters are reliable, but the tip for a perfect plate is for the player's own timing.
	var coins := price(s.dish)
	if by_hand:
		streak = streak + 1 if q == PERFECT else 0
		stats.raise_to("streak", streak)
		coins *= [0.6, 1.0, 1.5][q] * (1.0 + streak_bonus())
	elif q == COLD:
		coins *= 0.6
	wallet.add("coins", coins)
	stats.add("served")
	seats[slot] = {}
	served.emit(slot, coins, q if by_hand else GOOD)
	return true

## What a tap on a seat does: start it, or serve it.
func touch(slot: int) -> bool:
	return start(slot) or serve(slot)

func tick(delta: float) -> void:
	wallet.add("coins", branch_rate() * delta)
	_next -= delta
	if _next <= 0.0:
		_next = order_every()
		for i in seats.size():
			if seats[i].is_empty():
				seats[i] = {"dish": _pick(), "state": WAITING, "time": 0.0}
				break
	var cooks := staff_delay("cook")
	var waiters := staff_delay("waiter")
	for i in seats.size():
		var s: Dictionary = seats[i]
		if s.is_empty():
			continue
		s.time += delta
		match s.state:
			WAITING:
				if s.time >= cooks and start(i):
					continue
				if s.time > float(cfg.patience):
					seats[i] = {}
					streak = 0
					left.emit(i)
			COOKING:
				if s.time >= cook_time(s.dish):
					s.state = READY
					s.time = 0.0
			READY:
				if s.time >= waiters + fresh_time():
					serve(i, false)
	achievements.check(stats)

## Newer, dearer dishes are ordered a little more often.
func _pick() -> String:
	var ids := known.keys()
	return ids[maxi(randi() % ids.size(), randi() % ids.size())]

## Returns "known", "new", "no".
func combine(a: String, b: String) -> Dictionary:
	for d in cfg.dishes:
		if d.items.has(a) and d.items.has(b) and a != b:
			if known.has(d.id):
				return {"result": "known", "dish": d.id}
			known[d.id] = true
			stats.raise_to("dishes", known.size())
			return {"result": "new", "dish": d.id}
	tried[_pair(a, b)] = true
	return {"result": "no", "dish": ""}

func was_tried(a: String, b: String) -> bool:
	return tried.has(_pair(a, b))

func _pair(a: String, b: String) -> String:
	return a + "+" + b if a < b else b + "+" + a

## Dishes that could be found with the ingredients at hand.
func undiscovered() -> int:
	var have := ingredients()
	return cfg.dishes.filter(func(d: Dictionary) -> bool: return not known.has(d.id) and have.has(d.items[0]) and have.has(d.items[1])).size()

func can_move() -> bool:
	return place + 1 < cfg.places.size()

func move() -> bool:
	if not can_move() or not wallet.spend({"coins": float(cfg.places[place + 1].cost)}):
		return false
	place += 1
	stats.raise_to("place", place)
	_set_seats()
	return true

func branch_rate() -> float:
	var r := 0.0
	for i in branches:
		r += float(cfg.branches[i].pay)
	return r

func can_branch() -> bool:
	return place == cfg.places.size() - 1 and branches < cfg.branches.size()

func open_branch() -> bool:
	if not can_branch() or not wallet.spend({"coins": float(cfg.branches[branches].cost)}):
		return false
	branches += 1
	stats.raise_to("branches", branches)
	return true

## With both cooks and waiters the kitchen also runs while the player is away, at half speed.
func away_rate() -> float:
	var r := branch_rate()
	if upgrades.level("cook") > 0 and upgrades.level("waiter") > 0:
		var p := 0.0
		var t := 0.0
		for id in known:
			p += price(id)
			t += cook_time(id)
		p /= known.size()
		t /= known.size()
		r += p * minf(1.0 / order_every(), stoves() / (t + 1.0)) * 0.5
	return r

func apply_offline(seconds: float) -> float:
	var v := away_rate() * seconds
	wallet.add("coins", v)
	return v

func to_dict() -> Dictionary:
	return {"wallet": wallet.to_dict(), "menu": menu.to_dict(), "upgrades": upgrades.to_dict(), "stats": stats.values.duplicate(), "done": achievements.done.duplicate(), "known": known.keys(), "tried": tried.keys(), "place": place, "branches": branches}

func from_dict(d: Dictionary) -> void:
	wallet.from_dict(d.get("wallet", {}))
	menu.from_dict(d.get("menu", {}))
	upgrades.from_dict(d.get("upgrades", {}))
	for k in d.get("stats", {}):
		stats.values[k] = float(d.stats[k])
	achievements.from_dict(d.get("done", {}))
	for k in d.get("known", []):
		if _dishes.has(k):
			known[k] = true
	for k in d.get("tried", []):
		tried[str(k)] = true
	place = clampi(int(d.get("place", 0)), 0, cfg.places.size() - 1)
	branches = clampi(int(d.get("branches", 0)), 0, cfg.branches.size())
	_set_seats()
