shader_type spatial;
uniform vec3 surface : source_color = vec3(0.11,0.13,0.19);
uniform float grit = 0.19;
uniform float rough = 0.65;
uniform bool street = false;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float value_noise(vec2 p) {
	vec2 c=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.0-2.0*u);
	return mix(mix(hash(c),hash(c+vec2(1,0)),u.x),mix(hash(c+vec2(0,1)),hash(c+1.0),u.x),u.y);
}
void vertex() { wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p=wp.xz;
	float micro=hash(floor(p*72.0)) - 0.5;
	float aggregate=value_noise(p*9.0)-0.5;
	float broad=value_noise(p*vec2(0.44,0.19))-0.5;
	vec2 joint=abs(fract(p*0.21)-0.5);
	float seam=step(0.495,max(joint.x,joint.y));
	float wet=smoothstep(0.32,0.86,value_noise(p*vec2(0.37,0.18)));
	ALBEDO=surface*(1.0+micro*grit+aggregate*0.22+broad*0.38-seam*0.20);
	if (street) {
		vec2 road=abs(mod(p+30.0,60.0)-30.0);
		float track=min(abs(road.x-3.8),abs(road.y-3.8));
		float wheel=exp(-track*track*2.65);
		float amber=exp(-pow((p.y-15.0)*0.07,2.0))*exp(-pow((p.x+4.6)*0.26,2.0));
		float teal=exp(-pow((p.y+21.0)*0.08,2.0))*exp(-pow((p.x-6.1)*0.28,2.0));
		ALBEDO*=1.0-0.22*wheel;
		EMISSION=(vec3(0.29,0.13,0.041)*amber+vec3(0.035,0.19,0.145)*teal)*wet*0.35;
	}
	ROUGHNESS=clamp(rough+broad*0.17-wet*0.31,0.11,1.0);
	SPECULAR=0.67;
}
