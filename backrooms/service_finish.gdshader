shader_type spatial;
uniform vec3 tint : source_color = vec3(.5);
uniform float finish = .63;
uniform float repeat_m = 1.;
uniform int kind = 0;
uniform bool use_scan = false;
uniform sampler2D scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float h(vec2 x){return fract(sin(dot(x,vec2(12.9898,78.233)))*43758.545);}
float grit(vec2 p0){
	vec2 x=floor(p0),f=fract(p0);f=f*f*(3.-2.*f);
	return mix(mix(h(x),h(x+vec2(1.,0.)),f.x),mix(h(x+vec2(0.,1.)),h(x+vec2(1.,1.)),f.x),f.y);
}
void fragment(){
	vec3 a=abs(normalize(n));
	vec2 q=a.y>.5?p.xz:(a.x>.5?p.zy:p.xy);
	vec2 uv=q/repeat_m;
	if(kind==2){uv=vec2(q.x*.87,q.y*.45);}
	float tone=1.;
	vec2 surf=vec2(0.);
	if(use_scan){
		vec3 color=texture(scan,uv).rgb;
		float value=dot(color,vec3(.28,.58,.14));
		tone=mix(.72,1.22,smoothstep(.12,.8,value));
		surf=(texture(scan_normal,uv).rg*2.-1.)*.17;
	}
	float aa=max(.001,length(fwidth(q)));
	if(kind==1 && p.y<.01){
		vec2 tile=vec2(q.x,q.y+.19)/.61;
		vec2 d=min(fract(tile),1.-fract(tile))*.61;
		tone*=mix(.74,1.,smoothstep(.0008,.002+aa*.38,min(d.x,d.y)));
		tone*=.91+.157*h(floor(tile));
		float wall=1.-smoothstep(1.99,2.57,abs(p.x))*.37;
		float contact=exp(-pow((p.x-1.96)*2.,2.)-pow((p.z+4.80)*1.4,2.))*.27;
		float tracks=smoothstep(.33,.74,grit(q*vec2(.87,2.87)))*exp(-p.x*p.x*.44);
		tone*=wall*(1.-contact)*(1.-tracks*.14);
	}
	if(a.y<.5){
		float lower=smoothstep(.06,.39,p.y);
		tone*=.68+.32*lower;
		tone*=.93+grit(q*4.1)*.113;
		tone*=1.-.095*(1.-smoothstep(.002,.028+aa,abs(q.y-.89+sin(q.x*1.36)*.045)));
	}
	float lightrow=3.15-4.25*round((3.15-p.z)/4.25);
	float bounce=.31/(1.+.85*pow(p.z-lightrow,2.)+.62*p.x*p.x);
	if(kind==3 && a.y>.5) tone*=.78+.22*grit(q*.73);
	vec3 glint=vec3(0.);
	if(kind==1){
		vec3 view=normalize(CAMERA_POSITION_WORLD-p);
		vec3 ray=reflect(-view,vec3(0.,1.,0.));
		if(ray.y>.07){
			vec2 pt=p.xz+ray.xz*((2.72-p.y)/ray.y);
			float lz=3.15-4.25*round((3.15-pt.y)/4.25);
			if(pt.y<4. && pt.y> -15.){
				float spot=exp(-pow(pt.x*2.7,2.)-pow(max(0.,abs(pt.y-lz)-.40)*1.85,2.));
				glint=vec3(.19,.22,.19)*spot*(.32+.68*pow(1.-clamp(view.y,0.,1.),3.));
			}
		}
	}
	ALBEDO=tint*tone;
	ROUGHNESS=finish;
	SPECULAR=.35;
	vec3 n_local=normalize(n);
	vec3 u=a.x>.5?vec3(0.,0.,1.):vec3(1.,0.,0.);
	vec3 v=a.y>.5?vec3(0.,0.,1.):vec3(0.,1.,0.);
	NORMAL=normalize(mat3(VIEW_MATRIX)*(n_local+u*surf.x+v*surf.y));
	EMISSION=tint*(.055+bounce*.49)+glint;
}
