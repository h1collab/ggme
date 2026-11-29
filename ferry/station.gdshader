shader_type spatial;
uniform vec3 tint : source_color = vec3(0.22,0.25,0.25);
uniform sampler2D rough_metal : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D photo_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float worn = 0.16;
uniform float roughness = 0.72;
uniform bool tiled = false;
uniform bool is_floor = false;
varying vec3 wp;
varying vec3 wn;
float hash(vec2 p) {return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec2 p = abs(wn.y)>.6 ? wp.xz : vec2(abs(wn.x)>.6 ? wp.z : wp.x,wp.y);
	vec2 tile = p*.45;
	vec3 pat = texture(rough_metal,tile).rgb;
	float micro = texture(photo_rough,tile).r;
	float joins=max(smoothstep(.483,.500,abs(fract(p.x*.38)-.5)),smoothstep(.485,.500,abs(fract(p.y*.38)-.5)));
	float broad=sin(p.x*.54+p.y*.12)*cos(p.y*.61-p.x*.12);
	float wet=smoothstep(.24,.64,broad+pat.r*.63);
	float stain=smoothstep(.33,.8,texture(rough_metal,p*.11).g);
	float grime = 1.0;
	if (tiled && !is_floor) {
		grime -= .37*(1.0-smoothstep(.05,.81,wp.y)) + stain*.13;
		grime -= .09*max(0.0,sin(p.x*15.1 + pat.g*.61))*(1.0-abs(wp.y-1.5)/1.7);
	}
	ALBEDO=tint*grime*(.76+pat*worn*2.3+micro*.27)-(tiled?joins*.019:0.0);
	ROUGHNESS=clamp(roughness-(is_floor?.20:.05)*wet+(micro-.5)*.15,.15,.95);
	METALLIC=is_floor ? wet*.16 : .08;
	SPECULAR=.51;
	NORMAL_MAP=texture(metal_normal,tile).rgb;
	NORMAL_MAP_DEPTH=is_floor ? .19 : .32;
}
