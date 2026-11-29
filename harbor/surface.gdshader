shader_type spatial;
uniform vec3 surface : source_color = vec3(0.11,0.13,0.19);
uniform float grit = 0.19;
uniform float rough = 0.65;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float noise = hash(floor(p*38.0)) - 0.5;
	float big = sin(p.x*0.56 + sin(p.y*0.34))*sin(p.y*0.44);
	vec2 joint = abs(fract(p*0.21)-0.5);
	float seam = step(0.495, max(joint.x,joint.y));
	float grain = smoothstep(-0.42,0.42,noise);
	float sheen = smoothstep(0.33,0.87,sin(p.x*0.19 + 0.5*cos(p.y*0.23))*cos(p.y*0.27));
	EMISSION = surface * sheen * 0.083;
	ALBEDO = surface*(1.0 + noise*grit + big*0.19 - seam*0.23 + 0.06*grain);
	ROUGHNESS = clamp(rough + big*0.13 - sheen*0.28, 0.06, 1.0);
	SPECULAR = 0.52;
}
