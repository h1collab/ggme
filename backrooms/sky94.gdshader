shader_type sky;
uniform float dusk = 0.0;
uniform bool use_photo = false;
uniform sampler2D day_photo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk_photo : source_color, filter_linear_mipmap, repeat_enable;
float rnd(vec2 p){return fract(sin(dot(p,vec2(147.161,311.7)))*43758.5453);}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(rnd(i),rnd(i+vec2(1,0)),f.x), mix(rnd(i+vec2(0,1)),rnd(i+vec2(1,1)),f.x),f.y);
}
void sky(){
	vec3 ray=EYEDIR;
	if(use_photo){
		float u=atan(ray.x, -ray.z)/(6.2831853)+.5;
		float v=acos(clamp(ray.y,-.999,.999))/3.14159265;
		float top=clamp(v,.01,.460);
		vec3 day=texture(day_photo,vec2(u-.028,top)).rgb;
		vec3 evening=texture(dusk_photo,vec2(u+.59,top)).rgb;
		vec3 ground_haze=mix(vec3(.50,.53,.54),vec3(.32,.32,.31),dusk);
		vec3 shot=mix(day*.82,evening*.70,dusk);
		float light_right=smoothstep(.18,.91,ray.x*.65+.37)*(1.-smoothstep(.10,.51,ray.y));
		vec3 glare=mix(vec3(.72,.68,.55),vec3(.50,.41,.33),dusk);
		COLOR=mix(mix(shot,ground_haze,smoothstep(.449,.482,v)),glare,light_right*.54);
	}else{
	float y=clamp(ray.y,0.0,1.0);
	vec3 horizon=mix(vec3(.62,.76,.88),vec3(.89,.58,.43),dusk);
	vec3 zenith=mix(vec3(.16,.49,.78),vec3(.22,.33,.50),dusk);
	vec3 result=mix(horizon,zenith,pow(y,.40));
	vec2 p=ray.xz/(max(.10,ray.y)+.30)*2.6+vec2(-.015,.006)*TIME;
	float n=noise(p)*.60+noise(p*2.23)*.27+noise(p*5.1)*.13;
	float clouds=smoothstep(.48,.71,n)*smoothstep(.035,.22,y);
	vec3 cloud=mix(vec3(1.0,.96,.83),vec3(.85,.63,.52),dusk);
	result=mix(result,cloud,clouds*.86);
	float sun=dot(ray,normalize(vec3(-.40,.34,-.85)));
	COLOR=result+vec3(1.0,.75,.38)*(smoothstep(.951,1.0,sun)*.14+smoothstep(.997,.999,sun)*.64);
	}
}
