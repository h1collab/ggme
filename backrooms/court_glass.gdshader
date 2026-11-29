shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void fragment(){
	float facing=abs(dot(normalize(NORMAL),normalize(VIEW)));
	float edge=pow(1.-facing,3.);
	float streak=max(0.,sin(UV.x*91.+sin(UV.y*8.)*1.3))*max(0.,sin(UV.x*46.-UV.y*.7));
	float corner=smoothstep(.30,.73,length((UV-.5)*vec2(1.,.7)));
	float reflected=1.-smoothstep(.014,.12,abs(UV.y-.72-UV.x*.24));
	ALBEDO=vec3(.35,.46,.53)+reflected*.22;
	ALPHA=clamp(.022+.075*edge+.044*corner+.035*reflected+.018*streak,.02,.16);
}
