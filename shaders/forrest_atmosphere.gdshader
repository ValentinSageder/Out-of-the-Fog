shader_type canvas_item;
render_mode unshaded;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D cliff_mask : repeat_disable, filter_linear;

uniform vec3 evening_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float evening_strength : hint_range(0.0, 1.0) = 0.0;
uniform float contrast : hint_range(0.8, 1.4) = 1.0;
uniform float global_darkness : hint_range(0.0, 1.0) = 0.0;
uniform vec3 forest_tint : source_color = vec3(0.72, 1.08, 0.74);
uniform float forest_strength : hint_range(0.0, 1.0) = 0.0;
uniform float saturation : hint_range(0.5, 1.5) = 1.0;
uniform float exposure : hint_range(0.5, 1.4) = 1.0;
uniform float cloud_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sunlight_tint : source_color = vec3(1.0, 0.88, 0.52);
uniform float sunlight_strength : hint_range(0.0, 0.5) = 0.0;
uniform float canopy_shadow_strength : hint_range(0.0, 0.5) = 0.0;
uniform vec3 mist_tint : source_color = vec3(0.42, 0.64, 0.47);

uniform float shadow_strength : hint_range(0.0, 1.0) = 0.0;
uniform float shadow_scale : hint_range(0.5, 8.0) = 1.0;
uniform float shadow_speed : hint_range(0.0, 0.3) = 0.0;
uniform float heat_strength : hint_range(0.0, 0.05) = 0.0;
uniform vec2 wind_dir = vec2(0.0, 0.0);
uniform vec2 flow_offset = vec2(0.0, 0.0);
uniform vec2 world_offset = vec2(0.0, 0.0);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.0;
uniform float rain_strength : hint_range(0.0, 1.0) = 0.0;
uniform float rain_speed : hint_range(0.0, 4.0) = 0.0;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.0;
uniform float lightning_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec2 cliff_mask_origin = vec2(0.0, 0.0);
uniform vec2 cliff_mask_world_size = vec2(1.0, 1.0);
uniform vec2 screen_world_origin = vec2(0.0, 0.0);
uniform vec2 screen_world_size = vec2(1.0, 1.0);
uniform float terrain_edge_shadow_strength : hint_range(0.0, 0.6) = 0.28;

uniform vec2 player_screen_uv = vec2(0.5, 0.5);
uniform float player_light_radius : hint_range(0.02, 0.7) = 0.16;
uniform float player_light_softness : hint_range(0.005, 0.35) = 0.12;
uniform float player_light_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 player_light_tint : source_color = vec3(1.0, 0.72, 0.38);
uniform vec3 player_core_tint : source_color = vec3(1.0, 0.86, 0.60);
uniform float player_flicker_strength : hint_range(0.0, 0.5) = 0.0;
uniform float player_flicker_speed : hint_range(0.0, 12.0) = 0.0;
uniform float player_on_cliff : hint_range(0.0, 1.0) = 0.0;

uniform vec3 reveal_points[24];
uniform int reveal_count = 0;
uniform float reveal_softness : hint_range(0.002, 0.16) = 0.04;
uniform float reveal_boost : hint_range(0.0, 1.5) = 0.20;

float radial_light(vec2 uv, vec2 center, float radius, float softness) {
	float d = distance(uv, center);
	return 1.0 - smoothstep(radius, radius + softness, d);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float forest_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	local = local * local * (3.0 - 2.0 * local);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

float terrain_edge_mask(vec2 screen_uv) {
	vec2 world_position = screen_world_origin + screen_uv * screen_world_size;
	vec2 mask_uv = (world_position - cliff_mask_origin) / max(cliff_mask_world_size, vec2(0.001));
	if (mask_uv.x < 0.0 || mask_uv.x > 1.0 || mask_uv.y < 0.0 || mask_uv.y > 1.0) {
		return 0.0;
	}
	return texture(cliff_mask, mask_uv).r;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float heat_ground = smoothstep(0.32, 1.0, uv.y);
	float heat_wave = sin(uv.y * 30.0 + TIME * 2.4 + sin(uv.x * 6.0)) + sin(uv.y * 54.0 - TIME * 3.0 + uv.x * 12.0) * 0.32;
	vec2 heat_offset = vec2(heat_wave * heat_strength * heat_ground * 0.00125, 0.0);
	vec3 base = texture(SCREEN_TEXTURE, uv + heat_offset).rgb;
	vec3 col = (base - 0.5) * contrast + 0.5;
	float luminance = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luminance), col, saturation);
	float green_mask = smoothstep(-0.08, 0.24, base.g - max(base.r, base.b));
	float forest_mix = forest_strength * mix(0.42, 1.0, green_mask);
	col = mix(col, col * forest_tint, forest_mix);
	col = mix(col, col * evening_tint, evening_strength);
	float terrain_edge = terrain_edge_mask(uv);
	col *= 1.0 - terrain_edge * terrain_edge_shadow_strength;

	vec2 forest_uv = uv + world_offset;
	vec2 drifting_uv = forest_uv + flow_offset * 0.018;
	float broad_canopy = forest_noise(drifting_uv * vec2(6.0, 4.2));
	float fine_canopy = forest_noise(drifting_uv * vec2(13.0, 9.0) + 4.7);
	float canopy = smoothstep(0.30, 0.78, broad_canopy * 0.72 + fine_canopy * 0.28);
	col *= 1.0 - canopy * canopy_shadow_strength;

	float beam_wave = 0.5 + 0.5 * sin((forest_uv.x * 7.0 + forest_uv.y * 2.15) * 6.28318);
	float beam_breakup = forest_noise(forest_uv * vec2(4.2, 2.4) + vec2(1.7, 8.3));
	float sunbeam = smoothstep(0.72, 0.98, beam_wave) * mix(0.35, 1.0, beam_breakup);
	sunbeam *= 1.0 - smoothstep(0.08, 1.05, uv.y);
	col += sunlight_tint * sunbeam * sunlight_strength;

	float mist_noise = forest_noise(drifting_uv * vec2(4.5, 2.2) + 11.0);
	float mist_band = smoothstep(0.24, 1.0, uv.y) * smoothstep(0.28, 0.78, mist_noise);
	col = mix(col, mist_tint, mist_band * mist_strength * 0.30);
	float cloud_field = forest_noise(forest_uv * vec2(2.4, 1.7) + flow_offset * 0.006);
	float cloud_mask = smoothstep(0.30, 0.76, cloud_field) * cloud_strength;
	col = mix(col, col * vec3(0.76, 0.88, 0.84), cloud_mask * 0.32);
	col = mix(col, col * vec3(0.78, 0.91, 1.02), rain_strength * 0.13);
	col = mix(col, col * vec3(1.045, 0.985, 0.84), heat_strength * heat_ground * 4.0);
	col *= exposure;

	float player_core = radial_light(uv, player_screen_uv, player_light_radius * 0.54, player_light_softness * 0.55);
	float player_halo = radial_light(uv, player_screen_uv, player_light_radius, player_light_softness);
	float player_flicker = 1.0 + sin(TIME * player_flicker_speed) * player_flicker_strength;
	float light_mask = clamp(max(player_core, player_halo * 0.72) * player_light_strength * player_flicker, 0.0, 1.0);

	float reveal_mask = 0.0;
	for (int i = 0; i < 24; i++) {
		if (i >= reveal_count) {
			break;
		}
		vec3 point_data = reveal_points[i];
		float point_light = radial_light(uv, point_data.xy, point_data.z, reveal_softness);
		reveal_mask = max(reveal_mask, point_light);
	}
	light_mask = max(light_mask, reveal_mask);

	float darkness = clamp(global_darkness, 0.0, 0.95);
	col *= 1.0 - (darkness * (1.0 - light_mask));
	col += player_light_tint * player_halo * player_light_strength * darkness * 0.18;
	col += player_core_tint * player_core * player_light_strength * darkness * 0.14;
	col += vec3(0.30, 0.62, 0.78) * reveal_mask * reveal_boost * darkness;
	float vignette = smoothstep(0.42, 0.96, distance(uv, vec2(0.5)) * 1.42);
	col *= 1.0 - vignette * vignette_strength * 0.42;

	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
