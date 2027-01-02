class_name RestaurantStage
extends Control
## The restaurant floor: cooks at their stoves, waiters with trays, and guests who come and go.

signal hurried(slot: int, where: Vector2)
signal cheered(slot: int, where: Vector2)

const STATIONS := ["coffee", "steamer", "griddle", "pot", "fryer", "sweets"]
var game: RestaurantGame
var font: Font
var _dish := {}
var _people := {}
var _room := {}
var _back := {}
var _time := 0.0
var _float: Array = []
var _hearts: Array = []
var _confetti: Array = []
## One per waiter: where it stands now.
var _waiters: Array = []
var _busy := {}
var _flash := {}

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for d in game.cfg.dishes:
		_dish[d.id] = load("res://assets/dishes/%s.webp" % d.id)
	for n in RestaurantGame.GUESTS + ["elephant", "tiger", "monkey", "peacock"]:
		_people[n] = load("res://assets/people/%s.webp" % n)
	for n in STATIONS + ["table", "palm", "lamp", "rug"]:
		_room[n] = load("res://assets/rooms/%s.webp" % n)
	for p in game.cfg.places:
		_back[p.id] = load("res://assets/places/%s.webp" % p.id)

func wide() -> bool:
	return size.x > size.y * 1.2

func columns() -> int:
	var n := game.seats.size()
	return (ceili(n / 2.0) if n > 4 else n) if wide() else (2 if n <= 4 else (3 if n <= 6 else 4))

func rows() -> int:
	return ceili(float(game.seats.size()) / columns())

func table_size() -> float:
	return minf(size.x / columns() * 0.5, size.y * 0.42 / rows() * 1.05)

func table_at(i: int) -> Vector2:
	var c := columns()
	@warning_ignore("integer_division")
	var r := i / c
	var in_row := mini(c, game.seats.size() - r * c)
	var step := size.x / (c + 0.15)
	return Vector2(size.x * 0.5 + (i - r * c - (in_row - 1) * 0.5) * step - table_size() * 0.12, size.y * (0.64 if rows() == 1 else 0.6) + (size.y * 0.31 / maxi(rows() - 1, 1)) * r + (size.y * 0.16 if rows() == 1 else 0.0))

func station_size() -> float:
	return minf(size.x / (game.stoves() + 0.4) * 0.92, size.y * 0.23)

func station_at(k: int) -> Vector2:
	var step := minf(size.x / (game.stoves() + 0.3), station_size() * 1.5)
	return Vector2(size.x * 0.5 + (k - (game.stoves() - 1) * 0.5) * step, size.y * 0.43)

func chair_at(i: int) -> Vector2:
	return table_at(i) + Vector2(table_size() * 0.36, -table_size() * 0.2)

func home_of(w: int) -> Vector2:
	return Vector2(size.x * (0.5 + (w - (game.waiters() - 1) * 0.5) * 0.14), size.y * 0.5)

func _way(i: int, u: float, leaving: bool) -> Vector2:
	var seat := chair_at(i)
	var door := Vector2(-90.0, size.y * 0.97) if not leaving else Vector2(size.x + 90.0, size.y * 0.97)
	var corner := Vector2(lerpf(door.x, seat.x, 0.6), lerpf(door.y, seat.y + table_size() * 0.3, 0.7))
	var a := door if not leaving else seat
	var b := seat if not leaving else door
	return a.lerp(corner, u).lerp(corner.lerp(b, u), u)

func guest_at(i: int) -> Vector2:
	var s: Dictionary = game.seats[i]
	match int(s.state):
		RestaurantGame.COMING: return _way(i, clampf(s.time / float(game.cfg.walk), 0, 1), false)
		RestaurantGame.LEAVING: return _way(i, clampf(s.time / float(game.cfg.walk), 0, 1), true)
	return chair_at(i)

func say(at: Vector2, text: String, color: Color) -> void:
	_float.append({"p": at, "text": text, "c": color, "t": 0.0})

func love(at: Vector2, n := 5) -> void:
	if BT.motion():
		for k in n:
			_hearts.append({"p": at + Vector2(randf_range(-26, 26), randf_range(-16, 10)), "t": -0.08 * k, "s": randf_range(7, 13)})

func flash(k: int) -> void:
	_flash[k] = 1.0

func party() -> void:
	if BT.motion():
		for k in 90:
			_confetti.append({"p": Vector2(randf() * size.x, randf_range(-size.y * 0.5, 0)), "v": randf_range(140, 300), "s": randf() * TAU, "c": [Color("ff5a4d"), Color("ffcc33"), Color("3fb7ff"), Color("57d07a"), Color("ff8ad0")].pick_random()})

func _process(delta: float) -> void:
	_time += delta
	while _waiters.size() < game.waiters():
		_waiters.append(home_of(_waiters.size()))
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
		var i: Variant = _busy.find_key(w)
		if i == null:
			_waiters[w] = (_waiters[w] as Vector2).move_toward(home_of(w), delta * size.y * 0.55)
		else:
			var s: Dictionary = game.seats[i]
			var u := clampf(float(s.time) / game.carry_time(), 0.0, 1.0)
			var from := station_at(maxi(s.stove, 0)) + Vector2(0, station_size() * 0.34)
			var to := table_at(i) + Vector2(-table_size() * 0.45, table_size() * 0.05)
			_waiters[w] = (_waiters[w] as Vector2).lerp(from, minf(u * 5.0, 1.0)) if u < 0.2 else from.lerp(to, (u - 0.2) / 0.8)
	for f in _float:
		f.t += delta / Engine.time_scale
	_float = _float.filter(func(f: Dictionary) -> bool: return f.t < 1.1)
	for h in _hearts:
		h.t += delta / Engine.time_scale
	_hearts = _hearts.filter(func(h: Dictionary) -> bool: return h.t < 1.0)
	for c in _confetti:
		c.p.y += c.v * delta
		c.p.x += sin(_time * 3.0 + c.s) * 40.0 * delta
	_confetti = _confetti.filter(func(c: Dictionary) -> bool: return c.p.y < size.y)
	for k in _flash.keys():
		_flash[k] -= delta * 2.0
		if _flash[k] <= 0.0:
			_flash.erase(k)
	queue_redraw()

func _calm() -> float:
	return 1.0 if BT.motion() else 0.0

func _shade(at: Vector2, w: float) -> void:
	draw_set_transform(at, 0.0, Vector2(w * 0.5, w * 0.14))
	draw_circle(Vector2.ZERO, 1.0, Color(0.1, 0.03, 0.02, 0.26))
	draw_set_transform(Vector2.ZERO)

## A picture that stands on `at`. The originals look to the left.
func _put(t: Texture2D, at: Vector2, w: float, right := false, turn := 0.0, high := 1.0, tint := Color.WHITE) -> void:
	draw_set_transform(at, turn, Vector2(-1.0 if right else 1.0, high))
	draw_texture_rect(t, Rect2(-w * 0.5, -w * 0.97, w, w), false, tint)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var t: Texture2D = _back[game.cfg.places[game.place].id]
	var k := maxf(size.x / t.get_width(), size.y / t.get_height())
	var ts := t.get_size() * k
	draw_texture_rect(t, Rect2(Vector2((size.x - ts.x) * 0.5, 0), ts), false)
	var ps := size.y * 0.24
	_put(_room.palm, Vector2(size.x * 0.045, size.y * 0.45), ps, false, 0.02 * sin(_time * 1.1) * _calm())
	_put(_room.palm, Vector2(size.x * 0.955, size.y * 0.45), ps, true, 0.02 * sin(_time * 1.1 + 1.0) * _calm())
	_kitchen()
	var things := []
	for i in game.seats.size():
		things.append([table_at(i).y, _table.bind(i)])
		if not game.seats[i].is_empty():
			var p := guest_at(i)
			# Someone at the table is always behind it.
			things.append([p.y if game.seats[i].state in [RestaurantGame.COMING, RestaurantGame.LEAVING] else table_at(i).y - 1.0, _guest.bind(i, p)])
	for w in _waiters.size():
		things.append([_waiters[w].y, _waiter.bind(w)])
	things.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for x in things:
		x[1].call()
	for i in game.seats.size():
		_bubble(i)
	for c in _confetti:
		draw_set_transform(c.p, _time * 3.0 + c.s, Vector2(1.0, absf(sin(_time * 5.0 + c.s))))
		draw_rect(Rect2(-7, -5, 14, 10), c.c)
	draw_set_transform(Vector2.ZERO)
	for h in _hearts:
		if h.t > 0.0:
			_heart(h.p - Vector2(0, h.t * 70.0), h.s, Color(1.0, 0.3, 0.42, 1.0 - h.t))
	for f in _float:
		var a := clampf((1.1 - f.t) * 3.0, 0.0, 1.0)
		var w := font.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x
		var p: Vector2 = f.p - Vector2(w * 0.5, 20.0 + f.t * 70.0)
		p.x = clampf(p.x, 8.0, size.x - w - 8.0)
		draw_string_outline(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 31, 11, Color(0.17, 0.07, 0.04, a))
		draw_string(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 31, Color(f.c, a))

func _heart(p: Vector2, s: float, c: Color) -> void:
	draw_circle(p + Vector2(-s * 0.5, 0), s * 0.58, c)
	draw_circle(p + Vector2(s * 0.5, 0), s * 0.58, c)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-s * 1.0, s * 0.25), p + Vector2(s * 1.0, s * 0.25), p + Vector2(0, s * 1.35)]), c)

func _kitchen() -> void:
	var at_work := {}
	for s in game.seats:
		if not s.is_empty() and s.state in [RestaurantGame.COOKING, RestaurantGame.READY]:
			if s.state == RestaurantGame.COOKING or not at_work.has(s.stove):
				at_work[s.stove] = s
	var w := station_size()
	for k in game.stoves():
		var p := station_at(k)
		var has_cook := k < game.cooks()
		var s: Dictionary = at_work.get(k, {})
		var cooking: bool = not s.is_empty() and s.state == RestaurantGame.COOKING
		if has_cook:
			var bob := sin(_time * (9.0 if cooking else 2.0) + k * 1.7) * _calm()
			_put(_people["elephant" if k % 2 == 0 else "tiger"], p + Vector2(w * 0.02 * bob, -w * 0.3), w * 1.02, k % 3 == 1, bob * (0.05 if cooking else 0.012), 1.0 + 0.02 * bob)
		_shade(p, w * 0.9)
		var z := 1.0 + 0.08 * float(_flash.get(k, 0.0))
		_put(_room[STATIONS[k]], p, w * z, false, (0.012 * sin(_time * 24.0) if cooking else 0.0) * _calm(), 1.0, Color.WHITE if has_cook else Color(0.45, 0.42, 0.5, 0.8))
		if s.is_empty():
			continue
		var c := p - Vector2(0, w * 1.0)
		if cooking:
			var u := clampf(float(s.time) / game.cook_time(s.dish), 0.0, 1.0)
			if BT.motion():
				for j in 4:
					var q := fmod(_time * 0.9 + j * 0.25 + k * 0.13, 1.0)
					draw_circle(p + Vector2(sin(_time * 2.0 + j * 2.0) * w * 0.12, -w * 0.72 - q * w * 0.5), w * (0.03 + 0.07 * q), Color(1, 1, 1, 0.42 * (1.0 - q)))
					draw_circle(p + Vector2(sin(_time * 11.0 + j * 1.9) * w * 0.14, -w * 0.5 - absf(sin(_time * 13.0 + j)) * w * 0.06), w * 0.035, Color(1.0, 0.62 + 0.1 * j, 0.15, 0.85))
			var r := w * 0.2
			c = p - Vector2(0, w * 0.17)
			draw_circle(c, r, Color(1, 0.98, 0.93, 0.96))
			draw_texture_rect(_dish[s.dish], Rect2(c - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), false, Color(1, 1, 1, 0.45 + 0.55 * u))
			draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * u, 40, Color("f07f1a"), w * 0.06, true)
		else:
			var r := w * (0.3 + 0.02 * sin(_time * 9.0) * _calm())
			draw_circle(c + Vector2(0, w * 0.2), r * 1.15, Color(1.0, 0.85, 0.35, 0.4))
			draw_texture_rect(_dish[s.dish], Rect2(c + Vector2(-r, -r + w * 0.2), Vector2(r, r) * 2.0), false)

func _table(i: int) -> void:
	var w := table_size()
	var p := table_at(i)
	_shade(p, w * 1.02)
	_put(_room.table, p, w)
	var s: Dictionary = game.seats[i]
	if not s.is_empty() and s.state == RestaurantGame.EATING:
		var u := clampf(float(s.time) / float(game.cfg.eat), 0.0, 1.0)
		var d := w * 0.58 * (1.0 - 0.45 * u)
		var c := p - Vector2(0, w * 0.68)
		draw_texture_rect(_dish[s.dish], Rect2(c - Vector2(d, d) * 0.5, Vector2(d, d)), false)
		if BT.motion():
			for j in 2:
				var q := fmod(_time * 0.8 + j * 0.5, 1.0)
				draw_circle(c + Vector2((j - 0.5) * w * 0.2, -w * 0.15 - q * w * 0.3), w * (0.025 + 0.05 * q), Color(1, 1, 1, 0.4 * (1.0 - q)))

func _guest(i: int, p: Vector2) -> void:
	var s: Dictionary = game.seats[i]
	var w := table_size() * 1.02
	var walking: bool = s.state in [RestaurantGame.COMING, RestaurantGame.LEAVING]
	var step := sin(_time * 13.0 + i) * _calm()
	var turn := 0.0
	var high := 1.0 + 0.015 * sin(_time * 2.4 + i) * _calm()
	if walking:
		turn = step * 0.07
		p.y -= absf(step) * w * 0.05
		_shade(p, w * 0.6)
	elif s.state == RestaurantGame.EATING:
		turn = -0.05 + 0.05 * sin(_time * 7.0 + i) * _calm()
	if s.vip:
		for j in 8:
			var a := _time * 0.8 + TAU * j / 8.0
			draw_circle(p + Vector2(0, -w * 0.5) + Vector2.from_angle(a) * w * 0.5, w * 0.03, Color(1.0, 0.85, 0.3, 0.8))
	_put(_people[s.who], p, w, walking, turn, high)
	if s.vip:
		var c := p + Vector2(0, -w * 0.99)
		var q := w * 0.13
		draw_colored_polygon(PackedVector2Array([c + Vector2(-q, 0), c + Vector2(-q * 1.15, -q), c + Vector2(-q * 0.5, -q * 0.45), c + Vector2(0, -q * 1.25), c + Vector2(q * 0.5, -q * 0.45), c + Vector2(q * 1.15, -q), c + Vector2(q, 0)]), Color("ffc93a"))

func _waiter(w: int) -> void:
	var p: Vector2 = _waiters[w]
	var s := table_size() * 0.95
	var i: Variant = _busy.find_key(w)
	var moving: bool = i != null or p.distance_to(home_of(w)) > 4.0
	var step := sin(_time * 15.0 + w) * _calm() if moving else 0.25 * sin(_time * 2.0 + w) * _calm()
	_shade(p, s * 0.55)
	var right: bool = i != null and table_at(i).x > station_at(maxi(int(game.seats[i].stove), 0)).x
	_put(_people["monkey" if w % 2 == 0 else "peacock"], p - Vector2(0, absf(step) * s * 0.05), s, right, step * 0.06)
	if i != null and float(game.seats[i].time) > game.carry_time() * 0.18:
		var d := s * 0.42
		draw_texture_rect(_dish[game.seats[i].dish], Rect2(p + Vector2((d * 0.45 if right else -d * 1.45), -s * 0.92 - absf(step) * 5.0), Vector2(d, d)), false)

func _bubble(i: int) -> void:
	var s: Dictionary = game.seats[i]
	if s.is_empty() or not s.state in [RestaurantGame.WAITING, RestaurantGame.COOKING, RestaurantGame.READY, RestaurantGame.CARRIED]:
		return
	var w := table_size()
	var r := w * 0.23
	var c := chair_at(i) + Vector2(-w * 0.5, -w * 0.9 + 3.0 * sin(_time * 3.0 + i) * _calm())
	draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.3, r * 0.7), c + Vector2(r * 0.9, r * 0.4), c + Vector2(r * 1.25, r * 1.1)]), Color(1, 1, 1, 0.95))
	draw_circle(c, r, Color(1, 1, 1, 0.95))
	draw_texture_rect(_dish[s.dish], Rect2(c - Vector2(r, r) * 0.82, Vector2(r, r) * 1.64), false)
	if s.happy:
		_heart(c + Vector2(r * 0.8, -r * 0.8), r * 0.34, Color("f2405a"))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		touch(event.position)

func touch(at: Vector2) -> void:
	for i in game.seats.size():
		var s: Dictionary = game.seats[i]
		if s.is_empty() or s.state != RestaurantGame.COOKING:
			continue
		if at.distance_to(station_at(s.stove) - Vector2(0, station_size() * 0.6)) < station_size() * 0.72 and game.hurry(i):
			flash(s.stove)
			hurried.emit(i, station_at(s.stove) - Vector2(0, station_size()))
			return
	var best := -1
	var near := table_size() * 0.95
	for i in game.seats.size():
		if game.seats[i].is_empty():
			continue
		var d := at.distance_to(table_at(i) + Vector2(table_size() * 0.15, -table_size() * 0.6))
		if d < near:
			near = d
			best = i
	if best >= 0:
		cheered.emit(best, guest_at(best) - Vector2(0, table_size() * 0.9))

## For the keyboard and the autopilot.
func lend_a_hand() -> void:
	for i in game.seats.size():
		if not game.seats[i].is_empty() and not game.seats[i].happy and not game.seats[i].state in [RestaurantGame.COMING, RestaurantGame.LEAVING]:
			cheered.emit(i, guest_at(i) - Vector2(0, table_size() * 0.9))
			return
	for i in game.seats.size():
		if not game.seats[i].is_empty() and game.hurry(i):
			flash(game.seats[i].stove)
			hurried.emit(i, station_at(game.seats[i].stove) - Vector2(0, station_size()))
			return
