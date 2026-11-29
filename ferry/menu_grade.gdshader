shader_type canvas_item;
void fragment() {
	vec2 uv=UV;
	float side=(1.0-smoothstep(.14,.71,uv.x))*.94;
	float edge=smoothstep(.30,.50,abs(uv.y-.5))*.27;
	float vignette=smoothstep(.36,.82,distance(uv,vec2(.67,.46)))*.21;
	COLOR=vec4(.018,.035,.040,clamp(side+edge+vignette,.03,.99));
}
