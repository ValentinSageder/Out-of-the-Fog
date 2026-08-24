shader_type canvas_item;
render_mode unshaded;

uniform float rain : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec4 page = texture(TEXTURE, UV);
	float rain_visible = step(0.001, rain) * step(0.001, page.a);
	vec2 grid = vec2(13.0, 9.0);
	vec2 cell_position = UV * grid;
	vec2 cell_id = floor(cell_position);
	vec2 cell_uv = fract(cell_position) - 0.5;
	float seed = hash21(cell_id);
	float active = step(1.0 - (0.05 + rain * 0.12), seed) * rain_visible;
	float cycle = fract(TIME * (0.095 + hash21(cell_id + 4.0) * 0.035) + hash21(cell_id + 17.0));
	float x_offset = (hash21(cell_id + 33.0) - 0.5) * 0.60;
	float falling = 1.0 - smoothstep(0.46, 0.56, cycle);
	float drop_y = mix(-0.42, 0.18, smoothstep(0.04, 0.52, cycle));
	float drop = (1.0 - smoothstep(0.020, 0.040, length(cell_uv - vec2(x_offset, drop_y)))) * falling;

	// The wet mark expands, then retracts and fades back into the parchment.
	float splash_time = clamp((cycle - 0.52) / 0.44, 0.0, 1.0);
	float pulse = sin(splash_time * 3.14159265);
	float radius = mix(0.018, 0.135, pulse);
	float distance_to_impact = length(vec2(cell_uv.x - x_offset, (cell_uv.y - 0.19) * 1.7));
	float wet_spot = 1.0 - smoothstep(radius * 0.60, radius, distance_to_impact);
	float ring = smoothstep(radius * 0.56, radius * 0.74, distance_to_impact) * (1.0 - smoothstep(radius * 0.84, radius, distance_to_impact));
	float stain_alpha = active * smoothstep(0.52, 0.58, cycle) * (1.0 - smoothstep(0.92, 0.99, cycle));
	vec3 wet_color = vec3(0.30, 0.47, 0.54);
	vec3 color = mix(page.rgb, wet_color, wet_spot * stain_alpha * 0.18);
	color = mix(color, vec3(0.72, 0.90, 0.96), (drop * 0.54 + ring * stain_alpha * 0.42) * active);
	COLOR = vec4(color, page.a);
}
