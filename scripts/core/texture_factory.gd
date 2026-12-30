class_name TextureFactory
extends RefCounted

## Caches realistic CC0 Poly Haven PBR StandardMaterial3D instances with diffuse + normal_gl + roughness
## maps, anisotropic mipmap filtering, and clean UV tiling so textures never stretch on Android.

static var _cache: Dictionary = {}

const PH_MAP := {
	"asphalt": "pbr_asphalt",
	"pbr_asphalt": "pbr_asphalt",
	"concrete": "pbr_concrete",
	"pbr_concrete": "pbr_concrete",
	"dirt": "pbr_dirt",
	"pbr_dirt": "pbr_dirt",
	"grass": "pbr_grass",
	"pbr_grass": "pbr_grass",
	"sandstone": "pbr_sandstone",
	"pbr_sandstone": "pbr_sandstone",
	"plaster": "pbr_plaster",
	"pbr_plaster": "pbr_plaster",
	"brick": "pbr_brick",
	"pbr_brick": "pbr_brick",
	"wood": "pbr_wood",
	"pbr_wood": "pbr_wood",
	"metal_rust": "pbr_metal_rust",
	"pbr_metal_rust": "pbr_metal_rust",
	"tiles": "pbr_tiles",
	"pbr_tiles": "pbr_tiles",
}


static func get_pbr(
	tex_name: String,
	uv_scale: Vector3 = Vector3.ONE,
	roughness: float = 0.86,
	metallic: float = 0.0,
	tint: Color = Color.WHITE,
	normal_strength: float = 1.2
) -> StandardMaterial3D:
	var key := "%s_%s_%.2f_%.2f_%s_%.2f" % [
		tex_name, str(uv_scale), roughness, metallic, tint.to_html(), normal_strength
	]
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = roughness
	mat.metallic = metallic
	mat.uv1_scale = uv_scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var prefix: String = PH_MAP.get(tex_name, tex_name)
	var diff_path := "res://assets/textures/pbr/%s_diff.jpg" % prefix
	var nor_path := "res://assets/textures/pbr/%s_nor.jpg" % prefix
	var rough_path := "res://assets/textures/pbr/%s_rough.jpg" % prefix

	var loaded := false
	if ResourceLoader.exists(diff_path):
		mat.albedo_texture = load(diff_path)
		loaded = true
	if ResourceLoader.exists(nor_path):
		mat.normal_enabled = true
		mat.normal_texture = load(nor_path)
		mat.normal_scale = normal_strength
	if ResourceLoader.exists(rough_path):
		mat.roughness_texture = load(rough_path)
		mat.roughness = 1.0

	if not loaded:
		var png_path := "res://assets/textures/%s.png" % tex_name
		if ResourceLoader.exists(png_path):
			mat.albedo_texture = load(png_path)

	_cache[key] = mat
	return mat


static func get_solid(
	color: Color,
	roughness: float = 0.72,
	metallic: float = 0.0,
	emission: Color = Color.BLACK,
	emission_energy: float = 0.0
) -> StandardMaterial3D:
	var key := "solid_%s_%.2f_%.2f_%s_%.2f" % [
		color.to_html(), roughness, metallic, emission.to_html(), emission_energy
	]
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	_cache[key] = mat
	return mat
