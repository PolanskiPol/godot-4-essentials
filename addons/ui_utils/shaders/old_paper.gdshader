shader_type canvas_item;

// Old paper: torn and worn sides, with the fibers of the tear, dark borders, stains and grain. The tears go to the inside
// of the node, so leave some margin for its content

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

/** Another number is another paper */
uniform float seed = 0.0;

group_uniforms sides;
uniform bool left_side = true;
uniform bool right_side = true;
uniform bool top_side = true;
uniform bool bottom_side = true;

group_uniforms tear;
/** Pixels that the irregular border goes in, at most */
uniform float tear_depth : hint_range(0.0, 100.0, 0.5) = 9.0;
/** Pixels between its bumps */
uniform float tear_length : hint_range(2.0, 300.0, 1.0) = 34.0;
/** Small teeth over the bumps: 0 for a soft border */
uniform float roughness : hint_range(0.0, 1.0) = 0.5;
/** Pixels that the corners are worn */
uniform float corner_wear : hint_range(0.0, 100.0, 0.5) = 12.0;

group_uniforms cuts;
/** How many of the possible cuts there are */
uniform float cut_amount : hint_range(0.0, 1.0) = 0.35;
/** In pixels, the deepest one */
uniform float cut_depth : hint_range(0.0, 200.0, 0.5) = 24.0;
/** In pixels, at the border */
uniform float cut_width : hint_range(1.0, 100.0, 0.5) = 12.0;
/** Pixels between two possible cuts */
uniform float cut_spacing : hint_range(10.0, 500.0, 1.0) = 80.0;

group_uniforms border;
/** Inside of the paper, seen where it is torn */
uniform vec4 fiber_color : source_color = vec4(1.0, 0.96, 0.86, 0.75);
/** In pixels */
uniform float fiber_width : hint_range(0.0, 30.0, 0.1) = 2.5;
/** Dirt of the borders, or burnt with a darker color */
uniform vec4 border_color : source_color = vec4(0.35, 0.2, 0.07, 0.55);
/** In pixels */
uniform float border_width : hint_range(0.0, 200.0, 1.0) = 26.0;

group_uniforms paper;
/** Over the color of the node, transparent to keep it */
uniform vec4 paper_color : source_color = vec4(0.87, 0.77, 0.58, 0.0);
uniform vec4 stain_color : source_color = vec4(0.45, 0.28, 0.1, 0.3);
/** How much of the paper has stains */
uniform float stain_amount : hint_range(0.0, 1.0) = 0.45;
/** In pixels */
uniform float stain_size : hint_range(5.0, 500.0, 1.0) = 90.0;
uniform float grain : hint_range(0.0, 0.5) = 0.06;
group_uniforms;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

// Pixels that a side is torn, along it
float get_tear(float along, float side) {
	float row = side * 31.7 + seed * 13.1;
	float bumps = value_noise(vec2(along / tear_length, row));
	float teeth = value_noise(vec2(along / tear_length * 4.3, row + 7.3)) * 0.6 + value_noise(vec2(along / 2.5, row + 15.9)) * 0.4;
	float depth = mix(bumps, bumps * 0.55 + teeth * 0.45, roughness) * tear_depth;
	// One possible cut in every cell, in any place of it
	float cell = floor(along / cut_spacing);
	vec2 id = vec2(cell, row + 23.1);
	if (hash_1(id) < cut_amount) {
		float width = min(cut_width * mix(0.5, 1.0, hash_1(id + 3.7)), cut_spacing);
		float center = (cell + 0.5) * cut_spacing + (hash_1(id + 9.2) - 0.5) * (cut_spacing - width);
		float opening = 1.0 - abs(along - center + (teeth - 0.5) * width * 0.4 * roughness) / (width * 0.5);
		depth += max(opening, 0.0) * cut_depth * mix(0.35, 1.0, hash_1(id + 17.9));
	}
	return depth;
}

void fragment() {
	vec2 position;
	vec2 size;
	bool painted = get_node(UV_SHIFT, position, size);
	vec4 base = COLOR;
	// Pixels from every side, far if it is a whole one
	const float FAR = 100000.0;
	vec2 start = vec2(left_side ? position.x : FAR, top_side ? position.y : FAR);
	vec2 end = vec2(right_side ? size.x - position.x : FAR, bottom_side ? size.y - position.y : FAR);
	float torn = min(
		min(start.x - get_tear(position.y, 1.0), end.x - get_tear(position.y, 2.0)),
		min(start.y - get_tear(position.x, 3.0), end.y - get_tear(position.x, 4.0)));
	// Only the corners between two torn sides
	vec2 corner = min(start, end);
	float worn = (corner.x + corner.y - corner_wear * mix(0.6, 1.4, value_noise(position / 7.0 + seed))) * 0.7071;
	torn = corner_wear > 0.0 ? min(torn, worn) : torn;

	vec3 color = mix(base.rgb, paper_color.rgb, paper_color.a);
	vec2 point = position / stain_size + seed * 5.3;
	float stains = value_noise(point) * 0.6 + value_noise(point * 2.3 + 4.1) * 0.28 + value_noise(point * 5.1 + 8.7) * 0.12;
	float dry = 1.0 - stain_amount;
	color = mix(color, stain_color.rgb, stain_color.a * smoothstep(dry - 0.12, dry + 0.2, stains) * step(0.001, stain_amount));
	if (border_width > 0.0) {
		float dirt = clamp(1.0 - torn / (border_width * mix(0.5, 1.3, stains)), 0.0, 1.0);
		color = mix(color, border_color.rgb, border_color.a * dirt * dirt);
	}
	if (fiber_width > 0.0) {
		float width = fiber_width * mix(0.4, 1.4, value_noise(position / 4.0 + seed * 3.1));
		color = mix(color, fiber_color.rgb, fiber_color.a * (1.0 - smoothstep(width * 0.6, width + 0.5, torn)));
	}
	color += (hash_1(floor(position) + seed) * 0.6 + value_noise(position * vec2(0.15, 0.6)) * 0.4 - 0.5) * grain;
	float edge = clamp(fwidth(torn), 0.5, 3.0) * 0.5;
	float alpha = base.a * smoothstep(-edge, edge, torn);
	if (painted) {
		COLOR = vec4(clamp(color, vec3(0.0), vec3(1.0)), alpha);
	}
}
