shader_type canvas_item;
render_mode unshaded;

uniform float intensity : hint_range(0.0, 1.0) = 0.75;
uniform bool reduced_motion = false;

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float corners = smoothstep(0.36, 1.24, length(centered * vec2(0.77, 0.97)));
	vec2 pixel = floor(FRAGCOORD.xy);
	float frame = reduced_motion ? 0.0 : floor(TIME * 18.0);
	float grain = fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715)) + frame * 0.23)) - 0.5;
	vec3 dark = vec3(0.028, 0.049, 0.062);
	vec3 silver = vec3(0.56, 0.62, 0.64);
	float light_grain = max(grain, 0.0) * 0.042;
	COLOR = vec4(mix(dark, silver, smoothstep(0.0, 0.32, grain) * (1.0 - corners)), (corners * 0.34 + abs(grain) * 0.019 + light_grain) * intensity);
}
