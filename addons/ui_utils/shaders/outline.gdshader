shader_type canvas_item;
render_mode unshaded;

// Thickness and offset are in pixels of the node, whatever the size of the texture or how it is stretched
uniform float thickness : hint_range(0.0, 100.0) = 6.0;
uniform int ring_count : hint_range(1,128) = 32;
// Rings sampled from the shape to the thickness. With 1 the parts smaller than the thickness (drops...) are outlined
// with an empty ring, more rings fill it. Not used by square_border
uniform int ring_layers : hint_range(1, 8) = 1;
uniform float ring_offset : hint_range(0.0, 1.0, 0.01);
uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform bool border_clipping_fix = true;
uniform float aspect_ratio : hint_range(0.1, 10.0, 0.01) = 1.0;
uniform bool square_border = false;
uniform vec2 offset;
uniform bool max_or_add = false;

// Color of the vertex (tint, modulate), multiplied into the sprite: the fragment replaces COLOR
varying vec4 vertex_color;
// Position in the node, to measure the size of the quad drawn in the fragment
varying vec2 local_position;

// Room added around the texture for the outline, in pixels of the node
vec2 get_padding(){
	return border_clipping_fix ? vec2(thickness * aspect_ratio, thickness) : vec2(0.0);
}

void vertex(){
	vertex_color = COLOR;
	if (border_clipping_fix){
		VERTEX += (UV * 2.0 - 1.0) * get_padding() - offset;
	}
	local_position = VERTEX;
}

vec2 square(float i){ // samples a square pattern
	i *= 2.0;
	return (vec2(
		clamp(abs(mod(i,2.0)-1.0),0.25,0.75),
		clamp(abs(mod(i+0.5,2.0)-1.0),0.25,0.75)
		)-0.5)*4.0;
}

vec4 tex(sampler2D sampler, vec2 uv){
	vec4 clr;
	if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0){ // bleeding texture sampling fix
		clr = texture(sampler, uv);
	}else{clr = vec4(0.0);}
	return clr;
}

void fragment(){
	// UV per pixel of the node (least squares, works rotated too): the size of the quad drawn
	vec2 dx = dFdx(local_position);
	vec2 dy = dFdy(local_position);
	vec2 uv_per_pixel = (dFdx(UV) * dx + dFdy(UV) * dy) / max(dx * dx + dy * dy, vec2(1e-12));
	vec2 quad = 1.0 / max(abs(uv_per_pixel), vec2(1e-6));
	vec2 padding = get_padding();
	// Size of the texture inside the quad, without the room of the outline
	vec2 rect = max(quad - padding * 2.0, vec2(1.0));
	vec2 o = offset / rect;
	vec2 uv = (UV * quad - padding) / rect;
	if (border_clipping_fix){
		uv -= o;
	}
	vec2 size = vec2(thickness) / rect;

	vec4 sprite_color = tex(TEXTURE, uv) * vertex_color;

	float alpha = sprite_color.a;
	if (square_border){
		for(int i=0;i<ring_count;++i){
			float r = float(i) / float(ring_count) + ring_offset;
			alpha = max(alpha,texture(TEXTURE, uv + o + size * square(r) * vec2(aspect_ratio,1.0)).a * outline_color.a);}// texture sampling fix is disabled because both with and without give the same result
	}else{
		for(int i=0;i<ring_count;++i){
			float r = float(i) * 3.14159 / float(ring_count) * 2.0 + ring_offset;
			vec2 ring = vec2(size.x * sin(r) * aspect_ratio, size.y * cos(r));
			for(int layer=1;layer<=ring_layers;++layer){
				float ring_alpha = tex(TEXTURE, uv + o + ring * float(layer) / float(ring_layers)).a * outline_color.a;
				if (max_or_add){
					alpha = alpha + ring_alpha;
				}else{
					alpha = max(alpha, ring_alpha);
				}
			}
		}
	}
	vec3 final_color = mix(outline_color.rgb, sprite_color.rgb, sprite_color.a);
	COLOR = vec4(final_color, clamp(alpha, 0.0, 1.0));
}
