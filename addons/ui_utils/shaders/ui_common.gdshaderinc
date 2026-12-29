// Shared by the shaders of this folder. Every one has to set local_position = VERTEX and vertex_uv = UV in its vertex()

/** Pixels of the node. CFXShader sets it, in other materials 0 measures what is drawn (enough without text or nine patches) */
uniform vec2 node_size = vec2(0.0);
/** Also over the text and the icons of the node, else only over its background. CFXShader turns it on in labels */
uniform bool paint_text = false;

/** All it draws are textures, whatever their size: there is no text to leave out. CFXShader sets it */
uniform bool only_textures = false;

// How far from the pixel being drawn is the one that a shader joined after this one asks for. ShaderMerger gives the real
// one in fragment()
const vec2 UV_SHIFT = vec2(0.0);

varying vec2 local_position;
varying vec2 vertex_uv;

// Pixels that uv takes from 0 to 1
vec2 measure(vec2 uv) {
	vec2 dx = dFdx(local_position);
	vec2 dy = dFdy(local_position);
	vec2 uv_per_pixel = (dFdx(uv) * dx + dFdy(uv) * dy) / max(dx * dx + dy * dy, vec2(1e-12));
	return 1.0 / max(abs(uv_per_pixel), vec2(1e-6));
}

// Whether what is drawn is the size of the node (with some margin): its background, not a letter or an icon
bool covers_node() {
	vec2 part = measure(vertex_uv) / max(node_size, vec2(1.0));
	return only_textures || node_size.x <= 0.0 || node_size.y <= 0.0 || (min(part.x, part.y) > 0.8 && max(part.x, part.y) < 1.5);
}

// Pixels from the corner of the node, and its size. False if it is something that hasn't to be painted.
// uv_shift is UV_SHIFT, that has to be read in fragment()
bool get_node(vec2 uv_shift, out vec2 position, out vec2 size) {
	vec2 measured = measure(vertex_uv);
	bool known = node_size.x > 0.0 && node_size.y > 0.0;
	size = known ? node_size : measured;
	position = (known ? local_position : vertex_uv * size) + uv_shift * measured;
	return paint_text || covers_node();
}

vec2 rotate_2d(vec2 point, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return vec2(point.x * c - point.y * s, point.x * s + point.y * c);
}

float hash_1(vec2 point) {
	vec3 p = fract(vec3(point.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 f = fract(point);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_1(cell), hash_1(cell + vec2(1.0, 0.0)), f.x), mix(hash_1(cell + vec2(0.0, 1.0)), hash_1(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Distance in pixels to the border of the node, negative inside
float rounded_box(vec2 position, vec2 size, float radius) {
	float r = min(radius, min(size.x, size.y) * 0.5);
	vec2 q = abs(position - size * 0.5) - size * 0.5 + r;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

// color over base, inside the shape of base
vec4 paint(vec4 base, vec4 color) {
	return vec4(mix(base.rgb, color.rgb, clamp(color.a, 0.0, 1.0)), base.a);
}
