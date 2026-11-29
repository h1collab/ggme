shader_type spatial;
render_mode unshaded;
varying vec3 p;
varying vec3 n;
float hash(vec2 q){return fract(sin(dot(q,vec2(139.2,227.7)))*43758.5);}
float noise(vec2 q){vec2 i=floor(q),f=fract(q);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float blob(vec2 q,vec2 c,vec2 s){return 1.-smoothstep(.78,1.04,length((q-c)/s));}
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	if(n.y>.6){
		float g=noise(p.xz*94.)*.25+noise(p.xz*2.8)*.6+noise(p.xz*.62)*.15;
		ALBEDO=mix(vec3(.050,.158,.047),vec3(.23,.43,.095),g);
	}else if(n.y<-.6){
		ALBEDO=vec3(.028,.053,.255)+noise(p.xz*.23)*.02;
	}else{
		float axis=abs(n.x)>.5?p.z:p.x+6.7;
		vec2 q=vec2(axis,p.y);
		float band=clamp(p.y/3.7,0.,1.);
		vec3 sky=mix(vec3(.074,.53,.91),vec3(.033,.124,.64),pow(band,.66));
		float lands=1.-smoothstep(.25,.41,p.y-.16*cos(axis*.51)-.075*sin(axis*.87));
		sky=mix(sky,mix(vec3(.068,.22,.055),vec3(.17,.36,.075),noise(q*3.0)),lands);
		float cloud=0.;
		for(int i=0;i<3;i++){
			float cell=floor((q.x+float(i)*2.2)/6.6);
			float height=.97+float(i)*.78+hash(vec2(cell,float(i)))*.39;
			vec2 v=vec2(mod(q.x+float(i)*2.2,6.6)-3.3,q.y-height);
			float size=.68+hash(vec2(cell,13.+float(i)))*.51;
			v.x/=size;
			cloud=max(cloud,blob(v,vec2(0.,0.),vec2(.84,.19))*.94);
			cloud=max(cloud,blob(v,vec2(-.24,.14),vec2(.45,.28)));
			cloud=max(cloud,blob(v,vec2(.14,.24),vec2(.38,.37)));
			cloud=max(cloud,blob(v,vec2(.49,.055),vec2(.42,.21))*.95);
		}
		vec3 white=mix(vec3(.69,.77,.95),vec3(.98,.99,1.),.42+.4*noise(q*9.));
		ALBEDO=mix(sky,white,cloud*.87);
	}
}
