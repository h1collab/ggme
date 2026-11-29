shader_type spatial;
uniform sampler2D ground_photo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.68,0.76,0.54);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p=wp.xz;
	vec3 forest=texture(ground_photo,p/3.0).rgb;
	float shade = 0.95 + 0.14 * sin(p.x*0.21+ sin(p.y*0.16))*cos(p.y*0.26);
	ALBEDO=forest*tint*shade;
	ROUGHNESS=0.88;
	SPECULAR=0.27;
}
