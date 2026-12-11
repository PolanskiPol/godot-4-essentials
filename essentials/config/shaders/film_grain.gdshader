shader_type canvas_item;

// Film grain over the whole screen, added by the Config autoload when ConfigData.film_grain_enabled
// Strength of the grain, 0 is invisible
uniform float strength : hint_range(0.0, 1.0) = 0.08;
// Times the grain changes every second
uniform float speed = 24.0;

float random(vec2 uv) {
	return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
	// A new pattern every step, not every frame: the grain looks the same at any FPS
	float step_time = floor(TIME * speed);
	float noise = random(FRAGCOORD.xy + vec2(step_time * 17.0, step_time * 31.0));
	// Darkens and lightens around the middle grey, blended over the screen with its alpha
	COLOR = vec4(vec3(noise), strength);
}
