shader_type spatial;
uniform vec4 tint : source_color=vec4(.52,.47,.39,1.);
uniform sampler2D detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int finish=0; // coat, skin, leather
varying vec3 local_p;
float h(vec3 p){
	p=fract(p*.3183099+vec3(.12,.54,.76))*18.;
	return fract((p.x+p.y)*p.z*p.x*p.y);
}
float grain(vec3 p){
	vec3 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){local_p=VERTEX;}
void fragment(){
	vec2 uv=UV;
	float broad=grain(local_p*7.);
	float detail_fade=1.-smoothstep(.006,.023,length(fwidth(local_p)));
	float fine=grain(local_p*281.)*detail_fade;
	vec3 tracked=texture(detail,finish==1?vec2(fract(uv.x-.25),1.-uv.y):uv*vec2(2.1,1.45)).rgb;
	float woven=dot(tracked,vec3(.27,.59,.14));
	vec3 body=tint.rgb*(.72+broad*.24);
	if(finish==0){
		float rubbed=smoothstep(.46,.77,broad*.71+fine*.29);
		body*=.80+woven*.35+rubbed*.14;
		ROUGHNESS=.86;
		SPECULAR=.29;
	}else if(finish==1){
		body*=mix(vec3(.53,.58,.54),vec3(1.06),smoothstep(.09,.82,woven));
		body*=.85+fine*.16+broad*.24;
		ROUGHNESS=.74;
		SPECULAR=.28;
	}else{
		body*=.62+broad*.29+fine*.18;
		ROUGHNESS=.71;
	}
	ALBEDO=body;
	// A very faint floor keeps the texture legible against the deepest red.
	EMISSION=body*vec3(.086,.055,.039);
}
