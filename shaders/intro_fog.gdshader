shader_type canvas_item;
render_mode unshaded;

float hash21(vec2 point) {
	point = fract(point * vec2(123.34, 456.21));
	point += dot(point, point + 45.32);
	return fract(point.x * point.y);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	local = local * local * (3.0 - 2.0 * local);
	return mix(
		mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), local.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0, 1.0)), local.x),
		local.y
	);
}

float fog_noise(vec2 point) {
	float result = 0.0;
	result += value_noise(point) * 0.56;
	result += value_noise(point * 2.03 + 17.3) * 0.27;
	result += value_noise(point * 4.11 + 5.9) * 0.17;
	return result;
}

void fragment() {
	vec2 uv = UV;
	float far_fog = fog_noise(vec2(uv.x * 2.05 - TIME * 0.032, uv.y * 5.2 + TIME * 0.012));
	float near_fog = fog_noise(vec2(uv.x * 1.15 + TIME * 0.048, uv.y * 3.3 - TIME * 0.018));
	float far_band = smoothstep(0.44, 0.72, far_fog) * smoothstep(0.02, 0.78, uv.y);
	float near_band = smoothstep(0.48, 0.74, near_fog) * smoothstep(0.22, 1.0, uv.y);
	float vignette = smoothstep(1.18, 0.26, length((uv - 0.5) * vec2(1.45, 0.82)));
	float alpha = (far_band * 0.43 + near_band * 0.50) * (0.58 + vignette * 0.42);
	vec3 fog_color = mix(vec3(0.25, 0.36, 0.49), vec3(0.57, 0.68, 0.78), near_band);
	COLOR = vec4(fog_color, alpha);
}
