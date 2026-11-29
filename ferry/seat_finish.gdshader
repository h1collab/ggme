shader_type spatial;
render_mode cull_disabled;
uniform sampler2D scuffs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 base : source_color = vec3(.14,.25,.25);
uniform vec3 exposed : source_color = vec3(.32,.48,.45);
void fragment() {
	vec3 marks=texture(scuffs,UV*1.47).rgb;
	float rim=smoothstep(.36,.5,abs(UV.x-.5));
	float friction=smoothstep(.39,.71,marks.g)*mix(.26,.78,rim);
	ALBEDO=mix(base,exposed,friction);
	ROUGHNESS=clamp(.49+marks.r*.27-rim*.17,.31,.82);
	SPECULAR=.40;
}
