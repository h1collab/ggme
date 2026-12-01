shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(0.014, 0.020, 0.025);
	ALPHA = (1.0 - smoothstep(0.08, 1.0, length(p))) * 0.33;
}
