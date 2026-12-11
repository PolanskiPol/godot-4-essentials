shader_type canvas_item;

// Corrects the colors of the screen for a type of color blindness (daltonization), added by the Config autoload when
// ConfigData.colorblind_mode isn't DISABLED. The colors the player can't tell apart are simulated, and what is lost is
// moved to the channels they can see.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
// ConfigData.ColorblindMode: 1 protanopia, 2 deuteranopia, 3 tritanopia
uniform int mode = 0;
// Strength of the correction, 0 is the screen as it is
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

// From RGB to the response of the cones (LMS) and back
const mat3 RGB_TO_LMS = mat3(
		vec3(17.8824, 3.45565, 0.0299566),
		vec3(43.5161, 27.1554, 0.184309),
		vec3(4.11935, 3.86714, 1.46709));
const mat3 LMS_TO_RGB = mat3(
		vec3(0.0809444479, -0.0102485335, -0.000365296938),
		vec3(-0.130504409, 0.0540193266, -0.00412161469),
		vec3(0.116721066, -0.113614708, 0.693511405));

void fragment() {
	vec3 color = texture(screen_texture, SCREEN_UV).rgb;
	vec3 lms = RGB_TO_LMS * color;

	// The color as the player sees it: the missing cone is made from the other two
	if (mode == 1) {
		lms.x = 2.02344 * lms.y - 2.52581 * lms.z;
	} else if (mode == 2) {
		lms.y = 0.494207 * lms.x + 1.24827 * lms.z;
	} else if (mode == 3) {
		lms.z = -0.395913 * lms.x + 0.801109 * lms.y;
	}

	vec3 error = color - LMS_TO_RGB * lms;
	vec3 corrected = color + vec3(0.0, 0.7 * error.r + error.g, 0.7 * error.r + error.b);
	COLOR = vec4(mix(color, clamp(corrected, 0.0, 1.0), intensity), 1.0);
}
