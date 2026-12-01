// Original packed material: red = short-loop nap, green = moisture breakup,
// blue = dye. No baked illumination or borrowed wallpaper texture.
uniform sampler2D carpet_data: filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D carpet_edges: filter_linear, repeat_disable;
uniform vec4 carpet_bounds = vec4(-3.,-3.,90.,66.);

vec3 lobby_carpet(vec2 at, vec3 tint_color, out float compressed) {
	vec2 fine = mat2(vec2(.984,.178),vec2(-.178,.984))*at;
	vec2 coarse = mat2(vec2(.752,-.659),vec2(.659,.752))*at;
	vec3 yarn = texture(carpet_data,fine*1.67).rgb;
	vec3 wear = texture(carpet_data,coarse*.129+vec2(.37,.19)).rgb;
	float traffic = smoothstep(.44,.67,wear.b);
	float water = smoothstep(.49,.81,wear.g + (wear.r-.58)*.51);
	float contact = texture(carpet_edges,(at-carpet_bounds.xy)/carpet_bounds.zw).r;
	compressed = clamp(traffic*.50 + water*.43,0.,1.);
	float pile = (yarn.r-.59)*mix(.94,.54,compressed);
	vec3 carpet = tint_color*(1.015 + pile + (yarn.b-.5)*.25 + .11*traffic);
	carpet *= mix(vec3(1.),vec3(.69,.66,.57),water*.37);
	carpet *= mix(vec3(1.),vec3(.50,.45,.37),contact*.66);
	return carpet;
}


// Small vertical sprigs in the paper, faded rather than outlined.
float lobby_brocade(vec2 at,float aa) {
	vec2 grid=at/vec2(.117,.228);
	grid.y+=mod(floor(grid.x),2.)*.5;
	vec2 leaf=fract(grid)-.5;
	float stem=1.-smoothstep(.014,.029+aa*3.4,abs(leaf.x+.06*sin(leaf.y*5.)));
	stem*=(1.-smoothstep(.19,.5,abs(leaf.y)));
	vec2 tip=vec2(abs(leaf.x),leaf.y);
	tip.y+=sign(leaf.x)*.18-tip.x*.92;
	float sprig=1.-smoothstep(.76,1.+aa*3.8,length((tip-vec2(.15,.01))*vec2(8.7,23.)));
	return max(stem*.58,sprig)*(1.-smoothstep(.017,.080,aa));
}
