shader_type canvas_item;

// Saturation, brightness, contrast, hue and tint: disabled and locked elements, damage flashes...

uniform float saturation : hint_range(0.0, 3.0) = 0.0;
uniform float brightness : hint_range(0.0, 3.0) = 1.0;
uniform float contrast : hint_range(0.0, 3.0) = 1.0;
/** In degrees */
uniform float hue_shift : hint_range(-180.0, 180.0, 1.0) = 0.0;
uniform float invert : hint_range(0.0, 1.0) = 0.0;
/** Over the rest, its alpha is how much */
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 color = COLOR.rgb;
	float angle = radians(hue_shift);
	vec3 axis = vec3(0.57735);
	color = color * cos(angle) + cross(axis, color) * sin(angle) + axis * dot(axis, color) * (1.0 - cos(angle));
	color = mix(vec3(dot(color, vec3(0.299, 0.587, 0.114))), color, saturation);
	color = (color * brightness - 0.5) * contrast + 0.5;
	color = clamp(color, vec3(0.0), vec3(1.0));
	color = mix(color, 1.0 - color, invert);
	COLOR = vec4(mix(color, tint.rgb, tint.a), COLOR.a * opacity);
}
