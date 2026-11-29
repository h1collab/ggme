extends Node3D
const FINISH=preload("res://backrooms/chest_material.gdshader")
const TIMING:=[.86,1.16,1.30]
const STAGES:=[0.20,0.42,.64]
const WOOD := 0
const STEEL := 1
const BRASS := 2
const WALNUT := 3
const FELT := 4
static var bevel_meshes: Dictionary = {}
var lid: Node3D
var latch: Node3D
var rig: Node3D
var treasure: Node3D
var bloom: OmniLight3D
var motes: Array[MeshInstance3D]=[]
var display_tier:=0
var open_fraction:=0.
var opening:=false
var emptied:=false
var height: float
var depth: float
var glow: Color
var lid_angle:=0.
var phase:=0
var serial:=0
var reduce_fx:=false

func setup(tier: int,index: int,spec: Dictionary,title_font: Font,loot_name: String) -> void:
	display_tier=tier
	serial=index+1
	glow=Color(spec.glow)
	var dim: Vector3=spec.size
	var w:=dim.x
	height=dim.y
	depth=dim.z
	rig=Node3D.new();add_child(rig)
	var dark:=_material("313334",STEEL)
	var felt:=_material("2c2d25" if tier==0 else ("162227" if tier==1 else "432728"),FELT)
	var bronze:=_material("a7844b",BRASS)
	var painted:=_material("52605b",STEEL)
	var mat_wood:=_material("797a53",WOOD)
	var walnut:=_material("785139",WALNUT)
	var base:=mat_wood if tier==0 else (painted if tier==1 else walnut)
	if tier==1: _steel(w,height,depth,painted,dark,bronze,felt,title_font)
	else: _top_open(w,height,depth,base,dark,bronze,felt,title_font,tier==2)
	treasure=Node3D.new();rig.add_child(treasure)
	_make_loot(loot_name,bronze,dark)
	treasure.hide()
	bloom=OmniLight3D.new();bloom.light_color=glow;bloom.omni_range=2.08
	bloom.position=Vector3(0,height*.75,.08);bloom.light_energy=0.;bloom.shadow_enabled=false
	rig.add_child(bloom);bloom.hide()
	var dust:=StandardMaterial3D.new();dust.albedo_color=glow
	dust.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var grain:=SphereMesh.new();grain.radius=.008;grain.height=.016;grain.radial_segments=5;grain.rings=3;grain.material=dust
	for i in (8 if tier==2 else (5 if tier==1 else 3)):
		var d:=MeshInstance3D.new();d.mesh=grain;rig.add_child(d);motes.append(d);d.hide()

func _top_open(w: float,h: float,d: float,face: Material,iron: Material,brass: Material,felt: Material,font: Font,antique: bool) -> void:
	var trim:=brass if antique else iron
	_box(rig,Vector3(0,.09,0),Vector3(w,.13,d),face,.026)
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			_box(rig,Vector3(x*w*.39,.041,z*d*.36),Vector3(.15,.072,.13),trim,.017)
		_box(rig,Vector3(x*(w-.065)*.5,h*.53,0),Vector3(.066,h*.83,d-.011),face,.021)
		for z in [-1.,1.]:
			var rail:=_box(rig,Vector3(x*(w*.5-.058),h*.48,z*(d*.5+.005)),Vector3(.10,h*.72,.027),trim,.009)
			if antique: rail.rotation.z=x*.045
			for dy in [-1.,1.]:
				_pin(rig,Vector3(x*(w*.5-.058),h*.48+dy*h*.25,z*(d*.5+.022)),.011,brass if antique else iron,Vector3(PI/2.,0,0))
	for z in [-1.,1.]:
		for k in (4 if not antique else 2):
			var slices:=4 if not antique else 2
			var step: float=h*.76/slices
			_box(rig,Vector3(0,h*.14+(k+.5)*step,z*(d-.065)*.5),Vector3(w-.088,step-.006,.064),face,.006)
	_box(rig,Vector3(0,.143,0),Vector3(w-.17,.026,d-.14),felt,.006)
	lid=Node3D.new();rig.add_child(lid);lid.position=Vector3(0,h,-d*.5)
	if antique:
		_box(lid,Vector3(0,.014,d*.5),Vector3(w,.034,d),face,.012)
		_barrel(lid,w,d,.155,face)
		for side in [-1.,1.]:
			for step in 9:
				var a0:=PI*float(step)/9.
				var a1:=PI*float(step+1)/9.
				var yz0:=Vector2(-cos(a0)*d*.48+d*.50,sin(a0)*.158)
				var yz1:=Vector2(-cos(a1)*d*.48+d*.50,sin(a1)*.158)
				var delta:=yz1-yz0
				var beam:=_box(lid,Vector3(side*w*.38,(yz0.y+yz1.y)*.5+.018,(yz0.x+yz1.x)*.5),Vector3(.068,.019,delta.length()+.007),brass,.004)
				beam.rotation.x=-atan2(delta.y,delta.x)
	else:
		for k in 4:
			_box(lid,Vector3(0,.03,d*(float(k)+.5)/4.),Vector3(w+.013,.073,d*.25-.006),face,.012)
		for rail in [-.34,.34]:
			_box(lid,Vector3(w*rail,.074,d*.5),Vector3(.093,.033,d-.006),iron,.009)
		_plate(lid,Vector3(0,.071,d*.52),.27,.10,font,"PROPERTY / %02d"%serial,brass,true)
	for x in [-.29,.29]: _pin(rig,Vector3(w*x,h-.01,-d*.5-.022),.024,iron,Vector3(0,0,PI/2.),.095)
	latch=Node3D.new();rig.add_child(latch);latch.position=Vector3(0,h-.12,d*.5+.027)
	_box(latch,Vector3(0,-.014,0),Vector3(.19,.157,.035),trim,.017)
	_box(latch,Vector3(0,.018,.027),Vector3(.148,.027,.035),brass,.007)
	_pin(latch,Vector3(0,-.04,.026),.022,brass,Vector3(PI/2.,0,0))
	_pin(latch,Vector3(0,-.045,.034),.008,iron,Vector3(PI/2.,0,0))
	if antique:
		var strap:=_box(rig,Vector3(.22,.35,d*.5+.006),Vector3(.045,.31,.022),brass,.004)
		strap.rotation.z=.04

func _steel(w: float,h: float,d: float,paint: Material,iron: Material,brass: Material,felt: Material,font: Font) -> void:
	for y in [.067,h-.043]:
		_box(rig,Vector3(0,y,0),Vector3(w,.105,d),paint,.026)
	for side in [-1.,1.]:
		_box(rig,Vector3(side*(w-.116)*.5,h*.52,0),Vector3(.113,h-.11,d-.018),paint,.023)
		_box(rig,Vector3(side*(w-.17)*.5,h*.51,d*.5+.006),Vector3(.028,h-.19,.025),iron,.005)
	_box(rig,Vector3(0,h*.50,-d*.5+.044),Vector3(w-.16,h-.13,.084),paint,.019)
	_box(rig,Vector3(0,h*.31,.006),Vector3(w-.26,.056,d-.20),felt,.006)
	lid=Node3D.new();rig.add_child(lid);lid.position=Vector3(-w*.45,0,d*.5+.012)
	_box(lid,Vector3(w*.45,h*.52,0),Vector3(w*.87,h*.78,.104),iron,.028)
	_box(lid,Vector3(w*.45,h*.52,.061),Vector3(w*.77,h*.68,.034),paint,.021)
	_box(lid,Vector3(w*.45,h*.52,-.059),Vector3(w*.69,h*.65,.032),felt,.011)
	for y in [.21,.52]:
		_pin(rig,Vector3(-w*.444,y,d*.5+.070),.037,iron,Vector3.ZERO,.095)
		_pin(rig,Vector3(-w*.444,y+.055,d*.5+.070),.023,brass,Vector3.ZERO,.035)
	latch=Node3D.new();lid.add_child(latch);latch.position=Vector3(w*.57,h*.54,.113)
	_pin(latch,Vector3.ZERO,.104,iron,Vector3(PI/2.,0,0),.04)
	_pin(latch,Vector3(0,0,.021),.083,brass,Vector3(PI/2.,0,0),.02)
	_pin(latch,Vector3(0,0,.038),.038,iron,Vector3(PI/2.,0,0),.04)
	for i in 12:
		var p:=Vector3(cos(TAU*i/12.)*.065,sin(TAU*i/12.)*.065,.033)
		_pin(latch,p,.0045,iron,Vector3(PI/2.,0,0),.005)
	_box(latch,Vector3(0,.076,.057),Vector3(.032,.19,.032),iron,.010).rotation.z=-.21
	_plate(lid,Vector3(w*.40,h*.698,.085),.23,.058,font,"SERVICE %02d"%serial,brass,false)

func _make_loot(name: String,brass: Material,iron: Material) -> void:
	var pale:=_material("99aa9f",STEEL)
	match name:
		"BLACK BOX":
			_box(treasure,Vector3.ZERO,Vector3(.30,.15,.21),iron,.023)
			_box(treasure,Vector3(0,.083,0),Vector3(.22,.022,.11),brass,.006)
			for k in 4: _box(treasure,Vector3(-.096+k*.055,-.008,.11),Vector3(.022,.079,.016),pale,.004)
		"SIGNAL CRYSTAL":
			var moss:=_material("77beb2",BRASS)
			var r:=PrismMesh.new();r.size=Vector3(.225,.37,.19);r.material=moss
			var m:=MeshInstance3D.new();m.mesh=r;treasure.add_child(m)
			_pin(treasure,Vector3(0,-.09,0),.122,brass,Vector3.ZERO,.073)
		"SILVER REEL","AMBER WATCH":
			var mat:=brass if name=="AMBER WATCH" else pale
			_pin(treasure,Vector3.ZERO,.143,mat,Vector3(1.24,0,0),.048)
			_pin(treasure,Vector3(0,-.011,.027),.095,iron,Vector3(1.24,0,0),.016)
			for i in 6: _pin(treasure,Vector3(cos(i*TAU/6.)*.073,sin(i*TAU/6.)*.062,.055),.018,mat,Vector3(1.24,0,0),.01)
		"BRASS KEY":
			_pin(treasure,Vector3(-.082,0,0),.063,brass,Vector3.ZERO,.025)
			_box(treasure,Vector3(.045,0,0),Vector3(.203,.022,.028),brass,.006)
			for k in 2: _box(treasure,Vector3(.09+k*.037,0,.025),Vector3(.017,.025,.064),brass,.003)
		_:
			_box(treasure,Vector3.ZERO,Vector3(.232,.078,.142),pale,.016)
			_box(treasure,Vector3(0,.041,.009),Vector3(.151,.015,.081),brass,.005)
			for k in 4: _pin(treasure,Vector3(-.086+k*.059,.05,-.044),.011,iron,Vector3.ZERO,.012)
	treasure.rotation_degrees=Vector3(-16.,23.+serial*19.,9.)

func _material(hex: String,kind: int) -> ShaderMaterial:
	var m:=ShaderMaterial.new();m.shader=FINISH
	m.set_shader_parameter("tint",Color(hex));m.set_shader_parameter("finish",kind)
	m.set_shader_parameter("variant",float(serial*7+kind))
	return m

func _plate(parent: Node3D,p: Vector3,w: float,d: float,font: Font,words: String,mat: Material,flat: bool) -> void:
	_box(parent,p,Vector3(w,.012,d) if flat else Vector3(w,d,.012),mat,.004)
	var mark:=Label3D.new();mark.font=font;mark.font_size=32;mark.pixel_size=.00175
	mark.text=words;mark.modulate=Color("22241c");mark.outline_size=0
	if flat: mark.rotation.x=-PI/2.
	mark.position=p+(Vector3(0,.007,0) if flat else Vector3(0,0,.009))
	parent.add_child(mark)

func _pin(parent: Node3D,p: Vector3,r: float,mat: Material,rot: Vector3,h: float=.025) -> void:
	var shape:=CylinderMesh.new();shape.top_radius=r*.91;shape.bottom_radius=r;shape.height=h
	shape.radial_segments=10;shape.rings=1;shape.material=mat
	var m:=MeshInstance3D.new();m.mesh=shape;m.position=p;m.rotation=rot;parent.add_child(m)

func _box(parent: Node3D,p: Vector3,d: Vector3,mat: Material,r: float) -> MeshInstance3D:
	var key:=[d,r]
	if not bevel_meshes.has(key): bevel_meshes[key]=_rounded(d,minf(r,minf(d.x,minf(d.y,d.z))*.48))
	var part:=MeshInstance3D.new();part.mesh=bevel_meshes[key];part.material_override=mat
	part.position=p;parent.add_child(part)
	return part

func _rounded(d: Vector3,r: float) -> ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner:=d*.5-Vector3.ONE*r
	var base:=0
	for sign_value in [-1.,1.]:
		for i in 3:
			var points: Array[Vector3]=[]
			var normals: Array[Vector3]=[]
			var u:=(i+1)%3;var v:=(i+2)%3
			for z in 6:
				for x in 6:
					var p:=Vector3.ZERO;p[i]=d[i]*.5*sign_value
					p[u]=_seg(x,inner[u],r);p[v]=_seg(z,inner[v],r)
					var core:=p.clamp(-inner,inner)
					var n:=(p-core).normalized()
					points.append(core+n*r);normals.append(n)
			for k in points.size():
				st.set_normal(normals[k]);st.add_vertex(points[k])
			for z in 5:
				for x in 5:
					var j:=base+z*6+x
					for offset in ([0,6,7,0,7,1] if sign_value>0. else [0,7,6,0,1,7]):
						st.add_index(j+offset)
			base+=36
	return st.commit()

func _seg(i: int,span: float,r: float) -> float:
	match i:
		0: return -span-r
		1: return -span-r*.55
		2: return -span
		3: return span
		4: return span+r*.55
	return span+r

func _barrel(parent: Node3D,w: float,d: float,h: float,mat: Material) -> void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half:=w*.5
	for i in 16:
		var a0:=i*PI/16.;var a1:=(i+1)*PI/16.
		var p0:=Vector3(0,sin(a0)*h,-cos(a0)*d*.50+d*.50)
		var p1:=Vector3(0,sin(a1)*h,-cos(a1)*d*.50+d*.50)
		for point in [p0+Vector3.LEFT*half,p1+Vector3.RIGHT*half,p1+Vector3.LEFT*half,p0+Vector3.LEFT*half,p0+Vector3.RIGHT*half,p1+Vector3.RIGHT*half]:
			var n:=Vector3(0,point.y/(h*h),(point.z-d*.50)/(d*d*.25)).normalized()
			st.set_normal(n);st.add_vertex(point)
		for side in [-1.,1.]:
			var a: Vector3=p0+Vector3.RIGHT*half*side
			var b: Vector3=p1+Vector3.RIGHT*half*side
			var c:=Vector3(half*side,0,d*.50)
			for point in ([a,b,c] if side<0 else [a,c,b]):
				st.set_normal(Vector3.RIGHT*side);st.add_vertex(point)
	var lid_skin:=MeshInstance3D.new();lid_skin.mesh=st.commit();lid_skin.material_override=mat;parent.add_child(lid_skin)

func animate(dt: float,clock: float) -> void:
	if not opening: return
	open_fraction=move_toward(open_fraction,1.,dt/TIMING[display_tier])
	var t:=open_fraction
	phase=0 if t<STAGES[0] else (1 if t<STAGES[2] else (2 if t<1. else 3))
	var unlatch:=smoothstep(.04,.30,t)
	var spring:=smoothstep(.245,.62,t)
	var settle:=0. if reduce_fx else sin(clampf((t-.56)/.27,0.,1.)*TAU)*maxf(0.,.83-t)*.38
	lid_angle=-(1.55 if display_tier==1 else 1.87)*spring+settle
	if display_tier==1:
		lid.rotation.y=lid_angle
		latch.rotation.z=unlatch*1.52
	else:
		lid.rotation.x=lid_angle
		latch.rotation.x=unlatch*1.19
	var reveal:=smoothstep(.59,.96,t)
	treasure.visible=not emptied and t>=.59
	var hover:=0. if reduce_fx else .027*sin(clock*3.8)*reveal
	if display_tier==1:
		# The reward slides past the door frame before lifting; it never crosses the solid roof.
		var egress:=smoothstep(.59,.78,t)
		var lift:=smoothstep(.78,1.,t)
		treasure.position=Vector3(0,lerpf(height*.53,height+.18,lift)+hover,egress*(depth*.5+.25))
	else:
		treasure.position=Vector3(0,lerpf(height*.40,height+.23,reveal)+hover,.09*reveal)
	if treasure.visible and not reduce_fx: treasure.rotation.y+=dt*1.17
	var pulse:=sin(clampf((t-.46)/.52,0.,1.)*PI)
	bloom.visible=not emptied and (pulse>.01 or treasure.visible)
	bloom.light_energy=(.26+1.17*pulse)*(1. if display_tier==2 else .73)
	for i in motes.size():
		var part:=motes[i]
		var f:=clampf((t-.58)/.36,0.,1.)
		part.visible=not reduce_fx and not emptied and f>0. and f<.99
		if part.visible:
			var a:=TAU*i/motes.size()
			var radial:=Vector3(cos(a),0,sin(a))
			part.position=Vector3(0,height+.03,0)+radial*(.07+f*.46)+Vector3.UP*(sin(f*PI*.85)*(.16+.10*(i%3)))
			part.scale=Vector3.ONE*(1.-f*.83)

func empty() -> void:
	emptied=true
	treasure.hide();bloom.hide()
	for mote in motes: mote.hide()
