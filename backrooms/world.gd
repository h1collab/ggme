extends Node3D

const RecorderProp=preload("res://backrooms/recorder_prop.gd")
const Elevator324=preload("res://backrooms/c324.gd")
const C324:=324
const AfterRoute=preload("res://backrooms/afterlight/route.gd")
const AfterSet=preload("res://backrooms/afterlight/set.gd")
const BreakerProp=preload("res://backrooms/breaker_prop.gd")
const Depths = preload("res://backrooms/liminal.gd")
const Blackout = preload("res://backrooms/blackout0.gd")
const Photo = preload("res://backrooms/photo94.gd")
const FIELD_SKY = preload("res://backrooms/sky94.gdshader")
const Layout=preload("res://backrooms/run_layout.gd")
const Terminal=preload("res://backrooms/terminal_room.gd")
const Field = preload("res://backrooms/field94.gd")
const Skinstealer = preload("res://backrooms/skinstealer.gd")
const HALL_FACE=preload("res://backrooms/smiler_hall_reference.jpg")
const HALL_FACE_SHADER=preload("res://backrooms/smiler_hall_reference.gdshader")
const WALLPAPER=preload("res://backrooms/lobby/paper_relief.webp")
const CEILING_TILE=preload("res://backrooms/lobby/acoustic_tile.webp")
const CARPET_SCAN=preload("res://backrooms/lobby/scan.webp")
const CARPET=preload("res://backrooms/lobby/carpet.webp")
const COMPAT=preload("res://backrooms/lobby_compat.gdshader")
const SURFACE = preload("res://backrooms/world.gdshader")
const TYPE = preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const CELL = 6.0
const MAP_ZERO = [
	"###############",
	"#S...#.....#..#",
	"#.##.#.###.#A.#",
	"#......#......#",
	"###.##.#.##.#.#",
	"#B..#.....#...#",
	"#.#.#.###.###.#",
	"#.#...........#",
	"#.###.#.##.##.#",
	"#.....#..C.#.E#",
	"###############",
]
const MAP_ONE = [
	"#############",
	"#S....#....E#",
	"#..##...##..#",
	"#...A.......#",
	"##..#.#..#.##",
	"#.........B.#",
	"#..#..##.#..#",
	"#...C.......#",
	"#############",
]
const COURSE = [
	Vector2(-1.31, 19),Vector2(1.28,31),Vector2(-1.31,43),Vector2(1.28,56),
	Vector2(-1.31,70),Vector2(1.28,84),Vector2(-1.31,99),Vector2(1.28,113)
]
var blocks: Array[Rect2]=[]
const LOBBY_BIN_RADIUS:=.75
var lobby_collision_bins:Dictionary={}
var items: Array[Dictionary]=[]
var batches: Dictionary={}
var materials: Dictionary={}
var terminal:Terminal
var spawn := Vector2.ZERO
var spawn_yaw := 0.0
var map: Array=[]
var zone := -1
var is_title_set:=false
var compat_lobby:=false
var recovery_profile:=false
var lobby_row:=0
var lobby_phase:=0
var layout_seed:=0
var hall_course:Array[Vector2]=[]
var pieces: Array[Node3D]=[]
var hunter: Node3D
var skinstealer: Skinstealer
var hall_smiler:MeshInstance3D
var hall_smiler_material:ShaderMaterial
var door: Node3D
var lift_floor: Label3D
var lift_panels: Array[Node3D]=[]
var lift_daylight: OmniLight3D
var lift_button: MeshInstance3D
var field: Field
var switches: Array[BreakerProp]=[]
var breaker_env: Environment
var zero_lamps: Array[Dictionary]=[]
var red_lamps:Array[OmniLight3D]=[]
var red_base:Array[float]=[]
var lobby_lightmap: ImageTexture
var lobby_edges: Array[Rect2]=[]
var lobby_contact_map: ImageTexture
var zero_event: Blackout
var depths: Depths
var c324: Elevator324
var afterlight:AfterSet
var decor := RandomNumberGenerator.new()

func _init(level: int, seed_value:int=0, preview:bool=false, stagger:bool=false, mobile_safe:bool=false, recovery:bool=false) -> void:
	zone=level
	is_title_set=preview and zone==0
	recovery_profile=recovery
	compat_lobby=mobile_safe and zone==0 and not preview
	layout_seed=seed_value
	if AfterRoute.index(zone)>=0:
		afterlight=AfterSet.new(zone)
		map=afterlight.plan
		add_child(afterlight)
		return
	if zone==C324:
		c324=Elevator324.new()
		add_child(c324)
		spawn=Elevator324.SPAWN
		spawn_yaw=Elevator324.SPAWN_YAW
		return
	if zone in [Depths.POOL,Depths.COURT]:
		depths=Depths.new(zone,layout_seed)
		add_child(depths)
		return
	if zone==94:
		field=Field.new();field.layout_seed=layout_seed;field.staged=stagger;field.light_profile=recovery;add_child(field)
		spawn=Vector2(0,-.78)
		return
	decor.seed=6803+zone*311
	_palette()
	_env()
	if is_title_set:
		_title_lobby()
		_flush()
		return
	match zone:
		-1:
			terminal=Terminal.new()
			add_child(terminal)
			terminal.assemble(self)
		0:
			map=Layout.grid(MAP_ZERO,Layout.LOBBY,layout_seed)
			if stagger: return
			while not build_lobby_batch(map.size()): pass
		1: _hall()
		2: _grid(Layout.grid(MAP_ONE,Layout.GARAGE,layout_seed))
		3: _lift()
	_flush()

func _palette() -> void:
	var sets := {
		-1:["909784","5d655b","a7a899","8b9188","676d67","384046","bbc9c4","d8e1ba","747e6e"],
		0:["cbb77d","b8aa86","b4a57f","978357","8e845f","77664d","b5ac7a","fff5d3","6d634f"],
		1:["a18d85","6d5c5a","87807a","90837b","847a74","4f4946","a62f33","ff6954","55524c"],
		2:["77796d","5e6159","646861","686b62","66706c","414e50","aa8343","c6e5ed","393f39"],
		3:["696b52","4f554b","747269","686b5a","595d51","515445","baa467","ffdb9b","42493f"],
	}
	var index:=zone
	var col: Array=sets[index]
	for i in 9:
		var m := ShaderMaterial.new()
		m.shader=COMPAT if zone==0 else SURFACE
		m.set_shader_parameter("tint",Color(col[i]))
		if zone!=0:
			m.set_shader_parameter("lamp",Color(["ffe1ad","ff654b","b6c4b0","ffe2a6"][index] if index>=0 else "d8e7d3"))
			m.set_shader_parameter("zone",zone)
		m.set_shader_parameter("surface",mini(i,5) if i<6 else (5 if i==8 else 3))
		if zone==0:
			m.set_shader_parameter("carpet_data",CARPET)
			if i==1:
				m.set_shader_parameter("flat_carpet_scan",CARPET_SCAN)
			if i==0: m.set_shader_parameter("room_finish",WALLPAPER)
			if i==2: m.set_shader_parameter("room_finish",CEILING_TILE)
		elif not recovery_profile and zone in [1,2] and i in [3,4]:
			_wall_maps(m,"hall_plaster" if i==3 else "hall_terrazzo")
		materials[i]=m
	materials[9]=_flat(Color(col[7]),true)
	if zone==0:
		var fixture:=ShaderMaterial.new()
		fixture.shader=COMPAT
		fixture.set_shader_parameter("tint",Color(col[7]))
		fixture.set_shader_parameter("surface",6)
		materials[9]=fixture
	materials[10]=_flat(Color("141519"))
	materials[11]=_flat(Color("771b16"),true)
	materials[12]=_flat(Color("53bd86"),true)
	materials[13]=_flat(Color("e9af52"),true)
	if zone in [0,1]:
		materials[14]=_flat(Color("a29980" if zone==0 else "645b51"))
		materials[15]=_flat(Color("494438" if zone==0 else "232321"))
	if zone==1:
		for definition in [[16,"68615b",7],[17,"35322f",8],[18,"ffa390",9]]:
			var mat:=ShaderMaterial.new()
			mat.shader=SURFACE
			mat.set_shader_parameter("tint",Color(definition[1]))
			mat.set_shader_parameter("zone",1)
			mat.set_shader_parameter("surface",definition[2])
			materials[definition[0]]=mat
		materials[19]=_flat(Color("8f9490"))
		materials[19].metallic=.31
		materials[19].roughness=.54
		materials[20]=_flat(Color("a0a296"))
		materials[21]=_flat(Color("252923"))
		materials[22]=_flat(Color("a18450"))
		materials[23]=_flat(Color("674c42"))
		materials[24]=_flat(Color("7b8882"))
		materials[24].metallic=.21
		materials[24].roughness=.59
		materials[25]=_flat(Color("747b6f"))

func _wall_maps(mat:ShaderMaterial,id:String)->void:
	if not ResourceLoader.exists(Photo.ROOT+id+".jpg") or not ResourceLoader.exists(Photo.ROOT+id+"_n.jpg"): return
	mat.set_shader_parameter("wall_scan",Photo.get_map(id+".jpg"))
	mat.set_shader_parameter("wall_bump",Photo.get_map(id+"_n.jpg"))
	mat.set_shader_parameter("use_wall_scan",true)

func _flat(color: Color, lit: bool=false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=.78
	m.emission_enabled=lit
	m.emission=color
	m.emission_energy_multiplier=.8
	return m

func _env() -> void:
	var index:=zone
	var e := Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color(["302915","290e12","121b1a","191c15"][index] if index>=0 else "14181c")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color(["ebddba","b95d55","a1b8ac","cbba86"][index] if index>=0 else "d4e0d4")
	e.ambient_light_energy=[.27,.29,.41,.54][index] if index>=0 else .37
	e.fog_enabled=true
	e.fog_light_color=e.background_color
	e.fog_light_energy=1.0
	e.fog_density=[.006,.020,.013,.005][index] if index>=0 else .004
	if zone==3:
		e.background_mode=Environment.BG_SKY
		e.fog_sky_affect=0.
		var sky:=Sky.new()
		var sky_mat:=Photo.sky_material(FIELD_SKY,not recovery_profile and Photo.present())
		sky.sky_material=sky_mat;sky.radiance_size=Sky.RADIANCE_SIZE_64
		e.sky=sky
	var w := WorldEnvironment.new()
	w.environment=e
	add_child(w)
	if zone==0: breaker_env=e

func _box(at: Vector3, size: Vector3, id: int, hit: bool=false) -> void:
	if not batches.has(id): batches[id]=[]
	batches[id].append(Transform3D(Basis.from_scale(size),at))
	if hit: blocks.append(Rect2(Vector2(at.x,at.z)-Vector2(size.x,size.z)/2,Vector2(size.x,size.z)))

func prop(parent: Node3D, at: Vector3, size: Vector3, id: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size=size
	bm.material=materials[id]
	m.mesh=bm
	m.position=at
	parent.add_child(m)
	return m

func _flush(limit:int=0) -> void:
	var ids:=batches.keys()
	var count:=ids.size() if limit<=0 else mini(limit,ids.size())
	for j in count:
		var id:Variant=ids[j]
		var bm := BoxMesh.new()
		bm.size=Vector3.ONE
		bm.material=materials[id]
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=bm
		mm.instance_count=batches[id].size()
		for i in mm.instance_count: mm.set_instance_transform(i,batches[id][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh=mm
		if zone==0 and id in [0,1,2,5,9]: mi.layers=2
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if zone==0 and not compat_lobby and id in [0,2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		batches.erase(id)

func _label(at: Vector3, words: String, width: float, h: float, rot: float=0.0, color: String="dfd8b0", backing: String="252922") -> void:
	var mat:=_flat(Color(backing),true)
	mat.emission_energy_multiplier=.20
	var plate:=Node3D.new()
	add_child(plate)
	plate.position=at
	plate.rotation.y=rot
	var panel:=MeshInstance3D.new()
	var shape:=BoxMesh.new()
	shape.size=Vector3(width,h,.035)
	shape.material=mat
	panel.mesh=shape
	plate.add_child(panel)
	var text:=Label3D.new()
	text.text=words
	text.font=TYPE
	text.font_size=75
	text.pixel_size=minf(h*.010,width/(float(maxi(words.length(),4))*39.0))
	text.modulate=Color(color)
	text.outline_size=0
	text.no_depth_test=false
	text.position=Vector3(0,0,.020)
	plate.add_child(text)

func _tube(x: float,z: float,y: float, long: bool=false, red: bool=false) -> void:
	var s := Vector3(1.7,.10,.47) if not long else Vector3(.46,.11,1.83)
	if red: s=Vector3(1.7,.112,.47) if not long else Vector3(.52,.128,1.86)
	if zone==0: s=Vector3(1.77,.104,.612) if not long else Vector3(.612,.104,1.77)
	_box(Vector3(x,y,z),s,16 if red else 5)
	if zone==0 or red:
		var open_face:=Vector3(s.x-.064,.025,s.z-.064)
		_box(Vector3(x,y-.068,z),open_face,15)
		if zone==0:
			# Thin silver rails and transverse louvers occlude the light strips at a grazing angle.
			var trim:=Vector3(.034,.023,s.z*.98) if long else Vector3(s.x*.98,.023,.034)
			for sign_side in [-1.,1.]:
				var edge:=Vector3(sign_side*s.x*.468,0.,0.) if long else Vector3(0.,0.,sign_side*s.z*.468)
				_box(Vector3(x,y-.069,z)+edge,trim,14)
			for slot in [-.58,-.38,-.19,0.,.19,.38,.58]:
				var center:=Vector3(x,y-.092,z+slot) if long else Vector3(x+slot,y-.092,z)
				var fin:=Vector3(s.x*.862,.030,.011) if long else Vector3(.011,.030,s.z*.862)
				_box(center,fin,14)
		for side in ([-1.53,-.51,.51,1.53] if zone==0 else [-1.,1.]):
			var across:=Vector3(side*s.x*.212,0,0) if long else Vector3(0,0,side*s.z*.212)
			var width:=.048 if zone==0 else .106
			var bulb:=Vector3(width,.031,s.z*.81) if long else Vector3(s.x*.81,.031,width)
			_box(Vector3(x,y-.083,z)+across,bulb,18 if red else 9)
			# Metal end plates contain the tubes and cover the gap to the ceiling grid.
			if zone==0 and absf(side)<1.: continue
			var end_sign:=signf(side)
			var fore:=Vector3(0,0,end_sign*s.z*.447) if long else Vector3(end_sign*s.x*.447,0,0)
			var end:=Vector3(s.x*.93,.043,.051) if long else Vector3(.051,.043,s.z*.93)
			_box(Vector3(x,y-.078,z)+fore,end,14)
		if red:
			for k in [-2,-1,0,1,2]:
				_box(Vector3(x,y-.103,z+k*.252),Vector3(s.x,.014,.024),16)
	else:
		var face:=s-Vector3(.15,.04,.15)
		_box(Vector3(x,y-.067,z),face,9)
		for side in [-1,1]:
			if long: _box(Vector3(x+side*s.x*.275,y-.105,z),Vector3(.028,.025,s.z*.83),8)
			else: _box(Vector3(x,y-.105,z+side*s.z*.275),Vector3(s.x*.83,.025,.028),8)

func _light(pos: Vector3,c: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color=c
	l.light_energy=energy
	l.omni_range=reach
	l.omni_attenuation=1.65
	add_child(l)
	l.position=pos
	if zone==0:
		l.light_cull_mask=1 # Keep real light on props; room surfaces have topology-aware spill.
		zero_lamps.append({"node":l,"energy":energy,"band":Blackout.band(Vector2(pos.x,pos.z))})
	elif zone==1 and pos.z>=4. and (int(pos.z)-4)%6==0:
		red_lamps.append(l)
		red_base.append(energy)

static func red_signal(z:float,clock:float)->float:
	if clock<0.: return 1.
	return .79+.21*sin(TAU*.72*clock-.17*z)

func pulse_hall(clock:float,steady:bool)->void:
	if zone!=1: return
	var t:float=-1. if steady else fmod(clock,125./.72)
	for id in materials:
		var mat:=materials[id] as ShaderMaterial
		if mat!=null: mat.set_shader_parameter("hall_clock",t)
	for i in red_lamps.size():
		red_lamps[i].light_energy=red_base[i]*red_signal(red_lamps[i].position.z,t)

func blackout_lights(clock: float) -> void:
	if zone!=0: return
	for i in range(10):
		var shader:=materials[i] as ShaderMaterial
		if shader: shader.set_shader_parameter("breaker_clock",clock)
	for record in zero_lamps:
		var at: float=Blackout.GROUP_TICKS[record.band]
		var gain:=1.-smoothstep(at,at+.34,clock)
		var light: OmniLight3D=record.node
		light.light_energy=record.energy*gain
		light.visible=gain>.002
	var dimmed:=smoothstep(.13,2.24,clock)
	breaker_env.ambient_light_energy=lerpf(.27,.015,dimmed)
	breaker_env.fog_light_energy=lerpf(1.,.055,dimmed)

func build_lobby_batch(rows:int=2)->bool:
	if lobby_phase==0:
		var end:=mini(map.size(),lobby_row+rows)
		for y in range(lobby_row,end): _grid_row(y,3.06)
		lobby_row=end
		if lobby_row>=map.size(): lobby_phase=1
		return false
	if lobby_phase==1:
		_lobby_optics()
		_bin_lobby_collisions()
		lobby_phase=2
		return false
	if lobby_phase==2:
		_bake_carpet_contact()
		zero_event=Blackout.new()
		add_child(zero_event)
		lobby_phase=3
		return false
	if lobby_phase==3:
		# Do not upload all MultiMesh buffers in the same process frame.
		_flush(3)
		if not batches.is_empty(): return false
		lobby_phase=4
	return true

func _grid(layout:Array)->void:
	map=layout
	for y in map.size(): _grid_row(y,3.87)
	if zone==2:
		_report(center(Vector2i(9,1)))
		_entity()

func _grid_row(y:int,h:float)->void:
	for x in map[y].length():
		var c:=Vector2i(x,y)
		var ch: String=map[y][x]
		if ch=="#": continue
		var p:=center(c)
		_box(Vector3(p.x,-.11,p.y),Vector3(6,.20,6),1 if zone==0 else 4)
		_box(Vector3(p.x,h+.10,p.y),Vector3(6,.20,6),2)
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if not open(c+d):
				var edge:=p+Vector2(d)*3.03
				var thick:=Vector3(.22,h,6.18) if d.x else Vector3(6.18,h,.22)
				_box(Vector3(edge.x,h/2,edge.y),thick,0 if zone==0 else 3,true)
				if zone==0:
					_lobby_skirt(edge,Vector2(thick.x,thick.z))
				else:
					_box(Vector3(edge.x-float(d.x)*.135,.10,edge.y-float(d.y)*.135),Vector3(thick.x+.105,.20,thick.z+.10),5)
				if zone==2 and (x*3+y*5+absi(d.x))%4==0:
					_garage_wall_services(edge,d)
				if zone==0 and (x*9+y*5+absi(d.x))%5==0:
					_lobby_outlet(edge,d)
				if zone==0 and (x*11+y*7+absi(d.y))%13==1:
					_lobby_vent(edge,d,h)
		if zone==0:
			if (x+y*2)%7!=1:
				_tube(p.x,p.y,h-.085,(x+y)%3!=0)
				if ch!="." or (x*2+y)%3==0: _light(Vector3(p.x,h-.28,p.y),Color("fff2d4"),.48,6.3)
			if ch=="." and (x*7+y*3)%17==0: _stub(p,h)
		else:
			if (x+y*2)%4!=1:
				_tube(p.x,p.y,h-.30,true)
				if (x+y)%3==0 or ch!=".": _light(Vector3(p.x,h-.52,p.y),Color("c2dccf"),1.12,9.6)
			_box(Vector3(p.x,h-.23,p.y+2.31),Vector3(6,.39,.34),3)
			if x%3==1 or ch=="E":
				for pipe in [-1.86,-1.58]:
					_box(Vector3(p.x+pipe,h-.47,p.y),Vector3(.14,.14,6),6 if pipe< -1.7 else 5)
				_box(Vector3(p.x-1.72,h-.40,p.y+1.19),Vector3(.62,.11,.15),8)
			if ch=="E" or (x+y*3)%13==1:
				for stripe in 6:
					_box(Vector3(p.x-1.65+stripe*.62,.004,p.y+2.60),Vector3(.30,.012,.54),6)
			for side in [-1,1]:
				_box(Vector3(p.x+2.59*side,.007,p.y),Vector3(.074,.012,5.36),6)
			if ch=="." and (x*7+y*11)%8==2: _crates(p)
		match ch:
			"S":
				spawn=p
				spawn_yaw=PI
			"A","B","C": _task(p,"ABC".find(ch))
			"E": _exit(p)

func _garage_wall_services(edge:Vector2,d:Vector2i)->void:
	# Shallow protection plates and galvanized conduit fixed to the existing wall.
	var normal:=Vector3(-d.x,0,-d.y)
	var along:=Vector3(d.y,0,-d.x)
	var base:=Vector3(edge.x,.0,edge.y)+normal*.137
	var p:=base+along*1.52
	_box(p+Vector3.UP*1.03,Vector3(.080,2.06,.080),8)
	_box(p+Vector3.UP*1.11+normal*.037,Vector3(.21,.248,.18),5)
	for h in [.66,1.58,1.94]:
		_box(p+Vector3.UP*float(h),Vector3(.11,.044,.11),4)
	var kick:=Vector3(.037,.37,1.24) if d.x else Vector3(1.24,.37,.037)
	_box(base+Vector3.UP*.29,kick,5)
	for offset in [-.52,.52]:
		for h in [.18,.41]:
			_box(base+along*float(offset)+Vector3.UP*float(h)+normal*.026,Vector3(.026,.028,.026),8)

func _title_lobby()->void:
	# A light, dedicated Level 0 set, with the same scanned materials as the campaign.
	breaker_env.ambient_light_energy=.27
	breaker_env.fog_density=.007
	materials[26]=_flat(Color("fff3d4"))
	materials[26].shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	materials[27]=_flat(Color("70634b"))
	materials[28]=_flat(Color("322c20"))
	_box(Vector3(11.,-.105,18.),Vector3(23.,.20,31.),1)
	_box(Vector3(11.,3.18,18.),Vector3(23.,.24,31.),2)
	for part in [
		[Vector2(.15,17.),Vector2(.28,30.4)],
		[Vector2(21.40,17.),Vector2(.28,30.4)],
		[Vector2(13.95,5.75),Vector2(15.,.32)],
		[Vector2(3.18,9.02),Vector2(6.8,.30)],
		[Vector2(16.86,24.98),Vector2(.34,8.35)],
		[Vector2(19.16,20.92),Vector2(4.86,.34)],
		[Vector2(6.76,23.97),Vector2(2.71,5.25)],
		[Vector2(7.20,13.74),Vector2(4.30,3.12)],
		[Vector2(16.82,13.39),Vector2(2.28,3.05)],
		[Vector2(12.45,8.88),Vector2(1.33,2.54)],
	]:
		var ct:Vector2=part[0]
		var panel:Vector2=part[1]
		_box(Vector3(ct.x,1.53,ct.y),Vector3(panel.x,3.06,panel.y),0)
		_lobby_skirt(ct,panel)

	var lights:=Image.create(15,11,false,Image.FORMAT_RGBA8)
	for fixture in [Vector2(12,24),Vector2(12,18),Vector2(12,12),Vector2(18,18),Vector2(6,18),Vector2(18,6)]:
		var x:float=fixture.x
		var z:float=fixture.y
		_box(Vector3(x,2.999,z),Vector3(1.192,.109,1.68),28)
		_box(Vector3(x,2.935,z),Vector3(1.104,.023,1.59),27)
		for across in [-.399,-.133,.133,.399]:
			_box(Vector3(x+across,2.911,z),Vector3(.075,.029,1.46),26)
		_light(Vector3(x,2.78,z),Color("fff2ce"),.97 if z>=18. else .75,7.8)
		lights.set_pixel(roundi(x/6.),roundi(z/6.),Color(.94,1.,0.,1.))
	lobby_lightmap=ImageTexture.create_from_image(lights)
	for id in range(10):
		var mat:=materials[id] as ShaderMaterial
		if mat!=null: mat.set_shader_parameter("lobby_fixtures",lobby_lightmap)

	_bake_carpet_contact()

func _lobby_skirt(at:Vector2, panel:Vector2)->void:
	var size:=panel+Vector2(.046,.046)
	# Slim hard toe and raised cap, no blocker changes.
	_box(Vector3(at.x,.034,at.y),Vector3(size.x,.084,size.y),5)
	_box(Vector3(at.x,.079,at.y),Vector3(size.x+.009,.012,size.y+.009),5)
	var half:=size*.5
	lobby_edges.append(Rect2(at-half,size))

func _bake_carpet_contact()->void:
	# Local contact occlusion baked from the actual walls, including seeded openings.
	# One small R8 map and no contact lights, per-frame baking, or new draw batches.
	var bounds:=Rect2(Vector2(-3.,-3.),Vector2(90.,66.))
	const PIXELS:=4.
	const REACH:=.78
	var size:=Vector2i(bounds.size*PIXELS)
	var data:=PackedByteArray()
	data.resize(size.x*size.y)
	for edge in lobby_edges:
		var padded:=edge.grow(REACH)
		var lo:=Vector2i(((padded.position-bounds.position)*PIXELS).floor()).max(Vector2i.ZERO)
		var hi:=Vector2i(((padded.end-bounds.position)*PIXELS).ceil()).min(size)
		for y in range(lo.y,hi.y):
			var z:=bounds.position.y+(float(y)+.5)/PIXELS
			var dz:=maxf(0.,maxf(edge.position.y-z,z-edge.end.y))
			for x in range(lo.x,hi.x):
				var u:=bounds.position.x+(float(x)+.5)/PIXELS
				var dx:=maxf(0.,maxf(edge.position.x-u,u-edge.end.x))
				var distance:=Vector2(dx,dz).length()
				var shade:=1.-smoothstep(0.,REACH,distance)
				var row:=y*size.x+x
				var value:=roundi(shade*shade*255.)
				if value>data[row]: data[row]=value
	lobby_contact_map=ImageTexture.create_from_image(Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,data))
	for id in [0,1,2]:
		var finish:=materials[id] as ShaderMaterial
		finish.set_shader_parameter("carpet_edges",lobby_contact_map)
		finish.set_shader_parameter("carpet_bounds",Vector4(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y))
	lobby_edges.clear()

func _lobby_optics()->void:
	var lamps:=Image.create(map[0].length(),map.size(),false,Image.FORMAT_RGBA8)
	for z in map.size():
		for x in map[z].length():
			if map[z][x]=="#": continue
			var exists:bool=(x+z*2)%7!=1
			var longitudinal:bool=(x+z)%3!=0
			var band:=Blackout.band(Vector2(x,z)*CELL)
			var output:=.72 if (x*3+z*13)%17==0 else 1.
			lamps.set_pixel(x,z,Color(output if exists else 0.,1. if longitudinal else 0.,float(band)/4.,1.))
	lobby_lightmap=ImageTexture.create_from_image(lamps)
	for id in range(10):
		var mat:=materials[id] as ShaderMaterial
		if mat!=null: mat.set_shader_parameter("lobby_fixtures",lobby_lightmap)

func _lobby_outlet(edge:Vector2,d:Vector2i)->void:
	var loc:=Vector3(edge.x-d.x*.125,.348,edge.y-d.y*.125)
	var widths:=Vector3(.023,.154,.087) if d.x else Vector3(.087,.154,.023)
	_box(loc,widths,14)
	for y in [.027,-.027]:
		for a in [-.014,.014]:
			var across:=Vector3(0,y,a) if d.x else Vector3(a,y,0)
			var face:=Vector3(-d.x*.014,0,-d.y*.014)
			_box(loc+across+face,Vector3(.008,.020,.009),15)

func _lobby_vent(edge:Vector2,d:Vector2i,h:float)->void:
	var loc:=Vector3(edge.x-d.x*.126,h-.32,edge.y-d.y*.126)
	var sizes:=Vector3(.046,.23,.53) if d.x else Vector3(.53,.23,.046)
	_box(loc,sizes,14)
	for j in 5:
		_box(loc+Vector3(-d.x*.025,-.066+j*.033,-d.y*.025),Vector3(.012,.010,.435) if d.x else Vector3(.435,.010,.012),15)

func _stub(p: Vector2,h: float) -> void:
	_box(Vector3(p.x-1.95,h/2,p.y-1.85),Vector3(.72,h,.76),0,true)
	_lobby_skirt(p+Vector2(-1.95,-1.85),Vector2(.72,.76))

func _crates(p: Vector2) -> void:
	_box(Vector3(p.x+1.62,.084,p.y+1.70),Vector3(1.55,.16,1.1),8,true)
	for i in range(2):
		_box(Vector3(p.x+1.28+.68*i,.52,p.y+1.68),Vector3(.60,.74,1.02),6)
		for j in [-1,1]:
			_box(Vector3(p.x+1.28+.68*i+j*.18,.94,p.y+1.68),Vector3(.055,.04,1.03),5)
	_box(Vector3(p.x+1.28,1.14,p.y+1.72),Vector3(.60,.52,.86),8)

func _task(p: Vector2, i: int) -> void:
	var q:=p+Vector2(1.25,1.39)
	items.append({"at":q,"kind":"task","i":i})
	if zone==0:
		for x in [-.62,.62]:
			_box(Vector3(q.x+x,.43,q.y),Vector3(.085,.86,.61),5)
		_box(Vector3(q.x,.88,q.y),Vector3(1.57,.10,.74),8,true)
		var recorder:=RecorderProp.new()
		recorder.position=Vector3(q.x,.932,q.y)
		recorder.rotation.y=PI-.12+float(i)*.15
		add_child(recorder)
		recorder.arrange("NORA   /   %02d"%(i+1))
		items.back()["recorder"]=recorder
	else:
		# Match original blocker exactly; visuals and moving handle do not participate in collision.
		blocks.append(Rect2(q-Vector2(.51,.19),Vector2(1.02,.38)))
		var breaker:=BreakerProp.new()
		breaker.position=Vector3(q.x,0,q.y)
		breaker.rotation.y=PI
		breaker.set_meta("breaker",i)
		add_child(breaker)
		breaker.arrange(i)
		switches.append(breaker)
		_light(Vector3(q.x,2.27,q.y-.39),Color("e0af69"),.56,5.0)

func _report(p: Vector2) -> void:
	var q:=p+Vector2(1.33,1.21)
	items.append({"at":q,"kind":"report","i":3})
	for side in [-1,1]:
		_box(Vector3(q.x+side*.52,.43,q.y),Vector3(.09,.86,.58),5)
	_box(Vector3(q.x,.88,q.y),Vector3(1.30,.10,.69),8,true)
	_box(Vector3(q.x,1.13,q.y+.17),Vector3(.74,.45,.27),5)
	_box(Vector3(q.x,1.16,q.y+.02),Vector3(.60,.30,.05),10)
	for i in 4:
		_box(Vector3(q.x,1.20-i*.039,q.y-.010),Vector3(.45-i*.032,.011,.014),12)
	_label(Vector3(q.x,1.49,q.y+.025),"LIFT AUDIT",.70,.18,PI,"e1e7c5","30392d")
	_light(Vector3(q.x,1.8,q.y-.19),Color("c19d54"),.42,4.2)

func _lift() -> void:
	spawn=Vector2(0,.63)
	var bronze:=_flat(Color("9e8b5c"))
	bronze.metallic=.51;bronze.roughness=.33
	materials[14]=bronze
	var steel:=_flat(Color("666b61"))
	steel.metallic=.61;steel.roughness=.33
	materials[15]=steel
	materials[16]=_flat(Color("91c4d5"),true)
	materials[17]=_flat(Color("6f8747"),true)
	materials[18]=_flat(Color("f4e8ce"),true)
	_box(Vector3(0,-.10,.03),Vector3(3.85,.18,4.5),4)
	_box(Vector3(0,2.92,.03),Vector3(3.85,.19,4.5),2)
	for side in [-1,1]:
		_box(Vector3(side*1.94,1.45,0),Vector3(.12,2.9,4.5),5)
		_box(Vector3(side*1.825,.92,.10),Vector3(.095,.085,3.35),14)
		_box(Vector3(side*1.855,.12,0),Vector3(.075,.22,4.3),15)
		for z in [-1.70,-.77,.64,1.67]:
			_box(Vector3(side*1.87,1.53,z),Vector3(.041,2.68,.035),8)
			_box(Vector3(side*1.854,.92,z),Vector3(.14,.09,.10),14)
	_box(Vector3(0,1.48,2.28),Vector3(3.85,2.97,.18),5)
	var front:=-1.98
	for side in [-1,1]:
		_box(Vector3(side*1.65,1.48,front-.16),Vector3(.60,2.96,.35),5)
		_box(Vector3(side*1.30,1.47,front+.040),Vector3(.115,2.87,.22),15)
		_box(Vector3(side*1.235,1.44,front+.122),Vector3(.032,2.84,.055),14)
		var leaf:=Node3D.new();add_child(leaf)
		leaf.position=Vector3(side*.61,0,front)
		lift_panels.append(leaf)
		prop(leaf,Vector3(0,1.18,0),Vector3(1.225,2.35,.092),5)
		prop(leaf,Vector3(-side*.586,1.17,.058),Vector3(.043,2.32,.045),15)
		for polish in [-.38,-.15,.17,.40]:
			prop(leaf,Vector3(polish,1.18,.048),Vector3(.009,2.28,.008),8)
		for rivet in [.17,.40,2.02,2.24]:
			prop(leaf,Vector3(side*.52,rivet,.055),Vector3(.023,.024,.017),14)
	_box(Vector3(0,2.47,front+.06),Vector3(2.68,.23,.18),15)
	_box(Vector3(0,2.73,front-.065),Vector3(3.85,.31,.26),5)
	_box(Vector3(0,-.057,front-.07),Vector3(3.60,.113,.40),15)
	_box(Vector3(0,2.371,front+.16),Vector3(2.45,.028,.04),14)
	for slot in range(29):
		_box(Vector3(-1.13+slot*.081,.002,front+.13),Vector3(.022,.021,.16),15)
	_box(Vector3(0,2.68,front+.121),Vector3(.79,.33,.135),10)
	lift_floor=Label3D.new()
	lift_floor.font=TYPE;lift_floor.font_size=110;lift_floor.pixel_size=.0027
	lift_floor.outline_size=0;lift_floor.text="01";lift_floor.modulate=Color("f0bb62")
	add_child(lift_floor);lift_floor.position=Vector3(0,2.68,front+.196)
	_box(Vector3(1.54,1.42,front+.145),Vector3(.28,.82,.10),15)
	for i in range(5):
		var y:=1.71-i*.126
		_box(Vector3(1.56,y,front+.203),Vector3(.12,.095,.032),10)
		var led:=prop(self,Vector3(1.56,y,front+.226),Vector3(.053,.033,.017),13 if i==0 else 8)
		if i==4: lift_button=led
	_label(Vector3(1.53,2.05,front+.204),"LIFT 01",.46,.19,0,"e4d8a9","252a21")
	_label(Vector3(-1.49,2.03,front+.20),"CAPACITY",.44,.18,0,"d9cfad","30342d")
	for x in [-.89,.89]:
		_tube(x,-.08,2.81,true)
		_light(Vector3(x,2.56,-.20),Color("e9d4aa"),.80,5.2)
	# Match the scale and palette of the meadow on the other side.
	var outside:=SurfaceTool.new();outside.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-66,-2):
		for x in range(-36,36):
			for d in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				var v: Vector2=Vector2(x,z)+d
				var rolling:=sin(v.x*.15+v.y*.08)*cos(v.y*.12)*1.24+.51*sin(v.y*.15)
				var road_x:=absf(v.x-Field.road_center(v.y))
				var n:=smoothstep(2.8,7.5,road_x)*smoothstep(3.,13.,-v.y)
				var grass:=Color("535e34").lerp(Color("7a8150"),.5+.26*sin(v.x*.45+v.y*.7))
				var shade:=Color("8c783d") if road_x<.30 else Color("434338")
				outside.set_color(shade if road_x<2.67 else grass)
				outside.add_vertex(Vector3(v.x,rolling*n-.12,v.y))
	outside.generate_normals()
	var planted:=MeshInstance3D.new();planted.mesh=outside.commit()
	var green:=StandardMaterial3D.new()
	green.vertex_color_use_as_albedo=true;green.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;green.cull_mode=BaseMaterial3D.CULL_DISABLED
	planted.material_override=green;add_child(planted)
	materials[19]=_flat(Color("c69567"),true)
	materials[20]=_flat(Color("815d48"),true)
	var far:=Vector3(-12,2.95,-22.5)
	_box(far,Vector3(4.7,4.8,4.3),19)
	for side in [-1,1]:
		var slab:=prop(self,far+Vector3(side*1.25,2.87,0),Vector3(2.8,.12,4.65),20)
		slab.rotate_z(-side*.40)
	lift_daylight=OmniLight3D.new()
	lift_daylight.light_color=Color("d8efdd");lift_daylight.light_energy=0.
	lift_daylight.omni_range=8.0;lift_daylight.omni_attenuation=1.07
	add_child(lift_daylight);lift_daylight.position=Vector3(0,1.80,front-.38)

func move_lift(f: float, signal_on: bool) -> void:
	var f2:=clampf(f,0.,1.)
	for i in lift_panels.size():
		var side:=float(i)*2.0-1.0
		lift_panels[i].position.x=side*(.61+f2*1.28)
	lift_daylight.light_energy=f2*2.0
	lift_button.material_override=materials[11 if signal_on else 8]

func ground(p: Vector2) -> float:
	if is_instance_valid(depths): return depths.ground(p)
	return field.eye_ground(p) if zone==94 else 0.

func activate(i: int,animate:bool=false) -> void:
	if zone==94:
		field.mark(i)
		return
	for breaker in switches:
		if breaker.get_meta("breaker")==i and not breaker.engaged:
			breaker.switch_on(animate)
			_light(breaker.position+Vector3(0,1.68,-1.01),Color("7bcdb1"),.52,3.8)

func _exit(p: Vector2) -> void:
	var q:=p+Vector2(0,2.34)
	items.append({"at":q,"kind":"exit","i":0})
	_frame(q,PI,"EXIT" if zone==0 else "LIFT 01",false)

func _frame(q: Vector2, angle: float, name_text: String, corridor: bool) -> void:
	var g:=Node3D.new()
	add_child(g)
	g.position=Vector3(q.x,0,q.y)
	g.rotation.y=angle
	prop(g,Vector3(0,1.39,-.11),Vector3(1.72,2.78,.24),10)
	for s in [-1,1]:
		prop(g,Vector3(s*.89,1.45,0),Vector3(.16,2.9,.39),5)
	prop(g,Vector3(0,2.87,0),Vector3(1.97,.21,.39),5)
	door=Node3D.new()
	g.add_child(door)
	for s in [-1,1]:
		prop(door,Vector3(s*.43,1.36,0),Vector3(.81,2.70,.16),8)
		prop(door,Vector3(s*.14,1.21,.11),Vector3(.06,.35,.12),6)
	prop(g,Vector3(0,3.04,0.0) if corridor else Vector3(0,2.69,.114),Vector3(1.08,.16,.09),12)
	_label(Vector3(q.x,2.5,q.y+cos(angle)*.105),name_text,.95,.20,angle,"d9efcf","2d4134")

func _hall() -> void:
	spawn=Vector2(0,0);spawn_yaw=PI
	_box(Vector3(0,-.11,61),Vector3(5.1,.2,133),4)
	_box(Vector3(0,3.15,61),Vector3(5.1,.25,133),2)
	# Installed ceiling grid, shadowed perimeter, and service conduit.
	for x in [-2.385,-1.6,-.8,0.,.8,1.6,2.385]:
		_box(Vector3(x,3.018,61),Vector3(.027,.024,132.5),20)
	for zz in range(104):
		var z:float=-4.+float(zz)*1.28
		_box(Vector3(0,3.020,z),Vector3(4.83,.022,.025),20)
	for side in [-1.,1.]:
		_box(Vector3(side*2.60,1.56,61),Vector3(.22,3.15,133),3,true)
		_box(Vector3(side*2.464,.084,61),Vector3(.082,.17,133),21)
		_box(Vector3(side*2.445,.161,61),Vector3(.08,.024,133),19)
		_box(Vector3(side*2.452,.91,61),Vector3(.125,.146,133),25)
		_box(Vector3(side*2.382,.929,61),Vector3(.029,.057,133),19)
		_box(Vector3(side*2.413,2.76,61),Vector3(.071,.069,133),16)
		_box(Vector3(side*2.423,2.871,61),Vector3(.043,.037,133),17)
		for x in range(1,126,4):
			_box(Vector3(side*2.415,2.756,float(x)),Vector3(.106,.117,.049),14)
		for zz in range(8,123,16):
			var z:=float(zz)
			_box(Vector3(side*2.337,2.47,z),Vector3(.098,.29,.27),17)
			_box(Vector3(side*2.280,2.445,z+.045),Vector3(.035,.059,.038),6)
		for k in 18:
			var z:float=3.+float(k)*7. + (0.35 if side<0. and k%3==1 else 0.)
			_ward_door(side,z,k)
	_box(Vector3(0,1.53,-5.42),Vector3(5.3,3.06,.25),3,true)
	_box(Vector3(0,1.53,127.4),Vector3(5.3,3.06,.25),3,true)
	for i in range(4,126,6):
		var z:=float(i)
		_tube(0,z,2.96,true,true)
		_light(Vector3(0,2.62,z),Color("ff6550"),.80 if i%4==0 else .52,6.7)
		if i%12==4:
			_hall_service_vent(Vector3(1.44,2.995,z+1.75))
		if i%12==10:
			for side in [-1.,1.]:
				_box(Vector3(side*.24,-.008,z+2.45),Vector3(.053,.004,.77),22)
	for index in COURSE.size():
		var spot:=Layout.cart(COURSE[index],index,layout_seed)
		hall_course.append(spot)
		_hall_cart(spot)
	_label(Vector3(0,2.86,8.6),"RUN",1.2,.31,PI,"ffbead","491511")
	_light(Vector3(0,2.67,14.0),Color("ef715c"),.43,5.7)
	_label(Vector3(0,2.65,119.0),"EXIT  /  01",1.56,.30,PI,"e2edcc","395e47")
	_frame(Vector2(0,126.85),PI,"EXIT",true)
	_place_hall_smiler()

func _ward_door(side:float,z:float,k:int)->void:
	var door_finish:=17 if k%4==1 else (24 if k%4==2 else 23)
	_box(Vector3(side*2.432,1.124,z),Vector3(.103,2.23,1.28),door_finish)
	for edge in [-1.,1.]:
		_box(Vector3(side*2.398,1.139,z+edge*.679),Vector3(.090,2.282,.103),21)
		_box(Vector3(side*2.350,1.139,z+edge*.680),Vector3(.038,2.284,.070),19)
	_box(Vector3(side*2.371,2.283,z),Vector3(.104,.100,1.43),19)
	if k%4!=1:
		_box(Vector3(side*2.365,1.624,z-.03),Vector3(.047,.414,.69),16)
		_box(Vector3(side*2.339,1.624,z-.03),Vector3(.031,.294,.565),15)
		_box(Vector3(side*2.318,1.704,z-.03),Vector3(.011,.014,.492),24)
		for y in [1.50,1.73]:
			_box(Vector3(side*2.319,y,z-.03),Vector3(.011,.016,.515),21)
		for wire in range(-2,3):
			_box(Vector3(side*2.322,1.622,z-.03+wire*.091),Vector3(.006,.214,.004),24)
	_box(Vector3(side*2.367,.311,z),Vector3(.039,.262,1.14),16)
	_box(Vector3(side*2.365,1.01,z+.45),Vector3(.043,.173,.096),16)
	_box(Vector3(side*2.318,1.036,z+.391),Vector3(.126,.041,.145),20)
	for h in [.32,1.49,2.05]:
		_box(Vector3(side*2.347,h,z-.597),Vector3(.059,.107,.050),16)
	_box(Vector3(side*2.310,1.111,z+.464),Vector3(.025,.042,.032),21)
	if k%3==0:
		_label(Vector3(side*2.397,2.453,z),"WARD %02d"%(k+1),.74,.142,-side*PI/2.,"ccc8ad","2d2b26")
	if k%5==2:
		for y in [1.14,1.27]:
			_box(Vector3(side*2.462,y,z-.97),Vector3(.041,.095,.087),20)
			_box(Vector3(side*2.435,y,z-.97),Vector3(.024,.034,.028),21)

func _hall_service_vent(pos:Vector3)->void:
	_box(pos,Vector3(.83,.045,.53),19)
	_box(pos+Vector3(0,-.028,0),Vector3(.72,.018,.407),21)
	for i in 9:
		_box(pos+Vector3(0,-.044,-.164+float(i)*.040),Vector3(.720,.012,.014),24)

func _hall_cart(spot:Vector2)->void:
	blocks.append(Rect2(spot-Vector2(1.12,.46),Vector2(2.24,.92)))
	# The dimensions of the gameplay obstacle are exactly the old cart's.
	var p:=Vector3(spot.x,0,spot.y)
	for y in [.244,.684,1.258]:
		_box(p+Vector3(0,y,0),Vector3(2.21,.061,.88),24)
		for side in [-1.,1.]:
			_box(p+Vector3(0,y+.044,side*.422),Vector3(2.19,.060,.053),19)
	for x in [-1.,1.]:
		for z in [-.387,.387]:
			_box(p+Vector3(x,.69,z),Vector3(.059,1.16,.062),19)
			var tire:=CylinderMesh.new()
			tire.top_radius=.094;tire.bottom_radius=.094;tire.height=.069;tire.radial_segments=12
			tire.material=materials[21]
			var wheel:=MeshInstance3D.new();wheel.mesh=tire
			wheel.rotation.z=PI*.5
			wheel.position=p+Vector3(x,.09,z)
			wheel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(wheel)
		_box(p+Vector3(x,1.334,0),Vector3(.058,.065,.92),16)
	_box(p+Vector3(-.39,.435,-.025),Vector3(.81,.29,.61),23)
	_box(p+Vector3(-.36,.909,.014),Vector3(.86,.31,.68),25)
	_box(p+Vector3(.65,.829,-.08),Vector3(.43,.23,.52),23)
	_box(p+Vector3(.41,1.326,.12),Vector3(.65,.087,.43),19)
	_box(p+Vector3(-.36,.968,-.336),Vector3(.21,.067,.014),20)

func _place_hall_smiler()->void:
	hunter=Node3D.new()
	hunter.name="HallSmilerPursuer"
	add_child(hunter)
	hall_smiler_material=ShaderMaterial.new()
	hall_smiler_material.shader=HALL_FACE_SHADER
	hall_smiler_material.set_shader_parameter("face",HALL_FACE)
	hall_smiler_material.set_shader_parameter("opacity",.87)
	var surface:=QuadMesh.new()
	surface.size=Vector2(1.64,1.02)
	surface.material=hall_smiler_material
	hall_smiler=MeshInstance3D.new()
	hall_smiler.name="SmilerFace"
	hall_smiler.mesh=surface
	hall_smiler.position=Vector3(0,1.71,-.11)
	hall_smiler.rotation.y=PI
	hall_smiler.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hunter.add_child(hall_smiler)

func _entity() -> void:
	skinstealer=Skinstealer.new()
	hunter=skinstealer
	add_child(hunter)

func pose_enemy(pos: Vector2,angle: float,t: float,pace: float) -> void:
	if not is_instance_valid(hunter): return
	hunter.position=Vector3(pos.x,maxf(0,sin(t*12.0)*.055*pace),pos.y)
	hunter.rotation.y=angle
	if zone==1 and is_instance_valid(hall_smiler):
		hall_smiler.position.y=1.70+sin(t*3.1)*(.029+.037*pace)
		hall_smiler.rotation.z=sin(t*1.4)*.055
		return
	if zone==2 and is_instance_valid(skinstealer):
		hunter.position.y=0.0
		skinstealer.set_gait(pace)

func center(c: Vector2i) -> Vector2:
	return Vector2(c)*CELL

func cell(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x/CELL),roundi(p.y/CELL))

func open(c: Vector2i) -> bool:
	return c.y>=0 and c.y<map.size() and c.x>=0 and c.x<map[c.y].length() and map[c.y][c.x]!="#"

# Index the existing obstacles rather than changing any collision geometry.
# All Lobby obstacles are static. Larger or unusual probe radii still use the exact full list.
func _bin_lobby_collisions()->void:
	lobby_collision_bins.clear()
	for rect in blocks:
		var padded:=rect.grow(LOBBY_BIN_RADIUS)
		var low:=Vector2i((padded.position/CELL).floor())
		var high:=Vector2i((padded.end/CELL).floor())
		for y in range(low.y,high.y+1):
			for x in range(low.x,high.x+1):
				var key:=Vector2i(x,y)
				if not lobby_collision_bins.has(key): lobby_collision_bins[key]=[]
				lobby_collision_bins[key].append(rect)

func slide(p: Vector2, d: Vector2, radius: float=.27) -> Vector2:
	if walkable(Vector2(p.x+d.x,p.y),radius): p.x+=d.x
	if walkable(Vector2(p.x,p.y+d.y),radius): p.y+=d.y
	return p

func walkable(p: Vector2, r: float=.27) -> bool:
	if is_instance_valid(afterlight): return not afterlight.blocked(p,r)
	if is_instance_valid(c324): return c324.walkable(p,r)
	if is_instance_valid(depths): return not depths.blocked(p,r)
	if zone==94:
		if p.x < -46. or p.x > 46. or p.y > 10. or p.y < -100.: return false
		if field.house_blocked(p,r): return false
		for b in field.blocks:
			if b.grow(r).has_point(p): return false
		return true
	if not map.is_empty() and not open(cell(p)): return false
	if zone==0 and lobby_phase>=3 and r>=0. and r<=LOBBY_BIN_RADIUS:
		var key:=Vector2i((p/CELL).floor())
		if not lobby_collision_bins.has(key): return true
		for b:Rect2 in lobby_collision_bins[key]:
			if b.grow(r).has_point(p): return false
		return true
	for b in blocks:
		if b.grow(r).has_point(p): return false
	return true

func clear_line(a: Vector2,b: Vector2) -> bool:
	var steps:=maxi(1,int(a.distance_to(b)/.28))
	for i in range(1,steps):
		if not walkable(a.lerp(b,float(i)/steps),.05): return false
	return true

func route(from: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i]=[]
	if not open(from) or not open(goal): return result
	var queue: Array[Vector2i]=[from]
	var prev: Dictionary={from:from}
	var j:=0
	while j<queue.size() and not prev.has(goal):
		var c:=queue[j]; j+=1
		for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var n: Vector2i=c+d
			if open(n) and not prev.has(n): prev[n]=c;queue.append(n)
	if not prev.has(goal): return result
	var current:=goal
	while current!=from:
		result.push_front(current)
		current=prev[current]
	return result
