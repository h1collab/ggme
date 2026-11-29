shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint:source_color=vec4(.72,.67,.55,1.);
uniform float oldness=.45;
varying vec3 local_pos;
float hash(vec3 q){return fract(sin(dot(q,vec3(18.33,51.82,83.27)))*43758.5453);}
void vertex(){local_pos=VERTEX;}
void fragment(){
	float pebble=(hash(floor(local_pos*530.))-.5)*(1.-smoothstep(.001,.012,length(fwidth(local_pos))));
	float wear=.5+.5*sin(local_pos.x*8.1+sin(local_pos.y*29.0))*cos(local_pos.z*6.1+local_pos.y*7.);
	float hair=pow(max(0.,cos(local_pos.x*91.+local_pos.y*2.5)),31.)*pow(max(0.,cos(local_pos.z*32.1-local_pos.y*13.)),7.);
	ALBEDO=tint.rgb*(.90+.09*wear+pebble*.055-hair*.06*oldness)+vec3(.049,.027,.005)*oldness;
	ROUGHNESS=clamp(.56+.13*wear+pebble*.08,.42,.77);
	SPECULAR=.28+.06*wear;
}
