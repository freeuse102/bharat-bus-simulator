extends RefCounted
## Procedural sculpted 3D geometry helpers (beveled/curved coach extrusions, rounded roof crowns,
## crisp single-face QuadMesh decal panels so signs/liveries NEVER stretch, mirror, or crop!).

static func make_profile_extrusion(profile_2d: PackedVector2Array, half_width: float, side_mat: Material, cap_mat: Material = null) -> MeshInstance3D:
	## Extrudes a closed 2D profile (x = Z forward/back, y = Y height) symmetrically along [-half_width, +half_width] X axis.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var n := profile_2d.size()
	# Compute bounding box for clean UVs on side faces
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

	# Perimeter shell (along front/top/back/bottom)
	for i in range(n):
		var a := profile_2d[i]
		var b := profile_2d[(i + 1) % n]
		var edge := Vector2(b.x - a.x, b.y - a.y)
		# Outward normal in (Z, Y) plane for clockwise profile
		var nrm := Vector3(0.0, -edge.x, edge.y).normalized()
		if edge.length() < 0.0001:
			continue
		var v0 := Vector3(-half_width, a.y, a.x)
		var v1 := Vector3(half_width, a.y, a.x)
		var v2 := Vector3(half_width, b.y, b.x)
		var v3 := Vector3(-half_width, b.y, b.x)
		var u0 := 0.0
		var u1 := 1.0
		var t0 := (a.x - min_z) / span_z
		var t1 := (b.x - min_z) / span_z
		st.set_normal(nrm); st.set_uv(Vector2(u0, t0)); st.add_vertex(v0)
		st.set_normal(nrm); st.set_uv(Vector2(u1, t0)); st.add_vertex(v1)
		st.set_normal(nrm); st.set_uv(Vector2(u1, t1)); st.add_vertex(v2)
		st.set_normal(nrm); st.set_uv(Vector2(u0, t0)); st.add_vertex(v0)
		st.set_normal(nrm); st.set_uv(Vector2(u1, t1)); st.add_vertex(v2)
		st.set_normal(nrm); st.set_uv(Vector2(u0, t1)); st.add_vertex(v3)

	st.generate_normals()
	var mesh := st.commit()

	# Add left/right side caps using triangulate_polygon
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

static func add_decal_quad(parent: Node3D, nm: String, w: float, h: float, pos: Vector3, normal_dir: Vector3, tex_path: String, emit: Color = Color.BLACK, emit_energy: float = 0.0, double_sided: bool = false) -> MeshInstance3D:
	## Places a crisp single-face QuadMesh facing exact normal_dir (+X, -X, +Z, -Z) so signage & liveries NEVER stretch/crop!
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = qm
	mi.position = pos
	var nd := normal_dir.normalized()
	# QuadMesh faces +Z by default
	var yaw := atan2(nd.x, nd.z)
	mi.rotation = Vector3(0.0, yaw, 0.0)
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(tex_path):
		m.albedo_texture = load(tex_path)
	m.roughness = 0.38
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if double_sided else BaseMaterial3D.CULL_BACK
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_energy
	mi.material_override = m
	parent.add_child(mi)
	return mi

static func make_pbr_mat(prefix: String, uv_scale: Vector3 = Vector3.ONE, fallback_col: Color = Color(0.5, 0.5, 0.5), tint: Color = Color.WHITE) -> StandardMaterial3D:
	## Loads Poly Haven 1k scanned PBR diffuse + normal + roughness maps when present.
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
		m.normal_scale = 0.85
	if ResourceLoader.exists(rough_p):
		m.roughness_texture = load(rough_p)
		m.roughness = 1.0
	else:
		m.roughness = 0.86
	m.uv1_scale = uv_scale
	return m

static func add_wheel_arch(parent: Node3D, pos: Vector3, r: float, w: float, mat: Material) -> void:
	## Half-ring curved wheel arch flare over wheel well.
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
