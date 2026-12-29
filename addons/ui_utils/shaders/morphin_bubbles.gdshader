shader_type canvas_item;

// Morphin' Bubbles, the background of the Morphin' Games webs (AnimatedBackgroundGradient.vue): six gradients in orbit,
// blended with hard light, joined (goo), blurred and darkened

#include "res://addons/ui_utils/shaders/ui_common.gdshaderinc"

/** Pixels from the corner of the node to the bubble that follows the pointer. CFXShader sets it, smoothed like in the web */
uniform vec2 node_pointer = vec2(0.0);

group_uniforms color;
uniform vec4 color_1 : source_color = vec4(1.0, 0.603922, 0.0, 1.0);
uniform vec4 color_2 : source_color = vec4(1.0, 0.482353, 0.0, 1.0);
uniform vec4 color_3 : source_color = vec4(0.415686, 0.258824, 0.811765, 1.0);
uniform vec4 color_4 : source_color = vec4(0.2, 0.0, 0.482353, 0.7);
uniform vec4 color_5 : source_color = vec4(1.0, 0.603922, 0.0, 1.0);
/** The one of the pointer. Without alpha it isn't there */
uniform vec4 pointer_color : source_color = vec4(0.321569, 0.890196, 0.898039, 0.45);
uniform vec4 background_start_color : source_color = vec4(0.113725, 0.007843, 0.301961, 1.0);
uniform vec4 background_end_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
/** In degrees, like in CSS */
uniform float background_angle : hint_range(-180.0, 180.0, 1.0) = 40.0;
/** Black over everything */
uniform float darkness : hint_range(0.0, 1.0) = 0.5;

group_uniforms bubbles;
/** Of the size in the web */
uniform float bubble_size : hint_range(0.1, 3.0) = 1.0;
/** Pixels of the blur in the web */
uniform float blur : hint_range(0.0, 200.0, 1.0) = 40.0;
/** Samples of the blur: less is faster, and shows steps in the borders */
uniform int blur_samples : hint_range(1, 64) = 24;
/** Width of the screen of the web that is seen, scaled to the node. 0 for its real pixels: the orbits are big for small nodes */
uniform float design_width : hint_range(0.0, 3840.0, 1.0) = 1920.0;

group_uniforms animation;
uniform float speed : hint_range(0.0, 10.0) = 1.0;
uniform float time_offset = 0.0;
group_uniforms;

void vertex() {
	local_position = VERTEX;
	vertex_uv = UV;
}

// The timing function "ease" of CSS: cubic-bezier(0.25, 0.1, 0.25, 1.0)
float css_ease(float x) {
	float t = x;
	for (int i = 0; i < 5; i++) {
		float error = ((t - 0.75) * t + 0.75) * t - x;
		t -= error / max((3.0 * t - 1.5) * t + 0.75, 0.05);
	}
	return ((-1.7 * t + 2.4) * t + 0.3) * t;
}

// Its keyframes are at 0%, 50% and 100%, and every half has the timing function
float css_progress(float time, float duration, bool eased) {
	float progress = fract(time / duration);
	float half_progress = fract(progress * 2.0);
	return (floor(progress * 2.0) + (eased ? css_ease(half_progress) : half_progress)) * 0.5;
}

float css_swing(float time, float duration) {
	float progress = css_progress(time, duration, true) * 2.0;
	return progress < 1.0 ? progress - 0.5 : 1.5 - progress;
}

vec3 hard_light(vec3 below, vec3 above) {
	return mix(2.0 * below * above, 1.0 - 2.0 * (1.0 - below) * (1.0 - above), step(vec3(0.5), above));
}

// color without its alpha multiplied, like result
void add_bubble(inout vec4 result, vec2 point, vec2 center, vec2 box, vec4 color) {
	// radial-gradient(circle at center, color 80%, transparent 50%): the radius goes to the corner of the box
	float radius = length(box) * 0.25 * bubble_size;
	float alpha = clamp(1.0 - distance(point, center) / radius, 0.0, 1.0) * 0.8 * color.a;
	vec2 inside = step(abs(point - center), box * 0.5 * max(bubble_size, 1.0));
	alpha *= inside.x * inside.y;
	vec3 blended = mix(color.rgb, hard_light(result.rgb, color.rgb), result.a);
	float total = alpha + result.a * (1.0 - alpha);
	vec3 mixed = blended * alpha + result.rgb * result.a * (1.0 - alpha);
	result = vec4(total > 0.0 ? mixed / total : vec3(0.0), total);
}

void fragment() {
	vec2 position;
	vec2 node;
	bool painted = get_node(UV_SHIFT, position, node);
	vec4 base = COLOR;
	float zoom = design_width > 0.0 ? design_width / node.x : 1.0;
	vec2 size = node * zoom;
	vec2 screen_position = position * zoom;
	vec2 middle = size * 0.5;
	float time = TIME * speed + time_offset;

	vec2 box = size * 0.8;
	vec2 center_1 = middle + vec2(0.0, css_swing(time, 30.0) * box.y);
	vec2 origin = middle + vec2(-400.0, 0.0);
	vec2 center_2 = origin + rotate_2d(middle - origin, css_progress(-time, 20.0, true) * TAU);
	vec2 start = middle + vec2(-500.0, 200.0);
	origin = start + vec2(400.0, 0.0);
	vec2 center_3 = origin + rotate_2d(start - origin, css_progress(time, 40.0, false) * TAU);
	vec2 center_4 = middle + css_swing(time, 40.0) * box * vec2(1.0, 0.2);
	origin = middle + vec2(-800.0, 200.0);
	vec2 center_5 = origin + rotate_2d(middle - origin, css_progress(time, 20.0, true) * TAU);
	vec2 center_6 = node_pointer * zoom;

	vec4 blurred = vec4(0.0);
	float weights = 0.0;
	int samples = blur > 0.0 ? blur_samples : 1;
	for (int i = 0; i < samples; i++) {
		// Spiral with the density of the gaussian: every sample weighs the same
		float at = (float(i) + 0.5) / float(samples);
		float angle = float(i) * 2.399963;
		vec2 point = screen_position + vec2(cos(angle), sin(angle)) * blur * (samples > 1 ? sqrt(-2.0 * log(1.0 - at)) : 0.0);
		vec4 bubbles = vec4(0.0);
		add_bubble(bubbles, point, center_1, box, color_1);
		add_bubble(bubbles, point, center_2, box, color_2);
		add_bubble(bubbles, point, center_3, box, color_3);
		add_bubble(bubbles, point, center_4, box, color_4);
		add_bubble(bubbles, point, center_5, box * 2.0, color_5);
		add_bubble(bubbles, point, center_6, size, pointer_color);
		// The filter goo: the bubbles over themselves with a hard border
		float goo = clamp(bubbles.a * 18.0 - 8.0, 0.0, 1.0);
		bubbles.a += goo * (1.0 - bubbles.a);
		blurred += vec4(bubbles.rgb * bubbles.a, bubbles.a);
		weights += 1.0;
	}
	blurred /= weights;

	vec2 direction = vec2(sin(radians(background_angle)), -cos(radians(background_angle)));
	float ramp = dot(screen_position - middle, direction) / max(dot(abs(direction), size), 1.0) + 0.5;
	vec4 background = mix(background_start_color, background_end_color, clamp(ramp, 0.0, 1.0));
	vec3 color = background.rgb * (1.0 - blurred.a) + blurred.rgb;
	if (painted) {
		COLOR = paint(base, vec4(color * (1.0 - darkness), background.a));
	}
}
