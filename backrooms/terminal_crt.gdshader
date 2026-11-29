shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D lobby_still:source_color,filter_linear;
uniform float progress=0.;
uniform float clock=0.;
uniform bool steady=false;
void fragment(){
	vec2 uv=UV;
	vec2 q=(uv-.5)*2.;
	vec2 rounded=abs(q)-vec2(.86,.78);
	if(length(max(rounded,vec2(0.)))+min(max(rounded.x,rounded.y),0.)>.105){discard;}
	vec2 sample_at=uv+q*dot(q,q)*.012;
	if(!steady){
		float slice=step(.94,sin(floor(uv.y*41.)*7.11+clock*22.));
		sample_at.x+=slice*.013*progress*sin(clock*14.);
	}
	vec3 live=texture(lobby_still,clamp(sample_at,.001,.999)).rgb;
	float bloom=smoothstep(.03,.96,progress);
	float beam=.5+.5*sin((uv.y-(steady?0.:clock*.12))*575.);
	float mask=mix(.88,1.,beam);
	vec3 phosphor=vec3(.036,.119,.129)+vec3(.037,.105,.091)*max(0.,1.-length(q)*.76);
	float line=1.-smoothstep(.0,.042,abs(uv.y-.73));
	phosphor+=vec3(0.,.023,.033)*line;
	float vignette=1.-.22*dot(q,q);
	float v=abs(dot(normalize(NORMAL),normalize(VIEW)));
	float edge=pow(1.-v,2.);
	float reflection=exp(-pow((uv.y-.19-uv.x*.14)*25.,2.))*exp(-pow((uv.x-.23)*3.1,2.));
	ALBEDO=mix(phosphor,live*.89,bloom)*vignette*mask
		+vec3(.34,.46,.49)*(edge*.075+reflection*.08*(1.-bloom*.73));
}
