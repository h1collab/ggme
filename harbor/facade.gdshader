shader_type spatial;
uniform vec3 masonry : source_color = vec3(0.30,0.30,0.35);
uniform vec3 glass : source_color = vec3(0.11,0.17,0.26);
uniform vec3 tint : source_color = vec3(1.0,0.58,0.27);
uniform float style = 0.0;
varying vec3 wp;
varying vec3 wn;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 p = vec2(abs(wn.x) > 0.5 ? wp.z : wp.x, wp.y);
	vec2 tile = (p+vec2(0.63*style,0.0)) / vec2(1.88+0.19*mod(style,3.0),2.77);
	vec2 f = fract(tile);
	float rim = step(0.17,f.x)*step(f.x,0.83)*step(0.24,f.y)*step(f.y,0.79)*step(abs(wn.y),0.5)*step(1.2,wp.y);
	float pane = rim*step(0.205,f.x)*step(f.x,0.795)*step(0.272,f.y)*step(f.y,0.755);
	float muntin = step(0.022, abs(f.x - 0.5))*step(0.019, abs(f.y - 0.59));
	float grain = hash(floor(p*45.0)) - 0.5;
	float row = floor(p.y*4.1);
	float vertical = step(0.959,fract(p.x*2.4 + mod(row,2.0)*0.5));
	float horizontal = step(0.942,fract(p.y*4.1));
	float joints = max(horizontal,vertical)*mix(0.05,0.19,step(0.50,mod(style,2.0)));
	float brick = hash(vec2(floor(p.x*2.4 + mod(row,2.0)*0.5),row))-0.5;
	float lit = step(0.69,hash(floor(tile)+floor(wp.xz*0.014)*13.9));
	float grad = 0.46 + 0.54*(1.0-f.y);
	ALBEDO = mix(masonry*(1.0+grain*0.16+brick*0.15-joints), masonry*0.31, rim);
	ALBEDO = mix(ALBEDO, mix(glass*(0.70 + f.y*0.6),tint*0.66,lit), pane*muntin);
	EMISSION = tint*lit*pane*muntin*grad*0.88;
	ROUGHNESS = mix(0.73,0.27,pane);
	METALLIC = 0.1 * pane;
}
