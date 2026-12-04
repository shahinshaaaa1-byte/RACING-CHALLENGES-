extends RefCounted
# The race track: a 3D path sampled every STEP metres, with loops, hills, jumps and obstacles.

const Kit = preload("res://meshkit.gd")
const STEP := 2.0
const HALF := 7.0

var points := PackedVector3Array()
var fwds := PackedVector3Array()
var ups := PackedVector3Array()
var turns := PackedFloat32Array()   # radians per metre
var looping := PackedByteArray()
var length := 0.0
var finish := 0.0
var ramps: Array = []      # distance of each ramp's take-off edge
var gaps: Array = []       # Vector2(start, end)
var obstacles: Array = []  # Vector2(distance, lateral)

# Level 1 layout: [type, metres, turn degrees, value]
const LEVEL := [
	["road", 300, 0, 0], ["loop", 180, 0, 20], ["road", 250, 0, 0],
	["road", 300, 50, 0], ["hill", 300, 0, 10], ["road", 150, 0, 0],
	["jump", 200, 0, 0], ["road", 300, -70, 0], ["hill", 250, -20, 8],
	["road", 200, 0, 0], ["loop", 200, 0, -20], ["road", 300, 0, 0],
	["road", 300, -50, 0], ["jump", 200, 0, 0], ["hill", 350, 40, 12],
	["road", 300, 50, 0], ["road", 400, 0, 0]]

func build() -> void:
	var pos = Vector3(0, 55, 0)
	var yaw := 0.0
	var start := 0.0
	for seg in LEVEL:
		var n = int(seg[1] / STEP)
		for i in n:
			var t = (i + 0.5) / n
			var pitch := 0.0
			var side := 0.0
			var turn = deg_to_rad(seg[2]) * (1.0 - cos(TAU * t)) / seg[1]
			if seg[0] == "hill":
				pitch = deg_to_rad(seg[3]) * sin(TAU * t)
			elif seg[0] == "loop":
				pitch = TAU * lerpf(t, smoothstep(0.0, 1.0, t), 0.5)
				side = seg[3] * 6.0 * t * (1.0 - t) / seg[1]  # sideways shift so the loop misses itself
			yaw += turn * STEP
			var right = Vector3(cos(yaw), 0, -sin(yaw))
			var fwd = Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
			points.append(pos)
			fwds.append((fwd + right * side).normalized())
			ups.append(right.cross(fwd).normalized())
			turns.append(turn)
			looping.append(1 if seg[0] == "loop" else 0)
			pos += (fwd + right * side) * STEP
		if seg[0] == "jump":
			ramps.append(start + 90.0)
			gaps.append(Vector2(start + 92.0, start + 108.0))
		elif seg[0] == "road" and start > 200.0:
			var k = obstacles.size()
			obstacles.append(Vector2(start + seg[1] * 0.4, [-4.0, 3.5, 0.0][k % 3]))
			obstacles.append(Vector2(start + seg[1] * 0.75, [4.0, -2.0, -4.5][k % 3]))
		start += seg[1]
	length = (points.size() - 1) * STEP
	finish = length - 150.0

func index(d: float) -> int:
	return clampi(int(d / STEP), 0, points.size() - 2)

# Position and orientation at distance d, offset sideways by lat and upwards by h.
func frame(d: float, lat := 0.0, h := 0.0) -> Transform3D:
	var i = index(d)
	var t = clampf(d / STEP - i, 0.0, 1.0)
	var fwd = fwds[i].lerp(fwds[i + 1], t).normalized()
	var up = ups[i].lerp(ups[i + 1], t).normalized()
	var right = fwd.cross(up).normalized()
	up = right.cross(fwd).normalized()
	var pos = points[i].lerp(points[i + 1], t) + right * lat + up * h
	return Transform3D(Basis(right, up, -fwd), pos)

func in_gap(d: float) -> bool:
	for g in gaps:
		if d > g.x and d < g.y:
			return true
	return false

func make_meshes(parent: Node3D) -> void:
	var mat = Kit.material(false, 0.55)
	var glow = Kit.material(true)
	var chunk := 40
	for first in range(0, points.size() - 1, chunk):
		var st = Kit.begin()
		var paint = Kit.begin()
		for i in range(first, mini(first + chunk, points.size() - 1)):
			if in_gap((i + 0.5) * STEP):
				continue
			var a = frame(i * STEP)
			var b = frame((i + 1) * STEP)
			var road = Color(0.24, 0.25, 0.29) if i % 2 == 0 else Color(0.23, 0.24, 0.28)
			_strip(st, a, b, -HALF, 0, HALF, 0, road)
			_strip(st, a, b, -HALF, -1.2, HALF, -1.2, Color(0.35, 0.45, 0.65))
			var kerb = Color(0.9, 0.08, 0.08) if (i / 3) % 2 == 0 else Color.WHITE
			for s in [-1.0, 1.0]:
				_strip(st, a, b, s * HALF, -1.2, s * HALF, 1.1, kerb)
				_strip(st, a, b, s * HALF, 1.1, s * (HALF + 0.5), 1.1, kerb)
				_strip(paint, a, b, s * 6.4, 0.03, s * 6.15, 0.03, Color.WHITE)
				if i % 5 < 2:
					_strip(paint, a, b, s * 2.4, 0.03, s * 2.2, 0.03, Color.WHITE)
				if looping[i] == 1:  # black and yellow rim around loops
					var rim = Color(1.0, 0.75, 0.05) if (i / 3) % 2 == 0 else Color(0.08, 0.08, 0.1)
					_strip(paint, a, b, s * (HALF + 0.5), 1.1, s * (HALF + 2.6), -0.6, rim)
					_strip(paint, a, b, s * (HALF + 2.6), -0.6, s * HALF, -1.2, rim)
		Kit.instance(st, mat, parent)
		Kit.instance(paint, glow, parent)
	var extra = Kit.begin()
	for r in ramps:  # yellow striped ramps
		for k in 6:
			var a = frame(r - 12.0 + k * 2.0)
			var b = frame(r - 10.0 + k * 2.0)
			var col = Color(1.0, 0.75, 0.05) if k % 2 == 0 else Color(0.1, 0.1, 0.12)
			var h0 = 0.05 + k * 0.25
			Kit.quad(extra, a * Vector3(-HALF, h0, 0), a * Vector3(HALF, h0, 0), b * Vector3(HALF, h0 + 0.25, 0), b * Vector3(-HALF, h0 + 0.25, 0), col)
	for o in obstacles:
		var f = frame(o.x, o.y)
		for k in 4:
			var col = Color(1.0, 0.45, 0.0) if k % 2 == 0 else Color.WHITE
			var x = -1.5 + k * 0.75
			Kit.quad(extra, f * Vector3(x, 0, 0), f * Vector3(x + 0.75, 0, 0), f * Vector3(x + 0.75, 1.4, 0), f * Vector3(x, 1.4, 0), col)
	for k in 14:  # chequered finish line and arch
		for row in 2:
			var col = Color.WHITE if (k + row) % 2 == 0 else Color.BLACK
			var a = frame(finish + row)
			var b = frame(finish + row + 1)
			_strip(extra, a, b, -7.0 + k, 0.05, -6.0 + k, 0.05, col)
			var f = frame(finish)
			Kit.quad(extra, f * Vector3(-7.0 + k, 7.0 + row, 0), f * Vector3(-6.0 + k, 7.0 + row, 0), f * Vector3(-6.0 + k, 8.0 + row, 0), f * Vector3(-7.0 + k, 8.0 + row, 0), col)
	Kit.instance(extra, glow, parent)

func _strip(st: SurfaceTool, a: Transform3D, b: Transform3D, x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
	Kit.quad(st, a * Vector3(x0, y0, 0), a * Vector3(x1, y1, 0), b * Vector3(x1, y1, 0), b * Vector3(x0, y0, 0), col)
