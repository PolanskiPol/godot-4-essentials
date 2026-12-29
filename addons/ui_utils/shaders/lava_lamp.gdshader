shader_type canvas_item;

// Lava lamp: bubbles that rise, sink and melt together

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

const int MAX_BUBBLES = 24;

group_uniforms color;
uniform vec4 lava_bottom_color : source_color = vec4(1.0, 0.25, 0.1, 1.0);
uniform vec4 lava_top_color : source_color = vec4(1.0, 0.75, 0.1, 1.0);
uniform vec4 background_bottom_color : source_color = vec4(0.35, 0.05, 0.4, 1.0);
uniform vec4 background_top_color : source_color = vec4(0.1, 0.02, 0.2, 1.0);
/** Light of the lava on what is around it */
uniform float glow : hint_range(0.0, 1.0) = 0.35;
/** Volume of the bubbles: the light of the inside and the shadow of the border */
uniform float shading : hint_range(0.0, 1.0) = 0.35;

group_uniforms bubbles;
uniform int bubble_count : hint_range(1, 24) = 10;
/** Radius, of the shortest side of the node */
uniform float min_radius : hint_range(0.01, 1.0) = 0.08;
uniform float max_radius : hint_range(0.01, 1.0) = 0.2;
/** From how far two bubbles join: the higher, the closer they have to be */
uniform float separation : hint_range(0.3, 3.0) = 1.0;
/** Lava at rest at the bottom and at the top, of the height of the node */
uniform float pool_height : hint_range(0.0, 0.5) = 0.06;
uniform float softness : hint_range(0.0, 1.0) = 0.0;

group_uniforms animation;
uniform float speed : hint_range(0.0, 5.0) = 0.6;
uniform float sway : hint_range(0.0, 1.0) = 0.35;
/** Another number is another lamp */
uniform float seed = 0.0;
uniform float time_offset = 0.0;
group_uniforms;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

void fragment() {
	vec2 position;
	vec2 size;
	bool painted = get_node(UV_SHIFT, position, size);
	vec4 base = COLOR;
	float side = min(size.x, size.y);
	vec2 point = position / side;
	vec2 room = size / side;
	float time = TIME * speed + time_offset;
	float field = 0.0;
	for (int i = 0; i < min(bubble_count, MAX_BUBBLES); i++) {
		vec2 id = vec2(float(i) + 0.5, seed * 7.13 + 3.7);
		float radius = mix(min_radius, max_radius, hash_1(id));
		float rate = mix(0.12, 0.3, hash_1(id + 11.3));
		float phase = hash_1(id + 23.9) * TAU;
		// It stays longer at the ends, like when it heats up and cools down
		float height = sin(time * rate * TAU * 0.5 + phase);
		height = height * 0.65 + height * height * height * 0.35;
		vec2 center = vec2(hash_1(id + 37.1) * room.x, room.y * 0.5 - height * (room.y * 0.5 + radius * 0.3));
		center.x += sin(time * rate * 3.7 + phase * 2.0) * sway * max_radius;
		// It stretches while it moves
		float stretch = 1.0 + 0.25 * abs(cos(time * rate * TAU * 0.5 + phase));
		vec2 away = (point - center) * vec2(stretch, 1.0 / stretch);
		field += pow(radius * radius / max(dot(away, away), 1e-5), separation);
	}
	float pool = pool_height * room.y;
	if (pool > 0.0) {
		float wave = sin(point.x * 5.0 + time) * 0.15 * pool;
		field += pow(pool / max(room.y - point.y + wave, 1e-3), 2.0 * separation);
		field += pow(pool * 0.7 / max(point.y + wave, 1e-3), 2.0 * separation);
	}

	// In the center of a bubble it goes to infinity
	field = min(field, 4.0);
	float edge = max(fwidth(field), softness * 0.5);
	float lava = smoothstep(1.0 - edge, 1.0 + edge, field);
	float height = clamp(position.y / size.y, 0.0, 1.0);
	vec4 color = mix(lava_top_color, lava_bottom_color, height);
	color.rgb = mix(color.rgb * (1.0 - shading * 0.6), mix(color.rgb, vec3(1.0), shading * 0.35), smoothstep(1.0, 3.0, field));
	vec4 background = mix(background_top_color, background_bottom_color, height);
	vec4 around = mix(lava_top_color, lava_bottom_color, height);
	background.rgb = mix(background.rgb, around.rgb, clamp(field, 0.0, 1.0) * clamp(field, 0.0, 1.0) * glow);
	if (painted) {
		COLOR = paint(base, mix(background, color, lava));
	}
}
