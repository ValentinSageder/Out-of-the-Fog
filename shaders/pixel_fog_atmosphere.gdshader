shader_type canvas_item;
render_mode unshaded;

// A single, low-resolution fog mass.  Quantised UVs keep the atmospheric
// haze pixel-art friendly while the drifting noise avoids visible particles.
uniform float weather_mist : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	local = local * local * (3.0 - 2.0 * local);
	return mix(
		mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), local.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0, 1.0)), local.x),
		local.y
	);
}

void fragment() {
	vec2 pixel_uv = floor(UV * vec2(240.0, 135.0)) / vec2(240.0, 135.0);
	float low = value_noise(pixel_uv * vec2(3.0, 2.3) + vec2(TIME * 0.018, -TIME * 0.008));
	float detail = value_noise(pixel_uv * vec2(9.0, 5.0) + vec2(-TIME * 0.035, TIME * 0.014));
	float field = low * 0.72 + detail * 0.28;
	// Hazy distance starts high in the frame and becomes strongest through the
	// middle/lower forest, like a cold fog-filled woodland.
	float depth = smoothstep(-0.08, 0.92, pixel_uv.y);
	float density = smoothstep(0.16, 0.74, field + depth * 0.36);
	// Strong blue-grey distance haze: a clear single atmosphere instead of
	// translucent decorative smoke.
	float alpha = (0.25 + weather_mist * 0.18) * (0.70 + density * 0.58);
	COLOR = vec4(vec3(0.47, 0.61, 0.75), alpha);
}
