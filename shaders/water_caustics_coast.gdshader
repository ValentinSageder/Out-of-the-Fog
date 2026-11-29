shader_type canvas_item;
render_mode blend_mix;

uniform sampler2D caustic_sheet : filter_nearest;
uniform vec2 mask_size_px = vec2(1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.18;

void fragment() {
	// The 12 pixel frames form one horizontal 48x48 strip.
	// Repeating in world pixels keeps the animation locked to the map grid.
	vec2 world_pixel = floor(UV * mask_size_px);
	vec2 tile_pixel = mod(world_pixel, 48.0) + vec2(0.5);
	float frame = mod(floor(TIME * 10.0), 12.0);
	vec2 sheet_uv = (tile_pixel + vec2(frame * 48.0, 0.0)) / vec2(576.0, 48.0);
	vec4 caustic = texture(caustic_sheet, sheet_uv);
	float coast_fade = texture(TEXTURE, UV).a;
	COLOR = vec4(caustic.rgb, caustic.a * coast_fade * opacity);
}
