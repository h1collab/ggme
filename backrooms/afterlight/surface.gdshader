shader_type spatial;
render_mode cull_back;
uniform vec4 tint : source_color=vec4(.45,.43,.38,1.0);
uniform int finish=0;
varying vec3 world_p;
varying vec3 local_n;
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	local_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float grain(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float mottling(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),mix(grain(i+vec2(0,1)),grain(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 p=abs(local_n.y)>.65?world_p.xz:vec2(abs(local_n.x)>.65?world_p.z:world_p.x,world_p.y);
	float broad=mottling(p*.47);
	float fine=mottling(p*12.);
	float micro=grain(floor(p*85.));
	float wear=broad*.24+fine*.10+micro*.07;
	float seam=0.;
	if(finish==0){
		vec2 q=fract(p*vec2(.67,1.));vec2 e=smoothstep(vec2(.006),vec2(.021),min(q,1.-q));
		seam=(1.-e.x*e.y)*.17;
	}else if(finish==1){
		seam=(1.-smoothstep(.017,.048,abs(fract(p.y*.59)-.5)))*.12;
		wear+=sin(p.x*181.+fine*2.)*.026;
	}else if(finish==2){
		wear+=smoothstep(.72,.91,fine)*.045;
	}else if(finish==3){
		vec2 tile=fract((p+vec2(floor(p.y*1.6)*.32,0.))*1.6);
		seam=(1.-smoothstep(.013,.029,min(min(tile.x,1.-tile.x),min(tile.y,1.-tile.y))))*.18;
	}else if(finish==4){
		seam=(1.-smoothstep(.012,.036,abs(fract(p.x*.5)-.5)))*.24;
		wear+=abs(sin(p.x*31.))*.065;
	}
	float base=clamp(.65+wear-seam,.35,1.16);
	ALBEDO=tint.rgb*base;
	ROUGHNESS=clamp(.81+fine*.13-seam*.35,0.,1.);
	METALLIC=finish==4?.24:0.;
}
