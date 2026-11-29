shader_type spatial;
uniform sampler2D photograph : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float span = 2.0;
uniform vec2 offset = vec2(0.0);
uniform int finish = 0;
varying vec3 world_pos;
varying vec3 world_normal;
void vertex() {
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	bool top=abs(world_normal.y)>.5;
	bool x_side=abs(world_normal.x)>.5;
	vec2 projected=top ? world_pos.xz : vec2(x_side ? world_pos.z : world_pos.x,-world_pos.y);
	vec2 uv=(projected+offset)/span;
	vec3 color=texture(photograph,uv).rgb;
	float rough=texture(roughness_map,uv).r;
	vec3 detail=texture(relief,uv).rgb*2.0-1.0;
	vec3 u=x_side ? vec3(0,0,1) : vec3(1,0,0);
	vec3 v=top ? vec3(0,0,-1) : vec3(0,1,0);
	vec3 tu=normalize((VIEW_MATRIX*vec4(u,0.0)).xyz);
	vec3 tv=normalize((VIEW_MATRIX*vec4(v,0.0)).xyz);
	NORMAL=normalize(NORMAL + (tu*detail.x+tv*detail.y)*(finish==0 ? .48 : .39));
	float varied=sin(world_pos.x*1.26)*cos(world_pos.z*.83)*.45+.55;
	float wet=smoothstep(.58,.88,varied);
	float contact=(finish==1) ? mix(.70,1.0,smoothstep(.02,.95,world_pos.y)) : 1.0;
	ALBEDO=color * tint * contact * mix(.90,1.04,varied);
	ROUGHNESS=clamp((finish==0 ? .25 : .45) + rough*.48 - (finish==0 ? wet*.21 : 0.0),.13,.96);
	SPECULAR=finish==0 ? .54 : .36;
}
