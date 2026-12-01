shader_type spatial;
render_mode cull_disabled;
uniform bool use_photo = false;
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D track : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D track_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 land;
varying vec3 world_normal;

float hash2(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1027,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float value(vec2 p){
	vec2 i=floor(p),f=fract(p);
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
	vec2 footprint=fwidth(p);
	float detail_fade=1.-smoothstep(.13,.36,length(footprint));
	float broad=value(p*.085);
	float mottled=value(p*.36);
	float grain=(value(p*18.)-.5)*detail_fade;
	float brush=value(p*vec2(1.5,.85));
	float dx=p.x-center(p.y);
	float dst=abs(dx);
	float fade=smoothstep(-102.,-95.,p.y)*(1.-smoothstep(2.6,5.3,p.y));
	float rag=value(vec2(dx*4.,p.y*2.1));
	float edge=2.63+(rag-.5)*.27+(value(p*.63)-.5)*.17;
	float road=(1.-smoothstep(edge-.04,edge+.11,dst))*fade;
	float shoulder=(1.-smoothstep(edge+.08,edge+.49+brush*.29,dst))*fade*(1.-road);
	float partly_bare=smoothstep(.59,.82,mottled*.51+brush*.49);
	float slope=1.-clamp(world_normal.y,0.,1.);
	float dry=clamp(broad*.75+.24*mottled+min(slope*1.34,.32),0.,1.);
	vec3 ground=mix(vec3(.123,.161,.073),vec3(.252,.241,.124),dry);
	vec3 dirt=mix(vec3(.177,.147,.097),vec3(.320,.284,.196),brush);
	float asphalt_grit=.46+value(p*vec2(3.4,6.8))*.47;
	vec3 asphalt=vec3(.072,.074,.071)*(0.72+.32*mottled+.30*asphalt_grit);
	vec2 noise_map=vec2(0.);
	if(use_photo){
		vec2 a_uv=p*.29;
		vec2 b_uv=vec2(p.x*.176+p.y*.141,p.y*.178-p.x*.141)+.41;
		vec3 g0=texture(turf,a_uv).rgb;
		vec3 g1=texture(turf,b_uv).rgb;
		vec3 grass_scan=mix(g0,g1,.18+.64*mottled);
		float scan_lum=dot(grass_scan,vec3(.28,.58,.14));
		ground*=mix(.57,1.35,smoothstep(.12,.65,scan_lum));
		ground=mix(ground,grass_scan*vec3(.57,.70,.56),.33);
		vec2 t_uv=vec2(p.x*.85,p.y*.68);
		vec3 aggregate=texture(track,t_uv).rgb;
		float gray=dot(aggregate,vec3(.28,.60,.12));
		asphalt*=.57+gray*1.62;
		dirt*=.85+gray*.43;
		noise_map=mix(texture(turf_normal,a_uv).xy,texture(track_normal,t_uv).xy,road)*2.-1.;
	}
	// Unmown grass breaks up into earth where the bank is sandy, with a feathered gravel edge.
	ground=mix(ground,dirt*.66,partly_bare*(.22+dry*.48));
	ground*=.85+.24*broad+.22*grain;
	vec3 gravel=mix(dirt*.56,vec3(.32,.30,.255),smoothstep(.43,.80,asphalt_grit)*.51);
	ground=mix(ground,gravel,shoulder*(.66+.33*brush));
	float wheel=(1.-smoothstep(.19,.72,abs(dst-1.35)))*road;
	float tar_pattern=value(vec2(dx*.71,p.y*1.76));
	float repairs=smoothstep(.68,.79,mottled*.54+tar_pattern*.46);
	asphalt*=1.-wheel*.18+repairs*.22+grain*.30;
	float seam=abs(sin(p.y*.615+value(vec2(p.x*1.9,p.y*.44))*2.94+dx*.27));
	float seal=(1.-smoothstep(.016,.055+min(.04,length(footprint)*.06),seam))
		*smoothstep(.61,.73,value(vec2(p.x*.58,p.y*.26)))*detail_fade;
	asphalt*=1.-seal*.29;
	// Broken hairline cracks split off the old repairs, not a repeated decal.
	float crack_line=abs(sin(p.y*1.51+dx*.79+value(p*vec2(1.7,.58))*6.2));
	float cracked=(1.-smoothstep(.011,.050+length(footprint)*.11,crack_line))
		*smoothstep(.52,.75,value(p*vec2(.82,.43)))*detail_fade;
	asphalt*=1.-cracked*.24;
	float edge_dust=smoothstep(1.9,2.6,dst)*road*brush;
	asphalt=mix(asphalt,dirt*.47,edge_dust*.29);
	float painted=abs(dx+.024*(rag-.5));
	float paint_width=.057+(brush-.5)*.028;
	float line=(1.-smoothstep(paint_width,paint_width+max(.011,length(footprint)*.28),painted))*road;
	float scuffed=(.56+.20*brush+.20*mottled)*(1.-smoothstep(.78,.98,asphalt_grit)*.8*detail_fade);
	float shade=smoothstep(.43,.69,value(p*.037+vec2(.13,.41)));
	// Slow spatial variation reads as open-sky cloud shadow, not a grid of props.
	vec3 color=mix(ground,asphalt,road)*(1.-shade*.20);
	ALBEDO=mix(color,vec3(.40,.305,.112)*(.71+.36*mottled),line*scuffed);
	vec3 normal_world=normalize(world_normal+vec3(noise_map.x,0.,-noise_map.y)*mix(.22,.17,road)*(.30+.70*detail_fade));
	NORMAL=normalize((VIEW_MATRIX*vec4(normal_world,0.0)).xyz);
	ROUGHNESS=mix(.95,.85+wheel*.075,road);
	SPECULAR=.27;
}
