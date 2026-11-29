extends Node3D

const POOL := 37
const COURT := 188
const Layout=preload("res://backrooms/run_layout.gd")
const Flow=preload("res://backrooms/pool_flow.gd")
const SURFACE=preload("res://backrooms/liminal.gdshader")
const Photo=preload("res://backrooms/photo94.gd")
const SKY=preload("res://backrooms/sky94.gdshader")
const FACE=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const CELL:=6.
const PLAN := [
	"###########",
	"#S.....####",
	"##.~~..####",
	"##.~~.....#",
	"#...####..#",
	"#...#.....#",
	"#~~...~~..#",
	"#~~...~~..#",
	"#.....##.E#",
	"###########"
]
const PUMP_CELLS := [Vector2i(1,7),Vector2i(8,5)]
const WINDOW_ORDER := [2,0,1]
var zone: int
var layout_seed:=0
var plan:Array
var spawn: Vector2
var items: Array[Dictionary]=[]
var blocks: Array[Rect2]=[]
var pool_water: Array[Rect2]=[]
var indicator: Array[MeshInstance3D]=[]
var lamps: Array[Node3D]=[]
var barrier: Node3D
var gate_area: Rect2
var gate_open:=false
var gate_fraction:=0.
var gate_start: Vector3
var mats: Dictionary={}
var make_batches: Dictionary={}
var dim_room: Environment
var flow: Flow

func _init(level:int,seed_value:int=0) -> void:
	zone=level
	layout_seed=seed_value
	plan=Layout.grid(PLAN,Layout.POOLS,layout_seed) if zone==POOL else []

func _ready() -> void:
	_environment()
	if zone==POOL: _pools()
	else: _courtyard()
	_flush()


func _environment() -> void:
	var env:=WorldEnvironment.new();dim_room=Environment.new()
	dim_room.background_mode=Environment.BG_COLOR
	dim_room.background_color=Color("a7c8cc" if zone==POOL else "c9d1ce")
	dim_room.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	dim_room.ambient_light_color=Color("d0eeec" if zone==POOL else "f3ebd4")
	dim_room.ambient_light_energy=.67 if zone==POOL else .74
	dim_room.fog_enabled=true
	dim_room.fog_light_color=Color("9fbcc0" if zone==POOL else "b2bcb7")
	dim_room.fog_density=.010 if zone==POOL else .008
	if zone==COURT:
		dim_room.background_mode=Environment.BG_SKY
		dim_room.fog_sky_affect=0.
		var sky:=Sky.new();sky.radiance_size=Sky.RADIANCE_SIZE_64
		var mat:=Photo.sky_material(SKY,Photo.present())
		mat.set_shader_parameter("dusk",.32)
		sky.sky_material=mat;dim_room.sky=sky
	env.environment=dim_room;add_child(env)
	mats["tile"]=_sh("d5ded9",0)
	mats["pool"]=_sh("a9c8c0",1)
	mats["skirt"]=_sh("698d86",4)
	mats["coping"]=_sh("acbeb4",5)
	mats["concrete"]=_sh("b9b8a9",3)
	mats["court_floor"]=_sh("7e8982",3)
	mats["tile_blue"]=_sh("4e888b",0)
	mats["steel"]=_std("465458",.42)
	mats["rim"]=_std("bbc9c2",.27)
	mats["charcoal"]=_std("313837",.68)
	mats["window"]=_std("97a7a2",.30,false,.0)
	mats["reflect"]=_std("5a777a",.47,false,.0)
	mats["veil"]=_std("bdbeb0",.84)
	mats["dark_glass"]=_std("293e42",.29)
	mats["bright"]=_std("fff1ce",.54,true,.85)
	mats["signal_on"]=_std("7bf5c2",.54,true,.63)
	mats["signal_off"]=_std("a86138",.53,true,.31)
	mats["focus"]=_std("ffca79",.39,true,.57)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-53,-28,0);sun.light_energy=.43 if zone==POOL else .73
	sun.shadow_enabled=zone==COURT;sun.directional_shadow_max_distance=44.;sun.light_color=Color("e0f6ee" if zone==POOL else "fff1d7");add_child(sun)

func _sh(hex: String,kind: int)->ShaderMaterial:
	var m:=ShaderMaterial.new();m.shader=SURFACE
	m.set_shader_parameter("tint",Color(hex));m.set_shader_parameter("kind",kind)
	return m

func _std(hex:String,rough:float,lit:bool=false,bounce:float=.58)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=Color(hex);m.roughness=rough
	m.emission_enabled=lit;m.emission=Color(hex);m.emission_energy_multiplier=bounce
	return m

func _box(p:Vector3,s:Vector3,k:String,solid:bool=false)->void:
	if not make_batches.has(k): make_batches[k]=[]
	make_batches[k].append(Transform3D(Basis.from_scale(s),p))
	if solid: blocks.append(Rect2(Vector2(p.x,p.z)-Vector2(s.x,s.z)*.5,Vector2(s.x,s.z)))

func _part(parent:Node3D,p:Vector3,s:Vector3,k:String)->MeshInstance3D:
	var shape:=BoxMesh.new();shape.size=s;shape.material=mats[k]
	var mesh:=MeshInstance3D.new();mesh.mesh=shape;mesh.position=p;parent.add_child(mesh)
	return mesh

func _flush() -> void:
	for k in make_batches:
		var shape:=BoxMesh.new();shape.material=mats[k]
		var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=shape
		mm.instance_count=make_batches[k].size()
		for i in mm.instance_count: mm.set_instance_transform(i,make_batches[k][i])
		var mesh:=MultiMeshInstance3D.new();mesh.multimesh=mm
		if k in ["bright"]: mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
	make_batches.clear()

func _sign(p:Vector3,text:String,size_px:float=.007,rot:float=0.,cyan:bool=false)->Label3D:
	var sign:=Label3D.new();sign.font=FACE;sign.text=text;sign.font_size=48
	sign.pixel_size=size_px;sign.outline_size=4;sign.outline_modulate=Color("192625")
	sign.modulate=Color("b6f2df" if cyan else "fbecb7");sign.rotation.y=rot;sign.position=p
	add_child(sign);return sign

func _plaque(p:Vector3,words:String,w:float,h:float,pixel:float,turn:float)->void:
	var plate:=Node3D.new();plate.position=p;plate.rotation.y=turn;add_child(plate)
	_part(plate,Vector3.ZERO,Vector3(w,h,.058),"steel")
	_part(plate,Vector3(0,0,.033),Vector3(w-.044,h-.042,.013),"charcoal")
	var toward:=Vector3(sin(turn),0,cos(turn))
	_sign(p+toward*.046,words,pixel,turn,true)

func _light(p:Vector3,hex:String,en:float,reach:float)->void:
	var l:=OmniLight3D.new();l.light_color=Color(hex);l.light_energy=en
	l.omni_range=reach;l.omni_attenuation=.85;l.position=p;add_child(l)

func _open(c:Vector2i)->bool:
	return c.y>=0 and c.y<plan.size() and c.x>=0 and c.x<plan[c.y].length() and plan[c.y][c.x]!="#"

func _pools()->void:
	spawn=Vector2(6,6)
	for z in plan.size():
		for x in plan[z].length():
			var c:=Vector2i(x,z)
			if not _open(c): continue
			var p:=Vector2(c)*CELL
			var deep:bool=plan[z][x]=="~"
			if deep: pool_water.append(Rect2(p-Vector2.ONE*3.,Vector2.ONE*6.))
			_box(Vector3(p.x,-.50 if deep else -.10,p.y),Vector3(6.01,.20,6.01),"pool" if deep else "tile")
			_box(Vector3(p.x,4.57,p.y),Vector3(6.02,.18,6.02),"tile")
			if (x+z)%3==0 or deep:
				_box(Vector3(p.x,4.45,p.y),Vector3(1.75,.09,1.10),"rim")
				_box(Vector3(p.x,4.39,p.y),Vector3(1.53,.05,.92),"bright")
				_light(Vector3(p.x,4.1,p.y),"b7fbef",.83,8.1)
			for direction in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				var edge:=p+Vector2(direction)*3.00
				var across:=Vector3(.27,4.75,6.16) if direction.x else Vector3(6.16,4.75,.27)
				if not _open(c+direction):
					if deep: across.y=5.12
					_box(Vector3(edge.x,2.13 if deep else 2.20,edge.y),across,"tile",true)
					_box(Vector3(edge.x-float(direction.x)*.153,.65,edge.y-float(direction.y)*.153),Vector3(.028,.47,6.) if direction.x else Vector3(6.,.47,.028),"tile_blue")
					if deep:
						var waterline:=edge-Vector2(direction)*.140
						_box(Vector3(waterline.x,-.065,waterline.y),Vector3(.019,.31,6.) if direction.x else Vector3(6.,.31,.019),"skirt")
				elif deep and plan[c.y+direction.y][c.x+direction.x]!="~":
					_box(Vector3(edge.x,-.225,edge.y),Vector3(.080,.45,6.) if direction.x else Vector3(6.,.45,.080),"skirt")
					var bank:=edge+Vector2(direction)*.077
					_box(Vector3(bank.x,.014,bank.y),Vector3(.228,.035,5.985) if direction.x else Vector3(5.985,.035,.228),"coping")
					bank+=Vector2(direction)*.275
					_box(Vector3(bank.x,.003,bank.y),Vector3(.210,.007,5.4) if direction.x else Vector3(5.4,.007,.210),"coping")

	flow=Flow.new();add_child(flow)
	_pool_details()
	_arch(Vector2(12,9.14),0.)
	_arch(Vector2(36,18),PI/2.)
	_arch(Vector2(24,36),PI/2.)
	_arch(Vector2(48,45),0.)
	_plaque(Vector3(7.35,2.70,8.83),"37   /   SUBLIMITY",2.65,.40,.0090,PI)
	_plaque(Vector3(13.65,2.63,20.66),"PUMP GALLERY   >",1.88,.34,.006,PI)
	_plaque(Vector3(21.06,2.54,38.02),"LOWER BASIN",1.76,.34,.006,PI/2.)
	for i in PUMP_CELLS.size():
		var p:=Vector2(PUMP_CELLS[i])*6.+Vector2(1.45,1.10)
		_panel(p,["INTAKE","RETURN"][i],"valve",i)
	var story:=Vector2(18.9,18.4)
	_box(Vector3(story.x,.61,story.y),Vector3(.27,1.22,.38),"steel")
	_plaque(Vector3(story.x,1.38,story.y),"NORA  /  03:17",1.51,.33,.0053,PI/2.)
	items.append({"kind":"pool_log","at":story,"i":0})
	_gate(Vector2(54,50.67),"OBSERVATION EXIT")
	_plaque(Vector3(54,3.29,50.56),"BOTH PUMPS REQUIRED",2.48,.32,.0057,PI)


func _pool_details()->void:
	# Real metal ladders, submerged rungs, deck drains and pipe runs. None intrude into the walkthrough lanes.
	for q in [Vector3(17.18,0.,9.04),Vector3(14.66,0.,42.58),Vector3(34.45,0.,33.04)]:
		for side in [-1.,1.]:
			var side_p: Vector3=q+Vector3(.36*side,0,0)
			_rail(side_p+Vector3(0,-.31,.19),side_p+Vector3(0,.41,.19),.027)
			_rail(side_p+Vector3(0,.41,.19),side_p+Vector3(0,.50,.05),.027)
			_rail(side_p+Vector3(0,.50,.05),side_p+Vector3(0,.39,-.16),.027)
			_rail(side_p+Vector3(0,.39,-.16),side_p+Vector3(0,.0,-.16),.027)
			_box(side_p+Vector3(0,.012,-.16),Vector3(.128,.024,.13),"rim")
		for y in [-.31,-.14,.029]: _rail(q+Vector3(-.34,y,.19),q+Vector3(.34,y,.19),.024)
	for p in [Vector2(24.13,8.54),Vector2(17.65,21.78),Vector2(15.77,40.04),Vector2(43.46,32.41),Vector2(30.35,35.99)]:
		_box(Vector3(p.x,.002,p.y),Vector3(.70,.011,.29),"steel")
		for k in 9: _box(Vector3(p.x-.308+k*.077,.010,p.y),Vector3(.038,.005,.224),"charcoal")
	for run in [[Vector3(8.59,3.88,6.93),Vector3(25.72,3.88,6.93)],[Vector3(25.72,3.88,6.93),Vector3(25.72,.61,8.95)],
		[Vector3(3.28,3.42,35.19),Vector3(3.28,3.42,41.18)],[Vector3(3.28,3.42,41.18),Vector3(3.28,.55,41.18)],[Vector3(40.76,3.77,44.75),Vector3(40.76,.533,44.75)]]:
		_rail(run[0],run[1],.074,"steel")
	_plaque(Vector3(25.72,.88,9.15),"FILTER RETURN   /   37-01",1.46,.24,.0045,0.)
	_plaque(Vector3(3.25,.82,41.2),"LOWER BASIN   /   37-02",1.4,.26,.0045,PI/2.)
	_plaque(Vector3(40.76,.88,44.79),"PRESSURE FEED   /   37-03",1.51,.25,.0045,PI)

func _rail(a:Vector3,b:Vector3,r:float,k:String="rim")->void:
	var delta:=b-a
	var cyl:=CylinderMesh.new();cyl.top_radius=r;cyl.bottom_radius=r
	cyl.height=delta.length()+.005;cyl.radial_segments=10;cyl.rings=1;cyl.material=mats[k]
	var n:=MeshInstance3D.new();n.mesh=cyl;n.position=(a+b)*.5
	var axis:=delta.normalized()
	n.quaternion=Quaternion(Vector3.UP,axis)
	add_child(n)

func _arch(center:Vector2,angle:float)->void:
	var arch:=Node3D.new();add_child(arch);arch.position=Vector3(center.x,0.,center.y);arch.rotation.y=angle
	for side in [-1.,1.]:
		_part(arch,Vector3(side*2.43,1.20,0),Vector3(.68,2.40,.56),"tile")
		_part(arch,Vector3(side*2.43,.18,0),Vector3(.75,.35,.60),"tile_blue")
	for i in 14:
		var a:=PI*float(i+.5)/14.
		var part:=_part(arch,Vector3(cos(a)*2.43,2.18+sin(a)*2.11,0),Vector3(.60,.55,.57),"tile")
		part.rotation.z=a
	if absf(angle)<.1:
		for side in [-1.,1.]: blocks.append(Rect2(center+Vector2(side*2.43-.34,-.28),Vector2(.68,.56)))
	else:
		for side in [-1.,1.]: blocks.append(Rect2(center+Vector2(-.28,side*2.43-.34),Vector2(.56,.68)))

func _courtyard()->void:
	spawn=Vector2(0,10.9)
	_box(Vector3(0,-.12,0),Vector3(38,.24,35),"court_floor")
	for direction in [0,1,2,3]:
		var wall:=Node3D.new();add_child(wall);wall.rotation.y=PI*.5*direction
		wall.position=Vector3(0,0,-17.) if direction==0 else (Vector3(-18.5,0,0) if direction==1 else (Vector3(0,0,17.) if direction==2 else Vector3(18.5,0,0)))
		_wall(wall,direction)
	for x in [-10.,10.]:
		var shift:=0. if layout_seed<=0 else float(posmod(layout_seed+(0 if x<0. else 2),5)-2)*1.28
		_box(Vector3(x,.20,shift),Vector3(4.1,.4,6.4),"concrete",true)
		_box(Vector3(x,.392,shift),Vector3(3.76,.024,6.07),"charcoal")
		for d in [-1.,1.]:
			_box(Vector3(x+d*1.44,.68,.8+shift),Vector3(.22,.62,2.1),"concrete",true)
			_box(Vector3(x+d*1.45,.99,.8+shift),Vector3(.42,.09,2.21),"rim")
	_box(Vector3(0,.018,3.8),Vector3(9.7,.04,2.04),"tile_blue")
	for i in 3:
		var p:=Vector2((i-1)*3.65,2.9)
		_panel(p,"WINDOW %02d"%(i+1),"window",i)
	var clue:=Vector2(0,7.55)
	_panel(clue,"DIRECTORY","court_log",-1)
	for x in [-1.95,1.95]: _box(Vector3(x,1.16,7.70),Vector3(.085,2.35,.078),"steel")
	_plaque(Vector3(0,2.25,7.71),"NIGHT SHIFT   /   03 / 01 / 02",4.23,.54,.008,0.)
	_plaque(Vector3(0,3.65,-15.71),"RECEPTION   /   03:17 AM",4.23,.50,.0095,0.)
	_gate(Vector2(0,-15.68),"SERVICE WINDOW")
	_add_window_glows()


func _wall(wall:Node3D,side:int)->void:
	var length:=37. if side%2==0 else 34.
	_facade(wall,Vector3(0,6.5,-.45),Vector3(length+.3,13.,.67),"concrete")
	for floor_id in 4:
		var cy:=1.85+floor_id*2.95
		_facade(wall,Vector3(0,cy+.91,.32),Vector3(length,.14,.38),"rim")
		_facade(wall,Vector3(0,cy-1.22,.27),Vector3(length,.14,.55),"concrete")
		for col in 8:
			var xx:float=(col-3.5)*(length/8.)
			if floor_id==0 and side==0 and col in [3,4]: continue
			_facade(wall,Vector3(xx,cy,.046),Vector3(2.82,1.73,.20),"charcoal")
			var option: int=(side*13+floor_id*11+col*3)%17
			_facade(wall,Vector3(xx,cy,.186),Vector3(2.58,1.52,.037),"bright" if option in [3,8] else ("veil" if option in [6,11,15] else ("reflect" if option%3==0 else "dark_glass")))
			_facade(wall,Vector3(xx,cy,.255),Vector3(.047,1.59,.059),"rim")
			_facade(wall,Vector3(xx,cy,.254),Vector3(2.62,.033,.064),"rim")
			_facade(wall,Vector3(xx,cy-.81,.27),Vector3(2.93,.099,.36),"rim")
	for pillar in 5:
		var p:float=(pillar-2)*(length/5.)
		_facade(wall,Vector3(p,6.35,.282),Vector3(.22,12.7,.52),"rim")

func _facade(wall:Node3D,p:Vector3,s:Vector3,k:String)->void:
	if not make_batches.has(k): make_batches[k]=[]
	make_batches[k].append(wall.transform*Transform3D(Basis.from_scale(s),p))

func _add_window_glows()->void:
	for i in 3:
		var p:=Vector3((i-1)*4.56,4.80,-16.73)
		var a:=_part(self,p,Vector3(2.38,1.30,.032),"dark_glass");lamps.append(a)
		_sign(p+Vector3(0,-1.0,.212),"%02d"%(i+1),.0057,0.,true)
	_light(Vector3(0,5.4,-12.7),"ffdfa4",1.22,13.2)

func _panel(p:Vector2,label:String,which:String,i:int)->void:
	var pivot:=Node3D.new();add_child(pivot);pivot.position=Vector3(p.x,0.,p.y)
	_part(pivot,Vector3(0,.08,0),Vector3(.66,.14,.64),"charcoal")
	_part(pivot,Vector3(0,.58,0),Vector3(.32,1.14,.28),"steel")
	_part(pivot,Vector3(0,1.12,0),Vector3(.83,.23,.50),"charcoal").rotation.x=.21
	var glow:=_part(pivot,Vector3(0,1.22,.145),Vector3(.34,.067,.157),"signal_off")
	if i>=0: indicator.append(glow)
	_plaque(Vector3(p.x,1.47,p.y+.12),label,1.52,.31,.0058,0.)
	items.append({"kind":which,"i":i,"at":p})

func _gate(p:Vector2,label:String)->void:
	barrier=Node3D.new();add_child(barrier)
	barrier.position=Vector3(p.x,1.31,p.y);gate_start=barrier.position
	_part(barrier,Vector3.ZERO,Vector3(1.78,2.60,.20),"steel")
	for x in [-.53,0.,.53]:
		_part(barrier,Vector3(x,0.,.112),Vector3(.48,2.29,.06),"rim")
	for x in [-1.12,1.12]:
		_box(Vector3(p.x+x,1.38,p.y),Vector3(.25,2.78,.38),"charcoal",true)
	_box(Vector3(p.x,2.70,p.y),Vector3(2.59,.19,.37),"charcoal")
	_box(Vector3(p.x,2.77,p.y+.21),Vector3(1.46,.07,.12),"bright")
	_plaque(Vector3(p.x,3.08,p.y+.12 if zone==COURT else p.y-.12),label,2.60,.34,.0065,0. if zone==COURT else PI)
	gate_area=Rect2(p-Vector2(.93,.16),Vector2(1.86,.32))
	items.append({"kind":"pool_exit" if zone==POOL else "court_exit","at":p+Vector2(0.,.5 if zone==COURT else -1.10),"i":0})

func set_progress(value:int)->void:
	for i in indicator.size():
		var active:bool=(value & (1<<i))!=0 if zone==POOL else WINDOW_ORDER.find(i)<value
		indicator[i].material_override=mats["signal_on" if active else "signal_off"]
		if zone==COURT: lamps[i].material_override=mats["focus" if active else "dark_glass"]
	gate_open=value==3
	if is_instance_valid(flow):
		flow.pumps=value
		flow.update_sound()

func update_water(dt:float,before:Vector2,after:Vector2,running:bool)->void:
	if is_instance_valid(flow): flow.update_water(dt,before,after,running)

func tick(dt:float)->void:
	gate_fraction=move_toward(gate_fraction,1. if gate_open else 0.,dt*1.12)
	barrier.position=gate_start+Vector3.UP*smoothstep(0.,1.,gate_fraction)*2.78

func wet(p:Vector2)->bool:
	for r in pool_water:
		if r.has_point(p): return true
	return false

func ground(p:Vector2)->float:
	var c:=Vector2i(roundi(p.x/6.),roundi(p.y/6.))
	if zone!=POOL or not wet(p): return 0.
	var t:=1.
	for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
		if _open(c+d) and plan[c.y+d.y][c.x+d.x]=="~": continue
		var dist:=3.-(p-Vector2(c)*6.).dot(Vector2(d))
		t=minf(t,smoothstep(0.,.55,dist))
	return -.37*t

func blocked(p:Vector2,r:float)->bool:
	if zone==POOL:
		if not _open(Vector2i(roundi(p.x/6.),roundi(p.y/6.))): return true
	elif absf(p.x)>18.1-r or absf(p.y)>16.8-r: return true
	if gate_fraction<.70 and gate_area.grow(r).has_point(p): return true
	for rect in blocks:
		if rect.grow(r).has_point(p): return true
	return false
