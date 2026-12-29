shader_type canvas_item;

// Glass with relief: a bevel lit from one side, a gloss on top and white reflections that cross it

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

group_uniforms glass;
uniform vec4 tint : source_color = vec4(0.75, 0.9, 1.0, 0.25);
/** Opacity of the node under the reflections: below 1 what is behind shows through */
uniform float opacity : hint_range(0.0, 1.0) = 0.55;
/** In pixels, the same as the one of the StyleBox */
uniform float corner_radius : hint_range(0.0, 200.0, 0.5) = 16.0;

group_uniforms relief;
/** In pixels */
uniform float bevel_width : hint_range(0.0, 100.0, 0.5) = 14.0;
uniform float bevel_strength : hint_range(0.0, 2.0) = 1.1;
uniform float shadow_strength : hint_range(0.0, 1.0) = 0.55;
/** Where the light comes from, in degrees: 0 right, 90 bottom, -90 top */
uniform float light_angle : hint_range(-180.0, 180.0, 1.0) = -120.0;
/** Light that goes through the glass to the other side */
uniform float inner_light : hint_range(0.0, 1.0) = 0.3;
/** Bright line in the border, in pixels */
uniform float rim_width : hint_range(0.0, 10.0, 0.1) = 1.5;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.6;

group_uniforms reflections;
uniform vec4 reflection_color : source_color = vec4(1.0);
/** Curved light of the top */
uniform float gloss_strength : hint_range(0.0, 1.0) = 0.35;
uniform float gloss_height : hint_range(0.0, 1.0) = 0.45;
uniform float gloss_curve : hint_range(-1.0, 1.0) = 0.25;
uniform float streak_strength : hint_range(0.0, 1.0) = 0.35;
/** In pixels. Each reflection is a wide streak and a thin one */
uniform float streak_width : hint_range(1.0, 300.0, 0.5) = 36.0;
uniform float streak_angle : hint_range(-90.0, 90.0, 1.0) = 25.0;
uniform float streak_softness : hint_range(0.0, 1.0) = 0.25;
/** Pixels between two reflections. Longer than the node to see one at a time */
uniform float streak_spacing : hint_range(10.0, 3000.0, 1.0) = 260.0;
/** Pixels per second, 0 to keep them still */
uniform float streak_speed : hint_range(-1000.0, 1000.0, 1.0) = 60.0;
uniform float streak_offset : hint_range(-1000.0, 1000.0, 1.0) = 0.0;
group_uniforms;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

float streak(float at, float center, float width, float softness) {
	float edge = max(width * 0.5 * softness, 0.75);
	return 1.0 - smoothstep(width * 0.5 - edge, width * 0.5 + edge, abs(at - center));
}

void fragment() {
	vec2 position;
	vec2 size;
	bool painted = get_node(UV_SHIFT, position, size);
	vec4 base = COLOR;
	float distance_in = -rounded_box(position, size, corner_radius);
	vec3 color = mix(base.rgb, tint.rgb, tint.a);

	// The normal of the bevel, from how the distance changes
	vec2 e = vec2(1.0, 0.0);
	vec2 outside = vec2(
		rounded_box(position + e.xy, size, corner_radius) - rounded_box(position - e.xy, size, corner_radius),
		rounded_box(position + e.yx, size, corner_radius) - rounded_box(position - e.yx, size, corner_radius));
	outside /= max(length(outside), 0.001);
	float slope = bevel_width > 0.0 ? clamp(1.0 - distance_in / bevel_width, 0.0, 1.0) : 0.0;
	slope *= slope;
	vec2 light = vec2(cos(radians(light_angle)), sin(radians(light_angle)));
	float facing = dot(outside, light) * slope;
	float white = max(facing, 0.0) * bevel_strength;
	float black = max(-facing, 0.0) * shadow_strength;

	// Inside, opposite to the light
	float across = dot((position - size * 0.5) / size, -light) + 0.5;
	white += smoothstep(0.45, 1.1, across) * inner_light * (1.0 - slope);

	float rim = rim_width > 0.0 ? 1.0 - smoothstep(rim_width - 0.75, rim_width + 0.75, distance_in) : 0.0;
	white += rim * rim_strength * (0.35 + 0.65 * max(dot(outside, light), 0.0));

	vec2 at = position / size;
	float curve = gloss_height + gloss_curve * (0.25 - (at.x - 0.5) * (at.x - 0.5)) * 2.0;
	float gloss = 1.0 - smoothstep(curve - 1.0 / size.y, curve + 1.0 / size.y, at.y);
	white += gloss * gloss_strength * (1.0 - 0.65 * at.y / max(curve, 0.001));

	float along = rotate_2d(position, radians(streak_angle)).x - TIME * streak_speed - streak_offset;
	along = mod(along, streak_spacing);
	float streaks = streak(along, streak_spacing * 0.5, streak_width, streak_softness);
	streaks += 0.7 * streak(along, streak_spacing * 0.5 + streak_width * 0.85, streak_width * 0.25, streak_softness);
	white += streaks * streak_strength;

	white = clamp(white * reflection_color.a, 0.0, 1.0);
	color = mix(color * (1.0 - black), reflection_color.rgb, white);
	if (painted) {
		COLOR = vec4(color, base.a * mix(opacity, 1.0, max(white, black)));
	}
}
