shader_type spatial;
uniform vec3 tint : source_color = vec3(0.22,0.25,0.25);
uniform sampler2D rough_metal : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float worn = 0.16;
uniform float roughness = 0.72;
uniform bool tiled = false;
varying vec3 wp;
varying vec3 wn;
float hash(vec2 p) {return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec2 p = abs(wn.y)>.6 ? wp.xz : vec2(abs(wn.x)>.6 ? wp.z : wp.x,wp.y);
	vec3 pat = texture(rough_metal,p*0.48).rgb;
	float flaws=hash(floor(p*91.0))-.5;
	float joins=max(smoothstep(.477,.499,abs(fract(p.x*.38)-.5)),smoothstep(.481,.499,abs(fract(p.y*.38)-.5)));
	float damp=0.2+0.6*(sin(p.x*.58+p.y*.09)*cos(p.y*.43)*.5+.5);
	ALBEDO=tint*(.93+flaws*.17+pat*worn*2.0)-(tiled?joins*.018:0.0);
	ROUGHNESS=roughness-damp*.16;
	SPECULAR=.47;
}
