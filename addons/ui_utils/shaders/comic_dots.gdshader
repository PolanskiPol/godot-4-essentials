shader_type canvas_item;

// Halftone dots of a comic, over the color of the node

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

group_uniforms color;
uniform vec4 dot_color : source_color = vec4(0.0, 0.0, 0.0, 0.35);
/** Second color of the dots, in a row out of every two when alternate_colors is on */
uniform vec4 second_dot_color : source_color = vec4(1.0, 1.0, 1.0, 0.35);
uniform bool alternate_colors = false;
/** Behind the dots, transparent to see the node */
uniform vec4 background_color : source_color = vec4(0.0);

group_uniforms dots;
uniform int shape : hint_enum("Circle", "Square", "Diamond", "Ring", "Star") = 0;
/** Pixels between two dots: the smaller, the more dots */
uniform float spacing : hint_range(2.0, 200.0, 0.5) = 14.0;
/** Size of the dots, of the spacing. Above 1 they touch */
uniform float dot_size : hint_range(0.0, 1.6) = 0.7;
/** Of the shape Ring, of its size */
uniform float ring_thickness : hint_range(0.0, 1.0) = 0.35;
uniform float softness : hint_range(0.0, 1.0) = 0.0;
/** In degrees */
uniform float rotation : hint_range(-180.0, 180.0, 1.0) = 45.0;
uniform bool staggered = false;

group_uniforms gradient;
/** Size of the dots where the gradient ends, of dot_size. 1 for all of them the same */
uniform float gradient_size : hint_range(0.0, 1.0) = 0.0;
/** In degrees: 0 smaller to the right, 90 to the bottom */
uniform float gradient_angle : hint_range(-180.0, 180.0, 1.0) = 90.0;
uniform float gradient_start : hint_range(0.0, 1.0) = 0.0;
uniform float gradient_end : hint_range(0.0, 1.0) = 1.0;
/** The dark parts of the node have bigger dots, like printed. Over the gradient */
uniform float follow_brightness : hint_range(0.0, 1.0) = 0.0;

group_uniforms animation;
/** Pixels per second */
uniform vec2 scroll = vec2(8.0, 0.0);
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_speed : hint_range(0.0, 10.0) = 1.0;
/** Pixels between two waves of the pulse, 0 for all the dots at once */
uniform float pulse_wave : hint_range(0.0, 1000.0, 1.0) = 160.0;
uniform float time_offset = 0.0;
group_uniforms;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

// 1 in the border of a shape of size 1
float shape_distance(vec2 point) {
	if (shape == 1) {
		return max(abs(point.x), abs(point.y)) * 1.13;
	}
	if (shape == 2) {
		return (abs(point.x) + abs(point.y)) * 0.8;
	}
	if (shape == 4) {
		float angle = atan(point.x, -point.y);
		float spike = abs(fract(angle * 5.0 / TAU) - 0.5) * 2.0;
		return length(point) / mix(0.5, 1.25, spike);
	}
	return length(point);
}

void fragment() {
	vec2 position;
	vec2 size;
	bool painted = get_node(UV_SHIFT, position, size);
	vec4 base = COLOR;
	float time = TIME + time_offset;
	vec2 grid = rotate_2d(position - size * 0.5 - scroll * time, radians(rotation)) / spacing;
	float row = floor(grid.y);
	if (staggered) {
		grid.x += mod(row, 2.0) * 0.5;
	}
	vec2 center = (floor(grid) + 0.5);
	if (staggered) {
		center.x -= mod(row, 2.0) * 0.5;
	}
	// Measured in the center of the dot, so every dot is whole
	vec2 dot_position = rotate_2d(center * spacing, -radians(rotation)) + scroll * time + size * 0.5;
	vec2 direction = vec2(cos(radians(gradient_angle)), sin(radians(gradient_angle)));
	float reach = dot(abs(direction), size) * 0.5;
	float gradient = dot(dot_position - size * 0.5, direction) / max(reach, 1.0) * 0.5 + 0.5;
	gradient = clamp((gradient - gradient_start) / (abs(gradient_end - gradient_start) < 0.001 ? 0.001 : gradient_end - gradient_start), 0.0, 1.0);
	float dot_scale = dot_size * mix(1.0, gradient_size, gradient);
	dot_scale *= mix(1.0, (1.0 - dot(base.rgb, vec3(0.299, 0.587, 0.114))) * 1.4, follow_brightness);
	float phase = pulse_wave > 0.0 ? dot(dot_position, direction) / pulse_wave : 0.0;
	dot_scale *= 1.0 + pulse_amount * sin((time * pulse_speed - phase) * TAU);

	float radius = max(dot_scale * 0.5, 0.0);
	vec2 point = fract(grid) - 0.5;
	float distance_to = radius > 0.001 ? shape_distance(point / radius) * radius : 1.0;
	float edge = 0.6 / spacing + softness * radius;
	float inside = radius > 0.001 ? 1.0 - smoothstep(radius - edge, radius + edge, distance_to) : 0.0;
	if (shape == 3) {
		float hole = radius * (1.0 - ring_thickness);
		inside *= smoothstep(hole - edge, hole + edge, distance_to);
	}
	inside *= clamp(radius * spacing, 0.0, 1.0);
	vec4 color = alternate_colors && mod(row, 2.0) > 0.5 ? second_dot_color : dot_color;
	base = paint(base, background_color);
	if (painted) {
		COLOR = paint(base, vec4(color.rgb, color.a * inside));
	}
}
