shader_type canvas_item;

// Cheap Android-friendly mobile post-processing overlay:
// subtle film grain, lens vignette, camera fade/blackout, eyelid blink, and speed/damage edge pulse.
uniform float fade_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float blink_amount : hint_range(0.0, 1.0) = 0.0;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.28;
uniform float grain_strength : hint_range(0.0, 0.1) = 0.018;
uniform float edge_pulse : hint_range(0.0, 1.0) = 0.0;
uniform vec4 pulse_color : source_color = vec4(0.95, 0.22, 0.14, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered * vec2(1.18, 1.0));

	// Subtle vignette + speed/damage pulse
	float vig = smoothstep(0.36, 0.92, dist) * vignette_strength;
	float pulse = smoothstep(0.38, 0.88, dist) * edge_pulse * 0.65;

	// Cheap animated film grain
	float grain = (hash(uv * 320.0 + vec2(TIME * 17.0, TIME * 11.0)) - 0.5) * grain_strength;

	// Optional eyelid blink mask
	float blink_edge = abs(uv.y - 0.5) * 2.0;
	float blink = step(1.0 - blink_amount, blink_edge);

	vec3 col = mix(vec3(0.0), pulse_color.rgb, clamp(pulse / max(0.001, vig + pulse + 0.001), 0.0, 1.0));
	float alpha = clamp(vig + pulse + fade_alpha + blink + max(0.0, grain), 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
