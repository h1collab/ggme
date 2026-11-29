shader_type spatial;
render_mode cull_back;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 region;
uniform float backlight = 0.0;
void fragment() {
	vec3 print_ink = texture(atlas, region.xy + UV * region.zw).rgb;
	ALBEDO = print_ink;
	ROUGHNESS = .71;
	SPECULAR = .32;
	EMISSION = print_ink * backlight;
}
