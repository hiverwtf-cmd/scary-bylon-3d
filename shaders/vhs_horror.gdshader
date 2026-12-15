shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform float aberration : hint_range(0.0, 0.03) = 0.0022;
uniform float noise_strength : hint_range(0.0, 0.25) = 0.045;
uniform float scanline_strength : hint_range(0.0, 0.6) = 0.16;
uniform float vignette_strength : hint_range(0.0, 2.0) = 0.72;
uniform float panic_level : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float arc_flash : hint_range(0.0, 1.0) = 0.0;
uniform float pixelation : hint_range(0.0, 1.0) = 0.35;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// Subtle retro PSX/VHS pixelation grid
	if (pixelation > 0.01) {
		vec2 grid = mix(vec2(1280.0, 720.0), vec2(480.0, 270.0), clamp(pixelation, 0.0, 1.0));
		uv = floor(uv * grid) / grid;
	}

	// VHS horizontal tape tear glitch during scares
	if (glitch_intensity > 0.01) {
		float band = floor(uv.y * 42.0);
		float n_band = hash12(vec2(band, floor(TIME * 24.0)));
		if (n_band > 1.0 - glitch_intensity * 0.42) {
			float shift = (hash12(vec2(band + 17.0, floor(TIME * 35.0))) - 0.5) * 0.14 * glitch_intensity;
			uv.x = clamp(uv.x + shift, 0.0, 1.0);
		}
		float jitter = (hash12(vec2(floor(TIME * 45.0), 3.1)) - 0.5) * 0.018 * glitch_intensity;
		uv.y = clamp(uv.y + jitter, 0.0, 1.0);
	}

	// Chromatic aberration amplified by panic & glitch
	float ca = aberration + panic_level * 0.0055 + glitch_intensity * 0.012;
	float r = texture(screen_texture, clamp(uv + vec2(ca, 0.0), vec2(0.0), vec2(1.0))).r;
	float g = texture(screen_texture, uv).g;
	float b = texture(screen_texture, clamp(uv - vec2(ca, 0.0), vec2(0.0), vec2(1.0))).b;
	vec3 col = vec3(r, g, b);

	// CRT scanlines
	float scan = sin(SCREEN_UV.y * 720.0 * 3.14159) * 0.5 + 0.5;
	col *= 1.0 - scan * scanline_strength;

	// Animated VHS grain
	float grain = (hash12(SCREEN_UV * vec2(640.0, 360.0) + fract(TIME * 19.37) * 100.0) - 0.5);
	col += grain * (noise_strength + panic_level * 0.055 + glitch_intensity * 0.09);

	// Vignette + blood-red panic pulse
	vec2 centered = SCREEN_UV - vec2(0.5);
	float dist = length(centered * vec2(1.18, 1.0));
	float vig = smoothstep(0.30, 0.88, dist);
	col *= 1.0 - vig * vignette_strength * 0.78;

	if (panic_level > 0.01) {
		float pulse = 0.72 + 0.28 * sin(TIME * 9.5);
		vec3 blood = vec3(0.58, 0.02, 0.03);
		col = mix(col, blood, clamp(vig * panic_level * 0.78 * pulse, 0.0, 0.85));
	}

	// Blue-white electric arc flash on RAM short-circuit
	if (arc_flash > 0.001) {
		vec3 arc_col = vec3(0.84, 0.94, 1.0);
		col = mix(col, arc_col, clamp(arc_flash, 0.0, 1.0));
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
