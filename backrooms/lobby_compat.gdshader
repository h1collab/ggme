shader_type spatial;
render_mode specular_disabled;
uniform vec3 tint:source_color=vec3(.7,.65,.4);
uniform int surface=0;
uniform bool use_wall_scan=false;
uniform sampler2D wall_scan:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D lobby_fixtures:filter_nearest,repeat_disable;
uniform float breaker_clock=-1.;
varying vec3 pos;
varying vec3 normal_world;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 axis=abs(normal_world);
	vec2 uv=axis.y>.5?pos.xz:(axis.x>.5?pos.zy:pos.xy);
	float aa=clamp(length(fwidth(uv)),.002,.077);
	vec3 color=tint;
	if(surface==0){
		vec2 tile=uv/vec2(.255,.172);
		tile.x+=mod(floor(tile.y),2.)*.5;
		vec2 center=abs(fract(tile)-.5);
		float ink=1.-smoothstep(.037,.037+aa*.6,abs(center.x*.67+center.y-.23));
		color*=.96-.12*ink+.10*smoothstep(.06,.62,pos.y);
		if(use_wall_scan){
			float cloth=texture(wall_scan,uv*2.).g;
			color*=.73+.46*cloth;
		}
	}else if(surface==1){
		float tuft=(sin(uv.x*173.)*sin(uv.y*184.))*(1.-smoothstep(.008,.033,aa));
		color*=.94+tuft*.095+.045*sin(uv.x*.93+sin(uv.y));
	}else if(surface==2){
		vec2 frame=fract(uv/.6);frame=min(frame,1.-frame);
		color*=.99-.33*(1.-smoothstep(.007,.007+aa,min(frame.x,frame.y)));
	}
	vec2 origin=round((pos.xz+normal_world.xz*.16)/6.);
	vec2 lookup=clamp(origin,vec2(0.),vec2(14.,10.));
	vec4 fixtures=texture(lobby_fixtures,(lookup+.5)/vec2(15.,11.));
	float band=round(fixtures.b*4.);
	float power=1.-smoothstep(.11+band*.46,.45+band*.46,breaker_clock);
	vec3 emitter=vec3(origin.x*6.,2.84,origin.y*6.)-pos;
	float light=fixtures.r*power*(.21+2.40/(2.+dot(emitter,emitter)));
	ALBEDO=color;
	ROUGHNESS=.91;
	EMISSION=color*(light*.72+(.012+.045*power));
	if(surface==6){
		ALBEDO=color*(.13+.77*power);
		EMISSION=color*power*1.21;
	}
}
