class_name RestaurantStage
extends Control
## The counter: one plate per order, with a ring that shows time.

signal touched(slot: int)

var game: RestaurantGame
var _art := {}
var _back: Array = []
var _time := 0.0
var _pop: Array = []
var _float: Array = []
var font: Font

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for d in game.cfg.dishes:
		_art[d.id] = load("res://assets/dishes/%s.webp" % d.id)
	for p in game.cfg.places:
		_back.append(load("res://assets/places/%s.webp" % p.id))

func _process(delta: float) -> void:
	_time += delta
	while _pop.size() < game.seats.size():
		_pop.append(0.0)
	for i in _pop.size():
		_pop[i] = 0.0 if game.seats[i].is_empty() else minf(_pop[i] + delta * 5.0, 1.0)
	for f in _float:
		f.t += delta
	_float = _float.filter(func(f: Dictionary) -> bool: return f.t < 1.1)
	queue_redraw()

## One row when there is room for it, otherwise two.
func _columns() -> int:
	var n := game.seats.size()
	return n if n <= 3 or size.x > n * 215.0 else ceili(n / 2.0)

func seat_radius() -> float:
	var two := _columns() < game.seats.size()
	return minf(minf(size.x / maxi(_columns(), 3) * 0.42, 116.0), (size.y - 250.0) * (0.24 if two else 0.4))

func seat_at(i: int) -> Vector2:
	var n := game.seats.size()
	var columns := _columns()
	@warning_ignore("integer_division")
	var row := i / columns
	var in_row := mini(columns, n - row * columns)
	var step := minf(size.x / columns, 290.0)
	var r := seat_radius()
	var y := size.y - r - 56.0
	if columns < n:
		y -= (1 - row) * (r * 2.0 + 30.0)
	return Vector2(size.x * 0.5 + (i - row * columns - (in_row - 1) * 0.5) * step, y)

func say(i: int, text: String, color: Color) -> void:
	_float.append({"p": seat_at(i), "text": text, "c": color, "t": 0.0})

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in game.seats.size():
			if event.position.distance_to(seat_at(i)) < seat_radius() * 1.12:
				touched.emit(i)
				return

## Keyboard play: the plate that needs attention most.
func most_urgent() -> int:
	var best := -1
	var score := -1.0
	for i in game.seats.size():
		var s: Dictionary = game.seats[i]
		if s.is_empty() or s.state == RestaurantGame.COOKING:
			continue
		if s.state == RestaurantGame.WAITING and game.busy_stoves() >= game.stoves():
			continue
		var v: float = s.time + (100.0 if s.state == RestaurantGame.READY else 0.0)
		if v > score:
			score = v
			best = i
	return best

func _draw() -> void:
	var t: Texture2D = _back[game.place]
	var k := maxf(size.x / t.get_width(), size.y / t.get_height())
	var ts := t.get_size() * k
	draw_texture_rect(t, Rect2(Vector2((size.x - ts.x) * 0.5, size.y - ts.y), ts), false)
	if _columns() < game.seats.size():
		var y := seat_at(0).y + seat_radius() * 0.72
		draw_rect(Rect2(0, y, size.x, 34), Color("a9713f"))
		draw_rect(Rect2(0, y + 34, size.x, 12), Color("6b3f20"))
		draw_rect(Rect2(0, y + 46, size.x, 14), Color(0.1, 0.04, 0.02, 0.28))
	for i in mini(game.seats.size(), _pop.size()):
		_seat(i)
	for f in _float:
		var a: float = 1.0 - smoothstep(0.6, 1.1, f.t)
		var w := font.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		var p: Vector2 = f.p - Vector2(w * 0.5, 40.0 + f.t * 90.0)
		p.x = clampf(p.x, 10.0, size.x - w - 10.0)
		draw_string_outline(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, 12, Color(0.15, 0.07, 0.04, a))
		draw_string(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(f.c, a))

func _seat(i: int) -> void:
	var s: Dictionary = game.seats[i]
	var r := seat_radius()
	var c := seat_at(i)
	if s.is_empty():
		draw_circle(c, r * 0.8, Color(0.16, 0.08, 0.04, 0.22))
		return
	var e: float = _pop[i]
	var z := 1.0 + 0.25 * sin(e * PI) if BT.motion() else 1.0
	var ready: bool = s.state == RestaurantGame.READY
	var fresh: bool = ready and s.time <= game.fresh_time()
	if fresh:
		z *= 1.0 + 0.045 * sin(_time * 11.0)
		draw_circle(c, r * 1.22 * z, Color(1.0, 0.83, 0.3, 0.38))
	draw_circle(c + Vector2(0, 9), r * z, Color(0.12, 0.05, 0.02, 0.35))
	draw_circle(c, r * z, Color("fff8ea") if s.state != RestaurantGame.COOKING else Color("ffe3bd"))
	var ring := r * z - 7.0
	draw_arc(c, ring, 0, TAU, 64, Color("e6d3b3"), 12.0, true)
	var part := 1.0
	var col := Color("2c8a4b")
	match int(s.state):
		RestaurantGame.WAITING:
			part = 1.0 - s.time / float(game.cfg.patience)
			col = Color("2f7fb8") if part > 0.35 else Color("cf3b22")
		RestaurantGame.COOKING:
			part = s.time / game.cook_time(s.dish)
			col = Color("f07f1a")
		RestaurantGame.READY:
			col = Color("ffb800") if fresh else (Color("2c8a4b") if s.time <= float(game.cfg.cold) else Color("7d8a96"))
	draw_arc(c, ring, -PI * 0.5, -PI * 0.5 + TAU * clampf(part, 0.0, 1.0), 64, col, 12.0, true)
	var ds := r * 1.45 * z
	var tint := Color.WHITE
	if s.state == RestaurantGame.WAITING:
		tint = Color(1, 1, 1, 0.62)
	elif s.state == RestaurantGame.COOKING:
		tint = Color(1, 1, 1, 0.5 + 0.5 * part)
	draw_texture_rect(_art[s.dish], Rect2(c - Vector2.ONE * ds * 0.5, Vector2.ONE * ds), false, tint)
	if s.state != RestaurantGame.WAITING and BT.motion() and (fresh or s.state == RestaurantGame.COOKING):
		for j in 3:
			var q := fmod(_time * 0.7 + j * 0.33, 1.0)
			draw_circle(c + Vector2((j - 1) * r * 0.3 + sin(_time * 2.0 + j) * 6.0, -r * 0.3 - q * r * 0.7), 5.0 + q * 10.0, Color(1, 1, 1, 0.4 * (1.0 - q)))
