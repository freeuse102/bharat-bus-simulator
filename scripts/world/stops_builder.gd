extends RefCounted
## Upgraded Shree Ji Highway Dhaba & IndianOil-style Petrol Pump with Poly Haven PBR surfaces
## and crisp single-face QuadMesh decals (zero stretched/cropped signs!).

const VehicleFactory = preload("res://scripts/ai/vehicle_mesh_factory.gd")
const MeshShapes = preload("res://scripts/core/mesh_shapes.gd")
const ModelLib = preload("res://scripts/core/model_library.gd")
const TexFactory = preload("res://scripts/core/texture_factory.gd")

static func _mat(col: Color, rough: float = 0.72, metal: float = 0.05, emit: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	return TexFactory.get_solid(col, rough, metal, emit, energy)

static func _mat_tex(path: String, uv_scale: Vector3 = Vector3.ONE, rough: float = 0.75) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.uv1_scale = uv_scale
	m.roughness = rough
	return m

static func _box(parent: Node3D, nm: String, size: Vector3, pos: Vector3, mat: Material, with_col: bool = false, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	if with_col:
		var sb := StaticBody3D.new()
		sb.position = pos
		sb.rotation = rot
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		parent.add_child(sb)
	return mi

static func _cyl(parent: Node3D, nm: String, r: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

static func _build_charpai(parent: Node3D, pos: Vector3, yaw: float, mat_wood: Material, mat_rope: Material) -> void:
	var grp := Node3D.new()
	grp.position = pos
	grp.rotation.y = yaw
	parent.add_child(grp)
	_box(grp, "RopeTop", Vector3(1.85, 0.08, 0.96), Vector3(0, 0.44, 0), mat_rope)
	for lx in [-0.84, 0.84]:
		for lz in [-0.40, 0.40]:
			_cyl(grp, "Leg", 0.05, 0.44, Vector3(lx, 0.22, lz), mat_wood, 8)
	_box(grp, "RailF", Vector3(1.92, 0.09, 0.07), Vector3(0, 0.44, -0.45), mat_wood)
	_box(grp, "RailB", Vector3(1.92, 0.09, 0.07), Vector3(0, 0.44, 0.45), mat_wood)

static func build_dhaba(parent: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "ShreeJiDhaba"
	parent.add_child(root)

	var mat_yard := TexFactory.get_pbr("pbr_dirt", Vector3(8, 16, 1), 0.90, 0.0, Color(0.86, 0.76, 0.64), 1.25)
	var mat_conc := TexFactory.get_pbr("pbr_tiles", Vector3(6, 14, 1), 0.85, 0.0, Color(0.92, 0.84, 0.76), 1.2)
	var mat_brick := TexFactory.get_pbr("pbr_brick", Vector3(4, 2, 1), 0.90, 0.0, Color(0.94, 0.84, 0.78), 1.3)
	var mat_cream := TexFactory.get_pbr("pbr_plaster", Vector3(5, 2, 1), 0.88, 0.0, Color(0.98, 0.91, 0.76), 1.2)
	var mat_tin := TexFactory.get_pbr("pbr_metal_rust", Vector3(6, 12, 1), 0.65, 0.45, Color(0.76, 0.84, 0.92), 1.15)
	var mat_wood := TexFactory.get_pbr("pbr_wood", Vector3(2, 2, 1), 0.86, 0.0, Color(0.88, 0.76, 0.64), 1.25)
	var mat_rope := _mat_tex("res://assets/textures/charpai_rope.png", Vector3(2, 1, 1), 0.92)
	var mat_bulb := _mat(Color(1.0, 0.90, 0.52), 0.2, 0.0, Color(1.0, 0.84, 0.36), 2.8)
	var mat_ember := _mat(Color(1.0, 0.34, 0.04), 0.3, 0.0, Color(1.0, 0.32, 0.04), 3.2)

	_cyl(root, "AdvPole", 0.12, 5.2, Vector3(-12.2, 2.6, -165.0), _mat(Color(0.35, 0.36, 0.40)), 8)
	_box(root, "AdvBack", Vector3(5.0, 1.55, 0.16), Vector3(-12.2, 4.6, -165.0), _mat(Color(0.08, 0.36, 0.20)))
	MeshShapes.add_decal_quad(root, "AdvBoard", 4.8, 1.45, Vector3(-12.2, 4.6, -164.9), Vector3(0, 0, 1), "res://assets/textures/sign_dhaba_adv.png")

	_box(root, "DhabaYard", Vector3(44.0, 0.03, 112.0), Vector3(-34.0, 0.015, -258.0), mat_yard)
	_box(root, "SeatingPad", Vector3(17.0, 0.14, 52.0), Vector3(-37.0, 0.07, -258.0), mat_conc)

	_box(root, "KitchenBack", Vector3(7.5, 4.2, 24.0), Vector3(-45.5, 2.1, -258.0), mat_cream, true)
	_box(root, "KitchenTrim", Vector3(7.8, 0.65, 24.4), Vector3(-45.5, 4.1, -258.0), mat_brick)
	_box(root, "DhabaSignBack", Vector3(0.28, 3.0, 14.0), Vector3(-41.5, 5.4, -258.0), mat_brick)
	MeshShapes.add_decal_quad(root, "DhabaMainSign", 13.5, 2.8, Vector3(-41.32, 5.4, -258.0), Vector3(1, 0, 0), "res://assets/textures/sign_dhaba_main.png")

	_box(root, "ShedRoof", Vector3(16.0, 0.22, 44.0), Vector3(-35.5, 4.05, -258.0), mat_tin, false, Vector3(0, 0, -0.07))
	for pz in [-278.0, -268.0, -258.0, -248.0, -238.0]:
		_cyl(root, "ShedPole", 0.11, 3.8, Vector3(-28.4, 1.9, pz), mat_wood, 8)
		_box(root, "Bulb", Vector3(0.22, 0.22, 0.22), Vector3(-28.8, 3.35, pz + 2.5), mat_bulb)

	var warm_light := OmniLight3D.new()
	warm_light.position = Vector3(-33.5, 3.4, -258.0)
	warm_light.light_color = Color(1.0, 0.80, 0.45)
	warm_light.light_energy = 3.2
	warm_light.omni_range = 24.0
	root.add_child(warm_light)

	# Visible clay tandoor oven + glowing coals + serving counter + rising warm smoke/steam particles!
	_box(root, "KitchenCounter", Vector3(1.1, 1.05, 11.0), Vector3(-40.2, 0.60, -258.0), mat_brick, true)
	_cyl(root, "TandoorDrum", 0.72, 1.15, Vector3(-39.6, 0.70, -253.5), _mat(Color(0.54, 0.26, 0.16), 0.9), 14)
	_cyl(root, "TandoorFire", 0.42, 0.12, Vector3(-39.6, 1.24, -253.5), mat_ember, 12)
	_cyl(root, "ChaiPot", 0.34, 0.42, Vector3(-39.8, 1.28, -256.8), _mat(Color(0.84, 0.84, 0.86), 0.25, 0.8), 12)

	var steam := GPUParticles3D.new()
	steam.name = "TandoorSteam"
	steam.amount = 36
	steam.lifetime = 2.4
	steam.position = Vector3(-39.6, 1.45, -253.5)
	var spm := ParticleProcessMaterial.new()
	spm.direction = Vector3(0.1, 1.0, 0.0)
	spm.spread = 16.0
	spm.initial_velocity_min = 0.8
	spm.initial_velocity_max = 1.6
	spm.gravity = Vector3(0.0, 0.35, 0.0)
	steam.process_material = spm
	var sqm := QuadMesh.new()
	sqm.size = Vector2(0.75, 0.75)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.95, 0.86, 0.76, 0.20)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sqm.material = smat
	steam.draw_pass_1 = sqm
	root.add_child(steam)

	# Real CC0 Indian Tea Stall GLB grounded via ModelLibrary!
	if ResourceLoader.exists("res://assets/models/veh/tea_stall.glb"):
		var ts := ModelLib.spawn_prop(root, "res://assets/models/veh/tea_stall.glb", Vector3(-31.8, 0.14, -238.5), 3.1, Vector3(0, 90, 0), 0.0, true, true, true)
		if ts != null:
			ModelLib.add_box_collider(ts, Vector3(2.8, 2.2, 3.8), Vector3(0, 1.1, 0))
	else:
		_box(root, "ChaiCounter", Vector3(2.8, 1.08, 4.4), Vector3(-31.8, 0.64, -238.5), mat_wood, true)
	_box(root, "ChaiSignBack", Vector3(0.22, 1.6, 4.8), Vector3(-30.2, 3.65, -238.5), mat_wood)
	MeshShapes.add_decal_quad(root, "ChaiSign", 4.6, 1.48, Vector3(-30.06, 3.65, -238.5), Vector3(1, 0, 0), "res://assets/textures/sign_chai_tapri.png")
	var chai_light := OmniLight3D.new()
	chai_light.position = Vector3(-30.0, 2.9, -238.5)
	chai_light.light_color = Color(1.0, 0.78, 0.38)
	chai_light.light_energy = 2.8
	chai_light.omni_range = 14.0
	root.add_child(chai_light)

	# Real CC0 Poly Haven + Quaternius Dhaba Props (grounded flush, zero float, lightweight colliders!)
	var tbl := ModelLib.spawn_prop(root, "res://assets/models/ph/wooden_table.glb", Vector3(-33.8, 0.14, -245.5), 0.78, Vector3(0, 90, 0), 0.0, false, true, true)
	if tbl != null: ModelLib.add_box_collider(tbl, Vector3(1.4, 0.78, 0.9), Vector3(0, 0.39, 0))
	ModelLib.spawn_prop(root, "res://assets/models/ph/plastic_chair.glb", Vector3(-32.5, 0.14, -245.5), 0.85, Vector3(0, -90, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/plastic_chair.glb", Vector3(-35.1, 0.14, -245.5), 0.85, Vector3(0, 90, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/barrel_stove.glb", Vector3(-39.4, 0.14, -264.0), 1.05, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/lantern.glb", Vector3(-39.8, 1.14, -258.5), 0.36, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/military_crate.glb", Vector3(-40.8, 0.14, -271.5), 0.62, Vector3(0, 12, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/barrel.glb", Vector3(-28.4, 0.02, -233.5), 0.92, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/props/propane_tank.glb", Vector3(-39.6, 0.14, -250.2), 0.68, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/props/pot.glb", Vector3(-39.8, 1.14, -255.2), 0.34, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/props/trashcan.glb", Vector3(-29.2, 0.14, -242.5), 0.82, Vector3.ZERO, 0.0, false)

	for idx in range(6):
		var cp: Vector3 = [
			Vector3(-32.2, 0.14, -252.0), Vector3(-35.4, 0.14, -252.0),
			Vector3(-32.2, 0.14, -260.0), Vector3(-35.4, 0.14, -260.0),
			Vector3(-32.2, 0.14, -268.0), Vector3(-35.4, 0.14, -268.0),
		][idx]
		_build_charpai(root, cp, 0.0 if idx % 2 == 0 else 0.08, mat_wood, mat_rope)

	_box(root, "WashroomBlock", Vector3(5.6, 3.2, 9.0), Vector3(-45.5, 1.6, -280.0), mat_brick, true)
	_box(root, "WashroomRoof", Vector3(6.2, 0.25, 9.6), Vector3(-45.5, 3.3, -280.0), mat_cream)

	# Parked decorated truck & resting private deluxe bus (now facing properly!)
	var parked_truck := VehicleFactory.create_vehicle_mesh("truck")
	parked_truck.position = Vector3(-41.0, 0.02, -222.0)
	parked_truck.rotation.y = 0.08
	root.add_child(parked_truck)

	var parked_bus := VehicleFactory.create_vehicle_mesh("bus_private")
	parked_bus.position = Vector3(-25.0, 0.02, -292.0)
	parked_bus.rotation.y = -0.05
	root.add_child(parked_bus)

	var mat_zone := _mat(Color(1.0, 0.56, 0.12), 0.4, 0.0, Color(1.0, 0.52, 0.08), 0.9)
	_box(root, "DhabaBayF", Vector3(4.6, 0.04, 0.45), Vector3(-20.5, 0.045, -266.0), mat_zone)
	_box(root, "DhabaBayB", Vector3(4.6, 0.04, 0.45), Vector3(-20.5, 0.045, -250.0), mat_zone)
	_box(root, "DhabaBayL", Vector3(0.45, 0.04, 16.0), Vector3(-22.8, 0.045, -258.0), mat_zone)
	_box(root, "DhabaBayR", Vector3(0.45, 0.04, 16.0), Vector3(-18.2, 0.045, -258.0), mat_zone)

	return {
		"bay_pos": Vector3(-20.5, 0.0, -258.0),
		"hangouts": [
			{"pos": Vector3(-29.5, 0.0, -238.0), "kind": "chai"},
			{"pos": Vector3(-29.8, 0.0, -240.2), "kind": "chai"},
			{"pos": Vector3(-29.2, 0.0, -236.2), "kind": "chai"},
			{"pos": Vector3(-31.2, 0.14, -252.2), "kind": "sit"},
			{"pos": Vector3(-34.6, 0.14, -252.2), "kind": "sit"},
			{"pos": Vector3(-31.2, 0.14, -260.2), "kind": "sit"},
			{"pos": Vector3(-34.6, 0.14, -260.2), "kind": "sit"},
			{"pos": Vector3(-31.2, 0.14, -268.2), "kind": "sit"},
			{"pos": Vector3(-38.0, 0.14, -254.0), "kind": "stand"},
			{"pos": Vector3(-40.5, 0.14, -274.0), "kind": "stand"},
			{"pos": Vector3(-37.0, 0.14, -246.0), "kind": "stand"},
			{"pos": Vector3(-33.5, 0.14, -272.5), "kind": "stand"},
		]
	}

static func build_petrol_pump(parent: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "IndianFuelPump"
	parent.add_child(root)

	var mat_conc := MeshShapes.make_pbr_mat("pbr_concrete", Vector3(6, 14, 1), Color(0.72, 0.72, 0.72))
	var mat_kerb := _mat_tex("res://assets/textures/kerb_yellow_black.png", Vector3(6, 1, 1), 0.70)
	var mat_orange := _mat(Color(0.95, 0.44, 0.13), 0.34, 0.22)
	var mat_blue := _mat(Color(0.0, 0.20, 0.55), 0.34, 0.24)
	var mat_white := _mat(Color(0.96, 0.97, 0.98), 0.36, 0.12)
	var mat_glass := _mat(Color(0.18, 0.36, 0.48), 0.08, 0.38)

	_cyl(root, "PumpAdvPole", 0.12, 5.2, Vector3(-12.2, 2.6, -425.0), _mat(Color(0.35, 0.36, 0.40)), 8)
	_box(root, "PumpAdvBack", Vector3(5.0, 1.55, 0.16), Vector3(-12.2, 4.6, -425.0), mat_blue)
	MeshShapes.add_decal_quad(root, "PumpAdvBoard", 4.8, 1.45, Vector3(-12.2, 4.6, -424.9), Vector3(0, 0, 1), "res://assets/textures/sign_pump_adv.png")

	_box(root, "PumpApron", Vector3(38.0, 0.04, 98.0), Vector3(-31.0, 0.02, -508.0), mat_conc)

	# Tall Monolith Price Tower with crisp QuadMesh front/back faces!
	_box(root, "PriceTower", Vector3(2.2, 6.8, 0.55), Vector3(-14.2, 3.4, -470.0), mat_blue, true)
	MeshShapes.add_decal_quad(root, "PriceFaceF", 2.08, 6.45, Vector3(-14.2, 3.4, -469.70), Vector3(0, 0, 1), "res://assets/textures/pump_price_tower.png")
	MeshShapes.add_decal_quad(root, "PriceFaceB", 2.08, 6.45, Vector3(-14.2, 3.4, -470.30), Vector3(0, 0, -1), "res://assets/textures/pump_price_tower.png")

	# 3-Color ACP Canopy with crisp single-face fascia decals on all 4 sides!
	_box(root, "CanopySlab", Vector3(19.0, 0.45, 24.0), Vector3(-24.5, 6.2, -508.0), mat_white)
	_box(root, "CanopyTrimBox", Vector3(19.2, 1.45, 24.2), Vector3(-24.5, 6.65, -508.0), mat_blue)
	MeshShapes.add_decal_quad(root, "FasciaRoad", 24.2, 1.45, Vector3(-14.86, 6.65, -508.0), Vector3(1, 0, 0), "res://assets/textures/pump_fascia.png")
	MeshShapes.add_decal_quad(root, "FasciaBack", 24.2, 1.45, Vector3(-34.14, 6.65, -508.0), Vector3(-1, 0, 0), "res://assets/textures/pump_fascia.png")
	MeshShapes.add_decal_quad(root, "FasciaFront", 19.2, 1.45, Vector3(-24.5, 6.65, -495.86), Vector3(0, 0, 1), "res://assets/textures/pump_fascia.png")
	MeshShapes.add_decal_quad(root, "FasciaRear", 19.2, 1.45, Vector3(-24.5, 6.65, -520.14), Vector3(0, 0, -1), "res://assets/textures/pump_fascia.png")

	for lx in [-20.0, -29.0]:
		for lz in [-502.0, -514.0]:
			var clight := OmniLight3D.new()
			clight.position = Vector3(lx, 5.7, lz)
			clight.light_color = Color(0.95, 0.98, 1.0)
			clight.light_energy = 2.6
			clight.omni_range = 16.0
			root.add_child(clight)

	for ix in [-24.5, -31.0]:
		_box(root, "Island", Vector3(1.8, 0.22, 11.0), Vector3(ix, 0.13, -508.0), mat_kerb, true)
		for pz in [-503.0, -513.0]:
			_box(root, "PillarLower", Vector3(0.62, 2.2, 0.62), Vector3(ix, 1.2, pz), mat_blue, true)
			_box(root, "PillarUpper", Vector3(0.56, 3.8, 0.56), Vector3(ix, 4.2, pz), mat_white)
			_box(root, "PillarBand", Vector3(0.64, 0.55, 0.64), Vector3(ix, 2.45, pz), mat_orange)
		_box(root, "DispBase", Vector3(0.86, 1.95, 1.35), Vector3(ix, 1.2, -508.0), mat_white, true)
		_box(root, "DispTop", Vector3(0.92, 0.42, 1.42), Vector3(ix, 2.25, -508.0), mat_orange)
		_box(root, "DispScreen", Vector3(0.94, 0.48, 0.72), Vector3(ix, 1.65, -508.0), _mat(Color(0.08, 0.14, 0.10), 0.2, 0.0, Color(0.2, 1.0, 0.45), 1.0))

	_box(root, "OfficeRoom", Vector3(7.0, 3.8, 16.0), Vector3(-42.5, 1.9, -508.0), mat_white, true)
	_box(root, "OfficeGlass", Vector3(0.2, 2.2, 9.0), Vector3(-38.9, 1.8, -508.0), mat_glass)
	_box(root, "OfficeFascia", Vector3(7.3, 0.85, 16.4), Vector3(-42.5, 3.8, -508.0), mat_blue)
	_box(root, "OfficeStripe", Vector3(7.4, 0.35, 16.5), Vector3(-42.5, 4.35, -508.0), mat_orange)

	_box(root, "AirKiosk", Vector3(1.2, 2.0, 1.2), Vector3(-16.2, 1.0, -540.0), mat_blue, true)
	_box(root, "AirCap", Vector3(1.3, 0.35, 1.3), Vector3(-16.2, 2.1, -540.0), mat_orange)

	# Real CC0 Petrol Pump Props via ModelLibrary
	ModelLib.spawn_prop(root, "res://assets/models/props/gas_can.glb", Vector3(-24.5, 0.24, -505.2), 0.52, Vector3(0, 22, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/barrel.glb", Vector3(-37.8, 0.04, -502.5), 0.94, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/power_box.glb", Vector3(-38.6, 0.04, -514.0), 1.65, Vector3(0, 90, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/props/trashcan.glb", Vector3(-23.2, 0.24, -512.0), 0.80, Vector3.ZERO, 0.0, false)

	var mat_fuel := _mat(Color(0.22, 0.82, 1.0), 0.35, 0.0, Color(0.18, 0.78, 1.0), 0.95)
	_box(root, "FuelBayF", Vector3(4.4, 0.04, 0.42), Vector3(-19.5, 0.05, -515.5), mat_fuel)
	_box(root, "FuelBayB", Vector3(4.4, 0.04, 0.42), Vector3(-19.5, 0.05, -500.5), mat_fuel)
	_box(root, "FuelBayL", Vector3(0.42, 0.04, 15.0), Vector3(-21.7, 0.05, -508.0), mat_fuel)
	_box(root, "FuelBayR", Vector3(0.42, 0.04, 15.0), Vector3(-17.3, 0.05, -508.0), mat_fuel)

	return {"bay_pos": Vector3(-19.5, 0.0, -508.0)}
