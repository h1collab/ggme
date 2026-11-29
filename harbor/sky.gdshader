shader_type sky;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(13.17,57.53))) * 43758.5453);
}
void sky() {
	vec3 d = normalize(EYEDIR);
	float altitude = max(d.y, 0.0);
	vec3 horizon = vec3(0.49, 0.28, 0.22);
	vec3 zenith = vec3(0.045, 0.105, 0.202);
	vec3 color = mix(horizon, zenith, pow(altitude, 0.27));
	float band = exp(-abs(d.y - 0.035) * 9.0) * max(dot(normalize(vec2(d.x, d.z + 0.00001)), normalize(vec2(-0.8, -0.4))), 0.0);
	color += vec3(0.51,0.22,0.11)*band;
	vec3 moon = normalize(vec3(-0.22,0.15,-0.96));
	float drift = (sin(18.0*d.x + 5.0*d.z) + sin(44.0*d.x - 9.0*d.z) * 0.5) * 0.028;
	float clouds = exp(-abs(d.y - 0.108 + drift) * 61.0) + exp(-abs(d.y - 0.235 - drift) * 36.0) * 0.45;
	color = mix(color, vec3(0.31,0.20,0.25),clamp(clouds*0.38,0.0,1.0));
	float align = max(dot(d, moon), 0.0);
	color += vec3(0.28,0.46,0.57) * pow(align, 160.0);
	color += vec3(0.95,0.91,0.78) * smoothstep(0.99952,0.99965,align);
	vec2 grid = SKY_COORDS*vec2(850.0,420.0);
	float star = step(0.996, hash(floor(grid)))*(1.0-smoothstep(0.03,0.30,length(fract(grid)-0.5)));
	color += vec3(0.48,0.68,0.94)*star*smoothstep(0.17,0.70,d.y);
	COLOR = color;
}
