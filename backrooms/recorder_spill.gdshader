shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform float spread : hint_range(0.0, 1.0) = 0.0;
uniform vec3 status_hue = vec3(1.0, 0.26, 0.08);

void fragment() {
	vec2 p = UV;
	vec2 status = (p - vec2(0.73, 0.08)) * vec2(7.5, 6.0);
	vec2 gauge = (p - vec2(0.51, 0.70)) * vec2(4.9, 10.4);
	float hot = exp(-dot(status, status) * 2.2) * 0.50;
	float cool = exp(-dot(gauge, gauge) * 1.8) * 0.23;
	float edges = smoothstep(0.0, 0.16, p.x) * smoothstep(0.0, 0.16, 1.0-p.x) *
		smoothstep(0.0, 0.16, p.y) * smoothstep(0.0, 0.16, 1.0-p.y);
	ALBEDO = (status_hue * hot + vec3(0.52, 0.76, 0.36)*cool) * spread * 0.7;
	ALPHA = edges;
}
