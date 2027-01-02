class_name RestaurantStage
extends BTStage3D
## The restaurant in 3D: cooks at their stoves, waiters with trays, and guests who come and go.
## The walls between the player and the room step aside, like in a doll's house.

signal hurried(slot: int, where: Vector3)
signal cheered(slot: int, where: Vector3)

const STATIONS := ["coffee", "steamer", "griddle", "pot", "fryer", "sweets"]
const HOT := {"coffee": Vector3(-0.3, 1.5, 0), "steamer": Vector3(-0.08, 1.5, 0), "griddle": Vector3(-0.06, 0.95, 0), "pot": Vector3(-0.1, 1.3, 0), "fryer": Vector3(-0.08, 1.1, 0), "sweets": Vector3(-0.1, 1.5, 0)}
const TOP := 0.66
const TILES := [[Color("d8a870"), Color("cc9a62")], [Color("ead9b8"), Color("6fb0a0")], [Color("e6caa0"), Color("c8694a")], [Color("e2dfd6"), Color("56628f")]]
var game: RestaurantGame
var _dish := {}
var _hearts: Array = []
var _confetti: Array = []
## One per waiter: where it stands now, and where it looks.
var _waiters: Array = []
var _looks: Array = []
var _busy := {}
var _flash := {}
var _built := ""
var _wide := 8.0
var _deep := 8.0
var _passers: Array = []

func _ready() -> void:
	super()
	models("res://assets/models.bin")
	for d in game.cfg.dishes:
		_dish[d.id] = load("res://assets/dishes/%s.webp" % d.id)
	idle_turn = 0.0
	idle_swing = 0.32
	yaw = 0.3
	pitch = 0.62
	pitch_min = 0.2
	lift = 0.02
	turn_hint_at = 0.94
	_build()

func columns() -> int:
	var n := game.seats.size()
	return 2 if n <= 4 else (3 if n <= 6 else 4)

func rows() -> int:
	return ceili(float(game.seats.size()) / columns())

func table_at(i: int) -> Vector3:
	var c := columns()
	@warning_ignore("integer_division")
	var r := i / c
	var in_row := mini(c, game.seats.size() - r * c)
	return Vector3((i - r * c - (in_row - 1) * 0.5) * 2.35, 0, _back() + 3.0 + r * 2.45)

## The line of the stoves.
func _back() -> float:
	return -_deep * 0.5 + 1.75

func station_at(k: int) -> Vector3:
	return Vector3((k - (game.stoves() - 1) * 0.5) * 1.5, 0, _back())

func chair_at(i: int) -> Vector3:
	return table_at(i) + Vector3(0, 0.1, -0.86)

func home_of(w: int) -> Vector3:
	return Vector3((w - (game.waiters() - 1) * 0.5) * 0.95, 0, _back() + 1.05)

func _bend(a: Vector3, b: Vector3, c: Vector3, u: float) -> Vector3:
	return a.lerp(b, u).lerp(b.lerp(c, u), u)

## Guests come in at the front on the left and leave on the right, between the tables.
func _way(i: int, u: float, leaving: bool) -> Vector3:
	var seat := chair_at(i)
	var k := 1.0 if leaving else -1.0
	var door := Vector3(k * (_wide * 0.5 + 1.6), 0, _deep * 0.5 + 0.5)
	var corner := Vector3(seat.x + k * 1.18, 0, seat.z + 0.1)
	var gate := Vector3(k * (_wide * 0.5 - 0.3), 0, seat.z * 0.4 + _deep * 0.3)
	if leaving:
		return _bend(seat, corner, gate, u * 2.0) if u < 0.5 else gate.lerp(door, u * 2.0 - 1.0)
	return door.lerp(gate, u * 2.0) if u < 0.5 else _bend(gate, corner, seat, u * 2.0 - 1.0)

func guest_at(i: int) -> Vector3:
	var s: Dictionary = game.seats[i]
	match int(s.state):
		RestaurantGame.COMING: return _way(i, clampf(s.time / float(game.cfg.walk), 0, 1), false)
		RestaurantGame.LEAVING: return _way(i, clampf(s.time / float(game.cfg.walk), 0, 1), true)
	return chair_at(i)

func love(at: Vector3, n := 5) -> void:
	if BT.motion():
		for k in n:
			_hearts.append({"p": at + Vector3(randf_range(-0.4, 0.4), randf_range(-0.2, 0.2), randf_range(-0.2, 0.3)), "t": -0.08 * k, "s": randf_range(0.5, 1.0)})

func flash(k: int) -> void:
	_flash[k] = 1.0
	burst(station_at(k) + Vector3(0, 1.3, 0), Color("ffb03a"), 8, 1.6)

func party() -> void:
	if BT.motion():
		for k in 90:
			_confetti.append({"p": Vector3(randf_range(-0.5, 0.5) * _wide, randf_range(3.0, 8.0), randf_range(-0.5, 0.5) * _deep), "v": randf_range(1.1, 2.2), "s": randf() * TAU, "c": [Color("ff5a4d"), Color("ffcc33"), Color("3fb7ff"), Color("57d07a"), Color("ff8ad0")].pick_random()})

# ---- the room ----
func _build() -> void:
	var key := "%d %d %d" % [game.place, game.seats.size(), game.stoves()]
	if key == _built:
		return
	_built = key
	var p := game.place
	_wide = maxf(columns() * 2.35, game.stoves() * 1.5) + 1.3
	_deep = 3.5 + rows() * 2.45
	fit = Vector2(_wide * 1.04 + 0.7, _deep * 0.86 + 3.2)
	target = Vector3(0, 0.55, 0.1)
	clear_still()
	slab(Vector3(0, -0.13, 0), Vector3(160, 1, 160), [Color("8fbf5a"), Color("86ba58"), Color("8bb95c"), Color("7bb35a")][p])
	# A lane in front where the neighbours walk by.
	slab(Vector3(0, -0.1, _deep * 0.5 + 1.6), Vector3(90, 0.3, 2.2), [Color("d9b27c"), Color("d8cdb8"), Color("d8c8b0"), Color("d4d4dc")][p])
	slab(Vector3(0, -0.02, 0), Vector3(_wide + 0.3, 0.3, _deep + 0.3), [Color("b98a56"), Color("8a5a3a"), Color("7a4030"), Color("38426a")][p])
	var n := ceili(_wide)
	var m := ceili(_deep)
	var q := Vector2(_wide / n, _deep / m)
	for x in n:
		for z in m:
			slab(Vector3((x + 0.5) * q.x - _wide * 0.5, 0.0, (z + 0.5) * q.y - _deep * 0.5), Vector3(q.x - 0.02, 0.1, q.y - 0.02), TILES[p][(x + z) % 2])
	for i in game.seats.size():
		if p == 3:
			still("disc", table_at(i) + Vector3(0, 0.02, -0.25), 0.0, 1.05, Color("c8485a"))
		still("table", table_at(i))
		still("stool", table_at(i) + Vector3(0, 0, -0.9))
	for k in game.stoves():
		still(STATIONS[k], station_at(k))
	if p == 0:
		still("cart", Vector3(0, 0, -_deep * 0.5 - 0.15), 0.0, 1.25)
	for k in [-1.0, 1.0]:
		still("palm", Vector3(k * (_wide * 0.5 - 0.5), 0, -_deep * 0.5 + (0.6 if p else 1.2)), k, 0.95)
		if p > 1:
			still("palm", Vector3(k * (_wide * 0.5 - 0.45), 0, _deep * 0.5 - 0.5), -k, 0.8)
	# The neighbourhood, all the way round.
	for i in 11:
		var a := i * TAU / 11.0 + 0.2
		var far := 13.5 + (i * 7 % 3) * 1.3
		var at := Vector3(sin(a) * far * 1.1, -0.13, cos(a) * far)
		if absf(at.z - _deep * 0.5 - 1.6) < 2.2:
			at.z += 3.4
		still(["house1", "house2", "house3"][i % 3], at, a + PI, 1.15)
	for i in 30:
		var a := i * 2.4 + 0.9
		var far := 9.0 + (i * 5 % 7) * 1.7
		var at := Vector3(sin(a) * far * 1.1, -0.13, cos(a) * far)
		if absf(at.z - _deep * 0.5 - 1.6) < 1.6 or (absf(at.x) < _wide * 0.5 + 1.2 and absf(at.z) < _deep * 0.5 + 1.2):
			continue
		still(["tree", "bush", "round", "leafpalm", "flower", "bush", "rock", "grass"][i % 8], at, a, [1.5, 1.0, 1.6, 1.5, 0.9, 1.1, 0.8, 1.2][i % 8])
	keep()
	_passers.clear()
	for i in 4:
		_passers.append({"who": RestaurantGame.GUESTS[(i * 3 + p) % 8], "x": i * 7.0 - 14.0, "k": 1.0 if i % 2 == 0 else -1.0, "v": 0.7 + 0.12 * i})
	match p:
		0: air(Color("56a8e8"), Color("ffe9c4"), Color("a6d46c"))
		1: air(Color("3f9be0"), Color("d8f0ff"), Color("9fd06a"))
		2: air(Color("5a8ee0"), Color("ffdfc0"), Color("a4cf70"))
		3: air(Color("4a7fd8"), Color("ffe3ee"), Color("8fc76a"))
	light(Vector3(-52, 32, 0), Color("fff0d4"), 0.72, Color("ccd8ee"), 0.46)

## Walls that are between the player and the room are left out.
func _walls() -> void:
	var p := game.place
	if p == 0:
		for i in 9:
			var x := (i - 4.0) * _wide / 8.0
			for z in [-_deep * 0.5, _deep * 0.5]:
				if hides(Vector3(0, 0, z)):
					continue
				put("balloonlamp", Vector3(x, 3.5 - 0.5 * cos((i - 4.0) * 0.4) + 0.04 * sin(_clock * 1.5 + i), z), 0.0, 0.8, Color(0, 0, 0.1 * sin(_clock * 2.0 + i), 0), [Color("ffffff"), Color("ffb0a0"), Color("b8ffb0")][i % 3])
		return
	var w := "w%d" % p
	var look := cam.basis.z
	for side in 4:
		var out := Vector3(sin(side * PI * 0.5), 0, cos(side * PI * 0.5))
		# The front stays open: guests come and go there.
		if side == 0 or out.dot(look) > 0.12:
			continue
		var long := _wide if side % 2 == 0 else _deep
		var off := _deep * 0.5 if side % 2 == 0 else _wide * 0.5
		var n := maxi(2, roundi(long / 2.0))
		var along := Vector3(out.z, 0, -out.x)
		for i in n:
			# The side walls end before the front, where the door is.
			if side % 2 == 1 and i == (0 if along.z > 0.0 == false else n - 1):
				continue
			var at := out * off + along * ((i + 0.5) / n - 0.5) * long
			var b := Basis(Vector3.UP, side * PI * 0.5 + PI).scaled_local(Vector3(long / n / 2.0, 1, 1))
			put_t(w + ("w" if i % 2 == (0 if side == 2 else 1) else ""), Transform3D(b, at))
			if i % 2 == (1 if side == 2 else 0):
				put(["art1", "art2", "art3"][(i + side) % 3] if side != 2 else "shelf", at - out * 0.1 + Vector3(0, 1.25 if side != 2 else 1.55, 0), side * PI * 0.5 + PI)
		for k in [-0.5, 0.5]:
			if side == 2 or along.z * k < 0.0:
				put(w + "p", out * off + along * long * k)
	for i in game.seats.size():
		var at := table_at(i) + Vector3(0, 2.75 if p < 3 else 3.1, -0.2)
		if p > 1 and pitch < 0.95:
			put("hang", at, 0.0, 0.9, Color(0, 0, 0, 0.03 * sin(_clock * 0.9 + i)))

func _calm() -> float:
	return 1.0 if BT.motion() else 0.0

static func _face(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)

func _scene(real: float) -> void:
	var delta := real * Engine.time_scale
	_build()
	_walls()
	_serve(delta)
	_kitchen()
	for i in game.seats.size():
		if not game.seats[i].is_empty():
			_guest(i)
	for p in _passers:
		p.x += p.k * p.v * real * _calm()
		if absf(p.x) > 17.0:
			p.x = -17.0 * p.k
		put(p.who, Vector3(p.x, 0.0, _deep * 0.5 + 1.6 + p.k * 0.5), PI * 0.5 * p.k, 0.95, Color(_clock * 7.0 * p.v, 0.8 * _calm(), 0, 0))
	for i in 5:
		var a := i * 1.3 + _clock * 0.012
		var at := Vector3(sin(a) * 20.0, 7.0 + i % 3, cos(a) * 20.0)
		if not hides(at):
			put("cloud", at, a, 2.0 + i % 2)
	for h in _hearts:
		h.t += real
		if h.t > 0.0:
			put("heart", h.p + Vector3(0.12 * sin(h.t * 6.0 + h.s * 9.0), h.t * 1.3, 0), yaw, h.s * sin(clampf(h.t, 0, 1) * PI) * 0.8, Color(0, 0, 0.3, 0))
	_hearts = _hearts.filter(func(h: Dictionary) -> bool: return h.t < 1.0)
	for c in _confetti:
		c.p.y -= c.v * real
		c.p.x += sin(_clock * 3.0 + c.s) * 0.5 * real
		put_t("bit", Transform3D(Basis.from_euler(Vector3(_clock * 4.0 + c.s, c.s, _clock * 3.0)).scaled(Vector3(1.5, 0.3, 1.0)), c.p), Color(0, 0, 0.25, 0), c.c)
	_confetti = _confetti.filter(func(c: Dictionary) -> bool: return c.p.y > 0.0)
	for k in _flash.keys():
		_flash[k] -= real * 2.0
		if _flash[k] <= 0.0:
			_flash.erase(k)

func _food(id: String, at: Vector3, grow := 1.0, light_ := 0.0) -> void:
	put("plate", at, 0.0, grow)
	put("d_" + id, at + Vector3(0, 0.03 * grow, 0), 0.4, grow, Color(0, 0, light_, 0))

func _steam(at: Vector3, n: int, seed_: float, wide := 1.0) -> void:
	if BT.motion():
		for j in n:
			var q := fmod(_clock * 0.7 + float(j) / n + seed_ * 0.37, 1.0)
			put("puff", at + Vector3(sin(_clock * 2.0 + j * 2.0 + seed_) * 0.09, q * 0.9 * wide, 0.04 * cos(_clock + j)), j + q, (0.25 + 0.55 * q) * (1.0 - q) * 1.5 * wide, Color(0, 0, 0.18, 0))

func _kitchen() -> void:
	var at_work := {}
	for s in game.seats:
		if not s.is_empty() and s.state in [RestaurantGame.COOKING, RestaurantGame.READY]:
			if s.state == RestaurantGame.COOKING or not at_work.has(s.stove):
				at_work[s.stove] = s
	for k in game.stoves():
		var p := station_at(k)
		var s: Dictionary = at_work.get(k, {})
		var cooking: bool = not s.is_empty() and s.state == RestaurantGame.COOKING
		if k < game.cooks():
			var hop := absf(sin(_clock * (7.0 if cooking else 1.6) + k)) * (0.07 if cooking else 0.015) * _calm()
			put("elephant" if k % 2 == 0 else "tiger", p + Vector3(0.1, 0.12 + hop + 0.3 * float(_flash.get(k, 0.0)) * _calm(), -0.78), 0.12 * sin(_clock * 2.0 + k) * _calm(), 1.05, Color(_clock * (9.0 if cooking else 1.5) + k, (0.75 if cooking else 0.12) * _calm(), 0, 0))
		if s.is_empty():
			continue
		if cooking:
			_steam(p + HOT[STATIONS[k]], 4, k)
			for j in 5:
				put("flame", p + Vector3(HOT[STATIONS[k]].x + (j - 2) * 0.13, 0.74, 0.41), 0.0, (0.7 + 0.35 * sin(_clock * 13.0 + j * 2.1)) * (1.0 + float(_flash.get(k, 0.0))))
		else:
			_food(s.dish, p + Vector3(0.3, 0.8 + 0.06 * absf(sin(_clock * 5.0)) * _calm(), 0.28), 1.15, 0.12)

func _serve(delta: float) -> void:
	while _waiters.size() < game.waiters():
		_waiters.append(home_of(_waiters.size()))
		_looks.append(0.0)
	# Each plate that is carried keeps its own waiter.
	for i in _busy.keys():
		if i >= game.seats.size() or game.seats[i].is_empty() or game.seats[i].state != RestaurantGame.CARRIED:
			_busy.erase(i)
	for i in game.seats.size():
		var s: Dictionary = game.seats[i]
		if not s.is_empty() and s.state == RestaurantGame.CARRIED and not _busy.has(i):
			for w in _waiters.size():
				if not _busy.values().has(w):
					_busy[i] = w
					break
	for w in _waiters.size():
		var was: Vector3 = _waiters[w]
		var i: Variant = _busy.find_key(w)
		if i == null:
			_waiters[w] = was.move_toward(home_of(w), delta * 3.4)
		else:
			var s: Dictionary = game.seats[i]
			var u := clampf(float(s.time) / game.carry_time(), 0.0, 1.0)
			var from := station_at(maxi(s.stove, 0)) + Vector3(0.2, 0, 0.8)
			var t := table_at(i)
			var side := 1.0 if from.x > t.x else -1.0
			var to := t + Vector3(0.92 * side, 0, 0.1)
			_waiters[w] = was.lerp(from, minf(u * 5.0, 1.0)) if u < 0.2 else _bend(from, Vector3(t.x + 1.17 * side, 0, _back() + 1.3), to, (u - 0.2) / 0.8)
		var now: Vector3 = _waiters[w]
		var moved := now.distance_to(was)
		var aim := _face(was, now) if moved > 0.002 else (0.0 if i == null else float(_looks[w]))
		_looks[w] = lerp_angle(_looks[w], aim, minf(delta * 12.0, 1.0))
		var going := moved > 0.002
		put("monkey" if w % 2 == 0 else "peacock", now + Vector3(0, absf(sin(_clock * 9.0 + w)) * (0.05 if going else 0.0) * _calm(), 0), _looks[w], 0.98, Color((_clock * 10.0 if going else _clock * 1.5) + w, (0.8 if going else 0.08) * _calm(), 0, 0))
		if i != null and float(game.seats[i].time) > game.carry_time() * 0.18:
			var d := Vector3(sin(_looks[w]), 0, cos(_looks[w]))
			_food(game.seats[i].dish, now + d * 0.5 + Vector3(0, 0.8 + 0.03 * sin(_clock * 18.0) * _calm(), 0), 1.0)
			_steam(now + d * 0.5 + Vector3(0, 1.0, 0), 2, w, 0.6)

func _guest(i: int) -> void:
	var s: Dictionary = game.seats[i]
	var p := guest_at(i)
	var look := 0.0
	var act := Color(_clock * 2.0 + i, 0.1 * _calm(), 0, 0)
	if s.state in [RestaurantGame.COMING, RestaurantGame.LEAVING]:
		var u := clampf(s.time / float(game.cfg.walk), 0, 0.98)
		var gone: bool = s.state == RestaurantGame.LEAVING
		look = _face(_way(i, u, gone), _way(i, u + 0.02, gone))
		p.y += absf(sin(_clock * 8.0 + i)) * 0.05 * _calm()
		act = Color(_clock * 9.0 + i, 0.8 * _calm(), 0, 0)
	elif s.state == RestaurantGame.EATING:
		p += Vector3(0, 0, 0.05 * absf(sin(_clock * 5.0 + i)) * _calm())
		act = Color(_clock * 6.0 + i, 0.5 * _calm(), 0, 0)
	elif s.happy:
		p.y += absf(sin(_clock * 4.0 + i)) * 0.08 * _calm()
	put(s.who, p, look, 0.98, act)
	if s.vip:
		var top := p + Vector3(0, [1.6, 1.95][int(s.who == "rabbit")], 0)
		put("crown", top, _clock, 1.3, Color(0, 0, 0.25, 0))
		for j in 5:
			var a := _clock * 1.2 + TAU * j / 5.0
			put("bit", p + Vector3(sin(a) * 0.65, 0.9 + 0.3 * sin(_clock * 2.0 + j), cos(a) * 0.65), a, 0.6, Color(0, 0, 0.6, 0), Color("ffd84a"))
	if s.state == RestaurantGame.EATING:
		var u := clampf(float(s.time) / float(game.cfg.eat), 0.0, 1.0)
		var at := table_at(i) + Vector3(0, TOP, -0.1)
		put("plate", at)
		put("d_" + s.dish, at + Vector3(0, 0.03, 0), 0.4, 1.0 - 0.6 * u)
		_steam(at + Vector3(0, 0.3, 0), 2, i, 0.7 * (1.0 - u))

# ---- drawn over the picture ----
func _heart(p: Vector2, s: float, c: Color) -> void:
	over.draw_circle(p + Vector2(-s * 0.5, 0), s * 0.58, c)
	over.draw_circle(p + Vector2(s * 0.5, 0), s * 0.58, c)
	over.draw_colored_polygon(PackedVector2Array([p + Vector2(-s, s * 0.25), p + Vector2(s, s * 0.25), p + Vector2(0, s * 1.35)]), c)

func _over() -> void:
	for i in game.seats.size():
		var s: Dictionary = game.seats[i]
		if s.is_empty():
			continue
		if s.state in [RestaurantGame.WAITING, RestaurantGame.COOKING, RestaurantGame.READY, RestaurantGame.CARRIED]:
			var at := chair_at(i) + Vector3(0, 2.05 if s.who == "rabbit" or s.vip else 1.75, 0)
			var r := clampf(scale_at(at) * 0.3, 17.0, 46.0)
			var c := spot(at) + Vector2(r * 0.3, -r * 0.9 + 3.0 * sin(_clock * 3.0 + i) * _calm())
			over.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.5, r * 0.75), c + Vector2(r * 0.2, r * 0.9), c + Vector2(-r * 0.4, r * 1.35)]), Color(1, 1, 1, 0.95))
			over.draw_circle(c, r, Color(1, 1, 1, 0.95))
			over.draw_texture_rect(_dish[s.dish], Rect2(c - Vector2(r, r) * 0.82, Vector2(r, r) * 1.64), false)
			if s.happy:
				_heart(c + Vector2(r * 0.8, -r * 0.8), r * 0.34, Color("f2405a"))
		if s.state == RestaurantGame.COOKING:
			var at := station_at(s.stove) + Vector3(0, 0.38, 0.45)
			var r := clampf(scale_at(at) * 0.25, 14.0, 40.0)
			var c := spot(at)
			over.draw_circle(c, r, Color(1, 0.98, 0.93, 0.96))
			over.draw_texture_rect(_dish[s.dish], Rect2(c - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), false)
			over.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(float(s.time) / game.cook_time(s.dish), 0.0, 1.0), 40, Color("f07f1a"), r * 0.24, true)

func _tap(at: Vector2) -> void:
	for i in game.seats.size():
		var s: Dictionary = game.seats[i]
		if s.is_empty() or s.state != RestaurantGame.COOKING:
			continue
		var p := station_at(s.stove) + Vector3(0, 0.9, -0.2)
		if at.distance_to(spot(p)) < maxf(scale_at(p) * 0.85, 40.0) and game.hurry(i):
			flash(s.stove)
			hurried.emit(i, station_at(s.stove) + Vector3(0, 1.9, 0))
			return
	var best := -1
	var near := INF
	for i in game.seats.size():
		if game.seats[i].is_empty():
			continue
		var p := guest_at(i) + Vector3(0, 0.9, 0.3)
		var d := at.distance_to(spot(p))
		if d < near and d < maxf(scale_at(p) * 1.2, 48.0):
			near = d
			best = i
	if best >= 0:
		cheered.emit(best, guest_at(best) + Vector3(0, 1.6, 0))

## For the keyboard and the autopilot.
func lend_a_hand() -> void:
	for i in game.seats.size():
		if not game.seats[i].is_empty() and not game.seats[i].happy and not game.seats[i].state in [RestaurantGame.COMING, RestaurantGame.LEAVING]:
			cheered.emit(i, guest_at(i) + Vector3(0, 1.6, 0))
			return
	for i in game.seats.size():
		if not game.seats[i].is_empty() and game.hurry(i):
			flash(game.seats[i].stove)
			hurried.emit(i, station_at(game.seats[i].stove) + Vector3(0, 1.9, 0))
			return
