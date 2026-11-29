extends Node3D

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
var rng:=RandomNumberGenerator.new()
var palette: Dictionary={}

func _ready() -> void:
	rng.seed=947139
	_light()
	_meadow()
	_grass()
	_road(3,-96,2.45)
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

func elevation(p: Vector2) -> float:
	var h:=2.65*sin(p.x*.077+p.y*.050)*cos(p.y*.049)+1.73*sin(p.x*.153-p.y*.045)+1.37*cos(p.x*.068+p.y*.093)-.7
	h=lerpf(h,-.08,1.-smoothstep(2.65,8.5,absf(p.x)))
	for i in SITES.size():
		var f:=1.-smoothstep(4.65,11.0,p.distance_to(SITES[i]))
		h=lerpf(h,[.30,.72,.15][i],f)
	for q in [Vector2(-27,-35),Vector2(27,-61),Vector2(-30,-82),Vector2(32,-81)]:
		h=lerpf(h,.46,1.-smoothstep(4.1,7.65,p.distance_to(q)))
	h=lerpf(h,.16,1.-smoothstep(6.0,12.0,p.distance_to(STATION)))
	return h

func _light() -> void:
	scene_env=Environment.new()
	scene_env.background_mode=Environment.BG_SKY
	scene_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	scene_env.ambient_light_color=Color("b9d4e7");scene_env.ambient_light_energy=.48
	scene_env.fog_enabled=true;scene_env.fog_density=.005;scene_env.fog_sky_affect=0.
	scene_env.fog_light_color=Color("b6d3dc")
	sky_mat=ShaderMaterial.new();sky_mat.shader=SKY
	var sky:=Sky.new()
	sky.process_mode=Sky.PROCESS_MODE_REALTIME
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky.sky_material=sky_mat;scene_env.sky=sky
	var e:=WorldEnvironment.new();e.environment=scene_env;add_child(e)
	sun=DirectionalLight3D.new()
	sun.light_color=Color("fff1c5")
	sun.light_energy=.86
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=54
	add_child(sun)
	sun.rotation_degrees=Vector3(-43,-29,0)

func _material(color: Color, lit: bool=false) -> StandardMaterial3D:
	var k:=color.to_html()+str(lit)
	if palette.has(k): return palette[k]
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=.88
	m.emission_enabled=lit;m.emission=color;m.emission_energy_multiplier=.74
	palette[k]=m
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
				st.set_uv(p*.21);st.add_vertex(Vector3(p.x,y,p.y))
	st.generate_normals()
	var m:=ShaderMaterial.new();m.shader=MEADOW
	_geom(st,m,false)

func _blade_mesh() -> ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var ang:=float(i)*TAU/3.0
		var right:=Vector3(cos(ang),0,sin(ang))
		var base:=right*(float(i)-1.)*.066
		var mid:=base+Vector3(0,.20+.032*sin(i*2.1),0)+Vector3(-right.z,0,right.x)*.04
		var tip:=base+Vector3(-right.z*.115,.36+.063*cos(i*2.1),right.x*.115)
		for a in [[base-right*.034,Vector2(0,0)],[base+right*.034,Vector2(1,0)],[mid+right*.022,Vector2(1,.54)],[base-right*.034,Vector2(0,0)],[mid+right*.022,Vector2(1,.54)],[mid-right*.022,Vector2(0,.54)],[mid-right*.022,Vector2(0,.54)],[mid+right*.022,Vector2(1,.54)],[tip,Vector2(.5,1)]]:
			st.set_uv(a[1]);st.add_vertex(a[0])
	return st.commit()

func _grass() -> void:
	grass_mat=ShaderMaterial.new();grass_mat.shader=GRASS
	var blade:=_blade_mesh()
	for cz in range(-107,14,15):
		for cx in range(-52,53,13):
			var samples: Array[Transform3D]=[]
			for i in 258:
				var p:=Vector2(cx+rng.randf()*13.0,cz+rng.randf()*15.0)
				if absf(p.x)<1.46 or p.distance_to(STATION)<4.3: continue
				var inside:=false
				for q in SITES:
					if absf(p.x-q.x)<3.55 and absf(p.y-q.y)<3.5: inside=true;break
				if inside: continue
				var sc:=rng.randf_range(.62,1.60)
				var basis:=Basis.from_scale(Vector3(sc,sc,sc)).rotated(Vector3.UP,rng.randf()*TAU)
				samples.append(Transform3D(basis,Vector3(p.x,elevation(p)-.045,p.y)))
			if samples.is_empty(): continue
			var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=blade;mm.instance_count=samples.size()
			for k in samples.size():
				mm.set_instance_transform(k,samples[k]);mm.set_instance_custom_data(k,Color(rng.randf(),0,0,1))
			var batch:=MultiMeshInstance3D.new();batch.multimesh=mm;batch.material_override=grass_mat
			batch.extra_cull_margin=1.5;batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(batch)

func _road(first: int,last: int,width: float) -> void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(last,first):
		var a:=width*.5+sin(z*.37)*.10
		var b:=width*.5+sin((z+1)*.37)*.10
		var pts:=[Vector2(-a,z),Vector2(a,z),Vector2(b,z+1),Vector2(-b,z+1)]
		for j in [0,1,2,0,2,3]:
			var p: Vector2=pts[j]
			st.set_color(Color("847453").lerp(Color("aa9a73"),.5+sin(p.y*1.82+p.x*2.3)*.31))
			st.add_vertex(Vector3(p.x,elevation(p)+.026,p.y))
	st.generate_normals()
	var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.roughness=.98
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
	var siding:=Color(["dc9b67","adbda0","d8c28c"][i])
	var frame:=Color("e9e0c3")
	var roof:=Color(["795244","617169","8e584c"][i])
	_box(Vector3(p.x,base+.17,p.y),Vector3(6.50,.44,5.42),Color("807967"))
	_box(Vector3(p.x,base+1.62,p.y),Vector3(6.22,2.98,5.08),siding,true)
	for row in range(15):
		var y:=base+.29+row*.188
		_box(Vector3(p.x,y,p.y+2.568),Vector3(6.24,.042,.042),siding.darkened(.17))
		for side in [-1,1]:
			_box(Vector3(p.x+side*3.13,y,p.y),Vector3(.04,.043,5.15),siding.darkened(.16))
	for side in [-1,1]:
		var slant:=_box(Vector3(p.x+side*1.61,base+3.93,p.y),Vector3(3.80,.16,5.56),roof)
		slant.rotate_z(-side*.46)
		_box(Vector3(p.x+side*3.105,base+1.64,p.y+2.59),Vector3(.13,2.94,.102),frame)
		for w in [-1,1]:
			if w!=side: continue
			_window(Vector3(p.x+w*1.87,base+1.83,p.y+2.615),frame)
	var g:=SurfaceTool.new();g.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1,-1]:
		var z: float=p.y+side*2.55
		for p3 in [Vector3(p.x-3.08,base+3.07,z),Vector3(p.x,base+4.71,z),Vector3(p.x+3.08,base+3.07,z)]: g.add_vertex(p3)
	g.generate_normals()
	var gm:=StandardMaterial3D.new();gm.albedo_color=siding;gm.cull_mode=BaseMaterial3D.CULL_DISABLED;_geom(g,gm)
	_box(Vector3(p.x,base+1.34,p.y+2.59),Vector3(1.22,2.19,.12),frame)
	_box(Vector3(p.x,base+1.33,p.y+2.66),Vector3(.99,2.02,.07),Color("55634c"))
	_box(Vector3(p.x+.35,base+1.30,p.y+2.71),Vector3(.085,.09,.07),Color("bea16a"))
	_box(Vector3(p.x,base+.16,p.y+3.04),Vector3(2.32,.30,.86),Color("ac9573"))
	_box(Vector3(p.x,base+.06,p.y+3.56),Vector3(2.22,.11,.34),Color("ad9b7d"))
	_box(Vector3(p.x+2.02,base+4.36,p.y-.48),Vector3(.50,1.18,.52),Color("7e5747"))
	_box(Vector3(p.x+2.02,base+4.95,p.y-.48),Vector3(.64,.14,.63),Color("58473e"))
	if active: _sign(Vector3(p.x,base+2.71,p.y+2.63),"NUMBER 0%d"%(i+1),1.06,.0035)

func _window(at: Vector3,frame: Color) -> void:
	_box(at,Vector3(1.19,1.10,.085),frame)
	_box(at+Vector3(0,0,.051),Vector3(1.00,.91,.045),Color("283b3d"))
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

func _landmarks() -> void:
	for index in 12:
		var p:=Vector2(-3.6 if index%2==0 else 3.6,-6-index*7.6)
		var h:=elevation(p)
		_box(Vector3(p.x,h+.36,p.y),Vector3(.13,.73,.13),Color("8a7652"))
		_box(Vector3(p.x,h+.64,p.y+.054),Vector3(.12,.16,.04),Color("d6b475"))
	var far:=Vector2(24,-127)
	var top:=elevation(far)+1.5
	_box(Vector3(far.x,top+3.1,far.y),Vector3(12,6.2,6),Color("887c75"))
	for side in [-1,1]:
		_box(Vector3(far.x+side*5.6,top+5.2,far.y+.45),Vector3(3.0,10.4,3.5),Color("877e73"))
		for row in [-1,0,1]:
			_box(Vector3(far.x+side*5.6+row*.95,top+10.57,far.y+1.7),Vector3(.63,1.14,.79),Color("877e73"))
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
	sun.light_energy=lerpf(.84,.61,dusk)
	sun.light_color=Color("fff2cf").lerp(Color("ffb583"),dusk)
	scene_env.ambient_light_color=Color("c4d9ed").lerp(Color("afb0ce"),dusk)
	scene_env.ambient_light_energy=lerpf(.48,.39,dusk)
	scene_env.fog_light_color=Color("bdced5").lerp(Color("b88782"),dusk)
	shadow_actor.visible=found>=2 and dusk>=.33
	var tempo:=floorf(clock*4.)*.25
	var q:=Vector2(12.0+sin(tempo*.8)*3.2,-70+cos(tempo*.69)*1.3)
	shadow_actor.position=Vector3(q.x,elevation(q),q.y)
	shadow_actor.rotation.y=sin(tempo*2.3)*.27
