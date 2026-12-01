extends Node3D

const Facade = preload("res://backrooms/facade94.gd")
const Castle = preload("res://backrooms/castle94.gd")
const House = preload("res://backrooms/house94.gd")
const Photo = preload("res://backrooms/photo94.gd")
const TYPE = preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const Grass = preload("res://backrooms/grass_geometry94.gd")
const MEADOW = preload("res://backrooms/meadow94.gdshader")
const SKY = preload("res://backrooms/sky94.gdshader")
const SITES := [Vector2(-13,-22),Vector2(17,-44),Vector2(-21,-64)]
const STATION := Vector2(4,-85)
const CASTLE_SITE := Vector2(-49,-149)
var layout_seed:=0
var blocks: Array[Rect2]=[]
var items: Array[Dictionary]=[]
var bulbs: Array[MeshInstance3D]=[]
var grass_mat: ShaderMaterial
var geometry_grass: Grass
var sky_mat: ShaderMaterial
var scene_env: Environment
var sun: DirectionalLight3D
const Researcher=preload("res://backrooms/researcher_ppe.gd")
var shadow_actor:Researcher
var distant_castle: Castle
var bedroom: House
var facades:Array[Facade]=[]
var dusk:=0.0
var photos:=false
var staged:=false
var light_profile:=false
var phase:=0
var grass_clearings:Array=[]
var meadow_material: ShaderMaterial
var rng:=RandomNumberGenerator.new()
var palette: Dictionary={}

func _ready() -> void:
	if not staged:
		while not prepare_batch(): pass

func prepare_batch()->bool:
	match phase:
		0:
			rng.seed=947139
			# Recovery uses the existing procedural material fallback. It doesn't
			# decode the full-resolution sky, grounds, or normal-map textures.
			photos=not light_profile and Photo.present()
			_light()
			_meadow()
		1:
			if geometry_grass==null:
				geometry_grass=Grass.new()
				geometry_grass.light_profile=light_profile
				add_child(geometry_grass)
				grass_clearings=SITES.duplicate()
				grass_clearings.append_array([Vector2(-27,-35),Vector2(27,-61),Vector2(-30,-82),Vector2(32,-81)])
			if not geometry_grass.generate_batch(elevation,road_center,grass_clearings,STATION,3): return false
			grass_mat=geometry_grass.material
		2:
			_roadside()
			_elevator()
		3,4,5:
			var i:=phase-3
			_house(SITES[i],i,true)
			_tape(SITES[i]+Vector2(4.4,3.1),i)
		6:
			_house(Vector2(-27,-35),2,false)
			_house(Vector2(27,-61),0,false)
		7:
			_house(Vector2(-30,-82),1,false)
			_house(Vector2(32,-81),2,false)
		8:
			_station()
			_field_boundaries()
			_landmarks()
			_atmosphere(0.0,Vector2.ZERO,0,0.0)
		_: return true
	phase+=1
	return phase>=9

static func road_center(z: float) -> float:
	var a:=maxf(0.,-z)
	return 1.8*smoothstep(3.,14.,a)+10.4*smoothstep(10.,38.,a)-9.0*smoothstep(47.,72.,a)-3.2*smoothstep(73.,92.,a)

func elevation(p: Vector2) -> float:
	var h:=2.22*sin(p.x*.077+p.y*.050)*cos(p.y*.049)+1.44*sin(p.x*.153-p.y*.045)+1.27*cos(p.x*.068+p.y*.093)-.62
	h+=2.75*exp(-p.distance_squared_to(Vector2(-13.,-22.))/128.)
	h+=.38*sin(p.x*.346+p.y*.191+.58*sin(p.y*.137))*.56*cos(p.y*.258-p.x*.114)
	h+=.15*sin(p.x*.93+p.y*.29)*cos(p.y*.71-p.x*.36)
	h=lerpf(h,h*.47-.08,smoothstep(2.8,6.5,p.x)*smoothstep(-23.,-8.,p.y))
	var road_z: float=.22*sin(p.y*.055)+.17*sin(p.y*.155)
	h=lerpf(h,road_z,1.-smoothstep(2.86,5.8,absf(p.x-road_center(p.y))))
	for i in SITES.size():
		var f:=1.-smoothstep(4.65,11.0,p.distance_to(SITES[i]))
		h=lerpf(h,[2.05,.87,1.24][i],f)
	for q in [Vector2(-27,-35),Vector2(27,-61),Vector2(-30,-82),Vector2(32,-81)]:
		h=lerpf(h,.46,1.-smoothstep(4.1,7.65,p.distance_to(q)))
	h=lerpf(h,.16,1.-smoothstep(6.0,12.0,p.distance_to(STATION)))
	# Only shape the backdrop beyond the established southern walkable boundary.
	if p.y<-115.:
		var v:=(p-CASTLE_SITE)/Vector2(36.,20.)
		var ridge:=exp(-pow(v.length(),2.6))
		h+=11.2*ridge*(1.-smoothstep(-150.,-115.,p.y))
	return h

func _light() -> void:
	scene_env=Environment.new()
	scene_env.background_mode=Environment.BG_SKY
	scene_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	scene_env.ambient_light_color=Color("b9d4e7");scene_env.ambient_light_energy=.48
	scene_env.fog_enabled=true
	scene_env.fog_mode=Environment.FOG_MODE_DEPTH
	scene_env.fog_density=.78
	scene_env.fog_depth_begin=17.
	scene_env.fog_depth_end=162.
	scene_env.fog_depth_curve=1.32
	scene_env.fog_height=1.7
	scene_env.fog_height_density=.008
	scene_env.fog_sky_affect=0.
	scene_env.fog_light_color=Color("949f9d")
	sky_mat=Photo.sky_material(SKY,photos)
	var sky:=Sky.new()
	sky.process_mode=Sky.PROCESS_MODE_REALTIME
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky.sky_material=sky_mat;scene_env.sky=sky
	var e:=WorldEnvironment.new();e.environment=scene_env;add_child(e)
	sun=DirectionalLight3D.new()
	sun.light_color=Color("eee9df")
	sun.light_energy=.72
	sun.shadow_blur=2.6
	sun.shadow_enabled=not light_profile
	sun.directional_shadow_max_distance=63
	add_child(sun)
	sun.rotation_degrees=Vector3(-48,-37,0)

func _material(color: Color, lit: bool=false) -> StandardMaterial3D:
	var k:=color.to_html()+str(lit)
	if palette.has(k): return palette[k]
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=.88
	m.emission_enabled=lit;m.emission=color;m.emission_energy_multiplier=.74
	palette[k]=m
	return m

func _photo_material(kind: String, c: Color) -> StandardMaterial3D:
	if not photos: return _material(c)
	var key:=kind+c.to_html()
	if palette.has(key): return palette[key]
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.albedo_texture=Photo.get_map(kind+".jpg")
	m.normal_enabled=true
	m.normal_texture=Photo.get_map(kind+"_n.jpg")
	m.normal_scale=.61 if kind=="siding" else .78
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_triplanar_sharpness=9.0
	m.uv1_scale=Vector3(.52,.60,.52) if kind=="siding" else Vector3(.58,.62,.58)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness=.84
	palette[key]=m
	return m

func _geom(st: SurfaceTool, mat: Material, shadow: bool=true) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=st.commit();mesh.material_override=mat
	if not shadow: mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	return mesh

func _meadow() -> void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-189,37,2):
		for x in range(-91 if z<-133 else -75,77,2):
			var pts:=[Vector2(x,z),Vector2(x+2,z),Vector2(x+2,z+2),Vector2(x,z+2)]
			for index in [0,1,2,0,2,3]:
				var p: Vector2=pts[index]
				var y:=elevation(p)
				var t:=.50+.23*sin(p.x*.38+p.y*.17)+.19*cos(p.y*.73-p.x*.48)+.07*sin(p.x*2.4+p.y*3.5)
				var color:=Color("49622e").lerp(Color("6a8545"),clampf(t,0.,1.))
				st.set_color(color)
				var d1:=elevation(p+Vector2(.16,0))-elevation(p-Vector2(.16,0))
				var d2:=elevation(p+Vector2(0,.16))-elevation(p-Vector2(0,.16))
				st.set_normal(Vector3(-d1,.32,-d2).normalized())
				st.set_uv(p*.21);st.add_vertex(Vector3(p.x,y,p.y))
	meadow_material=ShaderMaterial.new();meadow_material.shader=MEADOW
	if photos:
		meadow_material.set_shader_parameter("use_photo",true)
		meadow_material.set_shader_parameter("turf",Photo.get_map("meadow.jpg"))
		meadow_material.set_shader_parameter("turf_normal",Photo.get_map("meadow_n.jpg"))
		meadow_material.set_shader_parameter("track",Photo.get_map("track.jpg"))
		meadow_material.set_shader_parameter("track_normal",Photo.get_map("track_n.jpg"))
	_geom(st,meadow_material,false)

func _box(at: Vector3,s: Vector3,c: Color,hit: bool=false,lit: bool=false) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	var bm:=BoxMesh.new();bm.size=s;bm.material=_material(c,lit)
	mesh.mesh=bm;mesh.position=at;add_child(mesh)
	if hit: blocks.append(Rect2(Vector2(at.x-s.x/2.,at.z-s.z/2.),Vector2(s.x,s.z)))
	return mesh

func _sign(at: Vector3,text: String,w: float,px: float=.005) -> void:
	_box(at,Vector3(w,.42,.06),Color("293327"))
	var t:=Label3D.new();t.font=TYPE;t.font_size=68;t.pixel_size=px;t.outline_size=0
	t.modulate=Color("f7e6ba");t.text=text;t.position=at+Vector3(0,0,.034);add_child(t)

func _house(p: Vector2,i: int,active: bool) -> void:
	var base:=elevation(p)
	var siding:=Color(["cab171","bfbb91","b3a474"][i])
	var frame:=Color("e9e0c3")
	var roof:=Color(["795244","617169","8e584c"][i])
	var is_bedroom:=active and i==0
	var outer:=_photo_material("siding",Color(["f3d790","d7cc9f","e4c996"][i]))
	if is_bedroom:
		bedroom=House.new()
		bedroom.position=Vector3(p.x,base,p.y)
		add_child(bedroom)
		bedroom.make(_photo_material("siding",Color("9d8058")),outer)
		items.append({"kind":"field_house","i":0,"at":p+House.ENTRY})
		items.append({"kind":"field_bedside","i":0,"at":p+House.TAPE,"recorder":bedroom.bedside_recorder})
		items.append({"kind":"field_future","i":0,"at":p+House.FUTURE_TAPE,"recorder":bedroom.future_recorder})
	else:
		_box(Vector3(p.x,base+2.63,p.y),Vector3(6.22,5.0,5.08),siding,true).material_override=outer
		_box(Vector3(p.x,base+1.34,p.y+2.58),Vector3(1.22,2.19,.13),frame).material_override=Facade.material("d3ceb4",0)
		_box(Vector3(p.x,base+1.33,p.y+2.65),Vector3(.99,2.02,.07),Color("55634c")).material_override=Facade.material("626e56",0)
		for y in [.72,1.88]:
			_box(Vector3(p.x,base+y,p.y+2.688),Vector3(.74,.70,.026),Color("68745c")).material_override=Facade.material("707b61",0)
		_box(Vector3(p.x+.35,base+1.28,p.y+2.715),Vector3(.09,.071,.084),Color("bea16a")).material_override=Facade.material("b3976b",4)
	if not photos and not is_bedroom:
		for row in 24:
			var y:=base+.40+row*.195
			_box(Vector3(p.x,y,p.y+2.546),Vector3(6.24,.030,.027),siding.darkened(.17))
	for side in [-1,1]:
		var slant:=_box(Vector3(p.x+side*1.61,base+5.95,p.y),Vector3(3.80,.16,5.615),roof)
		slant.rotate_z(-side*.46)
		if photos: slant.material_override=_photo_material("roof",Color(["c9b0a1","b6c4bf","bfaaa0"][i]))
	var g:=SurfaceTool.new()
	g.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1,-1]:
		var z:float=p.y+side*2.547
		for v in [Vector3(p.x-side*3.11,base+5.085,z),Vector3(p.x,base+6.73,z),Vector3(p.x+side*3.11,base+5.085,z)]: g.add_vertex(v)
	g.generate_normals()
	_geom(g,outer)
	var facade:=Facade.new()
	facade.name="ArchitecturalDetails%02d"%(facades.size()+1)
	facade.position=Vector3(p.x,base,p.y)
	facade.build(i,is_bedroom)
	add_child(facade)
	facades.append(facade)
	if active: _sign(Vector3(p.x,base+2.71,p.y+2.63),"NUMBER 0%d"%(i+1),1.06,.0035)

func _window(at: Vector3,frame: Color) -> void:
	_box(at,Vector3(1.19,1.10,.085),frame)
	var glass:=_box(at+Vector3(0,0,.051),Vector3(1.00,.91,.045),Color("283b3d"))
	if photos:
		var reflective:=_material(Color("35413c")).duplicate() as StandardMaterial3D
		reflective.roughness=.17;reflective.metallic=.30
		glass.material_override=reflective
		for k in 3:
			_box(at+Vector3(.11+k*.051,.024,.075),Vector3(.021,.79,.006),Color("53564a"))
	_box(at+Vector3(0,-.53,.080),Vector3(1.27,.10,.17),frame)
	_box(at+Vector3(0,0,.09),Vector3(.056,.92,.031),frame)
	_box(at+Vector3(0,0,.09),Vector3(1.,.055,.031),frame)
	for side in [-1,1]:
		_box(at+Vector3(side*.70,0,0),Vector3(.15,1.01,.075),Color("66755a"))

func _tape(p: Vector2,i: int) -> void:
	items.append({"kind":"field_task","i":i,"at":p})
	var y:=elevation(p)
	_box(Vector3(p.x,y+.50,p.y),Vector3(.13,1.03,.14),Color("766044"),true)
	_box(Vector3(p.x,y+1.01,p.y),Vector3(.63,.28,.43),Color("675044"),true)
	var led:=_box(Vector3(p.x,y+1.06,p.y+.229),Vector3(.18,.07,.07),Color("f1a257"),false,true)
	bulbs.append(led)
	_sign(Vector3(p.x,y+1.43,p.y+.14),"RELAY %02d"%(i+1),.94,.0034)

func _elevator() -> void:
	_box(Vector3(0,1.53,1.65),Vector3(3.73,3.04,.33),Color("696c58"),true)
	_box(Vector3(0,1.46,1.46),Vector3(2.26,2.89,.15),Color("404744"))
	for side in [-1,1]:
		_box(Vector3(side*1.22,1.54,1.37),Vector3(.15,3.09,.32),Color("b1a780"))
	_box(Vector3(0,3.12,1.38),Vector3(2.55,.18,.32),Color("b1a780"))
	_box(Vector3(0,3.02,1.32),Vector3(.21,.12,.015),Color("71975b"),false,true)

func _station() -> void:
	var p:=STATION
	items.append({"kind":"field_exit","i":0,"at":p+Vector2(0,3.35)})
	var y:=elevation(p)
	var wall:=_box(Vector3(p.x,y+1.48,p.y),Vector3(8.3,2.95,5.71),Color("695f4d"),true)
	wall.material_override=_photo_material("siding",Color("cfc4ab"))
	_box(Vector3(p.x,y+.164,p.y),Vector3(8.39,.31,5.78),Color("68665d")).material_override=Facade.material("68665d",1)
	_box(Vector3(p.x,y+3.09,p.y),Vector3(8.75,.23,6.15),Color("474740")).material_override=_photo_material("roof",Color("7b807a"))
	_box(Vector3(p.x,y+3.013,p.y+3.092),Vector3(8.79,.119,.095),Color("625f54")).material_override=Facade.material("625f54",4)
	_box(Vector3(p.x,y+1.33,p.y+2.93),Vector3(2.22,2.58,.11),Color("a39b7d")).material_override=Facade.material("a39b7d",0)
	_box(Vector3(p.x,y+1.29,p.y+3.01),Vector3(2.01,2.44,.10),Color("344140")).material_override=Facade.material("454b47",4)
	_box(Vector3(p.x,y+1.36,p.y+3.067),Vector3(.031,2.34,.025),Color("292d29"))
	_box(Vector3(p.x,y+.074,p.y+3.124),Vector3(2.34,.15,.403),Color("8c887a")).material_override=Facade.material("8c887a",1)
	for side in [-1.,1.]:
		_box(Vector3(p.x+side*.13,y+1.31,p.y+3.104),Vector3(.053,.25,.066),Color("ada18b")).material_override=Facade.material("ada18b",4)
		_box(Vector3(p.x+side*.52,y+.47,p.y+3.078),Vector3(.85,.14,.027),Color("555b50")).material_override=Facade.material("555b50",4)
		_box(Vector3(p.x+side*4.16,y+1.50,p.y+2.90),Vector3(.093,2.71,.084),Color("625f54")).material_override=Facade.material("625f54",4)
	_sign(Vector3(p.x,y+2.79,p.y+3.05),"BROADCAST STATION 94",2.44,.005)
	_window(Vector3(p.x-2.55,y+1.76,p.y+2.96),Color("b1a07e"))
	_window(Vector3(p.x+2.55,y+1.76,p.y+2.96),Color("b1a07e"))
	_box(Vector3(p.x,y+7.10,p.y-1.50),Vector3(.22,8.25,.22),Color("6e6653"))
	for i in range(5):
		_box(Vector3(p.x,y+7.45+i*.72,p.y-1.5),Vector3(3.2-i*.38,.075,.07),Color("776f59"))
	_box(Vector3(p.x,y+11.29,p.y-1.5),Vector3(.19,.16,.18),Color("d58756"),false,true)

func _strut(a: Vector3,b: Vector3,width: float,color: Color) -> void:
	var length:=a.distance_to(b)
	var m:=_box((a+b)*.5,Vector3(width,width,length),color)
	m.look_at(b,Vector3.UP)

func _roadside() -> void:
	_turn_sign(-8.1)
	_road_gravel()
	for z in [-18.,-27.,-37.,-48.,-59.,-71.,-82.]:
		for side in [-1.,1.]:
			var p:=Vector2(road_center(z)+side*3.46,z)
			var h:=elevation(p)
			_box(Vector3(p.x,h+.31,p.y),Vector3(.115,.62,.115),Color("b6aa93"))
			_box(Vector3(p.x,h+.51,p.y+.062),Vector3(.092,.105,.021),Color("796c52"))

	# Reflector collars, rust-dark fasteners and bare shoulders follow terrain height.
	for z in [-18.,-37.,-59.,-82.]:
		for side in [-1.,1.]:
			var p:=Vector2(road_center(z)+side*3.46,z)
			var h:=elevation(p)
			_box(Vector3(p.x,h+.10,z),Vector3(.135,.16,.135),Color("78705d"))
			_box(Vector3(p.x,h+.51,z+.074),Vector3(.051,.067,.007),Color("ae774f"))
			_box(Vector3(p.x,h+.571,z+.069),Vector3(.016,.017,.007),Color("4b4033"))

func _road_gravel() -> void:
	var src:=RandomNumberGenerator.new()
	src.seed=599429
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tips:=[Vector3(-1.,0.,-.37),Vector3(-.35,-.06,-.81),Vector3(.75,.07,-.66),Vector3(1.,0.,.29),Vector3(.28,.06,.82),Vector3(-.72,0.,.69)]
	for i in 410:
		var z:=src.randf_range(-91.,.8)
		var side:float=-1. if i%2==0 else 1.
		var d:=src.randf_range(2.72,3.45) if i%4!=0 else src.randf_range(3.45,4.82)
		var p:=Vector2(road_center(z)+side*d,z)
		if p.distance_to(STATION)<5. or (sin(z*.49+side*3.2)<-.62 and i%5!=0): continue
		var y:=elevation(p)+.014
		var origin:=Vector3(p.x,y,p.y)
		var size:=src.randf_range(.016,.073)*(1.47 if i%13==0 else 1.)
		var angle:=src.randf()*TAU
		var corners:PackedVector3Array=[]
		for tip:Vector3 in tips:
			corners.append(origin+tip.rotated(Vector3.UP,angle)*size*src.randf_range(.70,1.24))
		var apex:=origin+Vector3(size*.13,size*src.randf_range(.36,.78),size*.23)
		var shade:=Color("5a564c").lerp(Color("928773"),src.randf()*.81)
		for k in 6:
			var a:=corners[k]
			var b:=corners[(k+1)%6]
			var normal:Vector3=(a-apex).cross(b-apex).normalized()
			if normal.y<0.:
				var swap:=a;a=b;b=swap
				normal=-normal
			st.set_color(shade.darkened(src.randf_range(.04,.18)))
			st.set_normal(normal)
			for v in [apex,b,a]: st.add_vertex(v)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.95
	var gravel:=_geom(st,mat,false)
	gravel.name="ShoulderGravel94"

func _turn_sign(z: float) -> void:
	var at:=Vector2(road_center(z)+4.26,z)
	var y:=elevation(at)
	_box(Vector3(at.x,y+.76,at.y),Vector3(.063,1.51,.074),Color("656757"))
	var sign_at:=Vector3(at.x,y+1.62,at.y)
	var m:=MeshInstance3D.new()
	var disk:=CylinderMesh.new();disk.top_radius=.415;disk.bottom_radius=.415;disk.height=.048;disk.radial_segments=48
	disk.material=_material(Color("783331"))
	m.mesh=disk;m.rotation.x=PI*.5;m.position=sign_at;add_child(m)
	var plate:=MeshInstance3D.new()
	var face:=CylinderMesh.new();face.top_radius=.362;face.bottom_radius=.362;face.height=.016;face.radial_segments=48
	face.material=_material(Color("b2b6a8"));plate.mesh=face;plate.rotation.x=PI*.5;plate.position=sign_at+Vector3(0,0,.032);add_child(plate)
	var ink:=Color("272824")
	_box(sign_at+Vector3(-.106,-.085,.051),Vector3(.060,.248,.014),ink)
	var points:=[Vector2(-.106,.038),Vector2(-.085,.103),Vector2(-.03,.137),Vector2(.112,.137)]
	for i in range(points.size()-1):
		var a: Vector2=points[i];var b: Vector2=points[i+1]
		_strut(sign_at+Vector3(a.x,a.y,.053),sign_at+Vector3(b.x,b.y,.053),.060,ink)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector2(.077,.224),Vector2(.193,.139),Vector2(.080,.053)]:
		st.set_normal(Vector3(0,0,1))
		st.add_vertex(sign_at+Vector3(p.x,p.y,.064))
	var c:=_material(ink).duplicate() as StandardMaterial3D
	c.cull_mode=BaseMaterial3D.CULL_DISABLED
	_geom(st,c)

func _field_boundaries()->void:
	if layout_seed<=0: return
	for i in 3:
		var z:=-16.-i*24.-float(posmod(layout_seed+i*3,4))*2.
		var x:=(1. if (i+layout_seed)%2==0 else -1.)*(39.4+float(posmod(layout_seed+i,3))*1.7)
		var p:=Vector2(x,z)
		var y:=elevation(p)
		_box(Vector3(x,y+.43,z),Vector3(.29,.62,4.2),Color("837d68"),true)
		for edge in [-2.1,0.,2.1]:
			var post:=Vector2(x,z+edge)
			_box(Vector3(x,elevation(post)+.45,post.y),Vector3(.29,.90,.24),Color("6d6857"))

func _landmarks() -> void:
	distant_castle=Castle.new()
	distant_castle.name="DistantCastle94"
	distant_castle.position=Vector3(CASTLE_SITE.x,elevation(CASTLE_SITE)-.96,CASTLE_SITE.y)
	distant_castle.rotation.y=.20
	distant_castle.assemble(_photo_material("roof",Color("63736f")))
	add_child(distant_castle)
	shadow_actor=Researcher.new()
	shadow_actor.visible=false
	add_child(shadow_actor)
	shadow_actor.static_shadows(false)


func inside_house(p: Vector2) -> bool:
	return is_instance_valid(bedroom) and bedroom.contains(p)

func house_blocked(p: Vector2,r: float) -> bool:
	return is_instance_valid(bedroom) and bedroom.blocked(p,r)

func eye_ground(p: Vector2) -> float:
	var y:=elevation(p)
	if not is_instance_valid(bedroom): return y
	var q:=bedroom.local(p)
	if bedroom.secret_revealed and Rect2(2.72,.60,2.86,1.50).has_point(q):
		return bedroom.position.y+.247
	if absf(q.x)<2.89 and q.y>=-2.42 and q.y<3.60:
		var ramp:=1.-smoothstep(2.53,3.57,q.y)
		return lerpf(y,bedroom.position.y+.25,ramp)
	return y

func mark(i: int) -> void:
	bulbs[i].material_override=_material(Color("acd283"),true)

func _atmosphere(dt: float,p: Vector2,found: int,clock: float) -> void:
	var desired: float=[0.,.16,.67,.83][clampi(found,0,3)]
	dusk=move_toward(dusk,desired,dt*.17)
	sky_mat.set_shader_parameter("dusk",dusk)
	geometry_grass.update_for(p,dusk,clock)
	sun.light_energy=lerpf(.84,.49,dusk)
	sun.light_color=Color("eae7df").lerp(Color("e7c7a4"),dusk)
	scene_env.ambient_light_color=Color("d1dae0").lerp(Color("a6b6ca"),dusk)
	scene_env.ambient_light_energy=lerpf(.49,.39,dusk)
	scene_env.fog_light_color=Color("929d9c").lerp(Color("73777e"),dusk)
	scene_env.fog_density=lerpf(.74,.88,dusk)
	if is_instance_valid(bedroom): bedroom.animate(dt,dusk)
	if is_instance_valid(distant_castle): distant_castle.update_dusk(dusk)
	shadow_actor.visible=found>=2 and dusk>=.33
	if not shadow_actor.visible: return
	var tempo:=floorf(clock*8.)*.125
	var q:=Vector2(12.0+sin(tempo*.8)*3.2,-70+cos(tempo*.69)*1.3)
	shadow_actor.position=Vector3(q.x,elevation(q),q.y)
	shadow_actor.rotation.y=.35+sin(tempo*.92)*.27
	shadow_actor.pose(tempo, .65 if absf(cos(tempo*.8))>.36 else 0.,false)
