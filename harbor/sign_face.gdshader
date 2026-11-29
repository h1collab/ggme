shader_type spatial;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D weather_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weather_rough : filter_linear_mipmap, repeat_enable;
uniform float accent_light = 0.18;
void fragment() {
	vec4 printed = texture(art, UV);
	vec2 trim = min(UV, 1.0-UV);
	float edge = 1.0-smoothstep(0.013,0.13,min(trim.x,trim.y));
	vec2 sampling = UV * vec2(2.1,0.55) + vec2(0.12,0.14);
	vec3 metal = texture(weather_color,sampling).rgb;
	float rough = texture(weather_rough,sampling).r;
	float grain = dot(metal,vec3(0.28,0.48,0.24));
	ALPHA = printed.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALBEDO = mix(printed.rgb*(0.77+grain*0.40), metal*0.48, edge*0.18);
	ROUGHNESS = mix(0.32,0.88,rough);
	METALLIC = 0.13 + edge*0.20;
	SPECULAR = 0.5;
	EMISSION = printed.rgb * accent_light * (0.74+grain*0.26);
}
