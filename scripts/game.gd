class_name RestaurantGame
## All rules of Restaurant Empire. No drawing and no input here, so tests can play it.

## The kitchen runs itself: guests come in, cooks cook, waiters carry, guests eat and pay.
## The player makes it grow, and can lend a hand: hurry a cook, or cheer up a guest.

signal paid(slot: int, coins: float, vip: bool)
signal cooked(slot: int)
signal rushed
signal achievement(id: String)

const SAVE_VERSION := 1
enum { COMING, WAITING, COOKING, READY, CARRIED, EATING, LEAVING }
const GUESTS := ["guest1", "guest2", "guest3", "guest4", "guest5", "guest6", "guest7", "guest8"]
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
## One entry per table: {} when free, or who, dish, state, time, vip, happy, stove.
var seats: Array = []
## Time left of a busy festival hour, and plates served towards the next one.
var rush := 0.0
var meter := 0
var _next := 0.3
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

## One cook from the start. Every stove can have one.
func cooks() -> int:
	return mini(1 + upgrades.level("cook"), stoves())

func waiters() -> int:
	return 1 + upgrades.level("waiter")

func count(state: int) -> int:
	return seats.filter(func(s: Dictionary) -> bool: return not s.is_empty() and s.state == state).size()

func ingredients() -> Array:
	var r := []
	for i in place + 1:
		r.append_array(cfg.places[i].items)
	return r

func price(id: String) -> float:
	return float(_dishes[id].price) * (1.0 + 0.3 * menu.level(id)) * BTEconomy.milestone_multiplier(menu.level(id), [10, 20, 30]) * float(cfg.places[place].mult) * (1.0 + float(cfg.menu_bonus) * (known.size() - 1)) * (1.0 + 0.15 * upgrades.level("tips"))

func cook_time(id: String) -> float:
	return float(_dishes[id].cook) / (1.0 + 0.14 * upgrades.level("stove"))

func order_every() -> float:
	return float(cfg.order_every) / ((1.0 + 0.16 * upgrades.level("crowd")) * (1.0 + 0.35 * place)) * (0.3 if rush > 0.0 else 1.0)

func carry_time() -> float:
	return float(cfg.carry) / (1.0 + 0.1 * upgrades.level("waiter"))

## Plates a second once everything runs, limited by guests, tables, cooks and waiters.
func plates() -> float:
	var t := 0.0
	for id in known:
		t += cook_time(id)
	t /= known.size()
	var visit := 2.0 * float(cfg.walk) + t + carry_time() + float(cfg.eat)
	return minf(minf(1.0 / (order_every() if rush <= 0.0 else order_every() / 0.3), seats.size() / visit), minf(cooks() / t, waiters() / (carry_time() * 2.0)))

func rate() -> float:
	var p := 0.0
	for id in known:
		p += price(id)
	return p / known.size() * plates() + branch_rate()

## Lend a hand: the cook finishes this dish much sooner.
func hurry(i: int) -> bool:
	var s: Dictionary = seats[i]
	if s.is_empty() or s.state != COOKING:
		return false
	s.time += cook_time(s.dish) * 0.35
	stats.add("hurried")
	return true

## A smile for a guest who waits or eats. Once for each guest, and worth a tip.
func cheer(i: int) -> float:
	var s: Dictionary = seats[i]
	if s.is_empty() or s.happy or s.state == COMING or s.state == LEAVING:
		return 0.0
	s.happy = true
	var v := price(s.dish) * 0.4
	wallet.add("coins", v)
	stats.add("hearts")
	return v

func _arrive() -> void:
	var free := []
	for i in seats.size():
		if seats[i].is_empty():
			free.append(i)
	if free.is_empty():
		return
	seats[free.pick_random()] = {"who": GUESTS.pick_random(), "dish": _pick(), "state": COMING, "time": 0.0, "vip": randf() < float(cfg.vip_chance), "happy": false, "stove": -1}

func _free_stove() -> int:
	var used := {}
	for s in seats:
		if not s.is_empty() and s.state == COOKING:
			used[s.stove] = true
	for i in cooks():
		if not used.has(i):
			return i
	return -1

func tick(delta: float) -> void:
	wallet.add("coins", branch_rate() * delta)
	rush = maxf(rush - delta, 0.0)
	_next -= delta
	if _next <= 0.0:
		_next = order_every()
		_arrive()
	# The guest who has waited longest is served first.
	var order := range(seats.size()).filter(func(i: int) -> bool: return not seats[i].is_empty())
	order.sort_custom(func(a: int, b: int) -> bool: return seats[a].time > seats[b].time)
	for i in order:
		var s: Dictionary = seats[i]
		s.time += delta
		match int(s.state):
			COMING:
				if s.time >= float(cfg.walk):
					_to(s, WAITING)
			WAITING:
				var k := _free_stove()
				if k >= 0:
					s.stove = k
					_to(s, COOKING)
			COOKING:
				if s.time >= cook_time(s.dish):
					_to(s, READY)
					cooked.emit(i)
			READY:
				if count(CARRIED) < waiters():
					_to(s, CARRIED)
			CARRIED:
				if s.time >= carry_time():
					_to(s, EATING)
			EATING:
				if s.time >= float(cfg.eat):
					_pay(i)
			LEAVING:
				if s.time >= float(cfg.walk):
					seats[i] = {}
	achievements.check(stats)

func _to(s: Dictionary, state: int) -> void:
	s.state = state
	s.time = 0.0

func _pay(i: int) -> void:
	var s: Dictionary = seats[i]
	var v := price(s.dish) * (float(cfg.vip_pay) if s.vip else 1.0) * (2.0 if rush > 0.0 else 1.0)
	wallet.add("coins", v)
	stats.add("served")
	if s.vip:
		stats.add("vips")
	_to(s, LEAVING)
	paid.emit(i, v, s.vip)
	if rush <= 0.0:
		meter += 1
		if meter >= int(cfg.rush_plates):
			meter = 0
			rush = float(cfg.rush_time)
			stats.add("rushes")
			rushed.emit()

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

## The team keeps going while the player is away, at half speed.
func away_rate() -> float:
	return (rate() - branch_rate()) * 0.5 + branch_rate()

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
