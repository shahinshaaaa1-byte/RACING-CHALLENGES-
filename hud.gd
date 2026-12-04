extends Control
# Race HUD and multi-touch controls, drawn in code.

signal pause_pressed

var race
var level := 1
var left := false
var right := false
var brake := false
var nitro_pressed := false
var fingers := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

# Button centres and radii for the current screen size.
func zones() -> Dictionary:
	var w = size.x
	var h = size.y
	return {
		"left": [Vector2(130, h - 130), 85.0],
		"right": [Vector2(325, h - 130), 85.0],
		"brake": [Vector2(w - 130, h - 125), 90.0],
		"nitro": [Vector2(w - 140, h - 330), 80.0],
		"pause": [Vector2(w - 70, 185), 40.0]}

func release_all() -> void:
	fingers.clear()
	_refresh()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		var p = make_input_local(event).position
		if event is InputEventScreenTouch and not event.pressed:
			fingers.erase(event.index)
		else:
			var found = ""
			var z = zones()
			for key in z:
				if p.distance_to(z[key][0]) <= z[key][1] * 1.15:
					found = key
			if found == "pause":
				if event is InputEventScreenTouch:
					release_all()
					pause_pressed.emit()
				return
			fingers[event.index] = found
		_refresh()

func _refresh() -> void:
	var v = fingers.values()
	left = v.has("left")
	right = v.has("right")
	brake = v.has("brake")
	nitro_pressed = v.has("nitro")

func _process(_delta: float) -> void:
	if not visible:
		return
	# keyboard, for testing on a computer
	if fingers.is_empty():
		left = Input.is_key_pressed(KEY_LEFT)
		right = Input.is_key_pressed(KEY_RIGHT)
		brake = Input.is_key_pressed(KEY_DOWN)
		nitro_pressed = Input.is_key_pressed(KEY_SPACE)
	queue_redraw()

func _text(at: Vector2, s: String, fs: int, col := Color.WHITE, centre := false) -> void:
	var font = get_theme_default_font()
	if centre:
		at.x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0
	draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.02, 0.07, 0.2))
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _circle(key: String, on: bool) -> Vector2:
	var z = zones()[key]
	draw_circle(z[0], z[1], Color(0.3, 0.6, 1.0, 0.65) if on else Color(0.03, 0.06, 0.14, 0.5))
	draw_arc(z[0], z[1], 0, TAU, 40, Color(1, 1, 1, 0.7), 5.0, true)
	return z[0]

func _draw() -> void:
	if race == null:
		return
	var w = size.x
	var navy = Color(0.03, 0.1, 0.27, 0.92)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(215, 0), Vector2(175, 135), Vector2(0, 135)]), navy)
	_text(Vector2(32, 40), "POS", 26, Color(0.25, 0.75, 1.0))
	_text(Vector2(30, 115), ["1st", "2nd", "3rd", "4th"][clampi(race.place - 1, 0, 3)], 70)

	_text(Vector2(w / 2, 45), "LEVEL %d" % level, 38, Color.WHITE, true)
	draw_rect(Rect2(w / 2 - 270, 62, 540, 36), navy)
	var done = clampf(race.player.dist / race.track.finish, 0.0, 1.0)
	draw_rect(Rect2(w / 2 - 262, 68, 485 * done, 24), Color(0.1, 0.95, 0.15))
	for i in 9:
		if i % 2 == 0:
			draw_rect(Rect2(w / 2 + 232 + (i % 3) * 8, 68 + (i / 3) * 8, 8, 8), Color.WHITE)

	draw_colored_polygon(PackedVector2Array([Vector2(w - 215, 0), Vector2(w, 0), Vector2(w, 135), Vector2(w - 180, 135)]), navy)
	draw_line(Vector2(w - 180, 135), Vector2(w, 135), Color(1.0, 0.35, 0.4), 8.0)
	_text(Vector2(w - 110, 40), "KM/H", 24)
	_text(Vector2(w - 100, 108), str(int(race.player.speed * 3.6)), 62, Color.WHITE, true)

	var p = _circle("pause", false)
	draw_rect(Rect2(p + Vector2(-14, -16), Vector2(9, 32)), Color.WHITE)
	draw_rect(Rect2(p + Vector2(5, -16), Vector2(9, 32)), Color.WHITE)
	p = _circle("left", left)
	draw_polyline(PackedVector2Array([p + Vector2(18, -35), p + Vector2(-20, 0), p + Vector2(18, 35)]), Color.WHITE, 14.0, true)
	p = _circle("right", right)
	draw_polyline(PackedVector2Array([p + Vector2(-18, -35), p + Vector2(20, 0), p + Vector2(-18, 35)]), Color.WHITE, 14.0, true)
	p = _circle("brake", brake)
	draw_rect(Rect2(p + Vector2(-35, -55), Vector2(70, 110)), Color(0.75, 0.78, 0.84, 0.9))
	for y in 4:
		for x in 3:
			draw_circle(p + Vector2(-20 + x * 20, -36 + y * 24), 6.0, Color(0.15, 0.17, 0.22))
	p = _circle("nitro", nitro_pressed)
	_text(p + Vector2(0, 14), "N2O", 40, Color(0.45, 0.9, 1.0), true)
	draw_arc(p, 68.0, -PI / 2, -PI / 2 + TAU * race.nitro, 40, Color(0.2, 0.85, 1.0), 9.0, true)

	var mid = Vector2(w / 2, size.y * 0.35)
	if race.countdown > 0.0:
		_text(mid, str(int(ceil(minf(race.countdown, 3.0)))), 130, Color(1.0, 0.85, 0.1), true)
	elif race.countdown > -1.0 and race.clock < 1.0:
		_text(mid, "GO!", 130, Color(0.2, 1.0, 0.3), true)
	elif race.message_time > 0.0:
		_text(mid, race.message, 56, Color(1.0, 0.85, 0.1), true)
