shader_type spatial;

uniform vec4 tint : source_color = vec4(.5,.4,.28,1.0);
uniform int finish = 0;
uniform float variant = 0.0;
varying vec3 obj;
varying vec3 nrm;
float h(vec2 p) {
	vec3 t=fract(vec3(p.xyx)*.1031);
	t+=dot(t,t.yzx+33.33);
	return fract((t.x+t.y)*t.z);
}
float v(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	obj=VERTEX;
	nrm=NORMAL;
}
void fragment() {
	vec3 an=abs(normalize(nrm));
	vec2 q=an.y>.53?obj.xz:(an.z>.49?obj.xy:obj.zy);
	vec2 p=q+vec2(variant*.031,variant*.087);
	float ant=clamp(1.0-length(fwidth(q))*48.0,.05,1.0);
	float flecks=(v(p*185.)-.5)*ant;
	float haze=v(p*5.5)*.55+v(p*20.)*.35+v(p*64.)*.1;
	float rag=v(p*vec2(6.,62.));
	float grain=0.;
	vec3 color=tint.rgb;
	if(finish==0 || finish==3) {
		vec2 knot=p-vec2(.10+variant*.002,.04);
		float bend=.11*exp(-dot(knot*vec2(6.,12.),knot*vec2(6.,12.))*4.);
		float wave=sin((p.y+bend*.43)*217.+v(p*vec2(5.0,18.0))*8.);
		grain=.80+.28*rag+.11*wave*ant+.31*haze+flecks*.17;
		grain*=1.-.23*exp(-dot(knot*vec2(18.,49.),knot*vec2(18.,49.))*2.);
		if(finish==3){grain*=.93+.15*haze;color=mix(color,color*vec3(.64,.70,.79),smoothstep(.37,.72,haze)*.43);}
		ROUGHNESS=finish==3?.53+.18*haze:.67+.21*haze;
		SPECULAR=.34;
	} else if(finish==4) {
		grain=.67+.23*haze+.25*flecks;
		ROUGHNESS=.93;
	} else {
		float scratch=smoothstep(.78,.91,v(p*vec2(15.,280.)))*ant;
		float chips=smoothstep(.61,.83,v(p*56.)*.55+haze*.45);
		grain=.70+.40*haze+.10*flecks+.22*scratch+.35*chips;
		if(finish==2){ color=mix(color,vec3(.10,.078,.028),smoothstep(.41,.65,haze)*.55); }
		METALLIC=finish==2?.52:.44;
		ROUGHNESS=.38+.26*haze;
		SPECULAR=.48;
	}
	ALBEDO=color*grain;
	// Restrained bounce light keeps texture legible in the darkest maps.
	EMISSION=color*grain*.12;
}
