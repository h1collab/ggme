extends Control

const ART:Texture2D=preload("res://backrooms/zorix_team.jpg")
const CLIP:Shader=preload("res://backrooms/zorix_team.gdshader")
const BODY=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const CREDIT:="Made By Zorix Game Team"
const FIELD:=Color("050c1c")
const PALE:=Color("e0edff")
const POINTS:=29
const FORM_AT:=2.22
const TRANSFER_AT:=3.51
const END_AT:=4.19
const STILL_TRANSFER:=.95
const STILL_END:=1.42
var start_angle:=PackedFloat32Array()
var start_radius:=PackedFloat32Array()
var phase:=PackedFloat32Array()
var targets:=PackedVector2Array()
var colors:=PackedColorArray()
var t:=0.
var steady:=false
var scale_unit:=1.
var logo:TextureRect
var audio:AudioStreamPlayer
var played:=false

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	logo=TextureRect.new()
	logo.texture=ART
	logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shape:=ShaderMaterial.new()
	shape.shader=CLIP
	logo.material=shape
	add_child(logo)
	audio=AudioStreamPlayer.new();audio.volume_db=-15.;add_child(audio)
	resized.connect(_layout)
	hide()

func _center()->Vector2:
	return Vector2(size.x*.5,size.y*.436)

func _layout()->void:
	if logo==null: return
	scale_unit=clampf(minf(size.x/1280.,size.y/720.),.68,1.46)
	var extent:=Vector2.ONE*222.*scale_unit
	logo.position=_center()-extent*.5
	logo.size=extent
	queue_redraw()

static func _inside(uv:Vector2)->bool:
	var q:Vector2=(uv-Vector2.ONE*.5).abs()-Vector2.ONE*.218
	return q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.)<=.274

func begin(reduced:bool)->void:
	steady=reduced
	t=0.;played=false
	if not steady and targets.is_empty():
		var image:=ART.get_image()
		var rng:=RandomNumberGenerator.new()
		rng.seed=79841
		for y in POINTS:
			for x in POINTS:
				var uv:Vector2=(Vector2(x,y)+Vector2(.5,.5))/POINTS
				if not _inside(uv): continue
				targets.append(uv-Vector2.ONE*.5)
				colors.append(image.get_pixel(floori(149.5+uv.x*390.5),floori(152.5+uv.y*390.5)))
				start_angle.append(rng.randf_range(-PI,PI))
				start_radius.append(rng.randf_range(119.,385.))
				phase.append(rng.randf())
	modulate=Color.WHITE
	show()
	_layout()
	frame(0.,false)

func frame(now:float,audio_on:bool)->void:
	t=now
	var tail:=STILL_TRANSFER if steady else TRANSFER_AT
	var end:=STILL_END if steady else END_AT
	modulate.a=1.-smoothstep(tail+.08,end,t)
	logo.modulate.a=smoothstep(0.,.16,t) if steady else smoothstep(1.89,FORM_AT,t)
	if not steady and now>=1.89 and not played:
		played=true
		if audio_on:
			audio.stream=_signature()
			audio.play()
	queue_redraw()

func dismiss()->void:
	audio.stop()
	hide()

func skip_hit(screen:Vector2)->bool:
	var point:=get_global_transform_with_canvas().affine_inverse()*screen
	return _skip_rect().grow(12.).has_point(point)

func _skip_rect()->Rect2:
	return Rect2(size-Vector2(173.,81.)*scale_unit,Vector2(122.,42.)*scale_unit)

func _signature()->AudioStreamWAV:
	const RATE:=16000
	const TOTAL:=9600
	var pcm:=PackedByteArray();pcm.resize(TOTAL*2)
	for i in TOTAL:
		var x:=float(i)/RATE
		var a:=smoothstep(0.,.065,x)*pow(maxf(0.,1.-x/.60),2.65)
		var b:=smoothstep(.08,.16,x)*pow(maxf(0.,1.-x/.60),2.)
		var y:=a*(.37*sin(TAU*261.63*x)+.15*sin(TAU*392.*x))+b*.23*sin(TAU*523.25*x)
		pcm.encode_s16(i*2,int(y*27000.))
	var s:=AudioStreamWAV.new()
	s.format=AudioStreamWAV.FORMAT_16_BITS;s.mix_rate=RATE;s.data=pcm
	return s

func _draw()->void:
	if not visible or size.x<10.: return
	var mid:=_center()
	var u:=scale_unit
	draw_rect(Rect2(Vector2.ZERO,size),FIELD)
	# A very soft blue enclosure keeps the icon legible without a full-screen flash.
	for i in range(15):
		draw_circle(mid,(472.-i*23.)*u,Color(.09,.24,.47,.024))
	var tick_alpha:=0.275
	for side in [-1.,1.]:
		var anchor:=mid+Vector2(side*172.,0.)*u
		draw_line(anchor,anchor+Vector2(side*52.,0.)*u,Color(.39,.61,.86,tick_alpha),1.)
		draw_circle(anchor,2.*u,Color(.46,.69,.91,.57))
	if not steady and t<2.38:
		var intro:=smoothstep(0.,.47,t)
		var resolve:=1.-smoothstep(1.98,2.38,t)
		for j in targets.size():
			var bias:=phase[j]
			var q:=smoothstep(.31+bias*.57,1.54+bias*.66,t)
			var r:=start_radius[j]*u
			var a:=start_angle[j]+q*(.47+.35*bias)+t*.09
			var p:=mid+(Vector2.from_angle(a)*r).lerp(targets[j]*222.*u,q)
			var col:=colors[j].lerp(Color("a5d3fc"),(1.-q)*.74)
			col.a=intro*resolve*(.29+.64*q+.12*bias)
			if j%19==0:
				draw_circle(p,6.*u,Color(col.r,col.g,col.b,col.a*.14))
			draw_circle(p,(1.12+q*1.28+bias*.5)*u,col)
	var visible_credit:=smoothstep(.03,.24,t) if steady else smoothstep(2.17,2.69,t)
	var credit_size:=roundi(32.*u)
	var text_width:=BODY.get_string_size(CREDIT,HORIZONTAL_ALIGNMENT_LEFT,-1,credit_size).x
	draw_string(BODY,Vector2(mid.x-text_width*.5,mid.y+179.*u),CREDIT,HORIZONTAL_ALIGNMENT_LEFT,-1,credit_size,Color(PALE.r,PALE.g,PALE.b,visible_credit))
	var skip:=_skip_rect()
	draw_rect(skip,Color(.052,.089,.154,.80))
	draw_rect(skip,Color(.31,.48,.67,.55),false,1.)
	draw_string(BODY,skip.position+Vector2(14.,27.)*u,"SKIP   /   ESC",HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(17.*u),Color("adbed8"))
