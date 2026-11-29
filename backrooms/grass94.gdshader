shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
uniform float dusk = 0.0;
uniform vec2 walker = vec2(-200.0);
varying float fleck;
varying float d_view;
void vertex(){
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 p = root.xz;
	float h = UV.y;
	float phase = root.x * .39 + root.z * .21;
	float gust = .63 * sin(TIME * 2.1 + phase) + .24 * sin(TIME * 3.4 - phase * .73);
	vec2 away = p - walker;
	float trample = 1.0 - smoothstep(.14, 1.34, length(away));
	vec2 push = normalize(away + vec2(.001, .003)) * trample * .49;
	vec2 wave = vec2(gust * .37, .18 * sin(TIME * 2.4 + phase * .6));
	VERTEX.xz += (push + wave) * h * h;
	VERTEX.y -= h * trample * .18;
	fleck = .5 + .5 * sin(phase * 4.56 + INSTANCE_CUSTOM.r * 22.0);
	d_view=length(CAMERA_POSITION_WORLD-root);
}
void fragment(){
	vec3 low = mix(vec3(.11,.16,.032),vec3(.073,.096,.023),dusk);
	vec3 tip = mix(vec3(.49,.60,.175),vec3(.31,.29,.085),dusk);
	float blade = sin(UV.x*3.14159)*.15;
	ALBEDO = mix(low,tip,.10+UV.y*.72+fleck*.10+blade)*mix(.82,1.17,fleck);
	ALPHA = 1.0-smoothstep(49.0,64.0,d_view);
	ALPHA_SCISSOR_THRESHOLD = .53;
}
