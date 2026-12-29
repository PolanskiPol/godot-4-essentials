shader_type canvas_item;

// Makes the node appear or disappear in pieces, animating progress

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

/** 0 whole, 1 gone */
uniform float progress : hint_range(0.0, 1.0) = 0.4;
/** Pixels of the pieces */
uniform float piece_size : hint_range(1.0, 300.0, 1.0) = 28.0;
/** Pieces of one pixel color, 0 for smooth ones */
uniform float pixel_size : hint_range(0.0, 50.0, 1.0) = 0.0;
/** Color of the border of what is left */
uniform vec4 edge_color : source_color = vec4(1.0, 0.6, 0.1, 1.0);
uniform float edge_width : hint_range(0.0, 0.5) = 0.08;
/** How much it goes from side to side instead of everywhere at once */
uniform float direction_strength : hint_range(0.0, 1.0) = 0.0;
/** In degrees: 0 starts on the left, 90 on the top */
uniform float direction_angle : hint_range(-180.0, 180.0, 1.0) = 0.0;
uniform float seed = 0.0;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

void fragment() {
	vec2 position;
	vec2 size;
	bool painted = get_node(UV_SHIFT, position, size);
	vec4 base = COLOR;
	vec2 at = pixel_size > 0.0 ? (floor(position / pixel_size) + 0.5) * pixel_size : position;
	vec2 point = at / piece_size + seed * 17.3;
	float noise = value_noise(point) * 0.6 + value_noise(point * 2.1 + 9.1) * 0.28 + value_noise(point * 4.3 + 3.7) * 0.12;
	// Most of the noise is around 0.5: spread, so what is gone is about the progress
	noise = smoothstep(0.18, 0.82, noise);
	vec2 direction = vec2(cos(radians(direction_angle)), sin(radians(direction_angle)));
	float side = dot(at - size * 0.5, direction) / max(dot(abs(direction), size), 1.0) + 0.5;
	float order = mix(noise, side * 0.75 + noise * 0.25, direction_strength);
	// At 0 nothing is gone and at 1 neither the border is left
	float limit = progress * (1.0 + edge_width + 0.02) - edge_width - 0.01;
	float smooth_edge = pixel_size > 0.0 ? 0.0005 : max(fwidth(order), 0.0005);
	float left = smoothstep(limit - smooth_edge, limit + smooth_edge, order);
	float edge = edge_width > 0.0 ? 1.0 - smoothstep(limit + edge_width - smooth_edge, limit + edge_width + smooth_edge, order) : 0.0;
	base = paint(base, vec4(edge_color.rgb, edge_color.a * edge * step(0.0001, progress)));
	if (painted) {
		COLOR = vec4(base.rgb, base.a * left);
	}
}
