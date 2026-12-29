shader_type canvas_item;

// A flash of light that crosses the node every few seconds, to call attention to it

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

uniform vec4 shine_color : source_color = vec4(1.0, 1.0, 1.0, 0.7);
/** In pixels */
uniform float width : hint_range(1.0, 500.0, 1.0) = 60.0;
/** In degrees */
uniform float angle : hint_range(-90.0, 90.0, 1.0) = 25.0;
uniform float softness : hint_range(0.0, 1.0) = 0.8;
/** Seconds it takes to cross the node */
uniform float duration : hint_range(0.05, 10.0) = 0.7;
/** Seconds from the end of one to the start of the next */
uniform float interval : hint_range(0.0, 30.0) = 2.0;
/** From 0 to 1 it is where the shine is, for animating it from code. Below 0 it moves by itself */
uniform float progress : hint_range(-1.0, 1.0) = -1.0;
uniform float time_offset = 0.0;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

void fragment() {
	vec2 position;
	vec2 size;
	bool painted = get_node(UV_SHIFT, position, size);
	vec4 base = COLOR;
	float at = progress >= 0.0 ? progress : min(mod(TIME + time_offset, duration + interval) / duration, 1.0);
	vec2 direction = vec2(cos(radians(angle)), sin(radians(angle)));
	float reach = dot(abs(direction), size) * 0.5 + width * 0.5;
	float distance_to = abs(dot(position - size * 0.5, direction) - mix(-reach, reach, at));
	float edge = max(width * 0.5 * softness, 0.75);
	float light = 1.0 - smoothstep(width * 0.5 - edge, width * 0.5, distance_to);
	if (painted) {
		COLOR = paint(base, vec4(shine_color.rgb, shine_color.a * light));
	}
}
