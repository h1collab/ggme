shader_type sky;
uniform float dusk = 0.0;
float rnd(vec2 p){return fract(sin(dot(p,vec2(147.161,311.7)))*43758.5453);}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(rnd(i),rnd(i+vec2(1,0)),f.x), mix(rnd(i+vec2(0,1)),rnd(i+vec2(1,1)),f.x),f.y);
}
void sky(){
	vec3 ray=EYEDIR;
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
