shader_type canvas_item;
render_mode unshaded;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, repeat_disable, filter_linear;

uniform float effect_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 player_screen_uv = vec2(0.5, 0.5);
uniform vec3 fog_color : source_color = vec3(0.56, 0.86, 0.93);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	local = local * local * (3.0 - 2.0 * local);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

float fog_noise(vec2 p) {
	float result = 0.0;
	float amplitude = 0.55;
	for (int octave = 0; octave < 4; octave++) {
		result += value_noise(p) * amplitude;
		p = p * 2.03 + vec2(9.7, 4.3);
		amplitude *= 0.48;
	}
	return result;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 scene_color = texture(SCREEN_TEXTURE, uv).rgb;
	float aspect = SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.000001);
	vec2 from_player = uv - player_screen_uv;
	from_player.x *= aspect;
	float radius = length(from_player);
	vec2 radial_direction = from_player / max(radius, 0.0001);

	// Sampling progressively inward makes the noise itself travel away from the
	// player. Layered samples stretch the shapes into loose outward fog trails.
	vec2 outward_sample = from_player - radial_direction * TIME * 0.055;
	vec2 trailing_sample = outward_sample - radial_direction * 0.045;
	float broad_fog = fog_noise(outward_sample * 7.2 + vec2(TIME * 0.018, -TIME * 0.012));
	float trailing_fog = fog_noise(trailing_sample * 7.2 + vec2(TIME * 0.018, -TIME * 0.012));
	float fine_fog = fog_noise(outward_sample * 14.5 + vec2(-TIME * 0.026, TIME * 0.021));
	float wisps = smoothstep(0.37, 0.82, max(broad_fog, trailing_fog) * 0.76 + fine_fog * 0.34);

	// Keep the character readable while the denser mist streams away from them.
	float clear_core = smoothstep(0.025, 0.105, radius);
	float flowing_fog = mix(0.34, 1.0, wisps) * clear_core;

	float luminance = dot(scene_color, vec3(0.2126, 0.7152, 0.0722));
	vec3 wraith_world = mix(vec3(luminance) * vec3(0.74, 0.88, 0.96), scene_color * vec3(0.46, 0.63, 0.70), 0.22);
	wraith_world = (wraith_world - 0.5) * 1.18 + 0.5;
	vec3 color = mix(scene_color, wraith_world, effect_strength * 0.92);
	color = mix(color, fog_color, flowing_fog * effect_strength * 0.50);

	float edge_vignette = smoothstep(0.30, 0.78, radius);
	color *= 1.0 - edge_vignette * effect_strength * 0.42;

	COLOR = vec4(max(color, vec3(0.0)), 1.0);
}
