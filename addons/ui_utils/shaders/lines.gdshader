shader_type canvas_item;

// Stripes: straight, wavy or zigzag

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

group_uniforms color;
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 0.25);
/** Second color of the lines, in one out of every two when alternate_colors is on */
uniform vec4 second_line_color : source_color = vec4(0.0, 0.0, 0.0, 0.25);
uniform bool alternate_colors = false;
/** Between the lines, transparent to see the node */
uniform vec4 background_color : source_color = vec4(0.0);

group_uniforms lines;
/** In pixels */
uniform float thickness : hint_range(0.0, 200.0, 0.5) = 10.0;
/** Pixels between the start of two lines */
uniform float spacing : hint_range(1.0, 400.0, 0.5) = 24.0;
/** In degrees: 0 vertical, 90 horizontal */
uniform float rotation : hint_range(-180.0, 180.0, 1.0) = 30.0;
uniform float softness : hint_range(0.0, 1.0) = 0.0;
/** Lines of different thickness */
uniform float thickness_variation : hint_range(0.0, 1.0) = 0.0;

group_uniforms wave;
uniform int wave_shape : hint_enum("Sine", "Zigzag", "Square") = 0;
/** In pixels, 0 for straight lines */
uniform float wave_amplitude : hint_range(0.0, 200.0, 0.5) = 0.0;
/** In pixels */
uniform float wave_length : hint_range(2.0, 1000.0, 1.0) = 80.0;

group_uniforms dashes;
/** In pixels, 0 for whole lines */
uniform float dash_length : hint_range(0.0, 400.0, 1.0) = 0.0;
uniform float dash_gap : hint_range(0.0, 400.0, 1.0) = 12.0;

group_uniforms animation;
/** Pixels per second across the lines */
uniform float speed : hint_range(-500.0, 500.0, 1.0) = 20.0;
/** Pixels per second along the lines: the waves and the dashes */
uniform float along_speed : hint_range(-500.0, 500.0, 1.0) = 0.0;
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
	float time = TIME + time_offset;
	vec2 point = rotate_2d(position - size * 0.5, -radians(rotation));
	float along = point.y - along_speed * time;
	float turn = along / wave_length;
	float wave = sin(turn * TAU);
	float slope = cos(turn * TAU) * TAU / wave_length;
	if (wave_shape == 1) {
		wave = abs(fract(turn + 0.75) - 0.5) * 4.0 - 1.0;
		slope = 4.0 / wave_length;
	} else if (wave_shape == 2) {
		wave = clamp(sin(turn * TAU) * wave_length * 0.25, -1.0, 1.0);
		slope = 0.0;
	}
	// The same thickness in the slopes of the wave
	float narrow = 1.0 / sqrt(1.0 + slope * slope * wave_amplitude * wave_amplitude);
	float across = point.x + wave * wave_amplitude - speed * time;
	float index = floor(across / spacing);
	float width = min(thickness, spacing) * mix(1.0, hash_1(vec2(index, 5.3)), thickness_variation);
	float distance_to = abs(across - (index + 0.5) * spacing) * (width < spacing ? narrow : 1.0);
	float edge = 0.6 + softness * width * 0.5;
	float inside = width >= spacing ? 1.0 : (1.0 - smoothstep(width * 0.5 - edge, width * 0.5 + edge, distance_to)) * clamp(width, 0.0, 1.0);
	if (dash_length > 0.0) {
		float period = dash_length + dash_gap;
		// Every line starts its dashes in another place
		float dash = abs(mod(along + hash_1(vec2(index, 1.7)) * period, period) - period * 0.5);
		inside *= 1.0 - smoothstep(dash_length * 0.5 - edge, dash_length * 0.5 + edge, dash);
	}
	vec4 color = alternate_colors && mod(index, 2.0) > 0.5 ? second_line_color : line_color;
	base = paint(base, background_color);
	if (painted) {
		COLOR = paint(base, vec4(color.rgb, color.a * inside));
	}
}
