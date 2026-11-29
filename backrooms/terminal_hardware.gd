extends RefCounted
const PLASTIC=preload("res://backrooms/crt_plastic.gdshader")
const FACE=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const CENTER:=Vector3(0.,1.632,-1.77)

static func construct(owner:Node3D)->MeshInstance3D:
	var cream:=_plastic("c7b99c",.52)
	var rear:=_plastic("a5987f",.63)
	var edge:=_plastic("797165",.42)
	var inset:=_plastic("252624",.21)
	var buttons:=_plastic("ad9d83",.36)
	# The face is annular, not a solid box: the last rings create the reveal into the glass.
	_shell(owner,CENTER,[
		Vector4(1.94,1.18,.14,-.93),Vector4(2.02,1.25,.168,-.39),Vector4(2.065,1.28,.162,-.23),
		Vector4(2.069,1.283,.164,-.10)],rear)
	_shell(owner,CENTER,[
		Vector4(1.64,1.00,.16,-1.16),Vector4(1.71,1.055,.18,-1.147),Vector4(1.85,1.13,.16,-1.04),
		Vector4(1.94,1.18,.14,-.93)],rear)
	_shell(owner,CENTER,[Vector4(.016,.016,.006,-1.162),Vector4(1.64,1.00,.16,-1.162)],rear)
	_shell(owner,CENTER,[Vector4(2.069,1.283,.164,-.111),Vector4(2.072,1.286,.165,-.098),Vector4(2.070,1.283,.165,-.080)],edge)
	_shell(owner,CENTER,[
		Vector4(2.069,1.283,.165,-.082),Vector4(2.074,1.287,.165,.015),Vector4(2.055,1.270,.155,.056),
		Vector4(2.015,1.224,.137,.083),Vector4(1.964,1.171,.114,.093),Vector4(1.795,1.071,.105,.091),
		Vector4(1.750,1.031,.098,.079),Vector4(1.705,.981,.092,.032),Vector4(1.674,.947,.088,-.029)],cream)
	_shell(owner,CENTER,[Vector4(1.674,.947,.087,-.022),Vector4(1.668,.938,.085,-.035),Vector4(1.622,.905,.081,-.062)],inset)
	var screen:=_screen(owner)
	_foot(owner,cream,rear,edge)
	for i in 15:
		var x:float=(i-7)*.109
		var at:=CENTER+Vector3(x,.619,-.42)
		_box(owner,at,Vector3(.045,.012,.36),inset)
		_box(owner,at+Vector3(-.026,.009,0),Vector3(.024,.023,.36),rear)
	for side in [-1.,1.]:
		for i in 10:
			var z:float=-.39-i*.053
			_box(owner,CENTER+Vector3(side*(1.010-(i*.004)),.293,z),Vector3(.012,.204,.016),edge)
	for i in 4:
		var at:=CENTER+Vector3(.435+i*.118,-.549,.088)
		_shell(owner,at,[Vector4(.091,.041,.012,0.),Vector4(.083,.035,.012,.017)],buttons)
		_shell(owner,at,[Vector4(.083,.035,.012,.017),Vector4(.001,.001,.0003,.018)],buttons)
	_label(owner,CENTER+Vector3(-.64,-.563,.087),"FIELD TERMINAL  /  T-0317",.00108,Color("454339"))
	_label(owner,CENTER+Vector3(.63,-.601,.071),"MENU     −     +     POWER",.00061,Color("514b3c"))
	var amber:=StandardMaterial3D.new();amber.albedo_color=Color("81e5b2");amber.emission_enabled=true;amber.emission=Color("81e5b2")
	_box(owner,CENTER+Vector3(.912,-.51,.064),Vector3(.029,.015,.014),amber)
	return screen

static func _foot(owner:Node3D,cream:Material,rear:Material,seam:Material)->void:
	var base:=Vector3(0.,.986,-2.09)
	_shell(owner,base,[Vector4(1.83,.181,.043,-.52),Vector4(1.87,.187,.047,-.45),Vector4(1.87,.187,.047,.414),Vector4(1.84,.174,.038,.48)],rear)
	_shell(owner,base,[Vector4(1.84,.174,.038,.48),Vector4(1.799,.154,.030,.497),Vector4(.004,.003,.001,.497)],cream)
	_box(owner,base+Vector3(.354,.014,.501),Vector3(.61,.045,.015),seam)
	_box(owner,base+Vector3(.329,.016,.51),Vector3(.49,.013,.009),cream)
	for i in 5: _box(owner,base+Vector3(-.71+i*.066,-.009,.502),Vector3(.030,.028,.013),seam)
	_box(owner,Vector3(0,1.10,-2.17),Vector3(1.40,.071,.73),seam)

static func keyboard(owner:Node3D)->void:
	var ivory:=_plastic("d1c1a7",.42)
	var greige:=_plastic("8e8476",.32)
	var shell:=_plastic("aca18a",.58)
	var at:=Vector3(-.14,.934,-1.492)
	_shell(owner,at,[Vector4(1.735,.048,.018,-.158),Vector4(1.766,.068,.021,-.13),Vector4(1.771,.081,.021,.121),Vector4(1.716,.052,.017,.152)],shell)
	_box(owner,at+Vector3(0,.015,-.014),Vector3(1.66,.042,.275),greige)
	var legends:=["1234567890","QWERTYUIOP","ASDFGHJKL","ZXCVBNM"]
	for row in 4:
		for col in range(15 if row<3 else 12):
			if row==3 and col in [4,5,6,7,8,9]: continue
			var x:= -.76+col*.102
			var z:= -.115+row*.063
			var y:=.053-row*.007
			var k:=at+Vector3(x,y,z)
			_box(owner,k,Vector3(.087,.029,.052),greige if col in [0,13,14] else ivory)
			_box(owner,k+Vector3(0,.015,-.001),Vector3(.077,.007,.043),greige if col in [0,13,14] else ivory)
			if col>=2 and col-2<legends[row].length():
				var ink:=_label(owner,k+Vector3(0,.020,-.001),legends[row][col-2],.00034,Color("655a4d"))
				ink.rotation.x=-PI/2.
	_box(owner,at+Vector3(-.091,.036,.074),Vector3(.59,.024,.055),ivory)

static func mouse(owner:Node3D)->void:
	var mouse_case:=_plastic("c0b299",.47)
	var base:=Vector3(.985,.919,-1.501)
	var hull:=SphereMesh.new();hull.radius=.5;hull.height=1.;hull.radial_segments=24;hull.rings=10
	var frame:=MeshInstance3D.new();frame.mesh=hull;frame.position=base
	frame.scale=Vector3(.204,.115,.331);frame.material_override=mouse_case
	frame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;owner.add_child(frame)
	var graphite:=_plastic("514c41",.23)
	_box(owner,base+Vector3(0,.055,.029),Vector3(.017,.012,.081),graphite)
	for i in 8:
		var z:=base.z-.135-i*.046
		var x:=base.x-sin(float(i)*.27)*.057
		_box(owner,Vector3(x,.914,z),Vector3(.011,.011,.057),graphite)

static func _plastic(hex:String,old:float)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=PLASTIC;m.set_shader_parameter("tint",Color(hex));m.set_shader_parameter("oldness",old)
	return m

static func _label(owner:Node3D,p:Vector3,label:String,px:float,color:Color)->Label3D:
	var t:=Label3D.new();t.font=FACE;t.font_size=39;t.text=label;t.pixel_size=px
	t.outline_size=0;t.modulate=color;t.shaded=true;t.position=p;owner.add_child(t)
	return t

static func _box(owner:Node3D,p:Vector3,size:Vector3,material:Material)->void:
	var bm:=BoxMesh.new();bm.size=size;bm.material=material
	var mi:=MeshInstance3D.new();mi.mesh=bm;mi.position=p
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(mi)

static func _ring_value(data:Vector4,step:int)->Vector3:
	var quadrant:=floori(float(step)/7.)
	var angle:=float(quadrant)*PI/2.+float(step%7)*PI/12.
	var sign_x:float=1. if quadrant in [0,3] else -1.
	var sign_y:float=1. if quadrant in [0,1] else -1.
	return Vector3((data.x*.5-data.z)*sign_x+cos(angle)*data.z,(data.y*.5-data.z)*sign_y+sin(angle)*data.z,data.w)

static func _shell(owner:Node3D,p:Vector3,rings:Array,material:Material)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(rings.size()-1):
		for j in 28:
			var next:=(j+1)%28
			var a:=_ring_value(rings[r],j)
			var b:=_ring_value(rings[r],next)
			var c:=_ring_value(rings[r+1],j)
			var d:=_ring_value(rings[r+1],next)
			for v in [a,c,b,b,c,d]: st.add_vertex(v)
	st.index()
	st.generate_normals()
	var m:=MeshInstance3D.new();m.mesh=st.commit();m.position=p
	m.material_override=material;m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(m)

static func _screen(owner:Node3D)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 12:
		for x in 20:
			var a:=Vector2(x/20.,y/12.)
			var b:=a+Vector2(.05,0.)
			var c:=a+Vector2(0.,1./12.)
			var d:=a+Vector2(.05,1./12.)
			for uv in [a,b,c,b,d,c]:
				var p:Vector2=(uv-Vector2.ONE*.5)*2.
				st.set_uv(uv)
				st.add_vertex(Vector3(p.x*.853,-p.y*.509,-.007-.040*p.x*p.x-.033*p.y*p.y))
	st.index()
	st.generate_normals()
	var m:=MeshInstance3D.new();m.mesh=st.commit();m.position=CENTER
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.name="CurvedCRTGlass"
	owner.add_child(m)
	return m
