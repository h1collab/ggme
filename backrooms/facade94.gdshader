shader_type spatial;
render_mode cull_back;
uniform vec4 tint : source_color = vec4(0.65,0.58,0.46,1.0);
uniform float scale = 1.0;
uniform int finish = 0; // 0 paint, 1 mineral, 2 brick, 3 glazed, 4 metal
varying vec3 ws;
varying vec3 wn;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.11, 0.33, 0.73)) * 19.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float grain(vec3 p) {
	vec3 f = fract(p), i = floor(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i+vec3(1,0,0)), f.x),
		mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),
		mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() {
	ws = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 p = ws * scale;
	float coarse = grain(p * 3.7);
	float fine = grain(p * 88.0);
	float color_variation = mix(0.86,1.06,coarse) * mix(0.93,1.03,fine);
	ALBEDO = tint.rgb * color_variation;
	ROUGHNESS = 0.8;
	if (finish == 0) {
		float flake = smoothstep(0.7,0.91,grain(p * vec3(26.,5.,26.)) * 0.59 + fine * 0.41);
		vec3 wood = tint.rgb * vec3(0.55,0.46,0.34);
		ALBEDO = mix(ALBEDO,wood,flake * 0.52);
		ROUGHNESS = 0.73 + flake * 0.2;
	} else if (finish == 1 || finish == 2) {
		float pores = smoothstep(0.7,0.93,grain(p * 151.0));
		ALBEDO *= (0.85 + coarse * 0.34) * (1.0 - pores * 0.42);
		ROUGHNESS = 0.93;
	} else if (finish == 3) {
		vec3 world_view = normalize(CAMERA_POSITION_WORLD - ws);
		vec3 reflected = reflect(-world_view, normalize(wn + vec3(0.01*(coarse-.5),0.0,0.01*(coarse-.5))));
		float horizon = smoothstep(-0.12,0.55,reflected.y);
		float cloud = smoothstep(0.4,0.7,grain(reflected*5.1 + vec3(8.1,0.4,3.4)));
		vec3 sky = mix(vec3(0.12,0.155,0.095),vec3(0.36,0.47,0.51),horizon);
		sky += cloud * horizon * vec3(0.16,0.14,0.102);
		float fresnel = pow(1.0 - max(dot(normalize(wn),world_view),0.0),2.5);
		float stains = grain(p * vec3(42.0,2.2,42.0)) * 0.13 + fine * 0.035;
		float folds = grain(p*vec3(8.0,0.65,8.0));
		vec3 interior = tint.rgb * mix(0.56,1.05,folds) * mix(0.72,1.16,horizon);
		ALBEDO = mix(interior, sky,mix(0.24,0.84,fresnel)) * (1.0-stains);
		ROUGHNESS = 0.26 + stains;
		SPECULAR = 0.57;
	} else {
		ALBEDO *= (0.72 + coarse*0.42);
		METALLIC = 0.48;
		ROUGHNESS = 0.37 + fine*0.26;
	}
}
