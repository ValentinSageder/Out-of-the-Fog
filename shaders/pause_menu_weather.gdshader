shader_type canvas_item;
render_mode unshaded;

uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform float mist : hint_range(0.0, 1.0) = 0.0;
uniform float wind : hint_range(0.0, 1.0) = 0.0;
uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform float storm : hint_range(0.0, 1.0) = 0.0;
uniform float lightning : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float rain_streak(vec2 uv, vec2 grid, float fall_speed, float density, float thickness, float length) {
	vec2 flowing_uv = uv;
	flowing_uv.x += (uv.y - 0.5) * (0.05 + wind * 0.18);
	flowing_uv.y += TIME * fall_speed;
	vec2 cell_position = flowing_uv * grid;
	vec2 cell_id = floor(cell_position);
	vec2 cell_uv = fract(cell_position) - 0.5;
	float seed = hash21(cell_id);
	float active = step(1.0 - density, seed);
	float lane_offset = (hash21(cell_id + vec2(31.0, 7.0)) - 0.5) * 0.72;
	float line_x = 1.0 - smoothstep(thickness, thickness * 1.8, abs(cell_uv.x - lane_offset));
	float line_y = 1.0 - smoothstep(length, min(0.50, length * 1.10), abs(cell_uv.y));
	return active * line_x * line_y;
}

float ground_splash(vec2 uv, vec2 grid) {
	vec2 cell_position = uv * grid;
	vec2 cell_id = floor(cell_position);
	vec2 cell_uv = fract(cell_position) - 0.5;
	float seed = hash21(cell_id);
	float active = step(0.89, seed);
	float cycle = fract(TIME * (0.10 + hash21(cell_id + 12.0) * 0.04) + hash21(cell_id + 28.0));
	float pulse = sin(clamp(cycle / 0.74, 0.0, 1.0) * 3.14159265);
	float radius = mix(0.035, 0.34, pulse);
	float ellipse_distance = length(vec2(cell_uv.x, cell_uv.y * 1.8));
	float ring = smoothstep(radius * 0.64, radius * 0.78, ellipse_distance);
	ring *= 1.0 - smoothstep(radius * 0.86, radius, ellipse_distance);
	return active * ring * (1.0 - smoothstep(0.74, 0.98, cycle));
}

vec4 over(vec4 below, vec4 above) {
	float combined_alpha = above.a + below.a * (1.0 - above.a);
	if (combined_alpha <= 0.0001) {
		return vec4(0.0);
	}
	vec3 combined_color = (
		above.rgb * above.a + below.rgb * below.a * (1.0 - above.a)
	) / combined_alpha;
	return vec4(combined_color, combined_alpha);
}

void fragment() {
	vec2 uv = UV;
	vec4 result = vec4(0.0);

	float storm_alpha = storm * 0.16;
	result = over(result, vec4(0.05, 0.10, 0.23, storm_alpha));

	if (mist > 0.001) {
		vec2 fog_cell = floor(vec2(uv.x * 7.0 - TIME * (0.08 + wind * 0.12), uv.y * 13.0));
		float fog_noise = hash21(fog_cell);
		float fog_bands = smoothstep(0.15, 0.88, sin(uv.y * 48.0 + fog_noise * 4.0) * 0.5 + 0.5);
		float fog_depth = smoothstep(0.08, 0.92, uv.y);
		float fog_alpha = mist * fog_bands * (0.035 + fog_depth * 0.12);
		result = over(result, vec4(0.61, 0.66, 0.80, fog_alpha));
	}

	if (rain > 0.001) {
		// Full-screen rain: pale distant drops plus a smaller, clearer foreground layer.
		float far_density = 0.050 + rain * 0.070;
		float near_density = 0.026 + rain * 0.040;
		float far_rain = rain_streak(uv, vec2(118.0, 46.0), 0.105, far_density, 0.042, 0.39);
		float near_rain = rain_streak(uv + vec2(0.173, 0.0), vec2(76.0, 30.0), 0.165, near_density, 0.058, 0.46);
		float lower_map_fade = mix(0.72, 1.0, smoothstep(0.0, 0.24, uv.y));
		result = over(result, vec4(0.54, 0.74, 0.88, far_rain * rain * 0.30 * lower_map_fade));
		result = over(result, vec4(0.70, 0.88, 0.98, near_rain * rain * 0.56 * lower_map_fade));
		float splashes = ground_splash(uv, vec2(24.0, 17.0));
		float ground_mask = smoothstep(0.46, 0.62, uv.y);
		result = over(result, vec4(0.68, 0.90, 0.98, splashes * rain * 0.34 * ground_mask));
	}

	if (heat > 0.001) {
		float shimmer = sin((uv.y * 54.0 - TIME * 4.0) + sin(uv.x * 18.0)) * 0.5 + 0.5;
		float heat_alpha = heat * shimmer * smoothstep(0.58, 0.96, uv.y) * 0.075;
		result = over(result, vec4(1.0, 0.55, 0.18, heat_alpha));
	}

	if (lightning > 0.001) {
		float flash_cycle = fract(TIME * 0.19 + 0.37);
		float flash = (1.0 - smoothstep(0.0, 0.025, abs(flash_cycle - 0.02))) * lightning;
		result = over(result, vec4(0.54, 0.78, 1.0, flash * 0.20));
	}

	COLOR = result;
}
