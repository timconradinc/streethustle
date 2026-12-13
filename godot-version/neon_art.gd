class_name NeonArt
extends Control
## Glowing neon line drawings in the game's green terminal style:
## one picture per neighbourhood (scene 0..7) and an animated cop (scene COP).

const COP := 100
const GREEN := Color("33ff66")
const AMBER := Color("ffcc33")
const RED := Color("ff5f5f")
const CYAN := Color("5fe6ff")

var scene := 0
var intensity := 1.0
var align_right := false
var pin_bottom := false

var _a := 1.0   # current brightness (intensity x flicker)
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	_t = Time.get_ticks_msec() / 1000.0
	var w := 400.0
	var h := 240.0
	if scene == COP:
		w = 300.0
		h = 360.0
	var s := minf(size.x / w, size.y / h)
	if s <= 0.0:
		return
	var ox := (size.x - w * s) * 0.5
	if align_right:
		ox = size.x - w * s - 6.0
	var oy := size.y - h * s
	if scene == COP and not pin_bottom:
		oy = (size.y - h * s) * 0.5
	draw_set_transform(Vector2(ox, oy), 0.0, Vector2(s, s))
	var flick := 1.0
	if scene == COP and fmod(_t, 3.7) < 0.10:
		flick = 0.4
	_a = intensity * flick
	match scene:
		0: _docks()
		1: _strip()
		2: _park()
		3: _downtown()
		4: _pier()
		5: _southside()
		6: _eastgate()
		7: _island()
		COP: _cop()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------ helpers

func _v(c: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, c.size() - 1, 2):
		p.append(Vector2(float(c[i]), float(c[i + 1])))
	return p


func _glow(p: PackedVector2Array, col: Color, w: float = 2.0, closed: bool = false, lit: float = 1.0) -> void:
	if p.size() < 2:
		return
	if closed:
		p.append(p[0])
	var a := _a * lit
	draw_polyline(p, Color(col, 0.08 * a), w * 5.0, true)
	draw_polyline(p, Color(col, 0.22 * a), w * 2.4, true)
	draw_polyline(p, Color(col.lightened(0.35), 0.95 * a), w, true)


func _line(c: Array, col: Color = GREEN, w: float = 2.0, closed: bool = false, lit: float = 1.0) -> void:
	_glow(_v(c), col, w, closed, lit)


func _rect(x: float, y: float, rw: float, rh: float, col: Color = GREEN, w: float = 2.0) -> void:
	_line([x, y, x + rw, y, x + rw, y + rh, x, y + rh], col, w, true)


func _circle(cx: float, cy: float, r: float, col: Color = GREEN, w: float = 2.0, a0: float = 0.0, a1: float = TAU, lit: float = 1.0) -> void:
	var p := PackedVector2Array()
	var n := 36
	for i in n + 1:
		var ang := a0 + (a1 - a0) * float(i) / n
		p.append(Vector2(cx + cos(ang) * r, cy + sin(ang) * r))
	_glow(p, col, w, false, lit)


func _dot(x: float, y: float, r: float, col: Color = GREEN, lit: float = 1.0) -> void:
	var a := _a * lit
	draw_circle(Vector2(x, y), r * 2.6, Color(col, 0.12 * a))
	draw_circle(Vector2(x, y), r, Color(col.lightened(0.3), 0.95 * a))


func _text(s: String, x: float, y: float, fs: int, col: Color, lit: float = 1.0) -> void:
	var f := get_theme_default_font()
	if f == null:
		f = ThemeDB.fallback_font
	var a := _a * lit
	draw_string_outline(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(col, 0.18 * a))
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.lightened(0.3), a))


func _wave(y: float, amp: float, speed: float, col: Color = GREEN, x0: float = 0.0, x1: float = 400.0) -> void:
	var p := PackedVector2Array()
	var x := x0
	while x <= x1:
		p.append(Vector2(x, y + sin(x * 0.08 + _t * speed) * amp))
		x += 8.0
	_glow(p, col, 1.5, false, 0.7)


func _star(cx: float, cy: float, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		var ang := -PI / 2.0 + i * PI / 5.0
		p.append(Vector2(cx + cos(ang) * rr, cy + sin(ang) * rr))
	_glow(p, col, 1.5, true)


func _blink(period: float, on_part: float = 0.5, phase: float = 0.0) -> float:
	return 1.0 if fmod(_t + phase, period) < period * on_part else 0.15


func _stars() -> void:
	var pts := [[30, 20], [90, 35], [150, 15], [210, 40], [270, 22], [380, 30], [120, 55], [320, 60]]
	for i in pts.size():
		_dot(pts[i][0], pts[i][1], 1.2, GREEN, 0.5 + 0.5 * sin(_t * 2.0 + i))


# ------------------------------------------------------------ neighbourhoods

func _docks() -> void:
	_stars()
	_circle(345, 40, 16, AMBER, 2.0)
	_wave(214, 2.5, 1.5)
	_wave(228, 2.0, -1.2)
	_line([0, 200, 250, 200])
	for x in range(10, 250, 40):
		_line([x, 200, x, 222], GREEN, 1.5)
	# crane
	_line([60, 200, 60, 62])
	_line([80, 200, 80, 62])
	var zig: Array = []
	for k in 7:
		zig.append_array([60 if k % 2 == 0 else 80, 200 - k * 23])
	_line(zig, GREEN, 1.2)
	_line([30, 62, 210, 62])
	_line([30, 62, 70, 38, 210, 62], GREEN, 1.5)
	var sway := sin(_t * 0.8) * 4.0
	_line([185, 62, 185 + sway, 112], GREEN, 1.0)
	_rect(170 + sway, 112, 32, 18, AMBER, 1.8)
	_dot(70, 36, 2.2, RED, _blink(1.2))
	# containers
	_rect(105, 170, 52, 30, AMBER)
	_rect(160, 170, 52, 30, GREEN)
	_rect(130, 140, 52, 30, GREEN)
	for box in [[105, 170], [160, 170], [130, 140]]:
		for k in 4:
			var x: float = box[0] + 10 + k * 11
			_line([x, box[1] + 4, x, box[1] + 26], GREEN, 0.8, false, 0.5)
	# boat
	var bob := sin(_t * 1.3) * 1.5
	_line([262, 205 + bob, 385, 205 + bob, 372, 222 + bob, 274, 222 + bob], GREEN, 2.0, true)
	_rect(300, 186 + bob, 40, 19, GREEN, 1.6)
	_line([350, 205 + bob, 350, 160 + bob], GREEN, 1.4)
	_dot(350, 158 + bob, 2.0, AMBER, _blink(2.0, 0.6))


func _strip() -> void:
	_line([0, 210, 400, 210])
	var b := [[10, 90, 80, 120], [95, 60, 70, 150], [170, 110, 60, 100], [235, 70, 90, 140], [330, 100, 65, 110]]
	for r in b:
		_rect(r[0], r[1], r[2], r[3], GREEN, 1.6)
	_text("BAR", 24, 128, 26, RED, _blink(1.6, 0.8))
	# cocktail glass
	_line([110, 88, 150, 88, 130, 112], CYAN, 2.0, true)
	_line([130, 112, 130, 134, 118, 134, 142, 134], CYAN, 2.0)
	_dot(124, 94, 3.0, GREEN)
	_text("HOTEL", 244, 102, 24, AMBER)
	_text("OPEN", 338, 132, 18, RED, _blink(0.8, 0.6))
	_text("24H", 342, 152, 18, AMBER)
	# chasing marquee lights
	var lit := int(_t * 8.0) % 8
	for i in 8:
		_dot(244 + i * 10, 116, 2.0, AMBER, 1.0 if (i % 4) == (lit % 4) else 0.2)
	# lamp post
	_line([180, 210, 180, 150, 196, 150], GREEN, 1.6)
	_dot(196, 154, 3.0, AMBER)
	for i in 3:
		_rect(20 + i * 22, 150, 12, 16, GREEN, 1.0)


func _park() -> void:
	_stars()
	_circle(60, 40, 14, AMBER, 2.0)
	_wave(216, 2.5, 1.0)
	_wave(229, 2.0, -0.9)
	_line([0, 200, 400, 200])
	for x in [50, 125, 335]:
		var r := 26.0 if x != 125 else 32.0
		_line([x, 200, x, 160], GREEN, 2.2)
		_circle(x, 140 - (r - 26.0), r, GREEN, 2.0)
		_line([x, 168, x - 10, 155], GREEN, 1.2)
	# bench
	_line([190, 182, 252, 182], AMBER, 2.0)
	_line([190, 170, 252, 170], AMBER, 2.0)
	_line([196, 182, 196, 198, 246, 182, 246, 198], AMBER, 1.5)
	# lamp
	_line([285, 200, 285, 130], GREEN, 1.8)
	_circle(285, 124, 7, AMBER, 1.8)
	_dot(285, 124, 3.0, AMBER, 0.8 + 0.2 * sin(_t * 3.0))
	# fireflies
	for i in 5:
		_dot(150 + i * 35 + sin(_t + i) * 10, 120 + cos(_t * 1.3 + i * 2.0) * 12, 1.3, AMBER, 0.5 + 0.5 * sin(_t * 3.0 + i))


func _downtown() -> void:
	_line([0, 210, 400, 210])
	var b := [[20, 80, 60, 130], [90, 30, 55, 180], [155, 60, 70, 150], [235, 15, 50, 195], [295, 70, 90, 140]]
	for k in b.size():
		var r: Array = b[k]
		_rect(r[0], r[1], r[2], r[3], GREEN, 1.6)
		var cols := int(r[2] / 14)
		var rows := int(r[3] / 18)
		for i in cols:
			for j in rows:
				if (i * 73 + j * 151 + k * 37) % 7 < 3:
					var on := 1.0 if (i * 13 + j * 7 + k + int(_t * 0.5)) % 11 != 0 else 0.15
					var wx: float = r[0] + 6 + i * 14
					var wy: float = r[1] + 8 + j * 18
					_line([wx, wy, wx + 5, wy, wx + 5, wy + 7, wx, wy + 7], AMBER if (i + j + k) % 5 == 0 else GREEN, 0.8, true, on)
	_line([260, 15, 260, -2], GREEN, 1.5)
	_dot(260, -3, 2.5, RED, _blink(1.0, 0.4))
	# moving car
	var x := fmod(_t * 50.0, 480.0) - 40.0
	_line([x, 205, x + 34, 205, x + 34, 197, x + 26, 190, x + 10, 190, x + 4, 197, x, 197], CYAN, 1.6, true)
	_dot(x + 34, 200, 2.0, AMBER)


func _pier() -> void:
	_wave(214, 2.5, 1.4)
	_wave(228, 2.0, -1.0)
	_line([0, 192, 400, 192])
	for x in range(10, 400, 40):
		_line([x, 192, x, 212], GREEN, 1.4)
	# ferris wheel
	var cx := 110.0
	var cy := 105.0
	var r := 72.0
	_line([cx, cy, cx - 42, 192, cx + 42, 192, cx, cy], GREEN, 1.6)
	_circle(cx, cy, r, GREEN, 2.0)
	var rot := _t * 0.35
	for i in 8:
		var ang := rot + i * TAU / 8.0
		var px := cx + cos(ang) * r
		var py := cy + sin(ang) * r
		_line([cx, cy, px, py], GREEN, 0.9, false, 0.6)
		_circle(px, py + 6, 5, AMBER if i % 2 == 0 else RED, 1.4)
	_dot(cx, cy, 3.0, AMBER)
	# roller coaster
	var track := [200, 192, 228, 120, 258, 168, 290, 96, 322, 158, 352, 126, 392, 192]
	_line(track, CYAN, 2.0)
	for k in range(2, track.size() - 2, 2):
		_line([track[k], track[k + 1] + 4, track[k], 192], GREEN, 0.9, false, 0.6)
	_text("ARCADE", 236, 64, 24, AMBER, _blink(1.4, 0.75))


func _southside() -> void:
	_line([0, 210, 400, 210])
	for i in 5:
		var x := 8.0 + i * 78.0
		_rect(x, 122, 70, 88, GREEN, 1.6)
		_line([x - 4, 122, x + 35, 94, x + 74, 122], GREEN, 1.6)
		_rect(x + 28, 178, 14, 32, GREEN, 1.2)
		_rect(x + 8, 136, 14, 14, AMBER if (i + int(_t * 0.3)) % 3 == 0 else GREEN, 1.0)
		_rect(x + 48, 136, 14, 14, GREEN, 1.0)
	# pawn sign
	_rect(146, 52, 138, 28, AMBER, 1.6)
	_text("PAWN & GUNS", 154, 73, 18, RED, _blink(2.2, 0.85))
	for k in 3:
		_line([168 + k * 14, 80, 168 + k * 14, 92], AMBER, 1.0)
	_dot(168, 96, 4.0, AMBER)
	_dot(182, 96, 4.0, AMBER)
	_dot(196, 96, 4.0, AMBER)
	# fire escape zigzag
	_line([300, 130, 330, 150, 300, 170, 330, 190], GREEN, 1.0, false, 0.7)
	_circle(40, 40, 12, AMBER, 1.8)


func _eastgate() -> void:
	_stars()
	_line([0, 210, 400, 210])
	# elevated rail and train
	_line([0, 150, 400, 150], GREEN, 1.8)
	for x in range(20, 400, 60):
		_line([x, 150, x, 210], GREEN, 1.0, false, 0.6)
	var tx := fmod(_t * 70.0, 600.0) - 160.0
	for c in 3:
		var x := tx + c * 48.0
		_rect(x, 128, 44, 20, CYAN, 1.5)
		_rect(x + 6, 132, 10, 7, AMBER, 0.8)
		_rect(x + 26, 132, 10, 7, AMBER, 0.8)
	# gate
	_rect(140, 80, 24, 130, GREEN, 2.0)
	_rect(256, 80, 24, 130, GREEN, 2.0)
	_circle(210, 92, 58, AMBER, 2.2, PI, TAU)
	_line([140, 92, 280, 92], AMBER, 2.0)
	_text("EAST GATE", 162, 86, 16, GREEN)
	_rect(10, 120, 60, 90, GREEN, 1.4)
	_rect(320, 100, 70, 110, GREEN, 1.4)


func _island() -> void:
	_stars()
	_circle(70, 45, 14, AMBER, 1.8)
	_wave(205, 2.0, 1.2)
	_wave(218, 2.5, -1.0)
	_wave(230, 2.0, 1.6)
	_line([140, 202, 180, 182, 230, 172, 290, 176, 340, 190, 370, 202], GREEN, 2.0)
	# lighthouse
	_line([232, 174, 241, 92, 259, 92, 268, 174], GREEN, 2.0)
	_line([236, 140, 264, 140], RED, 1.6)
	_line([239, 115, 261, 115], RED, 1.6)
	_rect(238, 76, 24, 16, AMBER, 1.6)
	_line([234, 76, 250, 62, 266, 76], GREEN, 1.6)
	_dot(250, 84, 3.5, AMBER)
	# rotating beam
	var ang := _t * 1.6
	var reach := cos(ang) * 170.0
	var spread := 6.0 + absf(sin(ang)) * 10.0
	var beam := PackedVector2Array([Vector2(250, 84), Vector2(250 + reach, 84 - spread), Vector2(250 + reach, 84 + spread)])
	draw_colored_polygon(beam, Color(AMBER, 0.13 * _a))
	# rocks and a small boat
	_line([20, 205, 40, 188, 62, 192, 80, 205], GREEN, 1.6)
	var bx := 60.0 + sin(_t * 0.3) * 30.0
	_line([bx, 178, bx + 30, 178, bx + 25, 186, bx + 5, 186], CYAN, 1.4, true)
	_line([bx + 15, 178, bx + 15, 162, bx + 26, 176], CYAN, 1.2)


# ------------------------------------------------------------ cop

func _cop() -> void:
	# HALT! sign
	_text("HALT!", 178, 34, 34, RED, _blink(0.9, 0.65))
	# cap
	_line([108, 84, 116, 48, 184, 48, 192, 84], GREEN, 2.4)
	_line([98, 86, 202, 86], GREEN, 3.0)
	_star(150, 66, 9, AMBER)
	# head
	_circle(150, 116, 36, GREEN, 2.4, -0.15, PI + 0.15)
	_line([114, 112, 114, 96], GREEN, 2.0)
	_line([186, 112, 186, 96], GREEN, 2.0)
	_line([124, 98, 144, 106], GREEN, 2.2)
	_line([176, 98, 156, 106], GREEN, 2.2)
	_dot(136, 112, 3.2, GREEN)
	_dot(164, 112, 3.2, GREEN)
	_line([128, 132, 140, 126, 150, 131, 160, 126, 172, 132], AMBER, 2.4)
	_circle(150, 141, 6, RED, 2.0)
	# body
	_line([112, 156, 188, 156, 198, 252, 102, 252], GREEN, 2.4, true)
	_line([135, 156, 150, 174, 165, 156], GREEN, 1.8)
	for y in [190, 210, 230]:
		_dot(150, y, 2.4, AMBER)
	_star(126, 182, 9, AMBER)
	_line([102, 252, 198, 252], AMBER, 3.0)
	_rect(142, 246, 16, 12, AMBER, 1.6)
	# legs and shoes
	_line([104, 256, 108, 330, 144, 330, 150, 284, 156, 330, 192, 330, 196, 256], GREEN, 2.4)
	_line([98, 340, 106, 330, 146, 330, 146, 340], GREEN, 2.2, true)
	_line([154, 340, 154, 330, 194, 330, 202, 340], GREEN, 2.2, true)
	# left arm on hip
	_line([112, 160, 78, 208, 104, 240], GREEN, 2.4)
	# right arm with nightstick: neon frames, one lit at a time
	var frames := [-2.2, -1.55, -0.9]
	var seq := [0, 1, 2, 1]
	var lit: int = seq[int(_t * 6.0) % 4]
	var shoulder := Vector2(188, 160)
	var elbow := Vector2(236, 146)
	_line([shoulder.x, shoulder.y, elbow.x, elbow.y], GREEN, 2.4)
	for k in frames.size():
		var on := 1.0 if k == lit else 0.07
		var ang: float = frames[k]
		var hand := elbow + Vector2(cos(ang), sin(ang)) * 46.0
		_glow(PackedVector2Array([elbow, hand]), GREEN, 2.4, false, on)
		var sa := ang - 0.55
		var tip := hand + Vector2(cos(sa), sin(sa)) * 78.0
		var butt := hand - Vector2(cos(sa), sin(sa)) * 14.0
		_glow(PackedVector2Array([butt, tip]), AMBER, 4.0, false, on)
		_dot(hand.x, hand.y, 5.0, GREEN, on)
		if k == lit:
			# motion marks
			var perp := Vector2(-sin(sa), cos(sa))
			for m in 3:
				var base := tip - Vector2(cos(sa), sin(sa)) * (m * 12.0) + perp * 10.0
				_glow(PackedVector2Array([base, base + perp * 9.0]), RED, 1.4, false, 0.8)
