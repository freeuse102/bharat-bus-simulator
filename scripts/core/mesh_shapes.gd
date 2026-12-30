extends RefCounted
## Sculpted 3D geometry helpers: beveled extrusions, single-face QuadMesh decals, Poly Haven PBR loader,
## Clear Coat car-paint booster, soft Contact Ambient Occlusion planes, and vertex-displaced rocky hills!

static func make_profile_extrusion(profile_2d: PackedVector2Array, half_width: float, side_mat: Material, cap_mat: Material = null) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var n := profile_2d.size()
	var min_z := 1e9
	var max_z := -1e9
	var min_y := 1e9
	var max_y := -1e9
	for p in profile_2d:
		min_z = minf(min_z, p.x)
		max_z = maxf(max_z, p.x)
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)
	var span_z := maxf(0.01, max_z - min_z)
	var span_y := maxf(0.01, max_y - min_y)

	for i in range(n):
		var a := profile_2d[i]
		var b := profile_2d[(i + 1) % n]
		var edge := Vector2(b.x - a.x, b.y - a.y)
		var nrm := Vector3(0.0, -edge.x, edge.y).normalized()
		if edge.length() < 0.0001:
			continue
		var v0 := Vector3(-half_width, a.y, a.x)
		var v1 := Vector3(half_width, a.y, a.x)
		var v2 := Vector3(half_width, b.y, b.x)
		var v3 := Vector3(-half_width, b.y, b.x)
		var t0 := (a.x - min_z) / span_z
		var t1 := (b.x - min_z) / span_z
		st.set_normal(nrm); st.set_uv(Vector2(0.0, t0)); st.add_vertex(v0)
		st.set_normal(nrm); st.set_uv(Vector2(1.0, t0)); st.add_vertex(v1)
		st.set_normal(nrm); st.set_uv(Vector2(1.0, t1)); st.add_vertex(v2)
		st.set_normal(nrm); st.set_uv(Vector2(0.0, t0)); st.add_vertex(v0)
		st.set_normal(nrm); st.set_uv(Vector2(1.0, t1)); st.add_vertex(v2)
		st.set_normal(nrm); st.set_uv(Vector2(0.0, t1)); st.add_vertex(v3)

	st.generate_normals()
	var mesh := st.commit()

	var idx := Geometry2D.triangulate_polygon(profile_2d)
	if idx.size() >= 3:
		var st_cap := SurfaceTool.new()
		st_cap.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side_sign_raw in [-1.0, 1.0]:
			var side_sign: float = side_sign_raw
			var sx: float = side_sign * half_width
			var nrm_c := Vector3(side_sign, 0.0, 0.0)
			for t_i in range(0, idx.size(), 3):
				var p0 := profile_2d[idx[t_i]]
				var p1 := profile_2d[idx[t_i + 1]]
				var p2 := profile_2d[idx[t_i + 2]]
				var verts := [p0, p1, p2] if side_sign > 0.0 else [p0, p2, p1]
				for vp in verts:
					var uvx: float = (vp.x - min_z) / span_z
					if side_sign < 0.0:
						uvx = 1.0 - uvx
					var uvy: float = 1.0 - (vp.y - min_y) / span_y
					st_cap.set_normal(nrm_c)
					st_cap.set_uv(Vector2(uvx, uvy))
					st_cap.add_vertex(Vector3(sx, vp.y, vp.x))
		mesh = st_cap.commit(mesh)

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mesh.get_surface_count() >= 1:
		mi.set_surface_override_material(0, side_mat)
	if mesh.get_surface_count() >= 2:
		mi.set_surface_override_material(1, cap_mat if cap_mat != null else side_mat)
	return mi

static func add_decal_quad(parent: Node3D, nm: String, w: float, h: float, pos: Vector3, normal_dir: Vector3, tex_path: String, emit: Color = Color.BLACK, emit_energy: float = 0.0, double_sided: bool = false, clearcoat_val: float = 0.0) -> MeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = qm
	mi.position = pos
	var nd := normal_dir.normalized()
	mi.rotation = Vector3(0.0, atan2(nd.x, nd.z), 0.0)
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(tex_path):
		m.albedo_texture = load(tex_path)
	m.roughness = 0.34 if clearcoat_val > 0.0 else 0.42
	if clearcoat_val > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = clearcoat_val
		m.clearcoat_roughness = 0.08
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if double_sided else BaseMaterial3D.CULL_BACK
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_energy
	mi.material_override = m
	parent.add_child(mi)
	return mi

static func make_pbr_mat(prefix: String, uv_scale: Vector3 = Vector3.ONE, fallback_col: Color = Color(0.5, 0.5, 0.5), tint: Color = Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var diff_p := "res://assets/textures/pbr/%s_diff.jpg" % prefix
	var nor_p := "res://assets/textures/pbr/%s_nor.jpg" % prefix
	var rough_p := "res://assets/textures/pbr/%s_rough.jpg" % prefix
	if ResourceLoader.exists(diff_p):
		m.albedo_texture = load(diff_p)
		m.albedo_color = tint
	else:
		m.albedo_color = fallback_col
	if ResourceLoader.exists(nor_p):
		m.normal_enabled = true
		m.normal_texture = load(nor_p)
		m.normal_scale = 1.05
	if ResourceLoader.exists(rough_p):
		m.roughness_texture = load(rough_p)
		m.roughness = 1.0
	else:
		m.roughness = 0.86
	m.uv1_scale = uv_scale
	return m

static func apply_clearcoat(m: StandardMaterial3D, strength: float = 0.92, rough: float = 0.08) -> StandardMaterial3D:
	m.clearcoat_enabled = true
	m.clearcoat = strength
	m.clearcoat_roughness = rough
	return m

static func make_contact_ao(parent: Node3D, w: float, l: float, y_off: float = 0.04, alpha: float = 0.58) -> MeshInstance3D:
	## Soft radial-gradient Ambient Occlusion contact shadow plane directly beneath vehicles/tyres!
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var dx := (float(x) / 63.0 - 0.5) * 2.0
			var dy := (float(y) / 63.0 - 0.5) * 2.0
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - smoothstep(0.25, 0.98, d), 0.0, 1.0) * alpha
			img.set_pixel(x, y, Color(0.01, 0.01, 0.02, a))
	var tex := ImageTexture.create_from_image(img)
	var mi := MeshInstance3D.new()
	mi.name = "ContactAO"
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, l)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = m
	mi.position = Vector3(0.0, y_off, 0.0)
	parent.add_child(mi)
	return mi

static func make_displaced_hill(radius: float, peak_h: float, seed_val: int) -> MeshInstance3D:
	## Multi-octave vertex-displaced rocky hill/ridge (Displacement Map feel on Android — zero smooth spheres!).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 14
	var segs := 24
	var verts: Array[Vector3] = []
	for r in range(rings + 1):
		var rf := float(r) / float(rings)
		var rad := radius * rf
		for s in range(segs + 1):
			var ang := float(s) / float(segs) * TAU
			var nx := cos(ang) * rf
			var nz := sin(ang) * rf
			var ridge := absf(sin(nx * 5.2 + seed_val) * cos(nz * 4.7 - seed_val * 0.7))
			var crag := sin(nx * 11.3 - nz * 9.8 + seed_val * 1.4) * 0.16
			var falloff := maxf(0.0, 1.0 - rf * rf)
			var h := maxf(0.0, (peak_h * falloff) * (0.55 + ridge * 0.58 + crag))
			verts.append(Vector3(cos(ang) * rad, h, sin(ang) * rad))

	for r in range(rings):
		for s in range(segs):
			var i0 := r * (segs + 1) + s
			var i1 := i0 + 1
			var i2 := (r + 1) * (segs + 1) + s
			var i3 := i2 + 1
			st.add_vertex(verts[i0]); st.add_vertex(verts[i1]); st.add_vertex(verts[i3])
			st.add_vertex(verts[i0]); st.add_vertex(verts[i3]); st.add_vertex(verts[i2])

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var hm := make_pbr_mat("pbr_sandstone", Vector3(6, 6, 1), Color(0.56, 0.44, 0.34), Color(0.84, 0.72, 0.58))
	mi.material_override = hm
	return mi

static func add_wheel_arch(parent: Node3D, pos: Vector3, r: float, w: float, mat: Material) -> void:
	var segs := 10
	for i in range(segs):
		var a := lerpf(-0.1, PI + 0.1, float(i) / float(segs - 1))
		var piece := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, 0.11, r * 0.42)
		piece.mesh = bm
		piece.material_override = mat
		piece.position = pos + Vector3(0.0, sin(a) * r, cos(a) * r)
		piece.rotation.x = a - PI * 0.5
		parent.add_child(piece)

static func boost_glb_clearcoat(root: Node3D, coat: float = 0.85, rough_cap: float = 0.32) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi is MeshInstance3D:
			var m_count: int = mi.mesh.get_surface_count() if mi.mesh != null else 0
			for si in range(m_count):
				var mat: Material = mi.get_active_material(si)
				if mat is StandardMaterial3D:
					var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.clearcoat_enabled = true
					dup.clearcoat = coat
					dup.clearcoat_roughness = 0.10
					dup.roughness = minf(dup.roughness, rough_cap)
					mi.set_surface_override_material(si, dup)
