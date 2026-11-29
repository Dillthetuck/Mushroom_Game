class_name Mushroom3DFactory
extends RefCounted

# Exact Gentle Forest v01 palette tones in 0..1 Color
const C_DARK_BROWN := Color(0.306, 0.255, 0.208)   # #4e4135
const C_MID_BROWN := Color(0.443, 0.380, 0.188)    # #716130
const C_LIGHT_BROWN := Color(0.592, 0.502, 0.282)  # #978048
const C_TAN := Color(0.808, 0.710, 0.420)          # #ceb56b
const C_CREAM := Color(0.855, 0.847, 0.847)        # #dad8d8
const C_WHITE := Color(0.925, 0.965, 0.965)        # #ecf6f6
const C_GREY := Color(0.596, 0.596, 0.471)         # #989878
const C_DEEP_SHADOW := Color(0.184, 0.106, 0.133)  # #2f1b22
const C_TERRACOTTA := Color(0.408, 0.220, 0.125)   # #683820
const C_AMBER_DARK := Color(0.596, 0.345, 0.094)   # #985818
const C_AMBER := Color(0.753, 0.471, 0.125)        # #c07820
const C_GOLD := Color(0.847, 0.722, 0.251)         # #d8b840
const C_MOSS := Color(0.290, 0.388, 0.192)         # #4a6331
const C_MOSS_LIGHT := Color(0.420, 0.518, 0.224)   # #6b8439
const C_SOIL := Color(0.250, 0.190, 0.145)


static func build_mushroom_node(mushroom_id: String, show_soil: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Mushroom3D_" + mushroom_id

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.88
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "BodyMesh"
	mesh_inst.material_override = mat

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	match mushroom_id:
		"morel":
			_build_morel(st)
		"false_morel":
			_build_false_morel(st)
		"hedgehog":
			_build_hedgehog(st)
		"destroying_angel":
			_build_destroying_angel(st)
		"honey_cap":
			_build_honey_cap(st)
		"funeral_bell":
			_build_funeral_bell(st)
		_:
			_build_morel(st)

	mesh_inst.mesh = st.commit()
	# Center vertically around y=0 for smooth 360 orbit inspection
	mesh_inst.position = Vector3(0.0, -0.58, 0.0)
	root.add_child(mesh_inst)

	if show_soil:
		var soil_inst := MeshInstance3D.new()
		soil_inst.name = "SoilBase"
		soil_inst.material_override = mat
		var sst := SurfaceTool.new()
		sst.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_lathe_profile(sst, [
			Vector2(0.0, -0.10),
			Vector2(0.55, -0.10),
			Vector2(0.60, -0.02),
			Vector2(0.50, 0.02),
			Vector2(0.0, 0.02),
		], 10, C_SOIL, C_MOSS)
		soil_inst.mesh = sst.commit()
		soil_inst.position = Vector3(0.0, -0.58, 0.0)
		root.add_child(soil_inst)

	return root


static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	if n == Vector3.ZERO:
		n = Vector3.UP
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(b)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(c)


static func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_add_tri(st, a, b, c, col)
	_add_tri(st, a, c, d, col)


static func _add_lathe_profile(
	st: SurfaceTool,
	profile: Array,
	sides: int,
	col_a: Color,
	col_b: Color = Color(-1, 0, 0),
	offset: Vector3 = Vector3.ZERO,
	wobble: float = 0.0
) -> void:
	var use_alt := col_b.r >= 0.0
	for i in range(profile.size() - 1):
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		var t_mid := float(i) / maxf(1.0, float(profile.size() - 2))
		var base_col := col_a.lerp(col_b, t_mid) if use_alt else col_a

		for s in range(sides):
			var a0 := (float(s) / sides) * TAU
			var a1 := (float(s + 1) / sides) * TAU
			var w0 := 1.0 + sin(a0 * 3.0 + float(i) * 1.7) * wobble
			var w1 := 1.0 + sin(a1 * 3.0 + float(i) * 1.7) * wobble
			var w0_next := 1.0 + sin(a0 * 3.0 + float(i + 1) * 1.7) * wobble
			var w1_next := 1.0 + sin(a1 * 3.0 + float(i + 1) * 1.7) * wobble

			var v00 := offset + Vector3(cos(a0) * p0.x * w0, p0.y, sin(a0) * p0.x * w0)
			var v10 := offset + Vector3(cos(a1) * p0.x * w1, p0.y, sin(a1) * p0.x * w1)
			var v11 := offset + Vector3(cos(a1) * p1.x * w1_next, p1.y, sin(a1) * p1.x * w1_next)
			var v01 := offset + Vector3(cos(a0) * p1.x * w0_next, p1.y, sin(a0) * p1.x * w0_next)

			var facet_col := base_col.darkened(0.06 if (s + i) % 2 == 0 else 0.0)
			if p0.x <= 0.001 and p1.x > 0.001:
				_add_tri(st, v00, v11, v01, facet_col)
			elif p1.x <= 0.001 and p0.x > 0.001:
				_add_tri(st, v00, v10, v11, facet_col)
			elif p0.x > 0.001 and p1.x > 0.001:
				_add_quad(st, v00, v10, v11, v01, facet_col)


static func _add_gills(st: SurfaceTool, count: int, inner_r: float, outer_r: float, y_top: float, y_bot: float, col: Color, offset: Vector3 = Vector3.ZERO) -> void:
	for i in range(count):
		var a := (float(i) / count) * TAU
		var dir := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-dir.z, 0.0, dir.x) * 0.008
		var v0 := offset + dir * inner_r + Vector3(0, y_top, 0) + side
		var v1 := offset + dir * outer_r + Vector3(0, y_top, 0) + side
		var v2 := offset + dir * outer_r + Vector3(0, y_bot + 0.02, 0) - side
		var v3 := offset + dir * inner_r + Vector3(0, y_bot, 0) - side
		_add_quad(st, v0, v1, v2, v3, col.darkened(0.08 if i % 2 == 0 else 0.0))


# ------------------------------------------------------------------
# 1. TRUE MOREL: Honeycomb pitted cap FUSED cleanly to stem
# ------------------------------------------------------------------
static func _build_morel(st: SurfaceTool) -> void:
	# Smooth cream stem
	_add_lathe_profile(st, [
		Vector2(0.0, 0.0),
		Vector2(0.20, 0.0),
		Vector2(0.18, 0.25),
		Vector2(0.17, 0.52),
	], 10, C_CREAM, C_TAN)

	# Conical cap fused directly to stem at y=0.50 (no overhanging gap!)
	var sides := 10
	var rings := [
		Vector2(0.17, 0.50),
		Vector2(0.32, 0.58),
		Vector2(0.30, 0.74),
		Vector2(0.25, 0.90),
		Vector2(0.17, 1.06),
		Vector2(0.08, 1.18),
		Vector2(0.0, 1.24),
	]
	for i in range(rings.size() - 1):
		var p0: Vector2 = rings[i]
		var p1: Vector2 = rings[i + 1]
		for s in range(sides):
			var a0 := (float(s) / sides) * TAU
			var a1 := (float(s + 1) / sides) * TAU
			var amid := (a0 + a1) * 0.5
			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v10 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			var v01 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)

			if p1.x <= 0.001:
				_add_tri(st, v00, v10, v01, C_LIGHT_BROWN)
			else:
				# Inset center vertex per quad to sculpt crisp dark honeycomb pits!
				var r_mid := (p0.x + p1.x) * 0.5 * 0.82
				var y_mid := (p0.y + p1.y) * 0.5
				var vc := Vector3(cos(amid) * r_mid, y_mid, sin(amid) * r_mid)
				_add_tri(st, v00, v10, vc, C_DARK_BROWN)
				_add_tri(st, v10, v11, vc, C_MID_BROWN)
				_add_tri(st, v11, v01, vc, C_LIGHT_BROWN)
				_add_tri(st, v01, v00, vc, C_MID_BROWN)


# ------------------------------------------------------------------
# 2. FALSE MOREL: Brain-lobed cap hanging DETACHED like a skirt
# ------------------------------------------------------------------
static func _build_false_morel(st: SurfaceTool) -> void:
	# Wrinkled cream stem rising high INSIDE the cap
	_add_lathe_profile(st, [
		Vector2(0.0, 0.0),
		Vector2(0.22, 0.0),
		Vector2(0.18, 0.25),
		Vector2(0.21, 0.45),
		Vector2(0.16, 0.72),
		Vector2(0.15, 0.92),
	], 10, C_CREAM, C_GREY)

	# Flared detached brain cap with deep dark shadow cavity underneath!
	_add_lathe_profile(st, [
		Vector2(0.24, 0.72),  # inner detached roof (clear gap around 0.16 stem!)
		Vector2(0.38, 0.54),  # wide skirt overhang
		Vector2(0.42, 0.58),
		Vector2(0.40, 0.78),
		Vector2(0.30, 1.02),
		Vector2(0.15, 1.15),
		Vector2(0.0, 1.18),
	], 10, C_DEEP_SHADOW, C_MID_BROWN, Vector3.ZERO, 0.14)

	# Dark underside rim highlight so the detached gap is dramatic from below
	_add_lathe_profile(st, [
		Vector2(0.20, 0.74),
		Vector2(0.37, 0.56),
	], 10, C_DEEP_SHADOW)


# ------------------------------------------------------------------
# 3. HEDGEHOG: Tan dotted cap, clean white stem, underside SPINES/TEETH
# ------------------------------------------------------------------
static func _build_hedgehog(st: SurfaceTool) -> void:
	# Clean white stem (no ring, no root cup)
	_add_lathe_profile(st, [
		Vector2(0.0, 0.0),
		Vector2(0.16, 0.0),
		Vector2(0.17, 0.45),
		Vector2(0.19, 0.78),
	], 10, C_WHITE, C_CREAM)

	# Domed warm tan cap
	_add_lathe_profile(st, [
		Vector2(0.19, 0.78),
		Vector2(0.56, 0.76),
		Vector2(0.60, 0.84),
		Vector2(0.46, 0.98),
		Vector2(0.22, 1.06),
		Vector2(0.0, 1.08),
	], 10, C_TAN, C_LIGHT_BROWN)

	# Low-poly darker tan spots scattered on top of cap
	var spots := [
		Vector3(0.18, 1.04, 0.14),
		Vector3(-0.22, 1.01, 0.10),
		Vector3(0.05, 1.05, -0.22),
		Vector3(-0.14, 0.95, -0.32),
		Vector3(0.34, 0.93, -0.10),
	]
	for sp in spots:
		var sp_vec: Vector3 = sp
		_add_lathe_profile(st, [
			Vector2(0.06, 0.0),
			Vector2(0.05, 0.025),
			Vector2(0.0, 0.03),
		], 6, C_MID_BROWN, C_DARK_BROWN, sp_vec)

	# Characteristic pale underside spines/teeth instead of gills
	for ring_val in [0.30, 0.45]:
		var ring_r: float = ring_val
		var count: int = 10 if ring_r < 0.35 else 14
		for i in range(count):
			var a: float = (float(i) / count) * TAU + ring_r
			var pos := Vector3(cos(a) * ring_r, 0.76, sin(a) * ring_r)
			_add_lathe_profile(st, [
				Vector2(0.0, -0.09),
				Vector2(0.03, 0.0),
			], 4, C_CREAM, C_WHITE, pos)


# ------------------------------------------------------------------
# 4. DESTROYING ANGEL: Snow-white cap, gills, SKIRT RING & VOLVA CUP
# ------------------------------------------------------------------
static func _build_destroying_angel(st: SurfaceTool) -> void:
	# Swollen Volva Cup at the soil root base!
	_add_lathe_profile(st, [
		Vector2(0.0, 0.0),
		Vector2(0.26, 0.0),
		Vector2(0.29, 0.14),
		Vector2(0.24, 0.25),
		Vector2(0.18, 0.18),
	], 10, C_CREAM, C_WHITE)

	# Slender white stem
	_add_lathe_profile(st, [
		Vector2(0.14, 0.12),
		Vector2(0.13, 0.56),
		Vector2(0.12, 0.84),
	], 10, C_WHITE, C_CREAM)

	# Prominent Hanging Skirt Ring (Annulus) on upper stem!
	_add_lathe_profile(st, [
		Vector2(0.13, 0.68),
		Vector2(0.28, 0.55),
		Vector2(0.24, 0.52),
		Vector2(0.13, 0.62),
	], 10, C_WHITE, C_CREAM)

	# Smooth snow-white cap
	_add_lathe_profile(st, [
		Vector2(0.12, 0.84),
		Vector2(0.54, 0.82),
		Vector2(0.56, 0.90),
		Vector2(0.40, 1.04),
		Vector2(0.18, 1.12),
		Vector2(0.0, 1.14),
	], 10, C_WHITE, C_CREAM)

	# Crowded pure white gills underneath
	_add_gills(st, 16, 0.14, 0.52, 0.83, 0.77, C_CREAM)


# ------------------------------------------------------------------
# 5. HONEY CLUSTER: Twin golden-amber caps + pale gills + subtle ring
# ------------------------------------------------------------------
static func _build_honey_cap(st: SurfaceTool) -> void:
	var caps := [
		{"off": Vector3(-0.14, 0.0, 0.02), "h": 0.86, "r": 0.40},
		{"off": Vector3(0.22, 0.0, -0.06), "h": 0.62, "r": 0.30},
	]
	for cfg in caps:
		var off: Vector3 = cfg["off"]
		var h: float = cfg["h"]
		var r: float = cfg["r"]

		_add_lathe_profile(st, [
			Vector2(0.0, 0.0),
			Vector2(0.13, 0.0),
			Vector2(0.10, h * 0.55),
			Vector2(0.09, h),
		], 8, C_TAN, C_CREAM, off)

		# Pale ring
		_add_lathe_profile(st, [
			Vector2(0.10, h * 0.68),
			Vector2(0.17, h * 0.62),
			Vector2(0.10, h * 0.61),
		], 8, C_WHITE, C_CREAM, off)

		# Amber cap
		_add_lathe_profile(st, [
			Vector2(0.09, h),
			Vector2(r, h - 0.02),
			Vector2(r * 0.95, h + 0.08),
			Vector2(r * 0.55, h + 0.18),
			Vector2(0.0, h + 0.21),
		], 8, C_AMBER, C_GOLD, off)

		_add_gills(st, 12, 0.10, r * 0.92, h - 0.01, h - 0.05, C_CREAM, off)


# ------------------------------------------------------------------
# 6. FUNERAL BELL: Slender brown stem, dark spore ring, rusty gills
# ------------------------------------------------------------------
static func _build_funeral_bell(st: SurfaceTool) -> void:
	_add_lathe_profile(st, [
		Vector2(0.0, 0.0),
		Vector2(0.11, 0.0),
		Vector2(0.09, 0.48),
		Vector2(0.08, 0.84),
	], 8, C_MID_BROWN, C_LIGHT_BROWN)

	# Dark rusty spore ring
	_add_lathe_profile(st, [
		Vector2(0.09, 0.60),
		Vector2(0.18, 0.54),
		Vector2(0.09, 0.52),
	], 8, C_TERRACOTTA, C_DARK_BROWN)

	# Smooth amber-brown cap with paler rim
	_add_lathe_profile(st, [
		Vector2(0.08, 0.84),
		Vector2(0.46, 0.82),
		Vector2(0.48, 0.89),
		Vector2(0.32, 1.00),
		Vector2(0.14, 1.06),
		Vector2(0.0, 1.08),
	], 10, C_AMBER, C_AMBER_DARK)

	# Rusty dark-brown gills
	_add_gills(st, 14, 0.09, 0.44, 0.83, 0.77, C_TERRACOTTA)
