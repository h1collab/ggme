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
	vec2 f=fract(q/(kind==3?1.12:.375));
	float grout=smoothstep(.023,.067,min(min(f.x,1.-f.x),min(f.y,1.-f.y)));
	float aa=clamp(length(fwidth(q))*8.,0.,1.);
	float joint=mix(grout,.88,aa);
	float tone=mix(.93,1.05,hash12(floor(q/.375)));
	float grain=hash12(floor(q*180.))*.021*(1.-clamp(length(fwidth(q))*75.,0.,1.));
	float net=lightnet(p.xz*3.2+p.y*.97,TIME*.56);
	if(kind==2) {
		vec2 rip=vec2(sin(p.z*2.83+TIME*1.25+p.x*.9),cos(p.x*2.7+TIME*.92-p.z));
		vec3 gloss=vec3(.035,.13,.16)+tint.rgb*.42;
		gloss+=vec3(.27,.53,.49)*net*.37;
		ALBEDO=gloss;
		ROUGHNESS=.25;
		SPECULAR=.75;
		NORMAL=normalize(NORMAL+vec3(rip.x*.11,rip.y*.095,0.));
		EMISSION=gloss*.30+vec3(.035,.058,.060)*max(0.,rip.x*rip.y);
		ALPHA=.65+.12*net+.16*pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.5);
	} else {
		float cast=kind<=1?net*.15*(1.-smoothstep(.08,2.4,p.y)):.0;
		ALBEDO=tint.rgb*(.65+joint*.35)*(tone-grain);
		ROUGHNESS=kind<=1?.29:.79;
		SPECULAR=kind<=1?.58:.29;
		EMISSION=tint.rgb*(.10+cast);
	}
}
