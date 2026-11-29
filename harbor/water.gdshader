shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	float a = sin(wp.z*0.48+sin(wp.x*0.13+TIME*0.48)*2.4+TIME*0.52);
	float b = sin(wp.x*0.73+wp.z*0.33-TIME*0.51);
	float rip = pow(max(0.0, a*0.64+b*0.36), 6.0);
	float coast = exp(-abs(wp.x-145.0)*0.028);
	ALBEDO = vec3(0.027,0.093,0.15)+vec3(0.11,0.14,0.22)*rip;
	EMISSION = vec3(0.014,0.037,0.072) + coast*rip*vec3(0.36,0.16,0.11);
	METALLIC = 0.55;
	ROUGHNESS = 0.31;
}
