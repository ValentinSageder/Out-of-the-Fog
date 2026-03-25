shader_type canvas_item;
render_mode unshaded;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform vec3 warm_tint : source_color = vec3(1.12, 1.04, 0.78);
uniform float warm_strength : hint_range(0.0, 1.0) = 0.24;
uniform float contrast : hint_range(0.8, 1.4) = 1.08;
uniform float saturation : hint_range(0.5, 1.5) = 1.06;

uniform float shadow_strength : hint_range(0.0, 1.0) = 0.22;
uniform float shadow_scale : hint_range(0.8, 8.0) = 2.6;
uniform float shadow_speed : hint_range(0.0, 0.2) = 0.018;

uniform float ray_strength : hint_range(0.0, 1.0) = 0.17;
uniform float ray_density : hint_range(4.0, 24.0) = 10.0;
uniform vec2 ray_origin = vec2(-0.10, -0.22);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.45);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 5; i++) {
		value += amplitude * noise(p);
		p = p * 2.03 + vec2(9.7, 6.3);
		amplitude *= 0.52;
	}
	return value;
}

vec3 with_saturation(vec3 c, float amount) {
	float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
	return mix(vec3(luma), c, amount);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(SCREEN_TEXTURE, uv).rgb;

	col = with_saturation(col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	vec3 warm = mix(col, col * warm_tint, warm_strength);

	float t = TIME * shadow_speed;
	float s1 = fbm(uv * shadow_scale + vec2(t, -t * 0.5));
	float s2 = fbm(uv * (shadow_scale * 1.9) + vec2(-t * 1.1, t * 0.8));
	float shadow_field = smoothstep(0.58, 0.86, s1 * 0.65 + s2 * 0.35);
	vec3 shadowed = warm * (1.0 - shadow_field * shadow_strength);

	vec2 from_sun = uv - ray_origin;
	float ang = atan(from_sun.y, from_sun.x);
	float rays = sin(ang * ray_density + TIME * 0.14) * 0.5 + 0.5;
	float ray_mask = smoothstep(0.0, 1.0, rays) * exp(-length(from_sun) * 1.35);
	shadowed += vec3(1.0, 0.92, 0.70) * (ray_mask * ray_strength);

	COLOR = vec4(shadowed, 1.0);
}
