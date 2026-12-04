extends Node3D
# One race: arcade driving physics, opponents, camera and results.

signal done(place: int, time: float)

const Track = preload("res://track.gd")
const Car = preload("res://car.gd")
const Scenery = preload("res://scenery.gd")

const TOP := 62.0
const NITRO_TOP := 80.0
const GRAVITY := 25.0

var track
var scenery
var camera: Camera3D
var player
var rivals: Array = []
var hud = null
var running := false
var paused := false
var countdown := 3.5
var clock := 0.0
var nitro := 1.0
var boosting := false
var place := 4
var message := ""
var message_time := 0.0
var finish_order := 0
var autopilot := false

func _ready() -> void:
	track = Track.new()
	track.build()
	track.make_meshes(self)
	scenery = Scenery.new()
	add_child(scenery)
	scenery.setup(track)
	player = _add_car(Color(0.05, 0.28, 1.0), 14.0, 0.0, TOP)
	rivals = [
		_add_car(Color(0.05, 0.75, 0.15), 28.0, -4.0, 55.0),
		_add_car(Color(0.9, 0.05, 0.05), 40.0, 4.0, 57.0),
		_add_car(Color(1.0, 0.72, 0.02), 55.0, 0.0, 59.0)]
	camera = Camera3D.new()
	camera.fov = 68.0
	add_child(camera)
	camera.make_current()
	_update_camera(1.0)
	scenery.follow(player.transform)

func _add_car(col: Color, d: float, x: float, top: float):
	var c = Car.new()
	add_child(c)
	c.setup(col)
	c.dist = d
	c.lat = x
	c.base_speed = top
	c.transform = track.frame(d, x)
	return c

func apply_quality(q: int) -> void:
	camera.far = [500.0, 800.0, 1300.0][q]
	var n = scenery.city.instance_count
	scenery.city.visible_instance_count = int(n * [0.45, 0.75, 1.0][q])

func say(text: String) -> void:
	message = text
	message_time = 1.2

func _process(delta: float) -> void:
	if paused:
		return
	delta = minf(delta, 0.066)
	if running:
		if countdown > 0.0:
			countdown -= delta
		else:
			var steps = 2
			for i in steps:
				_step(delta / steps)
	message_time -= delta
	for c in [player] + rivals:
		c.transform = track.frame(c.dist, c.lat, c.height)
		c.effects(delta, c == player and boosting, c == player and hud != null and hud.brake)
	_update_camera(delta)
	scenery.follow(player.transform)

func _step(delta: float) -> void:
	var steer := 0.0
	var brake := false
	var want_nitro := false
	if hud != null:
		steer = float(hud.right) - float(hud.left)
		brake = hud.brake
		want_nitro = hud.nitro_pressed
	if autopilot:
		steer = clampf(-player.lat, -1.0, 1.0)
		want_nitro = true
	if player.finished:
		steer = clampf(-player.lat * 0.3, -1.0, 1.0)
		want_nitro = false
		brake = true
	else:
		clock += delta

	boosting = want_nitro and nitro > 0.02 and not brake
	if boosting:
		nitro = maxf(0.0, nitro - delta * 0.35)
	else:
		nitro = minf(1.0, nitro + delta * 0.07)
	var target = NITRO_TOP if boosting else TOP
	if brake:
		player.speed = maxf(18.0 if not player.finished else 0.0, player.speed - 40.0 * delta)
	else:
		player.speed = move_toward(player.speed, target, (30.0 if boosting else 18.0) * delta)
	var i = track.index(player.dist)
	if track.looping[i] == 1:
		# loop assist: keeps the car centred and fast enough
		player.speed = maxf(player.speed, 38.0)
		player.lat = move_toward(player.lat, 0.0, 2.5 * delta)
	else:
		player.speed = maxf(0.0, player.speed - track.fwds[i].y * 6.0 * delta)
		player.lat += track.turns[i] * player.speed * player.speed * 0.05 * delta
	player.lat += steer * 11.0 * clampf(player.speed / 25.0, 0.0, 1.0) * delta
	if absf(player.lat) > 5.7:
		player.lat = clampf(player.lat, -5.7, 5.7)
		player.speed *= 1.0 - 0.35 * delta
	_move(player, delta, true)

	for r in rivals:
		var rubber = clampf((player.dist - r.dist) * 0.03, -6.0, 5.0)
		r.speed = move_toward(r.speed, r.base_speed + rubber, 15.0 * delta)
		var lane = (rivals.find(r) - 1) * 4.0
		for o in track.obstacles:
			if o.x > r.dist and o.x - r.dist < 45.0 and absf(o.y - lane) < 3.0:
				lane = o.y + (3.8 if o.y < 0.5 else -3.8)
		r.lat = move_toward(r.lat, clampf(lane, -5.5, 5.5), 6.0 * delta)
		_move(r, delta, false)
		var dd = r.dist - player.dist
		var dx = r.lat - player.lat
		if absf(dd) < 4.3 and absf(dx) < 2.3 and absf(r.height - player.height) < 1.2:
			var push = 1.0 if dx >= 0.0 else -1.0
			r.lat = clampf(r.lat + push * 5.0 * delta, -5.7, 5.7)
			player.lat = clampf(player.lat - push * 5.0 * delta, -5.7, 5.7)
			if dd > 0.0:
				player.speed = minf(player.speed, maxf(25.0, r.speed - 2.0))

	place = 1
	for r in rivals:
		if r.finished or (not player.finished and r.dist > player.dist):
			place += 1
	for c in [player] + rivals:
		if not c.finished and c.dist >= track.finish:
			c.finished = true
			finish_order += 1
			if c == player:
				place = finish_order
				say("FINISH!")
				get_tree().create_timer(2.0).timeout.connect(_report)
	if player.finished:
		place = _player_place

var _player_place := 4

func _report() -> void:
	running = false
	done.emit(_player_place, clock)

func _move(c, delta: float, is_player: bool) -> void:
	var before = c.dist
	c.dist = minf(c.dist + c.speed * delta, track.length - 5.0)
	if is_player and not c.finished and c.dist >= track.finish:
		_player_place = finish_order + 1
	for r in track.ramps:
		if before < r and c.dist >= r and c.height <= 0.1:
			c.height = 1.5
			c.vy = c.speed * (0.18 if is_player else 0.22)
			if is_player:
				say("JUMP!")
	if c.height > 0.0 or c.vy > 0.0:
		c.vy -= GRAVITY * delta
		c.height += c.vy * delta
		if c.height <= 0.0 and not track.in_gap(c.dist):
			c.height = 0.0
			c.vy = 0.0
	if track.in_gap(c.dist) and c.height <= 0.0:
		for g in track.gaps:
			if c.dist > g.x and c.dist < g.y:
				c.dist = g.y + 4.0
		c.height = 0.0
		c.vy = 0.0
		c.lat = 0.0
		c.speed = 22.0
		if is_player:
			say("BACK ON TRACK")
	if is_player and c.height < 1.0:
		for k in track.obstacles.size():
			var o = track.obstacles[k]
			if not c.hit.has(k) and before < o.x + 1.0 and c.dist > o.x - 2.0 and absf(c.lat - o.y) < 2.4:
				c.hit[k] = true
				c.speed *= 0.45
				say("OUCH!")

func _update_camera(_delta: float) -> void:
	var f = track.frame(player.dist, player.lat * 0.75, player.height * 0.5)
	var b = f.basis
	camera.position = f.origin + b.z * (9.5 if boosting else 8.5) + b.y * 4.0
	camera.look_at(f.origin - b.z * 8.0 + b.y * 1.2, b.y)
	camera.fov = lerpf(camera.fov, 78.0 if boosting else 68.0, 0.1)
