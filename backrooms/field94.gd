extends Node3D

const Photo = preload("res://backrooms/photo94.gd")
const TYPE = preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const GRASS = preload("res://backrooms/grass94.gdshader")
const MEADOW = preload("res://backrooms/meadow94.gdshader")
const SKY = preload("res://backrooms/sky94.gdshader")
const SITES := [Vector2(-13,-22),Vector2(17,-44),Vector2(-21,-64)]
const STATION := Vector2(4,-85)
var blocks: Array[Rect2]=[]
var items: Array[Dictionary]=[]
var bulbs: Array[MeshInstance3D]=[]
var grass_mat: ShaderMaterial
var sky_mat: ShaderMaterial
var scene_env: Environment
var sun: DirectionalLight3D
var shadow_actor: Node3D
var dusk:=0.0
var photos:=false
var meadow_material: ShaderMaterial
var rng:=RandomNumberGenerator.new()
var palette: Dictionary={}

func _ready() -> void:
	rng.seed=947139
	photos=Photo.present()
	_light()
	_meadow()
	_grass()
	_verge()
	_roadside()
	_elevator()
	for i in 3:
		_house(SITES[i],i,true)
		_tape(SITES[i]+Vector2(4.4,3.1),i)
	_house(Vector2(-27,-35),2,false)
	_house(Vector2(27,-61),0,false)
	_house(Vector2(-30,-82),1,false)
	_house(Vector2(32,-81),2,false)
	_station()
	_landmarks()
	_atmosphere(0.0,Vector2.ZERO,0,0.0)

static func road_center(z: float) -> float:
	var a:=maxf(0.,-z)
	return 1.8*smoothstep(3.,14.,a)+10.4*smoothstep(10.,38.,a)-9.0*smoothstep(47.,72.,a)-3.2*smoothstep(73.,92.,a)

func elevation(p: Vector2) -> float:
	var h:=2.22*sin(p.x*.077+p.y*.050)*cos(p.y*.049)+1.44*sin(p.x*.153-p.y*.045)+1.27*cos(p.x*.068+p.y*.093)-.62
	h+=2.75*exp(-p.distance_squared_to(Vector2(-13.,-22.))/128.)
	h=lerpf(h,h*.47-.08,smoothstep(2.8,6.5,p.x)*smoothstep(-23.,-8.,p.y))
	var road_z: float=.22*sin(p.y*.055)+.17*sin(p.y*.155)
	h=lerpf(h,road_z,1.-smoothstep(2.86,5.8,absf(p.x-road_center(p.y))))
	for i in SITES.size():
		var f:=1.-smoothstep(4.65,11.0,p.distance_to(SITES[i]))
		h=lerpf(h,[2.05,.87,1.24][i],f)
	for q in [Vector2(-27,-35),Vector2(27,-61),Vector2(-30,-82),Vector2(32,-81)]:
		h=lerpf(h,.46,1.-smoothstep(4.1,7.65,p.distance_to(q)))
	h=lerpf(h,.16,1.-smoothstep(6.0,12.0,p.distance_to(STATION)))
	return h

func _light() -> void:
	scene_env=Environment.new()
	scene_env.background_mode=Environment.BG_SKY
	scene_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	scene_env.ambient_light_color=Color("b9d4e7");scene_env.ambient_light_energy=.48
	scene_env.fog_enabled=true;scene_env.fog_density=.016;scene_env.fog_sky_affect=0.
	scene_env.fog_light_color=Color("b6d3dc")
	sky_mat=Photo.sky_material(SKY,photos)
	var sky:=Sky.new()
	sky.process_mode=Sky.PROCESS_MODE_REALTIME
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky.sky_material=sky_mat;scene_env.sky=sky
	var e:=WorldEnvironment.new();e.environment=scene_env;add_child(e)
	sun=DirectionalLight3D.new()
	sun.light_color=Color("eee9df")
	sun.light_energy=.72
	sun.shadow_blur=2.3
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=54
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
	for z in range(-145,37,2):
		for x in range(-75,77,2):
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

func _blade_mesh() -> ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in (2 if photos else 3):
		var ang:=float(i)*PI*.52
		var right:=Vector3(cos(ang),0,sin(ang))
		if photos:
			for row in 2:
				var lo:=float(row)*.5
				var hi:=lo+.5
				for uv in [Vector2(0,lo),Vector2(1,lo),Vector2(1,hi),Vector2(0,lo),Vector2(1,hi),Vector2(0,hi)]:
					st.set_uv(uv)
					st.add_vertex(right*(uv.x-.5)*.87+Vector3(0,uv.y*.44,0))
			continue
		var base:=right*(float(i)-1.)*.066
		var mid:=base+Vector3(0,.20+.032*sin(i*2.1),0)+Vector3(-right.z,0,right.x)*.04
		var tip:=base+Vector3(-right.z*.115,.36+.063*cos(i*2.1),right.x*.115)
		for a in [[base-right*.034,Vector2(0,0)],[base+right*.034,Vector2(1,0)],[mid+right*.022,Vector2(1,.54)],[base-right*.034,Vector2(0,0)],[mid+right*.022,Vector2(1,.54)],[mid-right*.022,Vector2(0,.54)],[mid-right*.022,Vector2(0,.54)],[mid+right*.022,Vector2(1,.54)],[tip,Vector2(.5,1)]]:
			st.set_uv(a[1]);st.add_vertex(a[0])
	return st.commit()

func _grass() -> void:
	grass_mat=ShaderMaterial.new();grass_mat.shader=GRASS
	if photos:
		grass_mat.set_shader_parameter("use_photo",true)
		grass_mat.set_shader_parameter("blade_atlas",Photo.get_map("blades.png"))
	var blade:=_blade_mesh()
	for cz in range(-107,14,15):
		for cx in range(-52,53,13):
			var samples: Array[Transform3D]=[]
			var across:=absf(cx+6.5)
			for i in (520 if photos and across<16. else (318 if photos else 258)):
				var p:=Vector2(cx+rng.randf()*13.0,cz+rng.randf()*15.0)
				if absf(p.x-road_center(p.y))<2.85 or p.distance_to(STATION)<4.3: continue
				if photos and absf(p.x)>2.7 and sin(p.x*.66+p.y*.31)*cos(p.x*.17-p.y*.22)<-.61 and rng.randf()<.57: continue
				var inside:=false
				for q in SITES:
					if absf(p.x-q.x)<3.55 and absf(p.y-q.y)<3.5: inside=true;break
				if inside: continue
				var sc:=rng.randf_range(.45,1.15) if photos else rng.randf_range(.62,1.60)
				var basis:=Basis.from_scale(Vector3(sc,sc,sc)).rotated(Vector3.UP,rng.randf()*TAU)
				samples.append(Transform3D(basis,Vector3(p.x,elevation(p)-.045,p.y)))
			if samples.is_empty(): continue
			var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=blade;mm.instance_count=samples.size()
			for k in samples.size():
				mm.set_instance_transform(k,samples[k]);mm.set_instance_custom_data(k,Color(rng.randf(),rng.randf(),0,1))
			var batch:=MultiMeshInstance3D.new();batch.multimesh=mm;batch.material_override=grass_mat
			batch.extra_cull_margin=1.5;batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(batch)

func _verge() -> void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		for z in range(-95,3):
			var p:=Vector2(road_center(float(z))+2.68*side,z)
			var q:=Vector2(road_center(float(z+1))+2.68*side,z+1)
			for k in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				var w:=p.lerp(q,k.y)+Vector2(side*.12*k.x,0)
				var col:=Color("777264") if k.x<.5 else Color("4c4a3d")
				st.set_color(col)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(w.x,elevation(w)+.047,w.y))
	var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.roughness=.97;m.cull_mode=BaseMaterial3D.CULL_DISABLED
	_geom(st,m,false)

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
	_box(Vector3(p.x,base+.17,p.y),Vector3(6.50,.44,5.42),Color("807967"))
	var walls:=_box(Vector3(p.x,base+2.63,p.y),Vector3(6.22,5.0,5.08),siding,true)
	if photos: walls.material_override=_photo_material("siding",Color(["f3d790","d7cc9f","e4c996"][i]))
	for row in (0 if photos else 15):
		var y:=base+.29+row*.188
		_box(Vector3(p.x,y,p.y+2.568),Vector3(6.24,.042,.042),siding.darkened(.17))
		for side in [-1,1]:
			_box(Vector3(p.x+side*3.13,y,p.y),Vector3(.04,.043,5.15),siding.darkened(.16))
	for side in [-1,1]:
		var slant:=_box(Vector3(p.x+side*1.61,base+5.95,p.y),Vector3(3.80,.16,5.56),roof)
		slant.rotate_z(-side*.46)
		if photos: slant.material_override=_photo_material("roof",Color(["c9b0a1","b6c4bf","bfaaa0"][i]))
		_box(Vector3(p.x+side*3.105,base+2.64,p.y+2.59),Vector3(.13,4.96,.102),frame)
		for w in [-1,1]:
			if w!=side: continue
			_window(Vector3(p.x+w*1.87,base+1.83,p.y+2.615),frame)
			_window(Vector3(p.x+w*1.87,base+3.91,p.y+2.615),frame)
	var g:=SurfaceTool.new();g.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1,-1]:
		var z: float=p.y+side*2.55
		for p3 in [Vector3(p.x-3.08,base+5.09,z),Vector3(p.x,base+6.73,z),Vector3(p.x+3.08,base+5.09,z)]: g.add_vertex(p3)
	g.generate_normals()
	var gm:=StandardMaterial3D.new();gm.albedo_color=siding;gm.cull_mode=BaseMaterial3D.CULL_DISABLED
	var peak:=_geom(g,gm)
	if photos:
		var peak_mat:=_photo_material("siding",Color(["f3d790","d7cc9f","e4c996"][i])).duplicate() as StandardMaterial3D
		peak_mat.cull_mode=BaseMaterial3D.CULL_DISABLED;peak.material_override=peak_mat
		_box(Vector3(p.x,base+6.78,p.y),Vector3(.16,.097,5.62),Color("645a4e"))
		for side in [-1,1]:
			_box(Vector3(p.x+side*3.21,base+5.19,p.y),Vector3(.095,.095,5.69),Color("716657"))
			_box(Vector3(p.x+side*3.17,base+1.78,p.y+2.58),Vector3(.058,2.66,.059),Color("807564"))
	_box(Vector3(p.x,base+1.34,p.y+2.59),Vector3(1.22,2.19,.12),frame)
	_box(Vector3(p.x,base+1.33,p.y+2.66),Vector3(.99,2.02,.07),Color("55634c"))
	_box(Vector3(p.x+.35,base+1.30,p.y+2.71),Vector3(.085,.09,.07),Color("bea16a"))
	_box(Vector3(p.x,base+.16,p.y+3.04),Vector3(2.32,.30,.86),Color("ac9573"))
	_box(Vector3(p.x,base+.06,p.y+3.56),Vector3(2.22,.11,.34),Color("ad9b7d"))
	_box(Vector3(p.x+2.02,base+6.38,p.y-.48),Vector3(.50,1.18,.52),Color("7e5747"))
	_box(Vector3(p.x+2.02,base+6.97,p.y-.48),Vector3(.64,.14,.63),Color("58473e"))
	var side_trim:=_box(Vector3(p.x,base+2.61,p.y+2.58),Vector3(6.23,.091,.055),frame.darkened(.39))
	side_trim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	_box(Vector3(p.x,y+1.48,p.y),Vector3(8.3,2.95,5.71),Color("665c4a"),true)
	_box(Vector3(p.x,y+3.09,p.y),Vector3(8.75,.23,6.15),Color("474740"))
	_box(Vector3(p.x,y+1.33,p.y+2.93),Vector3(2.22,2.58,.11),Color("a39b7d"))
	_box(Vector3(p.x,y+1.29,p.y+3.01),Vector3(2.01,2.44,.10),Color("344140"))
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
	for z in [-18.,-27.,-37.,-48.,-59.,-71.,-82.]:
		for side in [-1.,1.]:
			var p:=Vector2(road_center(z)+side*3.46,z)
			var h:=elevation(p)
			_box(Vector3(p.x,h+.31,p.y),Vector3(.115,.62,.115),Color("b6aa93"))
			_box(Vector3(p.x,h+.51,p.y+.062),Vector3(.092,.105,.021),Color("796c52"))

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

func _landmarks() -> void:
	var far:=Vector2(43,-137)
	var top:=elevation(far)+1.5
	_box(Vector3(far.x,top+3.1,far.y),Vector3(12,6.2,6),Color("625f51"))
	for side in [-1,1]:
		_box(Vector3(far.x+side*5.6,top+5.2,far.y+.45),Vector3(3.0,10.4,3.5),Color("665f53"))
		for row in [-1,0,1]:
			_box(Vector3(far.x+side*5.6+row*.95,top+10.57,far.y+1.7),Vector3(.63,1.14,.79),Color("665f53"))
	if photos:
		for side in [-1,1]:
			_box(Vector3(far.x+side*5.6,top+8.05,far.y+2.218),Vector3(.56,1.54,.065),Color("37392e"))
		for slit in [-2.3,0,2.3]:
			_box(Vector3(far.x+slit,top+3.8,far.y+3.043),Vector3(.54,1.12,.067),Color("49463a"))
	shadow_actor=Node3D.new();add_child(shadow_actor)
	var head:=_box(Vector3(0,1.66,0),Vector3(.35,.37,.33),Color("3d3328"))
	var torso:=_box(Vector3(0,1.11,0),Vector3(.51,.62,.28),Color("473526"))
	var arm:=_box(Vector3(-.32,1.12,0),Vector3(.13,.49,.16),Color("473526"))
	var arm2:=_box(Vector3(.32,1.12,0),Vector3(.13,.49,.16),Color("473526"))
	var leg:=_box(Vector3(-.14,.43,0),Vector3(.14,.81,.16),Color("3e372b"))
	var leg2:=_box(Vector3(.14,.43,0),Vector3(.14,.81,.16),Color("3e372b"))
	for m in [head,torso,arm,arm2,leg,leg2]: m.reparent(shadow_actor)

func mark(i: int) -> void:
	bulbs[i].material_override=_material(Color("acd283"),true)

func _atmosphere(dt: float,p: Vector2,found: int,clock: float) -> void:
	var desired: float=[0.,.16,.67,.83][clampi(found,0,3)]
	dusk=move_toward(dusk,desired,dt*.17)
	sky_mat.set_shader_parameter("dusk",dusk)
	grass_mat.set_shader_parameter("walker",p)
	grass_mat.set_shader_parameter("dusk",dusk)
	sun.light_energy=lerpf(.72,.43,dusk)
	sun.light_color=Color("eae7df").lerp(Color("e7c7a4"),dusk)
	scene_env.ambient_light_color=Color("d9e0dc").lerp(Color("bac0cb"),dusk)
	scene_env.ambient_light_energy=lerpf(.67,.46,dusk)
	scene_env.fog_light_color=Color("b7b09a").lerp(Color("8f806e"),dusk)
	shadow_actor.visible=found>=2 and dusk>=.33
	var tempo:=floorf(clock*4.)*.25
	var q:=Vector2(12.0+sin(tempo*.8)*3.2,-70+cos(tempo*.69)*1.3)
	shadow_actor.position=Vector3(q.x,elevation(q),q.y)
	shadow_actor.rotation.y=sin(tempo*2.3)*.27
