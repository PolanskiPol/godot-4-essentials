shader_type canvas_item;

// Moves the texture in waves, like a flag or under the water. For textures and for the shaders before it, flat colors have nothing to move

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

/** In pixels, in every direction */
uniform vec2 amplitude = vec2(0.0, 6.0);
/** In pixels */
uniform float wave_length : hint_range(2.0, 1000.0, 1.0) = 120.0;
/** Waves per second */
uniform float speed : hint_range(-10.0, 10.0) = 0.7;
/** In degrees, where the waves go */
uniform float angle : hint_range(-180.0, 180.0, 1.0) = 0.0;
/** Still on the side the waves come from, like the mast of a flag */
uniform float pinned : hint_range(0.0, 1.0) = 0.0;
/** The texture gets smaller so the waves aren't cut by the border of the node */
uniform bool keep_inside = true;
uniform float time_offset = 0.0;

// Tint of the node, the texture is read again in another place
varying vec4 vertex_tint;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
	vertex_tint = COLOR;
}

void fragment() {
	vec2 position;
	vec2 size;
	// A letter has the rest of the font around it: it can't be moved
	bool painted = get_node(UV_SHIFT, position, size) && covers_node();
	vec2 direction = vec2(cos(radians(angle)), sin(radians(angle)));
	float along = dot(position, direction);
	float side = clamp(dot(position - size * 0.5, direction) / max(dot(abs(direction), size), 1.0) + 0.5, 0.0, 1.0);
	float wave = sin((along / wave_length - TIME * speed - time_offset) * TAU) * mix(1.0, side, pinned);
	// The texture can be smaller than the node
	vec2 uv_per_pixel = 1.0 / measure(vertex_uv);
	vec2 uv = UV;
	if (keep_inside) {
		uv = (UV - 0.5) / max(1.0 - 2.0 * abs(amplitude) * uv_per_pixel, vec2(0.05)) + 0.5;
	}
	uv += wave * amplitude * uv_per_pixel;
	vec4 moved = texture(TEXTURE, uv);
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	moved.a *= inside.x * inside.y;
	if (painted) {
		COLOR = moved * vertex_tint;
	}
}
