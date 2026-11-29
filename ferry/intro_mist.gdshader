shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float phase=0.0;
uniform float strength=0.0;
uniform vec3 smoke_ink : source_color=vec3(.019,.028,.032);

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(111.17,327.9)))*43758.5453);
}
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float fbm(vec2 p) {
	return noise(p)*.56+noise(p*2.11+3.5)*.25+noise(p*4.21+11.0)*.12+noise(p*8.19)*.07;
}
void fragment() {
	vec2 uv=UV;
	float swirl=fbm(vec2(uv.x*4.9-phase*2.7,uv.y*6.0+phase*.31));
	float detail=fbm(vec2(uv.x*9.0+swirl*1.8-phase*2.4,uv.y*7.1+swirl*1.4-phase*.4));
	float center=mix(-.48,1.53,phase);
	float x_dist=abs((uv.x-center)+(swirl-.5)*.36);
	float y_dist=abs((uv.y-.50)+(swirl-.5)*.30);
	float shape=(1.0-smoothstep(.19,.48,x_dist))*(1.0-smoothstep(.25,.49,y_dist));
	float edge=smoothstep(.02,.17,uv.x)*(1.0-smoothstep(.82,.99,uv.x));
	float density=smoothstep(.22,.77,detail+.24*shape);
	ALBEDO=smoke_ink+vec3(.039,.047,.047)*pow(density,.7);
	ALPHA=clamp(shape*edge*strength*density*1.6,0.0,.98);
}
