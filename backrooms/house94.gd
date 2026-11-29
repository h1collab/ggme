extends Node3D

const Facade=preload("res://backrooms/facade94.gd")
const LINEN=preload("res://backrooms/linen94.gdshader")
const TYPE=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const ENTRY := Vector2(0.,2.88)
const TAPE := Vector2(-1.93,-.73)
const FUTURE_TAPE := Vector2(2.37,-.29)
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
		_box(Vector3(side*3.018,2.62,0),Vector3(.184,4.96,5.10),siding,true)
		_box(Vector3(side*2.908,2.63,0),Vector3(.047,4.96,4.95),_color("91b0bb"))
		_box(Vector3(side*2.880,.327,0),Vector3(.067,.147,4.8),pale)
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
	_box(Vector3(-1.95,.815,-1.061),Vector3(.243,.059,.157),_color("393b36"))
	_box(Vector3(-1.95,.849,-1.047),Vector3(.173,.014,.053),_color("b6905e"))
	# Low cabinet and a framed detail on the right wall establish scale.
	_box(Vector3(2.43,.581,-.61),Vector3(.61,.69,.95),plain_wood,true)
	_box(Vector3(2.43,.954,-.61),Vector3(.70,.069,1.03),plain_wood)
	var cassette:=Node3D.new();cassette.position=Vector3(2.37,1.007,-.29);cassette.rotation.y=-.24;add_child(cassette)
	_box(Vector3.ZERO,Vector3(.31,.049,.207),_color("272e2f"),false,cassette)
	_box(Vector3(0,.026,-.017),Vector3(.244,.008,.076),_color("e0dfce"),false,cassette)
	for side in [-1.,1.]:
		_box(Vector3(side*.066,.026,.051),Vector3(.047,.007,.036),_color("81a29a"),false,cassette)
	var tape_mark:=Label3D.new();tape_mark.font=TYPE;tape_mark.font_size=32;tape_mark.pixel_size=.0011
	tape_mark.text="03:17  /  ME";tape_mark.modulate=Color("303239");tape_mark.outline_size=0
	tape_mark.position=Vector3(0,.032,-.017);tape_mark.rotation.x=-PI/2;cassette.add_child(tape_mark)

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

func local(p: Vector2) -> Vector2:
	return p-Vector2(position.x,position.z)

func contains(p: Vector2) -> bool:
	return Rect2(-2.86,-2.40,5.72,4.90).has_point(local(p))

func open_door() -> void:
	opened=true

func blocked(p: Vector2,r: float) -> bool:
	var q:=local(p)
	if swing<.72 and Rect2(-.605,2.44,1.21,.13).grow(r).has_point(q): return true
	for b in solid:
		if b.grow(r).has_point(q): return true
	return false

func animate(dt: float,dusk: float) -> void:
	if opened:
		swing=move_toward(swing,1.0,dt*1.75)
		door.rotation.y=1.65*smoothstep(0.,1.,swing)
	day_fill.light_energy=lerpf(.93,.43,dusk)
	side_light.light_energy=lerpf(.32,.58,dusk)
