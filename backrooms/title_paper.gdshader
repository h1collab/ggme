shader_type canvas_item;
uniform float marked=0.;
float h(vec2 q){return fract(sin(dot(q,vec2(45.13,89.7)))*45197.);}
float n(vec2 q){vec2 c=floor(q),f=fract(q);f=f*f*(3.-2.*f);return mix(mix(h(c),h(c+vec2(1,0)),f.x),mix(h(c+vec2(0,1)),h(c+vec2(1,1)),f.x),f.y);}
void fragment(){
	vec2 p=UV;
	float grain=n(p*vec2(780.,121.));
	float stain=n(p*vec2(10.,3.));
	float fold=p.y-.64-sin(p.x*16.)*.11;
	float crease=exp(-abs(fold)*20.)*smoothstep(.48,1.,p.x);
	float curl=exp(-abs(p.y-(.14+sin(p.x*15.)*.105))*29.)*smoothstep(.66,.99,p.x);
	float uneven=smoothstep(.68,1.0,p.x)*(.20+.29*stain);
	float ridge=exp(-abs(fold-.055)*18.)*smoothstep(.52,1.,p.x);
	vec3 paper=mix(vec3(.84,.83,.75),vec3(.95,.89,.74),marked);
	paper*=.93+grain*.075+stain*.08-crease*.34-curl*.18-uneven+ridge*.16;
	float edge=(.007+.013*n(vec2(p.y*38.,6.)));
	float mask=smoothstep(0.,edge,1.-p.x)*smoothstep(0.,.025,p.y)*smoothstep(0.,.023,1.-p.y);
	COLOR=vec4(paper,mask);
}
