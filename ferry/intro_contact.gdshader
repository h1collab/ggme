shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float strength=0.0;
void fragment() {
	vec2 p=(UV-.5)*2.0;
	float d=dot(p,p);
	ALBEDO=vec3(.012,.017,.016);
	ALPHA=strength*(1.0-smoothstep(.09,1.0,d));
}
