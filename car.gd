extends Node3D
# A sports car model plus its racing state.

const Kit = preload("res://meshkit.gd")

var dist := 0.0
var lat := 0.0
var height := 0.0
var vy := 0.0
var speed := 0.0
var base_speed := 55.0
var finished := false
var hit := {}
var wheels: Array = []
var flames: Array = []
var glows: Array = []

func setup(paint: Color) -> void:
	var st = Kit.begin()
	Kit.prism(st, Vector3(0, 0.35, 0), 2.2, 4.4, 2.35, 4.3, 0.4, paint)
	Kit.prism(st, Vector3(0, 0.75, 0), 2.35, 4.3, 1.9, 3.9, 0.25, paint)
	Kit.prism(st, Vector3(0, 1.0, 0.1), 1.75, 2.4, 1.3, 1.1, 0.5, Color(0.07, 0.1, 0.16), 0.15)
	Kit.prism(st, Vector3(0, 1.5, 0.25), 1.3, 1.1, 1.2, 0.9, 0.06, paint)
	for x in [-0.3, 0.3]:
		Kit.prism(st, Vector3(x, 1.565, 0.25), 0.26, 0.9, 0.26, 0.9, 0.01, Color.WHITE)
		Kit.prism(st, Vector3(x, 1.005, 1.6), 0.26, 0.65, 0.26, 0.65, 0.01, Color.WHITE)
		Kit.prism(st, Vector3(x, 1.005, -1.45), 0.26, 1.0, 0.26, 1.0, 0.01, Color.WHITE)
	Kit.prism(st, Vector3(0, 1.05, 2.0), 2.2, 0.4, 2.2, 0.3, 0.1, paint.darkened(0.2))
	Kit.prism(st, Vector3(0, 0.25, 2.1), 1.9, 0.25, 1.9, 0.25, 0.3, Color(0.05, 0.05, 0.06))
	var body = Kit.material(false, 0.25)
	body.metallic = 0.25
	Kit.instance(st, body, self)

	var lights = Kit.begin()
	for x in [-0.68, 0.68]:
		Kit.prism(lights, Vector3(x, 0.72, 2.16), 0.65, 0.06, 0.65, 0.06, 0.18, Color(1.0, 0.1, 0.08))
	Kit.instance(lights, Kit.material(true), self)

	var tyre = CylinderMesh.new()
	tyre.top_radius = 0.45
	tyre.bottom_radius = 0.45
	tyre.height = 0.4
	tyre.radial_segments = 12
	tyre.rings = 0
	var rubber = StandardMaterial3D.new()
	rubber.albedo_color = Color(0.04, 0.04, 0.05)
	tyre.material = rubber
	for p in [Vector3(-1.1, 0.45, -1.4), Vector3(1.1, 0.45, -1.4), Vector3(-1.1, 0.45, 1.4), Vector3(1.1, 0.45, 1.4)]:
		var w = MeshInstance3D.new()
		w.mesh = tyre
		w.position = p
		w.rotation.z = PI / 2
		add_child(w)
		wheels.append(w)

	for x in [-0.6, 0.6]:
		var flame = _flat(Color(0.2, 0.6, 1.0, 0.8), Vector3(x, 0.45, 3.0), Vector2(0.28, 1.7))
		flame.visible = false
		flames.append(flame)
		# subtle brake-light reflection on the road
		glows.append(_flat(Color(1.0, 0.08, 0.05, 0.1), Vector3(x, 0.06, 3.1), Vector2(0.45, 1.6)))
	_flat(Color(0, 0, 0, 0.4), Vector3(0, 0.04, 0), Vector2(2.6, 4.6))  # soft shadow

func _flat(col: Color, at: Vector3, size: Vector2) -> MeshInstance3D:
	var mesh = PlaneMesh.new()
	mesh.size = size
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = m
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	add_child(mi)
	return mi

func effects(delta: float, nitro: bool, braking: bool) -> void:
	for w in wheels:
		w.rotate_object_local(Vector3.UP, speed * delta / 0.45)
	for f in flames:
		f.visible = nitro
	for g in glows:
		g.mesh.material.albedo_color.a = 0.3 if braking else 0.1
