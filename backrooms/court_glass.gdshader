shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
float rand_cell(vec2 a){return fract(sin(dot(a,vec2(29.714,61.161)))*42019.35);}
void fragment(){
	float facing=abs(dot(normalize(NORMAL),normalize(VIEW)));
	float edge=pow(1.-facing,3.);
	vec2 pixel=UV*vec2(115.,21.);
	vec2 block=floor(pixel);
	float water=rand_cell(block);
	vec2 dot_at=fract(pixel)-vec2(.33+.32*rand_cell(block+8.1),.18+.65*water);
	float droplets=(1.-smoothstep(.09,.24,length(dot_at*vec2(.88,1.55))))*smoothstep(.77,1.,water);
	float height_fade=(1.-smoothstep(.19,.69,UV.y));
	float af=clamp(length(fwidth(pixel)),0.,1.);
	float streak=max(0.,sin(UV.x*161.+sin(UV.y*8.)*.51))*pow(max(0.,sin(UV.x*63.-UV.y*.29)),7.);
	float corner=smoothstep(.27,.73,length((UV-.5)*vec2(1.,.83)));
	float reflected=1.-smoothstep(.009,.095,abs(UV.y-.72-UV.x*.24));
	float moisture=(droplets*(1.-af)*.28+streak*.033)*height_fade;
	ALBEDO=vec3(.33,.43,.49)+reflected*vec3(.23,.18,.13)+moisture*.22;
	ALPHA=clamp(.018+.10*edge+.043*corner+.031*reflected+moisture,.018,.23);
}
