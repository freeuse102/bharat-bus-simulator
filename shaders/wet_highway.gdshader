shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Android-fast wet Indian highway shader: Roughness map + specular sky/headlight puddle reflections + animated rain ripples!
uniform sampler2D albedo_tex : source_color, repeat_enable;
uniform sampler2D normal_tex : hint_normal, repeat_enable;
uniform vec2 uv_scale = vec2(1.0, 145.0);
uniform float wetness : hint_range(0.0, 1.0) = 0.85;
uniform vec3 puddle_tint : source_color = vec3(0.10, 0.16, 0.24);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 col = texture(albedo_tex, uv).rgb;
	vec3 nrm = texture(normal_tex, uv * 1.4).rgb;

	// Large natural highway puddles along road patches
	float pn = noise(UV * vec2(3.5, 95.0)) * 0.65 + noise(UV * vec2(8.0, 210.0)) * 0.35;
	float puddle = smoothstep(0.42, 0.72, pn) * wetness;

	// Rain darkening (wet asphalt is deeper & richer!)
	col *= mix(1.0, 0.56, wetness * 0.65 + puddle * 0.35);

	// Subtle cool sky planar-like mirror sheen inside puddles
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.2);
	col = mix(col, mix(col, puddle_tint * 2.2, fresnel * 0.65), puddle * 0.72);

	// Animated tiny rain ripple perturbation in puddles!
	vec2 rip_uv = UV * vec2(48.0, 1400.0);
	float r1 = sin(length(fract(rip_uv) - 0.5) * 32.0 - TIME * 7.5);
	float ripple_mask = smoothstep(0.3, 0.0, length(fract(rip_uv) - 0.5)) * puddle;
	vec3 base_n = mix(vec3(0.5, 0.5, 1.0), nrm, 0.55 * (1.0 - puddle * 0.8));
	NORMAL_MAP = clamp(base_n + vec3(r1 * 0.04 * ripple_mask, r1 * 0.04 * ripple_mask, 0.0), 0.0, 1.0);

	ALBEDO = col;
	// Roughness map contrast: dry matte asphalt (0.86) vs wet glossy sheen (0.26) vs mirror puddle (0.04)!
	ROUGHNESS = mix(0.86, mix(0.30, 0.05, puddle), wetness);
	METALLIC = mix(0.02, 0.45, puddle);
	SPECULAR = mix(0.45, 0.98, wetness * 0.7 + puddle * 0.3);
	CLEARCOAT = puddle * 0.92;
	CLEARCOAT_ROUGHNESS = 0.04;
}
