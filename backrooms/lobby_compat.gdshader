shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://backrooms/lobby/carpet.gdshaderinc"
uniform vec3 tint:source_color=vec3(.7,.65,.4);
uniform int surface=0;
uniform sampler2D room_finish:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D flat_carpet_scan:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lobby_fixtures:filter_nearest,repeat_disable;
uniform float breaker_clock=-1.;
varying vec3 pos;
varying vec3 normal_world;

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

vec4 fixture_at(vec2 cell){
	return texture(lobby_fixtures,(cell+.5)/vec2(15.,11.));
}

float active_circuit(vec4 f){
	float band=round(f.b*4.);
	return 1.-smoothstep(.11+band*.46,.45+band*.46,breaker_clock);
}

float wall_coverage(vec2 at) {
	float arch = texture(carpet_edges,(at-carpet_bounds.xy)/carpet_bounds.zw).r;
	return arch;
}

float luminaire(vec2 cell,vec4 fixture,vec3 norm){
	vec2 axis=fixture.g>.5?vec2(0.,1.):vec2(1.,0.);
	vec2 offset=pos.xz-cell*6.;
	vec2 emitter=cell*6.+clamp(dot(offset,axis),-.68,.68)*axis;
	vec3 ray=vec3(emitter.x-pos.x,2.77-pos.y,emitter.y-pos.z);
	float d2=dot(ray,ray);
	float front=clamp(dot(norm,ray)*inversesqrt(max(d2,.01)),0.,1.);
	float cosine=front*front*.68+front*.32;
	float down=max(0.,ray.y)*inversesqrt(max(d2,.02));
	float direct=4.64*cosine*(.32+.68*down)/(1.78+d2);
	// A fluorescent troffer is recessed: the ceiling is mostly bounce, not a halo.
	float bounce=(norm.y<-.65?.34:.27)/(1.+dot(offset,offset)*.14);
	return fixture.r*active_circuit(fixture)*(direct+bounce);
}

void fragment(){
	vec3 n=normalize(normal_world);
	vec3 axis=abs(n);
	vec2 uv=axis.y>.5?pos.xz:(axis.x>.5?pos.zy:pos.xy);
	float af=length(fwidth(uv));
	vec3 color=tint;
	vec3 micro=vec3(0.);
	float rough=.88;
	float contact=0.;
	if(surface==0){
		vec2 wall_uv=vec2(uv.x,-uv.y);
		float side_code=floor((axis.x>.5?pos.x:pos.z)*3.1+.5);
		vec2 repeat_uv=wall_uv/vec2(1.63,1.59)+vec2(.332,fract(side_code*.071));
		vec3 paper=texture(room_finish,repeat_uv).rgb;
		float grain=texture(carpet_data,vec2(wall_uv.x*3.1,wall_uv.y*1.6)+vec2(.11,.18)).r;
		float age=texture(carpet_data,vec2(wall_uv.x*.17,pos.y*.24)+vec2(.32,.43)).g;
		float roll=(uv.x+.108)/.544;
		float seam_center=abs(fract(roll)-.5)*.544;
		float adhesive=1.-smoothstep(.0008,.0038+af*.23,seam_center);
		float rubbed=(1.-smoothstep(.06,.68+age*.49,pos.y))*smoothstep(.48,.79,age);
		float water=(1.-smoothstep(.04,.31+age*.39,pos.y))*smoothstep(.57,.86,age);
		color*=.989 + (paper.r-.54)*.98 + (grain-.59)*.10 + .017*sin(floor(roll)*7.77) - adhesive*.064;
		color=mix(color,color*vec3(.69,.61,.48),water*.52+rubbed*.19);
		float slopes=1.-smoothstep(.017,.072,af);
		vec2 detail=(paper.gb-.5)*.69*slopes;
		micro=vec3(axis.x>.5?0.:detail.x,detail.y,axis.x>.5?detail.x:0.);
		rough=mix(.89,.73,rubbed);
		contact=(1.-smoothstep(.045,.31,pos.y))*.27+smoothstep(2.77,3.06,pos.y)*.13;
	}else if(surface==1){
		float compression;
		color=lobby_carpet(uv,tint,compression);
		vec2 grain_uv=mat2(vec2(.989,.148),vec2(-.148,.989))*uv*1.66;
		vec3 real_pile=texture(flat_carpet_scan,grain_uv).rgb;
		float fiber=1.-smoothstep(.025,.083,af);
		color*=mix(.77,1.22,real_pile.r);
		vec2 slopes=(real_pile.gb-.5)*.36*fiber;
		micro=vec3(slopes.x,0.,slopes.y);
		rough=mix(.96,.82,compression);
	}else if(surface==2){
		// Troffers at whole grid centers: the rails run under the outer flange.
		vec2 ceiling_uv=(uv+vec2(.30)) / 1.2 + vec2(.004,.003);
		vec3 tile=texture(room_finish,ceiling_uv).rgb;
		vec2 ij=floor((uv+.30)/.6);
		float variation=.5+.5*sin(dot(ij,vec2(13.231,5.171)));
		float leak=texture(carpet_data,uv*.14+vec2(.34,.61)).g;
		float mineral=1.-smoothstep(.023,.081,af);
		float stain=smoothstep(.57,.86,leak);
		color*=.955+.063*variation+(tile.r-.54)*.89;
		color=mix(color,color*vec3(.62,.54,.39),stain*.37);
		micro=vec3(tile.g-.5,0.,tile.b-.5)*.58*mineral;
		contact=wall_coverage(pos.xz)*.34;
	}else if(surface==5){
		float rub=texture(carpet_data,uv*vec2(1.3,5.7)).r;
		float seam=abs(fract(uv.x/2.39)-.5)*2.39;
		color*=.81+.26*rub+.10*smoothstep(.052,.084,pos.y)-.09*(1.-smoothstep(.0012,.006+af*.30,seam));
		rough=.65;
	}
	vec2 sample_at=(pos.xz+n.xz*.19)/6.;
	vec2 home=floor(sample_at+.5);
	vec2 shift=sample_at-home;
	vec2 dx=vec2(sign(shift.x),0.);
	vec2 dy=vec2(0.,sign(shift.y));
	vec4 main=fixture_at(home);
	float power=active_circuit(main);
	float transmission=clamp(1.-contact,.40,1.);
	float received=luminaire(home,main,n);
	if(surface!=6){
		vec4 a=fixture_at(home+dx);
		vec4 b=fixture_at(home+dy);
		received+=luminaire(home+dx,a,n)*smoothstep(.16,.50,abs(shift.x));
		received+=luminaire(home+dy,b,n)*smoothstep(.16,.50,abs(shift.y));
		received+=luminaire(home+dx+dy,fixture_at(home+dx+dy),n)*smoothstep(.27,.5,min(abs(shift.x),abs(shift.y)))*max(a.a,b.a);
	}
	// Keep actual flashlight shading, but make static ceiling light bounded by the maze.
	ALBEDO=color*transmission;
	ROUGHNESS=rough;
	SPECULAR=.26;
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(micro,0.)).xyz);
	float indirect=(.054+.157*power)*transmission;
	vec3 temperature=vec3(1.,.974,.906);
	EMISSION=color*(temperature*received*1.29*transmission+vec3(.91,.82,.59)*indirect);
	if(surface==6){
		float line=smoothstep(.58,.8,max(abs(pos.x-home.x*6.),abs(pos.z-home.y*6.)));
		ALBEDO=color*(.12+.55*power);
		EMISSION=mix(color,vec3(1.),.43)*power*(1.68-.24*line);
	}
}
