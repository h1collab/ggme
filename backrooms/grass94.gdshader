shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
uniform bool use_photo = false;
uniform sampler2D blade_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float dusk = 0.0;
uniform vec2 walker = vec2(-200.0);
varying float fleck;
varying float d_view;
varying float atlas_half;
varying float natural;
void vertex(){
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 p = root.xz;
	float h = UV.y;
	float phase = root.x * .39 + root.z * .21;
	float gust = .63 * sin(TIME * 2.1 + phase) + .24 * sin(TIME * 3.4 - phase * .73);
	vec2 away = p - walker;
	float trample = 1.0 - smoothstep(.14, 1.34, length(away));
	vec2 push = normalize(away + vec2(.001, .003)) * trample * .47;
	vec2 wave = vec2(gust * .31, .15 * sin(TIME * 2.4 + phase * .6));
	vec2 sway = (push+wave)*h*h;
	vec2 xaxis = normalize(MODEL_MATRIX[0].xz);
	vec2 zaxis = normalize(MODEL_MATRIX[2].xz);
	VERTEX.xz += vec2(dot(sway,xaxis), dot(sway,zaxis));
	VERTEX.y -= h * trample * .13;
	fleck = .5 + .5 * sin(phase * 4.56 + INSTANCE_CUSTOM.r * 22.0);
	atlas_half=step(.52,INSTANCE_CUSTOM.r);
	d_view=length(CAMERA_POSITION_WORLD-root);
	natural=INSTANCE_CUSTOM.g;
}
void fragment(){
	if(use_photo){
		vec4 blade=texture(blade_atlas,vec2((UV.x+atlas_half)*.5,.922-UV.y*.47));
		if(blade.a<.42 || d_view>mix(40.0,53.0,natural)) discard;
		vec3 lit=mix(vec3(.94,1.0,.85),vec3(.63,.65,.54),dusk);
		vec3 color=blade.rgb*lit*(.72+.29*UV.y+.23*fleck);
		color=mix(color,color*vec3(1.21,1.08,.83),smoothstep(.66,.95,natural));
		ALBEDO=color;
	}else{
		vec3 low=mix(vec3(.11,.16,.032),vec3(.073,.096,.023),dusk);
		vec3 tip=mix(vec3(.49,.60,.175),vec3(.31,.29,.085),dusk);
		ALBEDO=mix(low,tip,.10+UV.y*.72+fleck*.10)*mix(.82,1.17,fleck);
		if(d_view>54.) discard;
	}
}
