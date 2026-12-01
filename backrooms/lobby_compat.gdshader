shader_type spatial;
render_mode specular_disabled;
#include "res://backrooms/lobby/carpet.gdshaderinc"
uniform vec3 tint:source_color=vec3(.7,.65,.4);
uniform int surface=0;
uniform bool use_wall_scan=false;
uniform sampler2D wall_scan:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lobby_fixtures:filter_nearest,repeat_disable;
uniform float breaker_clock=-1.;
varying vec3 pos;
varying vec3 normal_world;

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

vec4 lamp_at(vec2 cell){
	return texture(lobby_fixtures,(cell+.5)/vec2(15.,11.));
}

float soft_tube(vec2 cell,vec4 fixtures){
	float band=round(fixtures.b*4.);
	float power=1.-smoothstep(.11+band*.46,.45+band*.46,breaker_clock);
	vec2 axis=fixtures.g>.5?vec2(0.,1.):vec2(1.,0.);
	vec2 offset=pos.xz-cell*6.;
	vec2 emitter=cell*6.+clamp(dot(offset,axis),-.67,.67)*axis;
	vec3 beam=vec3(emitter.x-pos.x,2.84-pos.y,emitter.y-pos.z);
	float d2=dot(beam,beam);
	float incidence=max(0.,dot(normal_world,beam))*inversesqrt(max(.002,d2));
	float direct=(.35+.65*incidence)*3.25/(2.+d2);
	float fill=.24/(1.+dot(offset,offset)*.10);
	return fixtures.r*power*(direct+fill);
}

void fragment(){
	vec3 axis=abs(normal_world);
	vec2 uv=axis.y>.5?pos.xz:(axis.x>.5?pos.zy:pos.xy);
	float footprint=length(fwidth(uv));
	float aa=clamp(footprint,.002,.077);
	vec3 color=tint;
	if(surface==0){
		float ink=lobby_brocade(uv,footprint);
		float roll=floor((uv.x+.08)/.54);
		float edge=abs(fract((uv.x+.08)/.54)-.5)*.54;
		float seam=(1.-smoothstep(.0017,.0048+aa*.5,edge))*(1.-smoothstep(.018,.12,footprint));
		float age=.5+.5*sin(uv.x*.81+sin(uv.x*2.07)*.85+uv.y*.66);
		float damp=(1.-smoothstep(.04,.34+age*.46,pos.y))*(.22+age*.35);
		color*=.99+.017*sin(roll*9.39)-.100*ink-.043*seam;
		color=mix(color,color*vec3(.64,.58,.45),damp);
		if(use_wall_scan){
			float cloth=texture(wall_scan,vec2(uv.x,-uv.y)*2.+vec2(.07,.34)).g;
			color*=.78+.49*cloth;
		}
	}else if(surface==1){
		float compressed;
		color=lobby_carpet(uv,tint,compressed);
	}else if(surface==2){
		vec2 grid=uv/.6;
		vec2 tile=min(fract(grid),1.-fract(grid))*.6;
		float seam=1.-smoothstep(.005,.015+aa*.48,min(tile.x,tile.y));
		float tone=.5+.5*sin(dot(floor(grid),vec2(2.19,1.37)));
		color*=.91+.065*tone+.10*seam;
	}else if(surface==5){
		float scuff=smoothstep(.42,.92,.5+.5*sin(uv.x*2.69+sin(uv.x*.58)));
		color*=.87+scuff*.19;
	}
	// Crossfade finite light pools at seams without dynamic shadow maps.
	vec2 projected=(pos.xz+normal_world.xz*.16)/6.;
	vec2 cell=round(projected);
	vec2 diff=projected-cell;
	vec2 dx=vec2(sign(diff.x),0.);
	vec2 dz=vec2(0.,sign(diff.y));
	vec4 fixtures=lamp_at(cell);
	float band=round(fixtures.b*4.);
	float power=1.-smoothstep(.11+band*.46,.45+band*.46,breaker_clock);
	float light=soft_tube(cell,fixtures);
	if(surface!=6){
		vec4 east=lamp_at(cell+dx);
		vec4 north=lamp_at(cell+dz);
		light+=soft_tube(cell+dx,east)*smoothstep(.18,.5,abs(diff.x));
		light+=soft_tube(cell+dz,north)*smoothstep(.18,.5,abs(diff.y));
		light+=soft_tube(cell+dx+dz,lamp_at(cell+dx+dz))*smoothstep(.28,.50,min(abs(diff.x),abs(diff.y)))*max(east.a,north.a);
	}
	ALBEDO=color;
	ROUGHNESS=surface==1?.98:.91;
	EMISSION=color*(light*.78+.013+.044*power);
	if(surface==6){
		ALBEDO=color*(.13+.77*power);
		EMISSION=color*power*(1.04+.12*fixtures.r);
	}
}
