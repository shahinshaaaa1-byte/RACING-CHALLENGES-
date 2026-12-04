extends RefCounted
# Small helpers that build all 3D models in code, so the APK needs no model files.

static func material(unshaded := false, rough := 0.7) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = rough
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

static func begin() -> SurfaceTool:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var n = (c - a).cross(b - a).normalized()
	for v in [a, b, c, a, c, d]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)

# A box whose top can be smaller or shifted: used for car bodies.
static func prism(st: SurfaceTool, c: Vector3, bw: float, bl: float, tw: float, tl: float, h: float, col: Color, shift := 0.0) -> void:
	var b = [Vector3(-bw, 0, -bl), Vector3(bw, 0, -bl), Vector3(bw, 0, bl), Vector3(-bw, 0, bl)]
	var t = [Vector3(-tw, 0, -tl), Vector3(tw, 0, -tl), Vector3(tw, 0, tl), Vector3(-tw, 0, tl)]
	for i in 4:
		b[i] = c + b[i] * 0.5
		t[i] = c + t[i] * 0.5 + Vector3(0, h, shift)
	quad(st, t[0], t[1], t[2], t[3], col)
	quad(st, b[3], b[2], b[1], b[0], col.darkened(0.3))
	for i in 4:
		var j = (i + 1) % 4
		quad(st, b[i], b[j], t[j], t[i], col)

static func instance(st: SurfaceTool, mat: Material, parent: Node) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi
