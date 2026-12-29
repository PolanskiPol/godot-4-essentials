shader_type canvas_item;

// Covers the node like a clock: cooldowns, timers, loading

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

/** Part already done, from 0 to 1 */
uniform float progress : hint_range(0.0, 1.0) = 0.65;
/** What is left */
uniform vec4 left_color : source_color = vec4(0.0, 0.0, 0.0, 0.6);
/** What is done, transparent to see the node */
uniform vec4 done_color : source_color = vec4(0.0);
/** Line between both, in pixels */
uniform vec4 hand_color : source_color = vec4(1.0, 1.0, 1.0, 0.9);
uniform float hand_width : hint_range(0.0, 20.0, 0.5) = 2.0;
/** In degrees, 0 at the top */
uniform float start_angle : hint_range(-180.0, 180.0, 1.0) = 0.0;
uniform bool clockwise = true;
/** Hides the center to make a ring, of the shortest side */
uniform float hole : hint_range(0.0, 1.0) = 0.0;
/** Hides the corners to make a circle */
uniform bool circle = false;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

void fragment() {
	vec2 position;
	vec2 size;
	bool painted = get_node(UV_SHIFT, position, size);
	vec4 base = COLOR;
	vec2 away = rotate_2d(position - size * 0.5, -radians(start_angle));
	if (!clockwise) {
		away.x = -away.x;
	}
	float turn = fract(atan(away.x, -away.y) / TAU + 1.0);
	float distance_to = length(away);
	// Pixels to the hand, and to the start
	float to_hand = (turn - progress) * TAU * max(distance_to, 0.001);
	float is_left = smoothstep(-0.75, 0.75, to_hand);
	is_left = progress <= 0.0 ? 1.0 : (progress >= 1.0 ? 0.0 : is_left);
	base = paint(base, mix(done_color, left_color, is_left));
	if (hand_width > 0.0 && progress > 0.0 && progress < 1.0) {
		vec2 hand = vec2(sin(progress * TAU), -cos(progress * TAU));
		float across = abs(away.x * hand.y - away.y * hand.x);
		float from_center = min(away.y, 0.0);
		float line_hand = (1.0 - smoothstep(hand_width * 0.5 - 0.6, hand_width * 0.5 + 0.6, across)) * step(0.0, dot(away, hand));
		float line_start = (1.0 - smoothstep(hand_width * 0.5 - 0.6, hand_width * 0.5 + 0.6, abs(away.x))) * step(from_center, -0.001);
		base = paint(base, vec4(hand_color.rgb, hand_color.a * max(line_hand, line_start)));
	}
	float radius = min(size.x, size.y) * 0.5;
	if (hole > 0.0) {
		base.a *= smoothstep(-0.75, 0.75, distance_to - radius * hole);
	}
	if (circle) {
		base.a *= 1.0 - smoothstep(-0.75, 0.75, distance_to - radius + 0.75);
	}
	if (painted) {
		COLOR = base;
	}
}
