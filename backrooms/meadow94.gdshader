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
float center(float z){
	float a=max(0.,-z);
	return 1.8*smoothstep(3.,14.,a)+10.4*smoothstep(10.,38.,a)-9.0*smoothstep(47.,72.,a)-3.2*smoothstep(73.,92.,a);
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
	float dst=abs(p.x-center(p.y));
	float fade=smoothstep(-102.,-95.,p.y)*(1.0-smoothstep(2.6,5.3,p.y));
	float edge=2.63+(value(p*1.3)-.5)*.085;
	float road=(1.0-smoothstep(edge-.037,edge+.067,dst))*fade;
	float paint_width=max(.064,.072-length(fwidth(p))*.01);
	float line=(1.0-smoothstep(paint_width,paint_width+max(.016,length(fwidth(p))*.30),dst))*road;
	vec3 ground=COLOR.rgb*(.84+mottled*.16+grain*.19);
	vec3 asphalt=vec3(.092,.091,.080)*(.86+.20*mottled+.33*grain);
	vec2 noise_map=vec2(0.);
	if(use_photo){
		vec2 a_uv=p*.21;
		vec2 b_uv=vec2(p.x*.173+p.y*.151,p.y*.171-p.x*.151)+.41;
		vec3 g0=texture(turf,a_uv).rgb;
		vec3 g1=texture(turf,b_uv).rgb;
		ground=mix(g0,g1,.22+.53*mottled)*mix(vec3(.54,.77,.43),vec3(.76,.89,.57),broad);
		ground*=.91+.13*broad+grain*.18;
		vec2 t_uv=vec2(p.x*.91,p.y*.84);
		vec3 worn=texture(track,t_uv).rgb;
		float gray=dot(worn,vec3(.3,.6,.1));
		asphalt*=.70+gray*.68;
		noise_map=mix(texture(turf_normal,a_uv).xy,texture(track_normal,t_uv).xy,road)*2.-1.;
	}
	float wheel=(1.-smoothstep(.37,.74,abs(dst-1.31)))*road;
	asphalt*=1.0-wheel*.13;
	vec3 color=mix(ground,asphalt,road);
	ALBEDO=mix(color,vec3(.46,.35,.105)*(.77+.34*mottled),line*(.77+.20*value(p*8.0)));
	vec3 normal_world=normalize(world_normal+vec3(noise_map.x,.0,-noise_map.y)*mix(.17,.08,road));
	NORMAL=normalize((VIEW_MATRIX*vec4(normal_world,0.0)).xyz);
	ROUGHNESS=mix(.96,.78,road);
}
