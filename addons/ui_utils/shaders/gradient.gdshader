shader_type canvas_item;

// Gradient of up to four colors, linear, radial or conic, that can move

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

group_uniforms color;
uniform int color_count : hint_range(2, 4) = 3;
uniform vec4 color_1 : source_color = vec4(1.0, 0.603922, 0.0, 1.0);
uniform vec4 color_2 : source_color = vec4(0.9, 0.25, 0.45, 1.0);
uniform vec4 color_3 : source_color = vec4(0.415686, 0.258824, 0.811765, 1.0);
uniform vec4 color_4 : source_color = vec4(0.321569, 0.890196, 0.898039, 1.0);
/** Multiplies the color of the node instead of covering it: for icons and white textures */
uniform bool multiply = false;

group_uniforms shape;
uniform int shape : hint_enum("Linear", "Radial", "Conic") = 0;
/** In degrees */
uniform float angle : hint_range(-180.0, 180.0, 1.0) = 45.0;
/** Center of the radial and the conic, of the node */
uniform vec2 center = vec2(0.5, 0.5);
/** Times the colors are repeated in the node. The conic rounds it */
uniform float repeat : hint_range(0.1, 10.0) = 1.0;
/** Flat colors, 0 for a smooth gradient */
uniform int steps : hint_range(0, 32) = 0;

group_uniforms animation;
/** Turns of the colors per second. Moving (or repeated) the last color goes back to the first one */
uniform float speed : hint_range(-2.0, 2.0) = 0.0;
uniform float time_offset = 0.0;
group_uniforms;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

vec4 get_color(int index) {
	index = index % color_count;
	return index == 0 ? color_1 : (index == 1 ? color_2 : (index == 2 ? color_3 : color_4));
}

void fragment() {
	vec2 position;
	vec2 size;
	bool painted = get_node(UV_SHIFT, position, size);
	vec4 base = COLOR;
	vec2 away = position - size * center;
	vec2 direction = vec2(cos(radians(angle)), sin(radians(angle)));
	float at = dot(position - size * 0.5, direction) / max(dot(abs(direction), size), 1.0) + 0.5;
	bool loops = speed != 0.0 || repeat > 1.0 || shape == 2;
	float times = repeat;
	if (shape == 1) {
		at = length(away / size) * 2.0;
	} else if (shape == 2) {
		at = fract((atan(away.y, away.x) - radians(angle)) / TAU);
		times = max(round(repeat), 1.0);
	}
	at = at * times - TIME * speed - time_offset;
	at = loops ? fract(at) : clamp(at, 0.0, 1.0);
	if (steps > 0) {
		at = loops ? floor(at * float(steps)) / float(steps) : min(floor(at * float(steps)), float(steps) - 1.0) / max(float(steps) - 1.0, 1.0);
	}
	at *= float(loops ? color_count : color_count - 1);
	int index = min(int(at), loops ? color_count - 1 : color_count - 2);
	vec4 color = mix(get_color(index), get_color(index + 1), at - float(index));
	if (multiply) {
		color.rgb *= base.rgb;
	}
	if (painted) {
		COLOR = paint(base, color);
	}
}
