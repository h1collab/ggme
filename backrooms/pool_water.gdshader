shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

uniform sampler2D scene_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 head = vec2(25.8,9.3);
uniform vec2 mouth = vec2(16.4,19.3);
uniform vec2 flow_dir = vec2(-.48,.88);
uniform vec4 bounds = vec4(15.,9.,27.,21.);
uniform vec4 impact[8];
uniform float clock = 0.0;
uniform float pump = 0.35;
uniform float advection = 0.0;
varying vec3 world;
varying vec3 eye;

float base_waves(vec2 q, float t) {
	float a=dot(q,flow_dir);
	float b=dot(q,vec2(-flow_dir.y,flow_dir.x));
	float z=a-advection;
	float low=sin(z*3.7+sin(b*1.1+t*.41)*.76);
	float middle=sin(z*7.2+b*2.8+sin(z*1.37-b*.91)*1.11);
	float fine=sin(z*12.4-b*5.3+t*.21);
	return low*.0095+middle*.0048+fine*.00185;
}

vec2 gradient(vec2 q, float time) {
	float e=.05;
	vec2 grad=vec2(base_waves(q+vec2(e,0.),time)-base_waves(q-vec2(e,0.),time),base_waves(q+vec2(0.,e),time)-base_waves(q-vec2(0.,e),time))/(2.*e);
	float r=distance(q,head);
	float jet=exp(-r*1.27);
	grad+=(q-head)/max(r,.05)*cos(r*25.-time*12.)*jet*.19*pump;
	vec2 drain_axis=q-mouth;
	float d0=max(length(drain_axis),.008);
	float eddy=sin(d0*17.+time*4.6+atan(drain_axis.y,drain_axis.x)*2.0)*exp(-d0*2.5)*pump;
	grad+=(drain_axis/d0)*eddy*.076;

	for(int i=0;i<8;i++){
		vec4 e0=impact[i];
		float age=time-e0.z;
		vec2 d=q-e0.xy;
		float dlen=max(length(d),.001);
		float a=dlen-age*1.33;
		float envelope=e0.w*exp(-a*a*10.)*max(0.,1.-age*.59)*exp(-dlen*.23)*step(0.,age)*step(age,1.70);
		grad+=d/dlen*(cos(a*16.7)*.29*envelope);
	}
	return grad;
}

void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	eye=CAMERA_POSITION_WORLD;
	vec2 pb=min(world.xz-bounds.xy,bounds.zw-world.xz);
	float edge=smoothstep(.0,.31,min(pb.x,pb.y));
	VERTEX.y+=base_waves(world.xz,clock)*edge*.68;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float linear_at(vec2 uv, float z, mat4 inv_proj) {
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc=vec3(uv,z)*2.-1.;
	#else
	vec3 ndc=vec3(uv*2.-1.,z);
	#endif
	vec4 p=inv_proj*vec4(ndc,1.);
	return -p.z/p.w;
}

void fragment() {
	vec2 wp=world.xz;
	vec2 s=gradient(wp,clock);
	vec3 normal=normalize(vec3(-s.x,1.,-s.y));
	vec3 to_eye=normalize(eye-world);
	float glancing=max(dot(normal,to_eye),.035);
	float fresnel=.024+.78*pow(1.-glancing,4.3);
	float water_z=-VERTEX.z;
	vec2 dxz=(VIEW_MATRIX*vec4(-s.x,0.,-s.y,0.)).xy;
	float z0=linear_at(SCREEN_UV,texture(scene_depth,SCREEN_UV).r,INV_PROJECTION_MATRIX);
	float column=clamp((z0-water_z)*max(abs(to_eye.y),.10),.0,.45);
	vec2 shifted=clamp(SCREEN_UV+dxz*(.020+.026*column)*clamp(5./water_z,.39,1.08),vec2(.001),vec2(.999));
	float z1=linear_at(shifted,texture(scene_depth,shifted).r,INV_PROJECTION_MATRIX);
	if(z1<water_z+.035){shifted=SCREEN_UV;z1=z0;}
	vec3 bottom=texture(scene_tex,shifted).rgb;
	float path=clamp((z1-water_z)*.64,0.,2.1);
	vec3 absorb=exp(-vec3(.78,.31,.19)*path);
	vec3 water=bottom*absorb+vec3(.036,.128,.146)*(1.-exp(-path*.82));
	vec3 ray=reflect(-to_eye,normal);
	vec2 mirror=wp+ray.xz*(4.47-world.y)/max(ray.y,.055);
	vec2 nearest=round(mirror/6.);
	vec2 lp=abs(mirror-nearest*6.);
	bool above_basin=all(greaterThan(nearest*6.,bounds.xy))&&all(lessThan(nearest*6.,bounds.zw));
	bool on_grid=mod(nearest.x+nearest.y,3.)<.1;
	float lum=(1.-smoothstep(.70,1.02,lp.x))*(1.-smoothstep(.36,.66,lp.y))*smoothstep(.08,.30,ray.y)*(above_basin||on_grid?1.:0.);
	vec3 reflected=vec3(.235,.32,.345)+vec3(.89,.98,.91)*lum;
	float r=distance(head,wp);
	float at_inlet=pow(max(0.,1.-r*1.28),2.);
	float aeration=at_inlet*pow(.5+.5*sin(r*37.-clock*14.+sin(wp.x*34.)*.7),2.2)*pump;
	vec2 bd=min(wp-bounds.xy,bounds.zw-wp);
	float edge=min(bd.x,bd.y);
	float foam=(1.-smoothstep(.012,.052,edge))*(.018+.059*pow(.5+.5*sin(dot(wp,vec2(17.,21.))-clock*.95),5.));
	float drain=exp(-distance(wp,mouth)*4.5)*.035*pump;
	ALBEDO=mix(water,reflected,clamp(fresnel+.037,0.,.82))+vec3(.21,.31,.30)*aeration+vec3(.14,.25,.24)*foam-drain;
	ALPHA=1.;
}
