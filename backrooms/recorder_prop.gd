extends Node3D
## Original cassette mechanism. Dimensions are local to the prop; no gameplay collision.
const TYPE=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const CENTERS:=[-.064,.064]
const PALETTE:=[
	[Color("282b2e"),.71,.07], # textured charcoal ABS
	[Color("707376"),.38,.52], # anodized deck trim
	[Color("151718"),.86,.02], # deep recesses and friction pads
	[Color("b2a78b"),.91,.0], # aged paper stock
	[Color("a11b1d"),.45,.0], # recording mark
	[Color("55332a"),.50,.26], # oxide tape pack
	[Color("bdb8a4"),.36,.67], # spool flanges and axle steel
	[Color("28242a"),.27,.27], # smoked molded door trim
	[Color("777d76"),.51,.42], # gray cassette shell
	[Color("7b7766"),.85,.13], # edge wear in the molded seam
]
const SPILL:=preload("res://backrooms/recorder_spill.gdshader")
static var cache:Dictionary={}
var reels:Array[Node3D]=[]
var lamps:Array[StandardMaterial3D]=[]
var vu:Array[MeshInstance3D]=[]
var spill:ShaderMaterial
var remaining:=0.
var phase:=0.
var spindle:=0.
var moving:=false

func _ready()->void:
	set_process(moving)

func arrange(serial:String, deck:bool=true)->void:
	# The first instance builds shared compact ArrayMeshes; all others only instance them.
	var body:=_deck_mesh() if deck else _cassette_mesh()
	_mount(self,body,not OS.has_feature("mobile"))
	if deck:
		var pocket:=Node3D.new()
		pocket.position=Vector3(-.104,.114,.023)
		pocket.scale=Vector3.ONE*1.02
		add_child(pocket)
		_mount(pocket,_cassette_mesh(),false)
		_fit_reels(pocket)
		_mark(pocket,Vector3(0,.053,-.051),serial,.00065,Color("402d27"))
		_mark(self,Vector3(.009,.127,-.139),"NOR-317   /   FIELD RECORDER",.00090,Color("ebe7d8"))
		_mark(self,Vector3(.170,.120,-.018),"VOLUME",.00064,Color("3a3024"))
		_mark(self,Vector3(.139,.120,.077),"SIGNAL LEVEL",.00069,Color("3a3024"))
		_mark(self,Vector3(.157,.117,.160),"PLAY   /   STOP",.00062,Color("d4d1bf"))
		for i in 6:
			var b:=_display(self,Vector3(.092+i*.021,.121,.110),Vector3(.015,.003,.029),Color("fea55e") if i>3 else Color("a6d198"))
			vu.append(b)
		_display(self,Vector3(.248,.120,-.140),Vector3(.019,.004,.016),Color("eb6a41"))
		var quad:=PlaneMesh.new()
		quad.size=Vector2(.48,.39)
		var sheen:=MeshInstance3D.new()
		sheen.mesh=quad
		sheen.position=Vector3(.137,.124,.025)
		sheen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spill=ShaderMaterial.new()
		spill.shader=SPILL
		sheen.material_override=spill
		add_child(sheen)
	else:
		_fit_reels(self)
		_mark(self,Vector3(0,.053,-.051),serial,.00071,Color("402d27"))
	_set_signal(false)
	set_process(false)

func play_mechanism()->void:
	remaining=14.0
	phase=0.
	moving=true
	_set_signal(true)
	set_process(true)

func _process(dt:float)->void:
	if not moving:
		set_process(false)
		return
	remaining-=dt
	phase+=dt
	spindle+=dt*lerpf(3.8,7.4,smoothstep(0.,.29,phase))
	reels[0].rotation.y=spindle
	reels[1].rotation.y=spindle*.735
	var flutter:=.77+sin(phase*8.5)*.13+sin(phase*17.8)*.06
	if spill!=null:
		spill.set_shader_parameter("spread",flutter*smoothstep(0.,.24,phase))
	if not lamps.is_empty():
		var reading:=2.5+sin(phase*8.4)*1.6+sin(phase*3.7)*1.15+sin(phase*15.0)*.85
		for i in vu.size():
			lamps[i].emission_energy_multiplier=lerpf(.08,1.3,clampf(reading-i,0.,1.))
		lamps.back().emission_energy_multiplier=flutter*2.5
	if remaining<=0.:
		moving=false
		_set_signal(false)
		set_process(false)

func _fit_reels(parent:Node3D)->void:
	for i in 2:
		var spool:=Node3D.new()
		spool.position=Vector3(CENTERS[i],.031,.011)
		spool.rotation.y=float(i)*.71
		parent.add_child(spool)
		_mount(spool,_reel_mesh(i),false)
		reels.append(spool)

func _set_signal(active:bool)->void:
	for i in lamps.size():
		lamps[i].emission_energy_multiplier=(1.55 if active else .38) if i==lamps.size()-1 else .08
	if spill!=null: spill.set_shader_parameter("spread",.12 if active else .025)

func _display(parent:Node3D,at:Vector3,size:Vector3,hue:Color)->MeshInstance3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=hue.darkened(.65)
	mat.emission_enabled=true
	mat.emission=hue
	mat.roughness=.46
	var model:=BoxMesh.new()
	model.size=size
	var lamp:=_mount(parent,model,false)
	lamp.position=at
	lamp.material_override=mat
	lamps.append(mat)
	return lamp

func _mark(parent:Node3D,at:Vector3,wording:String,scale_px:float,ink:Color)->void:
	var inkprint:=Label3D.new()
	inkprint.text=wording
	inkprint.font=TYPE
	inkprint.font_size=40
	inkprint.pixel_size=scale_px
	inkprint.modulate=ink
	inkprint.outline_size=0
	inkprint.shaded=true
	inkprint.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	inkprint.position=at
	inkprint.rotation.x=-PI/2
	parent.add_child(inkprint)

static func _mount(parent:Node3D,model:Mesh,shadow:bool)->MeshInstance3D:
	var object:=MeshInstance3D.new()
	object.mesh=model
	object.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(object)
	return object

static func _deck_mesh()->ArrayMesh:
	if cache.has("deck"): return cache["deck"]
	var kit:Dictionary={}
	_bevel(kit,0,Vector3(0,.054,0),Vector3(.589,.106,.387),.017)
	_bevel(kit,1,Vector3(0,.103,0),Vector3(.574,.025,.372),.009)
	_bevel(kit,7,Vector3(-.104,.116,.025),Vector3(.296,.006,.245),.003)
	_bevel(kit,3,Vector3(.172,.117,.047),Vector3(.202,.004,.180),.001)
	_bevel(kit,2,Vector3(.156,.120,.109),Vector3(.147,.003,.055),.001)
	_bevel(kit,3,Vector3(0,.118,-.140),Vector3(.525,.006,.055),.002)
	_bevel(kit,0,Vector3(0,.122,-.139),Vector3(.527,.005,.034),.001)
	# Paddle switches, latch, grounding screws and molded speaker grille.
	for i in 4:
		var at:=Vector3(-.047+i*.076,.111,.167)
		_bevel(kit,7,at,Vector3(.066,.017,.048),.005)
		_bevel(kit,1 if i!=1 else 4,at+Vector3(0,.011,.006),Vector3(.056,.012,.029),.002)
	for i in 13:
		for j in 3:
			var y:=.036+j*.015
			_bevel(kit,2,Vector3(-.220+i*.021,y,.194),Vector3(.010,.004,.0025),.0004)
	for x in [-.250,.252]:
		for z in [-.168,.155]:
			_screw(kit,Vector3(x,.116,z),.007)
	_bevel(kit,2,Vector3(.280,.063,-.064),Vector3(.017,.037,.057),.005)
	_annulus(kit,1,Vector3(.288,.066,-.064),.008,.013,.008,20)
	_disc(kit,2,Vector3(.172,.120,.015),.037,.008,24)
	_disc(kit,1,Vector3(.172,.125,.015),.031,.019,32)
	_disc(kit,0,Vector3(.172,.137,.015),.024,.005,24)
	for i in 22:
		var a:=TAU*float(i)/22.
		_bevel(kit,2,Vector3(.172+cos(a)*.030,.129,.015+sin(a)*.030),Vector3(.003,.009,.003),.0005)
	_bevel(kit,3,Vector3(.178,.141,.002),Vector3(.003,.002,.015),.0004)
	return _finish("deck",kit)

static func _cassette_mesh()->ArrayMesh:
	if cache.has("cassette"): return cache["cassette"]
	var kit:Dictionary={}
	_bevel(kit,0,Vector3(0,.010,0),Vector3(.246,.020,.181),.005)
	_bevel(kit,9,Vector3(0,.020,0),Vector3(.245,.004,.180),.001)
	# An actual aperture: cover surrounds a recessed tape runway instead of painting reels on.
	_bevel(kit,8,Vector3(0,.031,-.060),Vector3(.243,.020,.058),.004)
	_bevel(kit,8,Vector3(0,.031,.061),Vector3(.243,.020,.052),.004)
	_bevel(kit,8,Vector3(-.107,.032,.009),Vector3(.031,.020,.094),.004)
	_bevel(kit,8,Vector3(.107,.032,.009),Vector3(.031,.020,.094),.004)
	_bevel(kit,2,Vector3(0,.024,.011),Vector3(.185,.006,.068),.002)
	_bevel(kit,7,Vector3(0,.031,.011),Vector3(.062,.009,.061),.001)
	_bevel(kit,5,Vector3(0,.028,.044),Vector3(.171,.005,.006),.001)
	_bevel(kit,3,Vector3(0,.045,-.054),Vector3(.197,.009,.042),.002)
	_bevel(kit,4,Vector3(0,.050,-.069),Vector3(.194,.001,.008),.0003)
	_bevel(kit,7,Vector3(0,.034,.081),Vector3(.156,.025,.025),.004)
	for x in [-.051,0.,.051]:
		_bevel(kit,2,Vector3(x,.039,.094),Vector3(.026,.011,.006),.001)
	for x in [-.101,.102]:
		for z in [-.072,.072]:
			_screw(kit,Vector3(x,.043,z),.0048)
	# Tiny label rules and molded anti-slip grooves.
	for i in 5:
		_bevel(kit,9,Vector3(.042+i*.008,.047,.068),Vector3(.003,.002,.011),.0003)
	for i in 8:
		_bevel(kit,3,Vector3(-.043+i*.012,.036,.005),Vector3(.003,.001,.006 if i%4==0 else .003),.0003)
	return _finish("cassette",kit)

static func _reel_mesh(index:int)->ArrayMesh:
	var key:="reel%d"%index
	if cache.has(key): return cache[key]
	var kit:Dictionary={}
	var r:=.025 if index==0 else .019
	_disc(kit,5,Vector3(0,.000,0),r,.014,28)
	_annulus(kit,1,Vector3(0,.008,0),r-.004,r+.001,.003,28)
	_annulus(kit,6,Vector3(0,.010,0),.0057,.011,.0036,24)
	for i in 6:
		var a:=TAU*float(i)/6.
		var q:=Vector3(cos(a),0,sin(a))
		var v:=Vector3(-q.z,0,q.x)
		var origin:=Vector3(0,.010,0)
		var p0:=origin+q*.008+v*.0018
		var p1:=origin+q*(r-.002)+v*.0014
		var p2:=origin+q*(r-.002)-v*.0014
		var p3:=origin+q*.008-v*.0018
		_quad(kit,6,p0,p1,p2,p3,Vector3.UP)
		_disc(kit,2,origin+q*.0075,.0013,.001,8)
	var notch:=Vector3(0,.012,-r+.004)
	_bevel(kit,3,notch,Vector3(.003,.001,.007),.0004)
	return _finish(key,kit)

static func _screw(kit:Dictionary,p:Vector3,r:float)->void:
	_disc(kit,1,p,r,.002,14)
	var slot:=p+Vector3(0,.0014,0)
	_bevel(kit,2,slot,Vector3(r*1.15,.0006,r*.23),.0002)
	_bevel(kit,2,slot,Vector3(r*.23,.0006,r*1.15),.0002)

static func _store(kit:Dictionary,id:int,p:Vector3,n:Vector3)->void:
	if not kit.has(id):
		kit[id]=[[],[]]
	kit[id][0].append(p)
	kit[id][1].append(n)

static func _tri(kit:Dictionary,id:int,a:Vector3,b:Vector3,c:Vector3,n:Vector3)->void:
	# Godot surfaces use clockwise winding viewed from the visible face.
	if (b-a).cross(c-a).dot(n)>0.:
		_store(kit,id,a,n);_store(kit,id,c,n);_store(kit,id,b,n)
	else:
		_store(kit,id,a,n);_store(kit,id,b,n);_store(kit,id,c,n)

static func _quad(kit:Dictionary,id:int,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3)->void:
	_tri(kit,id,a,b,c,n)
	_tri(kit,id,a,c,d,n)

static func _round(w:float,d:float,r:float,y:float)->PackedVector3Array:
	var points:=PackedVector3Array()
	for quadrant in 4:
		var middle:=float(quadrant)*PI/2.+PI/4.
		var cx:=signf(cos(middle))*(w-r);var cz:=signf(sin(middle))*(d-r)
		for j in 4:
			var a:=(float(quadrant)+float(j)/3.)*PI/2.
			points.append(Vector3(cx+cos(a)*r,y,cz+sin(a)*r))
	return points

static func _bevel(kit:Dictionary,id:int,p:Vector3,size:Vector3,bevel:float)->void:
	var w:=size.x*.5;var d:=size.z*.5;var h:=size.y*.5
	var e:=minf(bevel,minf(w,minf(d,h))*.93)
	var b:=_round(w-e,d-e,maxf(e*.35,.00005),-h)
	var a:=_round(w,d,e,-h+e)
	var c:=_round(w,d,e,h-e)
	var top:=_round(w-e,d-e,maxf(e*.35,.00005),h)
	for i in b.size():
		var j:=(i+1)%b.size()
		var side:=Vector3((a[i]+a[j]).x/size.x,0,(a[i]+a[j]).z/size.z).normalized()
		var mid:=(a[i]+a[j])*.5
		var tangent:=a[j]-a[i]
		if tangent.length_squared()>.000000001:
			var actual:=Vector3(tangent.z,0,-tangent.x).normalized()
			side=actual if actual.dot(mid)>0 else -actual
		_quad(kit,id,p+b[i],p+b[j],p+a[j],p+a[i],(side-Vector3.UP).normalized())
		_quad(kit,id,p+a[i],p+a[j],p+c[j],p+c[i],side)
		_quad(kit,id,p+c[i],p+c[j],p+top[j],p+top[i],(side+Vector3.UP).normalized())
		_tri(kit,id,p+Vector3(0,h,0),p+top[i],p+top[j],Vector3.UP)
		_tri(kit,id,p+Vector3(0,-h,0),p+b[i],p+b[j],Vector3.DOWN)

static func _disc(kit:Dictionary,id:int,p:Vector3,r:float,h:float,segments:int)->void:
	_annulus(kit,id,p,0.,r,h,segments)

static func _annulus(kit:Dictionary,id:int,p:Vector3,inner:float,r:float,h:float,segments:int)->void:
	for i in segments:
		var a:=float(i)*TAU/float(segments);var b:=float(i+1)*TAU/float(segments)
		var u:=Vector3(cos(a),0,sin(a));var v:=Vector3(cos(b),0,sin(b))
		var top:=p+Vector3.UP*h*.5;var bot:=p-Vector3.UP*h*.5
		if inner>.00001:
			_quad(kit,id,top+u*inner,top+v*inner,top+v*r,top+u*r,Vector3.UP)
			_quad(kit,id,bot+u*inner,bot+v*inner,bot+v*r,bot+u*r,Vector3.DOWN)
			_quad(kit,id,bot+u*inner,bot+v*inner,top+v*inner,top+u*inner,-(u+v).normalized())
		else:
			_tri(kit,id,top,top+u*r,top+v*r,Vector3.UP)
			_tri(kit,id,bot,bot+u*r,bot+v*r,Vector3.DOWN)
		_quad(kit,id,bot+u*r,bot+v*r,top+v*r,top+u*r,(u+v).normalized())

static func _finish(id:String,kit:Dictionary)->ArrayMesh:
	var ret:=ArrayMesh.new()
	for part: int in kit:
		var xyz:=PackedVector3Array(kit[part][0])
		var normals:=PackedVector3Array(kit[part][1])
		var shape:Array=[]
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX]=xyz
		shape[Mesh.ARRAY_NORMAL]=normals
		ret.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,shape)
		var finish:=StandardMaterial3D.new()
		finish.albedo_color=PALETTE[part][0]
		finish.roughness=PALETTE[part][1]
		finish.metallic=PALETTE[part][2]
		ret.surface_set_material(ret.get_surface_count()-1,finish)
	cache[id]=ret
	return ret
