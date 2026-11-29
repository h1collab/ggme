shader_type spatial;
render_mode diffuse_burley;
uniform float dusk = 0.0;
uniform float wind_clock = 0.0;
uniform vec2 walker = vec2(-200.0);
varying float leaf_random;
varying float patch_color;
varying vec3 foliage;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	vec2 p=root.xz;
	float h=UV.y;
	float phase=root.x*.43+root.z*.21;
	float gust=sin(wind_clock*1.95+phase)*.63+sin(wind_clock*3.16-phase*.73)*.19;
	vec2 away=p-walker;
	float trample=1.0-smoothstep(.13,1.23,length(away));
	vec2 push=normalize(away+vec2(.001,.003))*trample*.316;
	vec2 wave=vec2(gust*.112,.074*sin(wind_clock*2.25+phase*.57));
	vec2 xaxis=normalize(MODEL_MATRIX[0].xz);
	vec2 zaxis=normalize(MODEL_MATRIX[2].xz);
	vec2 drift=vec2(dot(push+wave,xaxis),dot(push+wave,zaxis));
	VERTEX.xz+=drift*h*h;
	VERTEX.y-=h*h*trample*.092;
	NORMAL=normalize(vec3(NORMAL.x,NORMAL.y-dot(NORMAL.xz,drift)*h*3.4,NORMAL.z));
	leaf_random=INSTANCE_CUSTOM.r;
	patch_color=INSTANCE_CUSTOM.g;
	foliage=COLOR.rgb;
}
void fragment(){
	float h=UV.y;
	// A dark living base and an olive sun-dried tip are colors, not silhouettes.
	vec3 fresh=mix(vec3(.119,.156,.055),vec3(.225,.285,.112),smoothstep(.03,.99,h));
	vec3 dry=mix(vec3(.138,.152,.065),vec3(.292,.297,.135),smoothstep(.13,1.,h));
	float straw=smoothstep(.50,.96,foliage.r*.77+patch_color*.36);
	ALBEDO=mix(fresh,dry,straw)*( .72 + .19*leaf_random + .25*foliage.g);
	ALBEDO*=mix(vec3(1.0),vec3(.82,.82,.75),dusk);
	ROUGHNESS=.89;
	SPECULAR=.23;
	EMISSION=ALBEDO*(.28+.18*h);
}
