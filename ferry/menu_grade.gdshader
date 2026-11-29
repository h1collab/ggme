shader_type canvas_item;
void fragment() {
	vec2 uv=UV;
	float side=(1.0-smoothstep(.08,.64,uv.x))*.83;
	float edge=smoothstep(.30,.50,abs(uv.y-.5))*.20;
	float vignette=smoothstep(.36,.82,distance(uv,vec2(.63,.47)))*.14;
	COLOR=vec4(.018,.035,.040,clamp(side+edge+vignette,.03,.99));
}
