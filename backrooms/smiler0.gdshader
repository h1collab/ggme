shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D face : source_color, filter_linear_mipmap, repeat_disable;
uniform float opacity=0.0;
uniform float burned=0.0;
void fragment(){
	vec4 tex=texture(face,UV);
	float fade=smoothstep(0.01,0.12,tex.a);
	float edge=smoothstep(.05,.34,tex.a);
	float soft=mix(fade,edge,burned);
	ALBEDO=tex.rgb*mix(.82,.54,burned);
	ALPHA=tex.a*soft*opacity;
}
