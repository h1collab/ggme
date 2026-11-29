shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 tint : source_color=vec3(.70,.73,.71);
uniform float scale=95.;
varying vec2 size_uv;
float grain(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void vertex(){size_uv=UV;}
void fragment(){
	vec2 q=size_uv*scale;
	float detail=1.-smoothstep(.13,.73,max(length(dFdx(q)),length(dFdy(q))));
	float threads=sin(q.x*6.283)*sin(q.y*6.283)*.048;
	float weather=grain(floor(q*3.0))*.11;
	ALBEDO=tint*(.84+weather+(threads+grain(floor(q))* .05)*detail);
	ROUGHNESS=.97;
	SPECULAR=.13;
}
