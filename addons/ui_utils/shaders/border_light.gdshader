shader_type canvas_item;

// A light that runs along the border, for what is selected or special

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

group_uniforms light;
uniform vec4 light_color : source_color = vec4(1.0, 0.85, 0.3, 1.0);
/** The whole border, under the lights */
uniform vec4 border_color : source_color = vec4(1.0, 1.0, 1.0, 0.15);
uniform int light_count : hint_range(1, 8) = 2;
/** Length of the tail, of the distance between two lights */
uniform float tail : hint_range(0.01, 1.0) = 0.6;

group_uniforms border;
/** In pixels */
uniform float thickness : hint_range(0.5, 50.0, 0.5) = 4.0;
/** Pixels of light to the inside */
uniform float glow : hint_range(0.0, 200.0, 1.0) = 14.0;
/** In pixels, the same as the one of the StyleBox */
uniform float corner_radius : hint_range(0.0, 200.0, 0.5) = 16.0;

group_uniforms animation;
/** Turns per second */
uniform float speed : hint_range(-5.0, 5.0) = 0.25;
uniform float time_offset = 0.0;
group_uniforms;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

// Along the border from 0 to 1, clockwise from the top left. The corners are arcs, so the light turns without a cut
float get_turn(vec2 position, vec2 size) {
	float radius = min(max(corner_radius, thickness + glow), min(size.x, size.y) * 0.5);
	vec2 side = size - 2.0 * radius;
	vec2 away = position - size * 0.5;
	vec2 corner = abs(away) - side * 0.5;
	float arc = radius * PI * 0.5;
	float along;
	if (corner.x > 0.0 && corner.y > 0.0) {
		// From the horizontal side to the vertical one
		float turn = atan(corner.x, corner.y) / (PI * 0.5);
		if (away.y < 0.0) {
			along = away.x > 0.0 ? side.x + turn * arc : -turn * arc;
		} else {
			along = away.x > 0.0 ? side.x + side.y + (2.0 - turn) * arc : 2.0 * side.x + side.y + (2.0 + turn) * arc;
		}
	} else if (corner.y > corner.x) {
		along = away.y < 0.0 ? away.x + side.x * 0.5 : side.x + side.y + 2.0 * arc + side.x * 0.5 - away.x;
	} else {
		along = away.x > 0.0 ? side.x + arc + away.y + side.y * 0.5 : 2.0 * side.x + side.y + 3.0 * arc + side.y * 0.5 - away.y;
	}
	return along / (2.0 * (side.x + side.y) + 4.0 * arc);
}

void fragment() {
	vec2 position;
	vec2 size;
	bool painted = get_node(UV_SHIFT, position, size);
	vec4 base = COLOR;
	float distance_in = -rounded_box(position, size, corner_radius);
	float border = 1.0 - smoothstep(thickness - 0.75, thickness + 0.75, distance_in);
	float halo = glow > 0.0 ? exp(-max(distance_in - thickness, 0.0) / glow * 3.0) * 0.5 : 0.0;
	float behind = fract((TIME * speed + time_offset - get_turn(position, size)) * float(light_count));
	behind = speed < 0.0 ? 1.0 - behind : behind;
	float light = pow(max(1.0 - behind / tail, 0.0), 2.0);
	// The front of the light isn't cut
	light = max(light, smoothstep(0.985, 1.0, behind));
	base = paint(base, vec4(border_color.rgb, border_color.a * border));
	if (painted) {
		COLOR = paint(base, vec4(light_color.rgb, light_color.a * light * max(border, halo)));
	}
}
