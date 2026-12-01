shader_type spatial;

uniform vec4 tint : source_color = vec4(.7,.8,.8,1.);
uniform int kind = 0;
varying vec3 p;
varying vec3 n;
float hash12(vec2 q) {return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
float lightnet(vec2 x,float t) {
	float a=sin(x.x+sin(x.y*.82+t)*1.6);
	float b=sin(x.y+cos(x.x*.8-t*.9)*1.4);
	float c=sin((x.x+x.y)*.72+t*.71);
	return pow(max(0.,1.-abs(a+b*.65+c*.35)),5.);
}
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	vec3 an=abs(normalize(n));
	vec2 q=an.y>.6?p.xz:(an.x>an.z?p.zy:p.xy);
	float pitch=kind==3?1.12:.375;
	vec2 ij=floor(q/pitch);
	vec2 local=fract(q/pitch);
	float footprint=length(fwidth(q));
	float tile_gap=min(min(local.x,1.-local.x),min(local.y,1.-local.y))*pitch;
	float chipped=(.0015+.002*hash12(ij+1.93))*sin(q.x*51.+q.y*42.);
	float glaze=smoothstep(.003,.011+footprint*.43,tile_gap+chipped);
	float bevel=smoothstep(.005,.017+footprint*.6,tile_gap);
	float joint=mix(glaze,.92,clamp(footprint*8.,0.,1.));
	float tone=mix(.92,1.075,hash12(ij));
	float grain=hash12(floor(q*180.))*.038*(1.-clamp(footprint*75.,0.,1.));
	float net=lightnet(p.xz*3.2+p.y*.97,TIME*.49);
	float wet_edge=(1.-smoothstep(.10,.82,p.y))*float(an.y<.6);
	float cast=kind==1?net*.22:(kind==0?net*.058*(1.-smoothstep(.08,2.4,p.y)):.0);
	vec3 base=tint.rgb;
	if(kind==0 || kind==1){
		float calcium=(1.-smoothstep(.007,.03,abs(p.y-.05+sin(q.x*7.)*.013)))*wet_edge;
		base=mix(base,base*vec3(.68,.77,.71),wet_edge*.19);
		base=mix(base,base*1.12,calcium*.29);
		vec3 tangent=an.x>an.z?vec3(0.,0.,1.):vec3(1.,0.,0.);
		vec3 forward=an.y>.6?vec3(0.,0.,1.):vec3(0.,1.,0.);
		vec2 d=(local-.5)*8.;
		vec3 profile=(tangent*d.x+forward*d.y)*(1.-bevel)*glaze*(1.-smoothstep(.02,.10,footprint));
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(profile*.046,0.)).xyz);
	}
	if(kind==4){
		float stain=1.-smoothstep(.027,.103,abs(p.y+.109)+sin(q.x*11.)*.012);
		base=mix(base,vec3(.163,.223,.191),stain*.51);
	}
	if(kind==5){
		float pooled=.5+.5*sin(p.x*3.1+p.z*2.72)*cos(p.z*5.17);
		base*=.73+.22*pooled;
		ROUGHNESS=.24+.24*pooled;
		SPECULAR=.63;
	} else {
		ROUGHNESS=kind<=1?mix(.80,mix(.35,.25,wet_edge),glaze):.69;
		SPECULAR=kind<=1?.53:.36;
	}
	ALBEDO=base*(.57+joint*.43)*(tone-grain);
	EMISSION=base*(.085+cast);
}
