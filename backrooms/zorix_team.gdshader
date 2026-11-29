shader_type canvas_item;
uniform vec2 source_origin=vec2(0.189961881,0.215700141);
uniform vec2 source_extent=vec2(0.496188056,0.552333805);
varying vec4 plain_tint;
void vertex(){ plain_tint=COLOR; }
void fragment(){
	vec4 modulation=plain_tint;
	vec2 q=abs(UV-vec2(.5))-vec2(.218);
	float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-.282;
	vec3 img=texture(TEXTURE,source_origin+UV*source_extent).rgb;
	COLOR=vec4(img*modulation.rgb,modulation.a*(1.-smoothstep(-.0045,-.0008,d)));
}
