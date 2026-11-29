shader_type spatial;
render_mode cull_disabled;
varying vec3 land;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float value(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.,1.)),f.x),f.y);
}
void vertex(){land=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 p=land.xz;
	float grain=(value(p*28.)-.5)*max(0.,1.-length(fwidth(p))*9.);
	float field=.84+value(p*.75)*.16+grain*.19;
	ALBEDO=COLOR.rgb*field;
	ROUGHNESS=.96;
}
