shader_type canvas_item;

// Keep the wind effect stable with nearest-neighbour pixel art.  Sampling
// neighbouring texels per pixel makes atlas borders bleed into each other and
// causes the foliage to look torn or flickery at runtime.
uniform float wind_strength : hint_range(0.0, 1.0) = 0.18;
uniform float sway_speed : hint_range(0.1, 4.0) = 1.25;

float foliage_mask(vec3 color, float alpha) {
	float green_dominance = color.g - max(color.r, color.b) * 0.72;
	return smoothstep(0.035, 0.22, green_dominance) * smoothstep(0.04, 0.35, alpha);
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float foliage = foliage_mask(base.rgb, base.a);
	if (foliage < 0.01) {
		COLOR = base;
	} else {
		// Give each atlas-sized patch its own slow phase, but never resample the
		// texture at an offset.  The latter is especially broken with nearest
		// filtering because individual pixels snap to unrelated neighbour texels.
		vec2 source_pixel = UV / TEXTURE_PIXEL_SIZE;
		vec2 patch = floor(source_pixel / vec2(48.0, 48.0));
		float local_phase = dot(patch, vec2(0.71, 1.17));
		float gust = 0.5 + 0.5 * sin(TIME * sway_speed + local_phase);
		float wind_amount = smoothstep(0.04, 1.0, wind_strength);
		float shimmer = (gust - 0.5) * wind_amount * 0.075 * foliage;
		vec3 wind_tint = vec3(0.86, 1.05, 0.88);
		COLOR = vec4(base.rgb * (vec3(1.0) + wind_tint * shimmer), base.a);
	}
}
