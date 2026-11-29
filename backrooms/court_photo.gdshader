shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D photograph:source_color,filter_linear_mipmap,repeat_disable;
uniform float exposure=1.;
void fragment(){
	vec3 img=texture(photograph,UV).rgb;
	vec3 grade=mix(img,img*vec3(.80,.94,1.16),.30);
	ALBEDO=grade*exposure;
}
