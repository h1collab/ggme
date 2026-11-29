shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
uniform float clock = 0.;
uniform float force = .36;

float hash2(vec2 p){
	p=fract(p*vec2(.1031,.11369)+vec2(.31,.17));
	p+=dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x);
}
float noise2(vec2 p){
	vec2 cell=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(cell),hash2(cell+vec2(1,0)),f.x),mix(hash2(cell+vec2(0,1)),hash2(cell+vec2(1)),f.x),f.y);
}
void fragment(){
	float across=UV.x;
	float down=UV.y;
	float columns=noise2(vec2(across*15.,down*2.2-clock*3.6));
	float turbulent=noise2(vec2(across*29.+columns*1.8,down*9.1-clock*8.6));
	float slivers=noise2(vec2(across*67.+columns*5.,down*6.-clock*8.1));
	float luma=smoothstep(.51,.88,turbulent*.58+columns*.21+slivers*.21);
	float edge=pow(max(.0,sin(across*3.14159)),.72);
	vec3 cool=vec3(.41,.70,.73);
	ALBEDO=mix(cool,vec3(.93,.99,.95),luma);
	ALPHA=edge*(.22+.29*columns+.30*luma)*clamp(force*1.21,.0,1.);
}
