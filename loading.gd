extends Control
# Animated loading screen.

var progress := 0.0
var shown := 0.0
var t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	t += delta
	shown = move_toward(shown, progress, delta * 0.45)
	queue_redraw()

func _centre(y: float, s: String, fs: int, col: Color) -> void:
	var font = get_theme_default_font()
	var x = (size.x - font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) / 2.0
	draw_string_outline(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color(0.0, 0.02, 0.1))
	draw_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _draw() -> void:
	var w = size.x
	var h = size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.08, 0.22))
	for i in 28:  # speed lines
		var y = fmod(i * 97.0, h)
		var x = w - fmod(t * (500.0 + i * 37.0) + i * 211.0, w + 300.0)
		draw_line(Vector2(x, y), Vector2(x + 90 + i * 4, y), Color(0.3, 0.65, 1.0, 0.35), 3.0)
	_centre(h * 0.2, "RACING", 88, Color.WHITE)
	_centre(h * 0.34, "CHALLENGE", 96, Color(1.0, 0.78, 0.08))
	var c = Vector2(w / 2 + sin(t * 2.0) * 14.0, h * 0.64 + sin(t * 23.0) * 1.5)
	draw_line(c + Vector2(-420, 52), c + Vector2(420, 52), Color(0.55, 0.6, 0.75), 4.0)
	_shape(c, [-210, 20, -200, -20, -130, -32, -60, -72, 45, -72, 110, -30, 205, -8, 215, 25, 200, 35, -200, 35], Color(0.08, 0.32, 1.0))
	_shape(c, [-100, -34, -52, -62, -8, -62, -8, -34], Color(0.1, 0.15, 0.28))
	_shape(c, [4, -62, 40, -62, 85, -34, 4, -34], Color(0.1, 0.15, 0.28))
	draw_rect(Rect2(c + Vector2(-195, -2), Vector2(390, 8)), Color.WHITE)
	draw_rect(Rect2(c + Vector2(-208, -16), Vector2(22, 14)), Color(1.0, 0.15, 0.1))
	for k in 3:  # exhaust flame
		var l = 60.0 + 25.0 * sin(t * 30.0 + k * 2.0)
		draw_line(c + Vector2(-208, 18 + k * 5), c + Vector2(-208 - l, 18 + k * 5), Color(0.3, 0.8, 1.0, 0.8), 4.0)
	for x in [-130.0, 130.0]:
		var p = c + Vector2(x, 28)
		draw_circle(p, 38, Color(0.03, 0.03, 0.05))
		draw_circle(p, 20, Color(0.7, 0.74, 0.82))
		for k in 5:
			var a = t * 14.0 + TAU * k / 5.0
			draw_line(p, p + Vector2(cos(a), sin(a)) * 20.0, Color(0.2, 0.22, 0.3), 4.0)
	var bar = Rect2(w / 2 - 300, h * 0.84, 600, 26)
	draw_rect(bar, Color(0.0, 0.02, 0.08))
	draw_rect(Rect2(bar.position + Vector2(4, 4), Vector2(592 * shown, 18)), Color(0.1, 0.95, 0.2))
	_centre(h * 0.95, "LOADING %d%%" % int(shown * 100), 26, Color.WHITE)

func _shape(c: Vector2, xy: Array, col: Color) -> void:
	var pts = PackedVector2Array()
	for i in range(0, xy.size(), 2):
		pts.append(c + Vector2(xy[i], xy[i + 1]))
	draw_colored_polygon(pts, col)
