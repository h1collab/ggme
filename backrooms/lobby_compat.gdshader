shader_type spatial;
render_mode specular_disabled;
uniform vec3 tint:source_color=vec3(.7,.65,.4);
uniform int surface=0;
uniform bool use_wall_scan=false;
uniform sampler2D wall_scan:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lobby_fixtures:filter_nearest,repeat_disable;
uniform float breaker_clock=-1.;
varying vec3 pos;
varying vec3 normal_world;

float grain_hash(vec2 p){
	vec3 q=fract(vec3(p.x,p.y,p.x)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float carpet_noise(vec2 p){
	vec2 base=floor(p),t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(grain_hash(base),grain_hash(base+vec2(1.,0.)),t.x),
		mix(grain_hash(base+vec2(0.,1.)),grain_hash(base+vec2(1.,1.)),t.x),t.y);
}

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	vec3 axis=abs(normal_world);
	vec2 uv=axis.y>.5?pos.xz:(axis.x>.5?pos.zy:pos.xy);
	float footprint=length(fwidth(uv));
	float aa=clamp(footprint,.002,.077);
	vec3 color=tint;
	if(surface==0){
		// Keep the original wallpaper repeat, softened into the scanned weave.
		vec2 tile=uv/vec2(.255,.172);
		tile.x+=mod(floor(tile.y),2.)*.5;
		vec2 center=abs(fract(tile)-.5);
		float ink=1.-smoothstep(.024,.047+aa*.48,abs(center.x*.67+center.y-.23));
		ink*=1.-smoothstep(.035,.13,footprint);
		float roll=floor((uv.x+.08)/.54);
		float edge=abs(fract((uv.x+.08)/.54)-.5)*.54;
		float seam=(1.-smoothstep(.0017,.0048+aa*.5,edge))*(1.-smoothstep(.018,.12,footprint));
		float age=.5+.5*sin(uv.x*.81+sin(uv.x*2.07)*.85+uv.y*.66);
		float damp=(1.-smoothstep(.04,.34+age*.46,pos.y))*(.22+age*.35);
		color*=.99+.017*sin(roll*9.39)-.086*ink-.077*seam;
		color=mix(color,color*vec3(.64,.58,.45),damp);
		if(use_wall_scan){
			float cloth=texture(wall_scan,vec2(uv.x,-uv.y)*2.+vec2(.07,.34)).g;
			color*=.78+.49*cloth;
		}
	}else if(surface==1){
		vec2 threads=mat2(vec2(.91,.42),vec2(-.42,.91))*uv;
		float web=use_wall_scan?texture(wall_scan,threads*1.37+vec2(.28,.59)).g:.46;
		float nap=carpet_noise(threads*vec2(17.,24.))-.5;
		float wear=carpet_noise(threads*vec2(.86,.61)+vec2(17.,9.));
		color*=.72+.50*web+.16*wear+nap*.15*(1.-smoothstep(.025,.085,footprint));
		color=mix(color,color*vec3(.89,.85,.72),.24*(1.-wear));
	}else if(surface==2){
		vec2 grid=uv/.6;
		vec2 tile=min(fract(grid),1.-fract(grid))*.6;
		float seam=1.-smoothstep(.005,.015+aa*.48,min(tile.x,tile.y));
		float tone=.5+.5*sin(dot(floor(grid),vec2(2.19,1.37)));
		color*=.91+.085*tone-.26*seam;
	}else if(surface==5){
		float scuff=smoothstep(.42,.92,.5+.5*sin(uv.x*2.69+sin(uv.x*.58)));
		color*=.87+scuff*.19;
	}
	// Existing fixture map: one lookup, finite tube length, no extra lights or shadows.
	vec2 origin=round((pos.xz+normal_world.xz*.16)/6.);
	vec2 lookup=clamp(origin,vec2(0.),vec2(14.,10.));
	vec4 fixtures=texture(lobby_fixtures,(lookup+.5)/vec2(15.,11.));
	float band=round(fixtures.b*4.);
	float power=1.-smoothstep(.11+band*.46,.45+band*.46,breaker_clock);
	vec2 lamp_axis=fixtures.g>.5?vec2(0.,1.):vec2(1.,0.);
	vec2 offset=pos.xz-origin*6.;
	vec2 emitter=origin*6.+clamp(dot(offset,lamp_axis),-.67,.67)*lamp_axis;
	vec3 beam=vec3(emitter.x-pos.x,2.84-pos.y,emitter.y-pos.z);
	float distance2=dot(beam,beam);
	float incidence=max(0.,dot(normal_world,beam))*inversesqrt(max(.002,distance2));
	float direct=(.39+.61*clamp(incidence,0.,1.))*3.25/(2.+distance2);
	float fill=.25/(1.+dot(offset,offset)*.071);
	float light=fixtures.r*power*(direct+fill);
	ALBEDO=color;
	ROUGHNESS=surface==1?.98:.91;
	EMISSION=color*(light*.78+.013+.044*power);
	if(surface==6){
		ALBEDO=color*(.13+.77*power);
		EMISSION=color*power*(1.04+.12*fixtures.r);
	}
}
