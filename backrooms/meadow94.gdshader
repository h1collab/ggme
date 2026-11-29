shader_type spatial;
render_mode cull_disabled;
uniform bool use_photo = false;
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D track : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D track_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 land;
varying vec3 world_normal;
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float value(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.,1.)),f.x),f.y);
}
void vertex(){
	land=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 p=land.xz;
	float broad=value(p*.12);
	float mottled=value(p*.59);
	float grain=(value(p*23.)-.5)*max(0.,1.-length(fwidth(p))*8.);
	if(use_photo){
		vec2 a_uv=p*.21;
		vec2 b_uv=vec2(p.x*.173+p.y*.151,p.y*.171-p.x*.151)+.41;
		vec3 g0=texture(turf,a_uv).rgb;
		vec3 g1=texture(turf,b_uv).rgb;
		vec3 grass=mix(g0,g1, .22+.53*mottled)*mix(vec3(.54,.79,.54),vec3(.76,.91,.63),broad);
		float offset=(value(vec2(p.y*.16,3.8))-.5)*.55+sin(p.y*.085)*.17;
		float d=abs(p.x-offset);
		float edge=1.09+(value(p*1.3)-.5)*.69+(value(p*4.9)-.5)*.20;
		float route=(1.0-smoothstep(edge*.72,edge+.53,d))*smoothstep(-103.,-95.,p.y)*(1.0-smoothstep(2.6,5.3,p.y));
		float wheel=(1.0-smoothstep(.12,.37,abs(d-.71)))*route;
		vec2 t_uv=vec2(p.x*.65,p.y*.36);
		vec3 earth=texture(track,t_uv).rgb*(.79+.13*wheel);
		earth*=mix(vec3(.89,.86,.80),vec3(1.10,1.05,.94),mottled);
		ALBEDO=mix(grass,earth,route)*(.91+.13*broad+grain*.18);
		vec2 g_noise=texture(turf_normal,a_uv).xy*2.-1.;
		vec2 d_noise=texture(track_normal,t_uv).xy*2.-1.;
		vec2 nm=mix(g_noise,d_noise,route)*mix(.18,.28,route);
		vec3 normal_world=normalize(world_normal+vec3(nm.x,.0,-nm.y));
		NORMAL=normalize((VIEW_MATRIX*vec4(normal_world,0.0)).xyz);
		ROUGHNESS=mix(.96,.84,route);
	}else{
		ALBEDO=COLOR.rgb*(.84+mottled*.16+grain*.19);
		ROUGHNESS=.96;
	}
}
