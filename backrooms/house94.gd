extends Node3D

const RecorderProp=preload("res://backrooms/recorder_prop.gd")
const Facade=preload("res://backrooms/facade94.gd")
const LINEN=preload("res://backrooms/linen94.gdshader")
const TYPE=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const ENTRY := Vector2(0.,2.88)
const TAPE := Vector2(-1.93,-.73)
const FUTURE_TAPE := Vector2(2.37,-.29)
const SECRET_DOOR := Vector2(2.88,1.35)
const SECRET_RECEIVER := Vector2(4.87,1.34)
const SECRET_THRESHOLD := Rect2(3.21,.69,2.18,1.40)
var solid: Array[Rect2]=[]
var door: Node3D
var opened:=false
var swing:=0.
var side_light: OmniLight3D
var day_fill: OmniLight3D
var wood: Material
var siding: Material
var mat_cache: Dictionary={}
var mattress: MeshInstance3D
var quilt: MeshInstance3D
var glass_count:=0
var bedside_recorder: RecorderProp
var future_recorder: RecorderProp
var secret_room: Node3D
var secret_wall: Node3D
var secret_leaf: Node3D
var secret_latch: MeshInstance3D
var secret_revealed:=false
var secret_open:=false
var secret_swing:=0.
var secret_solid: Array[Rect2]=[]

func make(wood_material: Material, outer_material: Material) -> void:
	wood=wood_material;siding=outer_material
	_shell()
	_loft()
	_furnish()
	side_light=_lamp(Vector3(-1.95,1.51,-1.63),Color("e8bd7f"),.34,4.0)
	day_fill=_lamp(Vector3(.05,2.10,-1.31),Color("c4deed"),1.12,7.4)
	_lamp(Vector3(1.62,1.84,.72),Color("b4c5bd"),.38,4.5)

func _color(c: String) -> StandardMaterial3D:
	if mat_cache.has(c): return mat_cache[c]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(c)
	mat.roughness=.86
	mat_cache[c]=mat
	return mat

func _cloth(c: String,density: float) -> ShaderMaterial:
	var s:=ShaderMaterial.new();s.shader=LINEN
	s.set_shader_parameter("tint",Color(c))
	s.set_shader_parameter("scale",density)
	return s

func _box(at: Vector3,s: Vector3,mat: Material,collision: bool=false,parent: Node3D=null) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	var b:=BoxMesh.new();b.size=s;b.material=mat
	m.mesh=b
	m.position=at
	(self if parent==null else parent).add_child(m)
	if collision: solid.append(Rect2(Vector2(at.x,at.z)-Vector2(s.x,s.z)/2.,Vector2(s.x,s.z)))
	return m

func _wall(x1: float,x2: float,y1: float,y2: float,z: float,back: bool,collision: bool=false) -> void:
	_box(Vector3((x1+x2)/2.,(y1+y2)/2.,z),Vector3(x2-x1,y2-y1,.16),siding,collision)
	_box(Vector3((x1+x2)/2.,(y1+y2)/2.,z+(0.094 if back else -.094)),Vector3(x2-x1,y2-y1,.036),_color("8eafb9"))

func _shell() -> void:
	var pale:=Facade.material("d3ceb4",0)
	var carpet:=_cloth("647479",178.)
	_box(Vector3(0,.226,0),Vector3(5.94,.045,4.82),carpet)
	for side in [-1,1]:
		if side<0:
			_box(Vector3(-3.018,2.62,0),Vector3(.184,4.96,5.10),siding,true)
			_box(Vector3(-2.908,2.63,0),Vector3(.047,4.96,4.95),_color("91b0bb"))
			_box(Vector3(-2.880,.327,0),Vector3(.067,.147,4.8),pale)
		else:
			# One segment is a flush skin until the future tape plays to the end.
			for span:Vector2 in [Vector2(-2.55,.65),Vector2(2.05,2.55)]:
				var z:float=(span.x+span.y)*.5
				var w:float=span.y-span.x
				_box(Vector3(3.018,2.62,z),Vector3(.184,4.96,w),siding,true)
				_box(Vector3(2.908,2.63,z),Vector3(.047,4.96,w),_color("91b0bb"))
				_box(Vector3(2.880,.327,z),Vector3(.067,.147,w),pale)
			_box(Vector3(3.018,3.825,1.35),Vector3(.184,2.57,1.40),siding)
			_box(Vector3(2.908,3.825,1.35),Vector3(.047,2.57,1.40),_color("91b0bb"))
			secret_wall=Node3D.new();add_child(secret_wall)
			_box(Vector3(3.018,1.343,1.35),Vector3(.184,2.394,1.40),siding,false,secret_wall)
			_box(Vector3(2.908,1.343,1.35),Vector3(.047,2.394,1.40),_color("91b0bb"),false,secret_wall)
			_box(Vector3(2.880,.327,1.35),Vector3(.067,.147,1.40),pale,false,secret_wall)
	# Front facade: leave a full-width doorway in the collidable shell.
	_wall(-3.10,-.64,.22,5.12,2.51,false,true)
	_wall(.64,3.10,.22,5.12,2.51,false,true)
	_wall(-.64,.64,2.45,5.12,2.51,false)
	_box(Vector3(0,.236,2.53),Vector3(1.30,.061,.38),wood)
	for side in [-1,1]:
		_box(Vector3(side*.647,1.34,2.50),Vector3(.112,2.27,.28),pale)
	_box(Vector3(0,2.455,2.51),Vector3(1.39,.111,.30),pale)
	door=Node3D.new()
	add_child(door);door.position=Vector3(-.591,.224,2.51)
	_box(Vector3(.591,1.102,0),Vector3(1.181,2.20,.071),Facade.material("566654",0),false,door)
	for y in [.39,1.34]:
		_box(Vector3(.59,y,.041),Vector3(.84,.58,.021),Facade.material("687961",0),false,door)
		_box(Vector3(.59,y,-.042),Vector3(.84,.58,.021),Facade.material("687961",0),false,door)
	for side in [-1,1]:
		_box(Vector3(1.008,1.01,side*.088),Vector3(.093,.086,.115),Facade.material("b49463",4),false,door)
	# Back wall is built around three actual openings. Low rails keep the window frame solid.
	_wall(-3.10,3.10,.22,.668,-2.51,true,true)
	_wall(-3.10,3.10,2.37,5.12,-2.51,true)
	_wall(-3.10,-2.66,.668,2.37,-2.51,true)
	_wall(-1.07,-.79,.668,2.37,-2.51,true)
	_wall(.79,1.07,.668,2.37,-2.51,true)
	_wall(2.66,3.10,.668,2.37,-2.51,true)
	for x in [-1.866,0.,1.866]: _pane(x)
	_box(Vector3(0,.323,-2.405),Vector3(5.83,.144,.061),pale)

func _pane(x: float) -> void:
	var trim:=Facade.material("dbd8c5",0)
	var pane:=StandardMaterial3D.new()
	pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color=Color(.64,.80,.86,.105)
	pane.roughness=.27
	pane.specular_mode=BaseMaterial3D.SPECULAR_SCHLICK_GGX
	var glass:=_box(Vector3(x,1.52,-2.53),Vector3(1.54,1.63,.016),pane)
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_count+=1
	for q in [-.765,-.256,.256,.765]:
		_box(Vector3(x+q,1.52,-2.47),Vector3(.047,1.74,.172),trim)
	for y in [.683,1.085,1.511,1.944,2.365]:
		_box(Vector3(x,y,-2.47),Vector3(1.58,.052,.172),trim)
	_box(Vector3(x,.656,-2.405),Vector3(1.65,.070,.245),trim)

func _loft() -> void:
	# Overhead mezzanine and railing, visible from the bedroom below.
	var trim:=_color("d7d9cc")
	_box(Vector3(0,3.08,-.64),Vector3(5.79,.219,3.55),wood)
	_box(Vector3(0,3.035,1.07),Vector3(5.84,.286,.138),_color("726046"))
	_box(Vector3(0,3.24,1.11),Vector3(5.84,.13,.119),trim)
	_box(Vector3(0,4.20,1.11),Vector3(5.84,.090,.103),trim)
	for i in 16:
		_box(Vector3(-2.74+i*.367,3.74,1.10),Vector3(.047,.94,.052),trim)
	for i in 10:
		_box(Vector3(-2.62+i*.58,2.963,-.64),Vector3(.036,.028,3.53),_color("625747"))

func _furnish() -> void:
	var iron:=_color("756f64")
	var linen:=_cloth("b8c7c5",124.)
	var white:=_cloth("cbd7d3",112.)
	var bed_dark:=_color("55442d")
	var plain_wood:=wood
	var center:=Vector3(-.12,.40,-1.34)
	_box(center,Vector3(2.45,.30,1.34),bed_dark,true)
	for x in [-1,1]:
		for z in [-1,1]:
			_box(center+Vector3(x*1.13,-.164,z*.59),Vector3(.107,.36,.111),plain_wood)
	_box(center+Vector3(-1.22,.36,0),Vector3(.12,.92,1.42),plain_wood)
	_box(center+Vector3(1.22,.049,0),Vector3(.11,.41,1.42),plain_wood)
	mattress=_box(center+Vector3(0,.197,0),Vector3(2.30,.19,1.29),linen)
	_pillow(Vector3(-.985,.718,-1.30),white)
	_quilt(white)
	# Bedside cabinet, lamp and a physical tape with a label.
	_box(Vector3(-2.01,.455,-1.27),Vector3(.61,.51,.51),plain_wood,true)
	_box(Vector3(-2.01,.730,-1.27),Vector3(.70,.089,.59),plain_wood)
	for y in [.38,.56]:
		_box(Vector3(-2.01,y,-.995),Vector3(.54,.148,.038),plain_wood)
		_box(Vector3(-2.01,y,-.960),Vector3(.091,.035,.070),iron)
	_box(Vector3(-1.98,.829,-1.42),Vector3(.26,.094,.26),iron)
	_box(Vector3(-1.98,1.023,-1.42),Vector3(.045,.32,.047),iron)
	var shade:=CylinderMesh.new();shade.top_radius=.117;shade.bottom_radius=.237;shade.height=.253;shade.radial_segments=18
	var warm:=StandardMaterial3D.new();warm.albedo_color=Color("baad87");warm.emission_enabled=true
	warm.emission=Color("dcb482");warm.emission_energy_multiplier=.31;warm.roughness=.96;shade.material=warm
	var fixture:=MeshInstance3D.new();fixture.mesh=shade;fixture.position=Vector3(-1.98,1.237,-1.42);add_child(fixture)
	bedside_recorder=RecorderProp.new()
	bedside_recorder.position=Vector3(-1.965,.775,-1.098)
	bedside_recorder.rotation.y=.29
	bedside_recorder.scale=Vector3.ONE*.64
	add_child(bedside_recorder)
	bedside_recorder.arrange("NORA   /   LAST SHIFT")
	# Low cabinet and a framed detail on the right wall establish scale.
	_box(Vector3(2.43,.581,-.61),Vector3(.61,.69,.95),plain_wood,true)
	_box(Vector3(2.43,.954,-.61),Vector3(.70,.069,1.03),plain_wood)
	future_recorder=RecorderProp.new()
	future_recorder.position=Vector3(2.37,.99,-.29)
	future_recorder.rotation.y=-.24
	future_recorder.scale=Vector3.ONE*1.08
	add_child(future_recorder)
	future_recorder.arrange("03:17   /   ME",false)

	_box(Vector3(2.886,1.681,-.51),Vector3(.075,.48,.65),plain_wood)
	_box(Vector3(2.834,1.683,-.51),Vector3(.047,.367,.53),_color("a0a9a0"))

func _pillow(at: Vector3,material: Material) -> void:
	var shape:=SphereMesh.new();shape.radial_segments=24;shape.rings=12;shape.material=material
	var n:=MeshInstance3D.new();n.mesh=shape;n.position=at
	n.scale=Vector3(.48,.158,.57);n.rotation.y=.13
	add_child(n)

func _quilt(material: Material) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 30:
		for col in 34:
			for d in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				var u: float=(float(col)+d.x)/34.
				var v: float=(float(row)+d.y)/30.
				var z:=-2.047+v*1.47+.035*sin(u*18.6)*sin(v*PI)
				var x:=-.75+u*1.79+.11*sin(v*8.2)*(1.-u)
				var r:=sin(32.*v+u*4.0)*.026+sin(24.*u+v*10.0)*.020+sin(62.*u+v*3.)*.009
				var hem:=pow(smoothstep(.921,1.,v),2.2)*(.244+.047*sin(u*11.7))
				var fall:=pow(smoothstep(.967,1.,u),2.0)*.105
				st.set_uv(Vector2(u,v))
				st.add_vertex(Vector3(x,.767+r-hem-fall,z))
	st.index();st.generate_normals()
	quilt=MeshInstance3D.new();quilt.mesh=st.commit();quilt.material_override=material;add_child(quilt)

func _lamp(where: Vector3,tint: Color,en: float,radius: float) -> OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=where;l.light_color=tint;l.light_energy=en
	l.omni_range=radius;l.omni_attenuation=1.48
	add_child(l)
	return l

func _secret_box(at:Vector3,s:Vector3,mat:Material,solid_box:bool=false)->MeshInstance3D:
	if solid_box:
		secret_solid.append(Rect2(Vector2(at.x,at.z)-Vector2(s.x,s.z)*.5,Vector2(s.x,s.z)))
	return _box(at,s,mat,false,secret_room)

func reveal_secret() -> void:
	if secret_revealed: return
	secret_revealed=true
	secret_wall.hide()
	secret_room=Node3D.new()
	secret_room.name="HiddenSignalRoom"
	add_child(secret_room)
	var trim:=Facade.material("694f3f",4)
	var plaster:=Facade.material("574e42",1)
	var dark:=Facade.material("382e2b",0)
	var floor_surface:=Facade.material("5f6559",1)
	_secret_box(Vector3(4.24,.19,1.35),Vector3(2.65,.108,1.80),floor_surface)
	_secret_box(Vector3(4.23,2.58,1.35),Vector3(2.73,.14,1.86),dark)
	for z in [.49,2.21]:
		_secret_box(Vector3(4.24,1.33,z),Vector3(2.65,2.42,.16),plaster,true)
		_secret_box(Vector3(4.24,.31,z+(.085 if z<1. else -.085)),Vector3(2.65,.12,.037),trim)
	_secret_box(Vector3(5.58,1.33,1.35),Vector3(.16,2.42,1.86),plaster,true)
	for z in [.69,2.01]:
		_secret_box(Vector3(2.91,1.39,z),Vector3(.21,2.25,.079),trim)
	_secret_box(Vector3(2.91,2.51,1.35),Vector3(.21,.105,1.40),trim)
	secret_leaf=Node3D.new();secret_room.add_child(secret_leaf)
	secret_leaf.position=Vector3(3.015,.247,.715)
	_box(Vector3(0,1.077,.63),Vector3(.072,2.152,1.26),dark,false,secret_leaf)
	for z in [.10,1.16]:
		_box(Vector3(-.043,1.08,z),Vector3(.025,2.02,.049),trim,false,secret_leaf)
	_box(Vector3(-.055,1.043,1.103),Vector3(.07,.22,.102),trim,false,secret_leaf)
	secret_latch=_box(Vector3(-.104,1.048,1.102),Vector3(.071,.047,.12),Facade.material("c0875c",4),false,secret_leaf)
	_secret_box(Vector3(5.12,.664,1.35),Vector3(.71,.84,.90),dark,true)
	_secret_box(Vector3(5.10,1.106,1.35),Vector3(.57,.104,.72),trim)
	_secret_box(Vector3(5.10,1.253,1.35),Vector3(.36,.20,.51),Facade.material("31393a",4))
	_secret_box(Vector3(4.91,1.257,1.35),Vector3(.02,.07,.30),_color("b1796d"))
	for slot in 7:
		_secret_box(Vector3(4.903,1.201,1.15+slot*.067),Vector3(.018,.02,.031),_color("251b19"))
	_secret_box(Vector3(4.94,1.47,1.14),Vector3(.04,.31,.043),trim)
	var radio:=Label3D.new()
	radio.name="ReceiverDisplay"
	radio.font=TYPE;radio.font_size=54;radio.pixel_size=.0022
	radio.text="1000"
	radio.modulate=Color("f9a58e")
	radio.outline_size=0
	radio.position=Vector3(4.89,1.275,1.35)
	radio.rotation.y=-PI*.5
	secret_room.add_child(radio)
	var red:=_lamp(Vector3(5.14,2.27,1.34),Color("f47d6d"),.75,3.4)
	red.reparent(secret_room)
	_secret_box(Vector3(5.13,2.476,1.35),Vector3(.21,.054,.64),trim)

func open_secret(instant:bool=false) -> void:
	if not secret_revealed: return
	secret_open=true
	if instant: secret_swing=1.
	secret_leaf.rotation.y=1.77*smoothstep(0.,1.,secret_swing)

func inside_secret(p:Vector2) -> bool:
	return secret_revealed and secret_swing>=.72 and SECRET_THRESHOLD.has_point(local(p))

func local(p: Vector2) -> Vector2:
	return p-Vector2(position.x,position.z)

func contains(p: Vector2) -> bool:
	return Rect2(-2.86,-2.40,5.72,4.90).has_point(local(p)) or inside_secret(p)

func open_door() -> void:
	opened=true

func blocked(p: Vector2,r: float) -> bool:
	var q:=local(p)
	if swing<.72 and Rect2(-.605,2.44,1.21,.13).grow(r).has_point(q): return true
	if secret_swing<.72 and Rect2(2.90,.65,.215,1.40).grow(r).has_point(q): return true
	for b in solid:
		if b.grow(r).has_point(q): return true
	for b in secret_solid:
		if b.grow(r).has_point(q): return true
	return false

func animate(dt: float,dusk: float) -> void:
	if opened:
		swing=move_toward(swing,1.0,dt*1.75)
		door.rotation.y=1.65*smoothstep(0.,1.,swing)
	if secret_open:
		secret_swing=move_toward(secret_swing,1.,dt*1.52)
		secret_leaf.rotation.y=1.77*smoothstep(0.,1.,secret_swing)
	day_fill.light_energy=lerpf(.93,.43,dusk)
	side_light.light_energy=lerpf(.32,.58,dusk)
