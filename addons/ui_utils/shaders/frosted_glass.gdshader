shader_type canvas_item;

// Blurs what is behind the node, for panels over the game. It reads the screen, so what is behind has to be drawn before

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.15);
/** In pixels of the screen */
uniform float blur : hint_range(0.0, 64.0, 0.5) = 14.0;
uniform int blur_samples : hint_range(1, 64) = 20;
uniform float brightness : hint_range(0.0, 2.0) = 1.0;
uniform float saturation : hint_range(0.0, 2.0) = 1.2;
/** Grain of the glass */
uniform float grain : hint_range(0.0, 0.5) = 0.04;
/** How much of the color of the node is seen over the glass */
uniform float node_color : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

void fragment() {
	vec2 position;
	vec2 size;
	bool painted = get_node(UV_SHIFT, position, size);
	vec4 base = COLOR;
	vec3 color = vec3(0.0);
	float level = blur > 0.0 ? log2(max(blur * 2.0 / sqrt(float(blur_samples)), 1.0)) : 0.0;
	for (int i = 0; i < blur_samples; i++) {
		float angle = float(i) * 2.399963;
		vec2 away = vec2(cos(angle), sin(angle)) * blur * sqrt((float(i) + 0.5) / float(blur_samples));
		color += textureLod(screen_texture, SCREEN_UV + away * SCREEN_PIXEL_SIZE, level).rgb;
	}
	color /= float(blur_samples);
	color = mix(vec3(dot(color, vec3(0.299, 0.587, 0.114))), color, saturation) * brightness;
	color = mix(color, tint.rgb, tint.a);
	color += (hash_1(floor(position)) - 0.5) * grain;
	if (painted) {
		COLOR = vec4(mix(color, base.rgb, node_color), base.a);
	}
}
