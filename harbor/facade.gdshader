shader_type spatial;
uniform vec3 masonry : source_color = vec3(0.30,0.30,0.35);
uniform vec3 tint : source_color = vec3(1.0,0.58,0.27);
uniform float style = 0.0;
uniform sampler2D roman_window : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tower_glass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tower_night : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 p = vec2(abs(wn.x) > 0.5 ? wp.z : wp.x, wp.y);
	vec2 tile = (p+vec2(0.63*style,0.0)) / vec2(1.95+0.22*mod(style,3.0),2.77);
	vec2 f = fract(tile);
	float exterior = step(abs(wn.y),0.5)*step(1.25,wp.y);
	vec2 face_uv = vec2((f.x-0.12)/0.76,(0.89-f.y)/0.76);
	float window = exterior*step(0.12,f.x)*step(f.x,0.88)*step(0.13,f.y)*step(f.y,0.89);
	float grain = hash(floor(p*44.0))-0.5;
	float row = floor(p.y*4.1);
	float vertical = step(0.959,fract(p.x*2.4 + mod(row,2.0)*0.5));
	float horizontal = step(0.942,fract(p.y*4.1));
	float joints = max(horizontal,vertical)*mix(0.05,0.19,step(0.50,mod(style,2.0)));
	float brick = hash(vec2(floor(p.x*2.4 + mod(row,2.0)*0.5),row))-0.5;
	float rng = hash(floor(tile)+floor(wp.xz*0.017)*13.9);
	float historic = 1.0-step(0.42,style) + step(0.5,style)*(1.0-step(1.5,style)) + step(2.5,style)*(1.0-step(3.5,style));
	vec3 old_glass = texture(roman_window,face_uv).rgb * vec3(0.74,0.76,0.78);
	vec2 office_uv = face_uv*vec2(0.13,0.12)+vec2(0.13*floor(rng*6.0),0.12*floor(fract(rng*9.6)*6.0));
	vec3 office = texture(tower_glass,office_uv).rgb;
	vec3 texture_color = mix(office*1.15,old_glass,historic);
	vec3 room = texture(tower_night,vec2(f.x*0.057,1.0-f.y*0.089)+vec2(floor(rng*12.0)*0.057,floor(rng*8.0)*0.089)).rgb;
	float pane = window*step(0.26,f.x)*step(f.x,0.76)*step(0.18,f.y)*step(f.y,0.72);
	ALBEDO = mix(masonry*(1.0+grain*0.16+brick*0.15-joints), texture_color, window);
	EMISSION = tint * room * pane * step(0.58,rng) * 1.5;
	ROUGHNESS = mix(0.75,0.30,pane);
	METALLIC = 0.11*pane;
	SPECULAR = 0.43;
}
