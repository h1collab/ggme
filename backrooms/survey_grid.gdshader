shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = FRAGCOORD.xy;
	vec2 coarse = abs(fract(p / 130.0) - 0.5);
	vec2 fine = abs(fract(p / 26.0) - 0.5);
	float major = smoothstep(0.477, 0.494, max(coarse.x, coarse.y));
	float minor = smoothstep(0.476, 0.5, max(fine.x, fine.y));
	float grain = fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
	float weave = sin(p.x*0.54 + sin(p.y*0.23)*0.8)*sin(p.y*0.51);
	vec2 v = abs(UV-0.5);
	float vignette = smoothstep(0.13,0.68,length(v));
	vec3 col = vec3(0.047,0.078,0.115) + grain*0.022 + weave*0.007;
	col += major*vec3(0.045,0.071,0.087) + minor*0.007;
	COLOR = vec4(col*(1.0-vignette*0.52), COLOR.a);
}
