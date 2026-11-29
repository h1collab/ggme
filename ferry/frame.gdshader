shader_type canvas_item;
uniform float dread = 0.0;
void fragment() {
	vec2 p=(UV-.5)*vec2(1.12,.91);
	float edge=smoothstep(.22,.64,length(p));
	float grain=fract(sin(dot(FRAGCOORD.xy,vec2(12.9898,78.233)))*43758.5453)-.5;
	float a=clamp(edge*(.47+dread*.31) + grain*.035,0.,.94);
	COLOR=vec4(.010+dread*.09,.019,.027,a);
}
