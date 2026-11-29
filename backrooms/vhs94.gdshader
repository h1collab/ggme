shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float clock = 0.0;
uniform float still = 0.0;
void fragment() {
	vec2 uv=SCREEN_UV;
	vec2 p=(uv-.5)*vec2(1.22,1.);
	float vignette=smoothstep(.32,.77,length(p));
	float bands=0.967+0.033*sin(uv.y*1300.);
	float grain=fract(sin(dot(floor(uv*vec2(650.,365.)),vec2(12.9898,78.233))+floor(clock*9.)*(1.-still)) * 43758.5453)-.5;
	float noise=(1.-smoothstep(0.,.44,abs(uv.y-.87)))*.018*grain;
	vec2 shift=vec2(.0012,0.);
	vec3 rgb=vec3(texture(screen_tex,uv+shift).r,texture(screen_tex,uv).g,texture(screen_tex,uv-shift).b);
	float mono=dot(rgb,vec3(.27,.59,.14));
	rgb=mix(rgb,vec3(mono)*vec3(.89,1.04,1.12),.40);
	rgb=(rgb*bands+vec3(grain*.045+noise))*(1.-vignette*.46);
	if (uv.y<.083 || uv.y>.925) { rgb*=.065; }
	COLOR=vec4(rgb,1.);
}
