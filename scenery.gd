extends Node3D
# City, sky, clouds, blimp and hot-air balloon.

const Kit = preload("res://meshkit.gd")

var city: MultiMesh
var blimp: Node3D
var balloon: Node3D
var environment: Environment

func setup(track) -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 12
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.05, 0.35, 0.9)
	sky_mat.sky_horizon_color = Color(0.65, 0.84, 1.0)
	sky_mat.ground_horizon_color = Color(0.65, 0.84, 1.0)
	sky_mat.ground_bottom_color = Color(0.25, 0.4, 0.35)
	var sky = Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.7, 0.78, 0.95)
	environment.ambient_light_energy = 0.7
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.65, 0.82, 1.0)
	environment.fog_density = 0.0012
	environment.fog_sky_affect = 0.0
	var world = WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 0.9
	add_child(sun)

	var low = Vector3.ZERO
	var high = Vector3.ZERO
	for p in track.points:
		low = low.min(p)
		high = high.max(p)
	var ground = PlaneMesh.new()
	ground.size = Vector2(high.x - low.x + 2400, high.z - low.z + 2400)
	var green = StandardMaterial3D.new()
	green.albedo_color = Color(0.3, 0.45, 0.35)
	ground.material = green
	var floor_mesh = MeshInstance3D.new()
	floor_mesh.mesh = ground
	floor_mesh.position = Vector3((low.x + high.x) / 2, 0, (low.z + high.z) / 2)
	add_child(floor_mesh)

	var spots: Array = []
	var trees: Array = []
	var pillars: Array = []
	for i in range(0, track.points.size(), 12):
		var p = track.points[i]
		for side in [-1.0, 1.0]:
			var q = Vector3(p.x + side * rng.randf_range(45, 220), 0, p.z + rng.randf_range(-20, 20))
			if _clear(track, q, 30.0):
				var h = rng.randf_range(18, 55) if rng.randf() < 0.9 else rng.randf_range(70, 130)
				var tone = [Color(0.85, 0.88, 0.95), Color(0.45, 0.65, 0.9), Color(0.95, 0.85, 0.72), Color(0.6, 0.72, 0.82)][rng.randi() % 4]
				spots.append([Transform3D(Basis().scaled(Vector3(rng.randf_range(10, 20), h, rng.randf_range(10, 20))), q + Vector3(0, h / 2, 0)), tone])
			var t = Vector3(p.x + side * rng.randf_range(20, 40), 5, p.z + rng.randf_range(-12, 12))
			if _clear(track, t, 15.0):
				trees.append([Transform3D(Basis().scaled(Vector3(1, rng.randf_range(0.8, 1.5), 1)), t), Color(0.15, rng.randf_range(0.45, 0.65), 0.18)])
		if i % 24 == 0 and track.looping[i] == 0 and p.y > 8.0:
			var top = p.y - 1.5
			pillars.append([Transform3D(Basis().scaled(Vector3(3, top, 3)), Vector3(p.x, top / 2, p.z)), Color(0.7, 0.75, 0.85)])
	spots.shuffle()

	var shader = Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float w = step(0.4, fract(wp.y / 4.0)) * step(0.3, fract((wp.x + wp.z) / 3.5));
	ALBEDO = mix(COLOR.rgb, vec3(0.08, 0.18, 0.35), w * 0.75);
}
"""
	var windows = ShaderMaterial.new()
	windows.shader = shader
	var box = BoxMesh.new()
	box.material = windows
	city = _scatter(box, spots)

	var crown = SphereMesh.new()
	crown.radius = 4.0
	crown.height = 8.0
	crown.radial_segments = 8
	crown.rings = 4
	crown.material = Kit.material(false, 1.0)
	_scatter(crown, trees)
	var post = BoxMesh.new()
	post.material = Kit.material(false, 1.0)
	_scatter(post, pillars)

	var clouds: Array = []
	for i in 40:
		var c = Vector3(rng.randf_range(low.x - 700, high.x + 700), rng.randf_range(160, 260), rng.randf_range(low.z - 700, high.z + 700))
		for j in 4:
			var s = rng.randf_range(12, 28)
			clouds.append([Transform3D(Basis().scaled(Vector3(s * 1.5, s * 0.6, s)), c + Vector3(j * 22 - 33, rng.randf_range(-5, 5), 0)), Color(0.97, 0.98, 1.0)])
	var puff = SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 8
	puff.rings = 4
	puff.material = Kit.material(true)
	_scatter(puff, clouds)
	_make_blimp()
	_make_balloon()

func _clear(track, q: Vector3, gap: float) -> bool:
	for i in range(0, track.points.size(), 6):
		var p = track.points[i]
		if Vector2(p.x - q.x, p.z - q.z).length() < gap:
			return false
	return true

func _scatter(mesh: Mesh, list: Array) -> MultiMesh:
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_color(i, list[i][1])
	var node = MultiMeshInstance3D.new()
	node.multimesh = mm
	add_child(node)
	return mm

func _ball(parent: Node3D, col: Color, scl: Vector3, at := Vector3.ZERO) -> void:
	var s = SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 16
	s.rings = 8
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.disable_fog = true
	s.material = m
	var mi = MeshInstance3D.new()
	mi.mesh = s
	mi.scale = scl
	mi.position = at
	parent.add_child(mi)

func _make_blimp() -> void:
	blimp = Node3D.new()
	add_child(blimp)
	_ball(blimp, Color(0.07, 0.14, 0.55), Vector3(22, 7, 7))
	_ball(blimp, Color(1.0, 0.75, 0.05), Vector3(5, 7, 0.4), Vector3(-19, 0, 0))
	_ball(blimp, Color(1.0, 0.75, 0.05), Vector3(5, 0.4, 7), Vector3(-19, 0, 0))
	_ball(blimp, Color(0.8, 0.85, 0.9), Vector3(5, 1.5, 2), Vector3(0, -7.5, 0))
	var label = Label3D.new()
	label.text = "RACING\nCHALLENGE"
	label.font_size = 96
	label.pixel_size = 0.04
	label.outline_size = 24
	label.modulate = Color(1.0, 0.85, 0.15)
	label.position = Vector3(0, 0, 7.6)
	blimp.add_child(label)

func _make_balloon() -> void:
	balloon = Node3D.new()
	add_child(balloon)
	var st = Kit.begin()
	var profile = [Vector2(1.5, -8), Vector2(6, -4), Vector2(8, 1), Vector2(7, 5), Vector2(4, 7.5), Vector2(0.1, 8.5)]
	for k in 16:
		var col = Color(0.9, 0.08, 0.1) if k % 2 == 0 else Color.WHITE
		var a = TAU * k / 16.0
		var b = TAU * (k + 1) / 16.0
		for j in profile.size() - 1:
			var p = profile[j]
			var q = profile[j + 1]
			Kit.quad(st, Vector3(cos(a) * p.x, p.y, sin(a) * p.x), Vector3(cos(b) * p.x, p.y, sin(b) * p.x), Vector3(cos(b) * q.x, q.y, sin(b) * q.x), Vector3(cos(a) * q.x, q.y, sin(a) * q.x), col)
	Kit.prism(st, Vector3(0, -12, 0), 2.5, 2.5, 2.8, 2.8, 2.0, Color(0.5, 0.3, 0.12))
	var m = Kit.material(true)
	m.disable_fog = true
	Kit.instance(st, m, balloon)

# Keep the landmarks in view, as in the design picture.
func follow(car: Transform3D) -> void:
	var f = -car.basis.z
	f.y = 0.0
	if f.length() < 0.5:
		return  # inside a loop: leave them where they are
	f = f.normalized()
	var r = f.cross(Vector3.UP)
	var o = car.origin
	blimp.position = o + f * 230 + r * 95 + Vector3(0, 40, 0)
	blimp.rotation.y = atan2(-f.x, -f.z)
	balloon.position = o + f * 240 - r * 90 + Vector3(0, 45, 0)
