shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D face : source_color, filter_linear_mipmap, repeat_disable;
uniform float opacity=0.;
void fragment(){
	// Preserve the reference RGB fringe; only matte out the black background in-world.
	vec2 bounds=vec2(.72,.61);
	vec2 uv=vec2(.13,.32)+UV*bounds;
	vec3 rgb=texture(face,uv).rgb;
	float brightest=max(max(rgb.r,rgb.g),rgb.b);
	float edge=smoothstep(.027,.51,brightest);
	float border=smoothstep(.0,.04,UV.x)*(1.-smoothstep(.958,1.,UV.x));
	border*=smoothstep(0.,.055,UV.y)*(1.-smoothstep(.965,1.,UV.y));
	ALBEDO=rgb*vec3(1.03,.99,.97);
	ALPHA=opacity*edge*border;
}
