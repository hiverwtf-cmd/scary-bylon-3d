shader_type canvas_item;
render_mode blend_mix;

uniform float scanline_strength : hint_range(0.0, 0.6) = 0.16;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.72;
uniform float panic_level : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float arc_flash : hint_range(0.0, 1.0) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 centered = SCREEN_UV - vec2(0.5);
	float dist = length(centered * vec2(1.18, 1.0));
	float vig = smoothstep(0.32, 0.90, dist);

	// Subtle dark horror edge vignette + scanlines (zero framebuffer readback!)
	float scan = (sin(SCREEN_UV.y * 540.0 * 3.14159) * 0.5 + 0.5) * scanline_strength * 0.55;
	vec3 col = vec3(0.0);
	float alpha = clamp(vig * vignette_strength * 0.76 + scan, 0.0, 0.92);

	// Blood-red panic pulse on screen edges
	if (panic_level > 0.01) {
		float pulse = 0.72 + 0.28 * sin(TIME * 9.5);
		float blood_w = clamp(vig * panic_level * 0.85 * pulse, 0.0, 0.85);
		col = mix(col, vec3(0.58, 0.02, 0.03), blood_w);
		alpha = max(alpha, blood_w * 0.82);
	}

	// Horizontal VHS glitch bars during scares
	if (glitch_intensity > 0.04) {
		float band = floor(SCREEN_UV.y * 36.0);
		float n_band = hash12(vec2(band, floor(TIME * 24.0)));
		if (n_band > 1.0 - glitch_intensity * 0.32) {
			float static_v = hash12(vec2(floor(SCREEN_UV.x * 160.0), band + floor(TIME * 30.0)));
			col = mix(col, vec3(0.75, 0.12, 0.14) * static_v, 0.75);
			alpha = max(alpha, 0.35 * glitch_intensity);
		}
	}

	// Electric blue-white arc flash when broth hits Kingston FURY DDR4 3600MHz
	if (arc_flash > 0.005) {
		col = mix(col, vec3(0.84, 0.94, 1.0), clamp(arc_flash, 0.0, 1.0));
		alpha = max(alpha, clamp(arc_flash, 0.0, 1.0));
	}

	COLOR = vec4(col, alpha);
}
