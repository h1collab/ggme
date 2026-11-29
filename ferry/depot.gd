extends Node3D

const CELL := 2.6
const ENTRY_LAMP_ENERGY := 1.13
const SPAWN := Vector2i(9,14)
const TAPES := [Vector2i(3,11),Vector2i(14,10),Vector2i(4,3)]
const RADIO := Vector2i(13,3)
const EXIT := Vector2i(9,1)
const BEACON := Vector2i(10,2)
const DISPATCH := Vector2i(8,2)
const WRITING := Vector2i(7,14)
const RETURN_TICKET := Vector2i(4,4)
const Desk = preload("res://ferry/writing_desk.gd")
const EVIDENCE := [Vector2i(16,12), Vector2i(3,2), Vector2i(3,8)]
const GHOST := Vector2i(9,5)
const HIDES := [Vector2i(5,12),Vector2i(6,5),Vector2i(12,5),Vector2i(13,12)]
const BATTERIES := [Vector2i(11,13),Vector2i(14,4)]
const DIRS := [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const SLOTS := ["radio","crate","container","walker"]
var cells := {}
var materials := {}
var assets := {}
var used := {}
var tapes: Array[Node3D] = []
var battery_nodes: Array[Node3D] = []
var lamps: Array[OmniLight3D] = []
var entry_lamp: OmniLight3D
var gate: Node3D
var ghost: Node3D
var ghost_player: AnimationPlayer
var switch_light: OmniLight3D
var beacon_light: OmniLight3D
var beacon_spill: OmniLight3D
var dispatch_lamp: MeshInstance3D
var writing: Desk
var ticket_node: Node3D
var beacon_indicator: MeshInstance3D
var evidence_nodes: Array[Node3D] = []
var cube: BoxMesh
var seat_shell: ArrayMesh
var seat_rail: CylinderMesh
var batch := {}
var signs := 0
var photo_sets := 0
var major_fixtures: Array[Rect2] = []

func init_depot() -> void:
	cube = BoxMesh.new()
	_carve()
	_environment()
	_materials()
	seat_shell=preload("res://ferry/seat_shell.gd").build()
	seat_rail=CylinderMesh.new()
	seat_rail.top_radius=.5
	seat_rail.bottom_radius=.5
	seat_rail.height=1.0
	seat_rail.radial_segments=10
	_load_models()
	for flat in cells:
		var c: Vector2i = flat
		var p := pos(c)
		var flooring := "floor"
		if c.x<=6 or (c.x>=12 and c.y<=5): flooring="service_floor"
		box(p+Vector3.DOWN*0.18,Vector3(CELL,.36,CELL),flooring)
		box(p+Vector3.UP*3.08,Vector3(CELL+.04,.20,CELL+.04),"ceiling")
		for d: Vector2i in DIRS:
			if not cells.has(c+d):
				var n := Vector3(d.x,0,d.y)
				var l := p+n*CELL*.5
				var wide := d.x==0
				var size := Vector3(CELL+.055,3.04,.18) if wide else Vector3(.18,3.04,CELL+.055)
				box(l+Vector3.UP*1.49,size,"wall")
				var kick := Vector3(CELL+.035,.16,.08) if wide else Vector3(.08,.16,CELL+.035)
				var facing := l-n*.104
				box(facing+Vector3.UP*.081,kick,"trim")
				if c.x>=7 and c.x<=11 or (c.x>=12 and c.y>=8):
					box(facing+Vector3.UP*.524,Vector3(kick.x*1.0,.86,kick.z*1.0),"dado")
					box(facing+Vector3.UP*.974,kick*Vector3(1,.31,1)+Vector3(.016,0,.016),"pipe")
	var ceiling_pipes := CylinderMesh.new()
	ceiling_pipes.top_radius = .063
	ceiling_pipes.bottom_radius = .063
	ceiling_pipes.radial_segments = 8
	ceiling_pipes.height = 31.1
	for x in [8.08,9.89,10.04]:
		mesh(ceiling_pipes,Vector3(x*CELL,2.77,8.15*CELL),"pipe",Vector3(PI*.5,0,0))
	for j in [2,5,8,11,14]:
		var p := pos(Vector2i(9,j))
		box(p+Vector3.UP*2.96,Vector3(.25,.13,1.18),"trim")
		box(p+Vector3.UP*2.88,Vector3(.18,.037,1.04),"amber" if j==14 or j==8 else "cool")
		light(p+Vector3.UP*2.63,Color("#ffd1a3") if j==14 or j==8 else Color("#a1d7dd"),1.35,7.9)
	_portal(pos(Vector2i(9,12))+Vector3(0,0,.81),0,true)
	_portal(pos(Vector2i(9,11))+Vector3(0,0,-.68),6)
	_portal(pos(Vector2i(9,5))+Vector3(0,0,-.70),7)
	plate(2,pos(Vector2i(4,2))+Vector3(0,1.96,-1.16),1.27)
	plate(3,pos(Vector2i(2,10))+Vector3(-1.177,1.76,-.38),1.24,PI*.5)
	plate(4,pos(Vector2i(16,10))+Vector3(1.176,1.88,0),1.27,-PI*.5)
	plate(5,pos(RADIO)+Vector3(2.02,2.00,-3.768),1.49)
	plate(8,pos(EXIT)+Vector3(0,2.66,.36),1.36)
	for i in TAPES.size():
		var p := pos(TAPES[i])
		box(p+Vector3(.8,.53,-.46),Vector3(.78,1.06,.63),"trim")
		var item := _cassette(p+Vector3(.77,1.12,-.48),i)
		tapes.append(item)
		light(p+Vector3(.65,2.2,-.68),Color("#ffc796") if i!=2 else Color("#8cdda8"),1.31,6.6)
	for c: Vector2i in HIDES:
		var p := pos(c)
		box(p+Vector3(-.81,1.15,-.88),Vector3(.25,2.3,.83),"trim")
		box(p+Vector3(-.19,1.15,-1.15),Vector3(1.24,2.3,.22),"trim")
		plate(9,p+Vector3(-.25,1.62,-1.003),.47)
	for i in BATTERIES.size():
		var p := pos(BATTERIES[i])
		var n := Node3D.new()
		add_child(n)
		n.position = p+Vector3(.55,.28,-.34)
		var b := BoxMesh.new()
		b.size = Vector3(.24,.14,.11)
		mesh(b,Vector3.ZERO,"cool",Vector3.ZERO,n)
		battery_nodes.append(n)
		light(p+Vector3(.52,.47,-.34),Color("#6aa99f"),.25,2.0)
	var rp := pos(RADIO)
	box(rp+Vector3(.49,.48,-.48),Vector3(1.4,.96,.74),"trim")
	if not model_at("radio",rp+Vector3(.46,.99,-.44),.44):
		box(rp+Vector3(.46,1.19,-.44),Vector3(.73,.41,.39),"pipe")
	light(rp+Vector3(.52,2.21,-.59),Color("#f0bb80"),1.45,7.2)
	for cell in [Vector2i(2,9),Vector2i(5,12),Vector2i(3,10),Vector2i(15,9),Vector2i(14,12),Vector2i(5,2),Vector2i(11,3)]:
		var p := pos(cell)+Vector3(-.76,0,-.78)
		if not model_at("crate",p,0.88):
			box(p+Vector3.UP*.43,Vector3(.84,.86,.81),"pipe")
	model_at("container",pos(Vector2i(2,10))+Vector3(0,0,.78),1.97,PI*.5)
	_dress_terminal()
	_dress_evidence()
	_dress_dispatch()
	writing=Desk.new()
	writing.position=pos(WRITING)+Vector3(-.52,0,-.39)
	add_child(writing)
	writing.build(materials)
	_solid_fixture(writing.position,Vector2(1.64,.84))
	_dress_ticket()
	_gate()
	_ghost()
	_flush()

func _carve() -> void:
	_rect(8,1,10,14)         # Main spine and pier.
	_rect(7,12,11,14)        # Wider entry concourse with a real waiting area.
	_rect(2,8,6,12)          # Freight hall with a masonry island.
	_rect(12,8,16,13)        # Ticket hall and returning queue lane.
	_rect(2,2,6,5)           # Pump room.
	_rect(12,2,16,5)         # Radio and isolated control annex.
	_rect(4,5,14,5)
	_rect(4,10,14,11)
	_rect(6,5,6,10)
	_rect(12,5,12,10)
	_rect(9,12,12,13)
	for solid in [Vector2i(4,9),Vector2i(4,10),Vector2i(4,11),Vector2i(15,10),Vector2i(15,11),Vector2i(5,3),Vector2i(15,3)]:
		cells.erase(solid)
	# Stop the long side corridors reading as uninterrupted tunnels.
	cells.erase(Vector2i(6,7))
	_rect(5,6,5,8)
	cells.erase(Vector2i(12,7))
	_rect(13,6,13,8)

func _rect(x0:int,z0:int,x1:int,z1:int) -> void:
	for x in range(x0,x1+1):
		for z in range(z0,z1+1): cells[Vector2i(x,z)] = true

func pos(c: Vector2i) -> Vector3:
	return Vector3(c.x*CELL,0,c.y*CELL)

func cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x/CELL),roundi(at.z/CELL))

func walkable(at: Vector3, r: float = .23) -> bool:
	for off in [Vector3.ZERO,Vector3(r,0,0),Vector3(-r,0,0),Vector3(0,0,r),Vector3(0,0,-r)]:
		if not cells.has(cell(at+off)): return false
	var point := Vector2(at.x,at.z)
	for bounds in major_fixtures:
		if bounds.grow(r).has_point(point): return false
	return true

func visible_from(a: Vector3,b: Vector3) -> bool:
	var n := maxi(1,ceili(a.distance_to(b)/.38))
	for i in range(n+1):
		if not cells.has(cell(a.lerp(b,float(i)/n))):
			return false
	return true

func route(start: Vector2i,end: Vector2i) -> Array[Vector2i]:
	var head := 0
	var open: Array[Vector2i] = [start]
	var seen := {start:start}
	while head<open.size():
		var p := open[head]
		head += 1
		if p==end: break
		for d: Vector2i in DIRS:
			var next := p+d
			if cells.has(next) and not seen.has(next):
				seen[next]=p
				open.append(next)
	var result: Array[Vector2i] = []
	if not seen.has(end): return result
	var tail := end
	while tail!=start:
		result.push_front(tail)
		tail=seen[tail]
	return result

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#101b22")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9baeb4")
	env.ambient_light_energy = .46
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.35
	env.fog_enabled = true
	env.fog_light_color = Color("#172930")
	env.fog_density = .023
	env.fog_sky_affect = .7
	env.glow_enabled = true
	env.glow_intensity = .39
	env.glow_bloom = .11
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _materials() -> void:
	for p in [["wall","#5f6562",.72,.40],["floor","#444c46",.36,.34],["ceiling","#323939",.79,.24],["pipe","#455858",.39,.41]]:
		var s := ShaderMaterial.new()
		s.shader = preload("res://ferry/station.gdshader")
		s.set_shader_parameter("rough_metal",preload("res://harbor/streetscape/paint_wear.webp"))
		s.set_shader_parameter("metal_normal",preload("res://ferry/art/metal-normal.webp"))
		s.set_shader_parameter("photo_rough",preload("res://harbor/streetscape/paint_rough.webp"))
		s.set_shader_parameter("is_floor",p[0]=="floor")
		s.set_shader_parameter("tint",Color(p[1]))
		s.set_shader_parameter("roughness",p[2])
		s.set_shader_parameter("worn",p[3])
		s.set_shader_parameter("tiled",p[0]=="floor" or p[0]=="wall")
		materials[p[0]] = s
	for row in [["trim","#293238",0.0],["cool","#84d2d0",1.49],["amber","#ffc080",1.64],["red","#ea5149",1.69],["band","#76534b",0.0],["ink","#11191c",0.0],["bone","#738585",0.0],["hazard","#ab8348",0.0],["window","#233c40",.17],["stone","#54534b",0.0],["brass","#7d694c",0.0],["rubber","#1d2324",0.0],["socket","#1d3433",0.0],["seat","#405354",0.0],["steel","#546261",0.0],["paper","#cabf9b",0.0],["paper_dark","#81765a",0.0]]:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(row[1])
		m.roughness = .68
		m.metallic = .13
		if float(row[2])>0:
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = row[2]
		materials[row[0]]=m
	var chair := ShaderMaterial.new()
	chair.shader=preload("res://ferry/seat_finish.gdshader")
	chair.set_shader_parameter("scuffs",preload("res://harbor/streetscape/paint_wear.webp"))
	chair.set_shader_parameter("base",Color("#27484a"))
	chair.set_shader_parameter("exposed",Color("#5d786e"))
	materials["seat"]=chair
	materials["dado"]=materials["trim"]
	materials["service_floor"]=materials["floor"]
	var ceramic := _photo_asset("worn_tile_floor")
	var concrete := _photo_asset("concrete_wall_003")
	_photo_surface("floor",ceramic,Color("#e5e7da"),2.0,0,Vector2(.16,.03))
	_photo_surface("service_floor",ceramic,Color("#c7c2ac"),2.0,0,Vector2(.16,.03))
	_photo_surface("wall",concrete,Color("#b6b4a4"),3.0,1,Vector2(.12,1.14))
	_photo_surface("dado",ceramic,Color("#7faaa3"),1.12,2,Vector2(.18,.07))

func _photo_asset(stem: String) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	for kind in ["diff_2k","nor_gl_2k","rough_1k"]:
		var filename: String = "res://ferry/photomaps/"+stem+"_"+kind+".jpg"
		if not ResourceLoader.exists(filename,"Texture2D"): return []
		var tex := load(filename) as Texture2D
		if tex == null or tex.get_width() != (1024 if kind=="rough_1k" else 2048): return []
		result.append(tex)
	photo_sets+=1
	return result

func _photo_surface(key: String, maps: Array[Texture2D], tone: Color, repeat_span: float, variant: int, uv_offset: Vector2) -> void:
	if maps.is_empty(): return
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://ferry/photo_surface.gdshader")
	mat.set_shader_parameter("photograph",maps[0])
	mat.set_shader_parameter("relief",maps[1])
	mat.set_shader_parameter("roughness_map",maps[2])
	mat.set_shader_parameter("tint",tone)
	mat.set_shader_parameter("span",repeat_span)
	mat.set_shader_parameter("finish",variant)
	mat.set_shader_parameter("offset",uv_offset)
	materials[key]=mat

func box(at: Vector3,size: Vector3,key: String) -> void:
	var sector := Vector2i(floori(at.x/(CELL*6)),floori(at.z/(CELL*6)))
	var bucket := [key,sector]
	if not batch.has(bucket): batch[bucket] = []
	batch[bucket].append(Transform3D(Basis.IDENTITY.scaled(size),at))

func _flush() -> void:
	for key in batch:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = batch[key].size()
		for i in mm.instance_count: mm.set_instance_transform(i,batch[key][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = materials[key[0]]
		add_child(n)

func mesh(m: Mesh,at: Vector3,key: String,angles: Vector3=Vector3.ZERO,parent: Node3D=null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh=m
	n.material_override=materials[key]
	n.position=at
	n.rotation=angles
	(self if parent==null else parent).add_child(n)
	return n

func light(at: Vector3,tone: Color,power: float,radius: float) -> OmniLight3D:
	var n := OmniLight3D.new()
	n.position=at
	n.light_color=tone
	n.light_energy=power
	n.omni_range=radius
	n.omni_attenuation=1.25
	add_child(n)
	lamps.append(n)
	return n

func plate(idx: int,at: Vector3,width: float,yaw: float=0.0) -> void:
	var height := width*(144.0/496.0)
	var turn := Basis(Vector3.UP,yaw)
	var panel := BoxMesh.new()
	panel.size=Vector3(width+.014,height+.014,.048)
	mesh(panel,at-turn*Vector3(0,0,.028),"trim",Vector3(0,yaw,0))
	var face := QuadMesh.new()
	face.size=Vector2(width,height)
	var n := MeshInstance3D.new()
	n.mesh=face
	n.position=at
	n.rotation.y=yaw
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://ferry/plate.gdshader")
	mat.set_shader_parameter("atlas",preload("res://ferry/art/terminal-plates.webp"))
	mat.set_shader_parameter("region",Vector4((idx%4*512.0+8.5)/2048.0,(floori(idx/4.0)*160.0+8.5)/640.0,495.0/2048.0,143.0/640.0))
	mat.set_shader_parameter("backlight",.67 if idx==1 else .041)
	n.material_override=mat
	add_child(n)
	signs+=1
	for side in [-1,1]:
		var fastener := CylinderMesh.new()
		fastener.top_radius=.016
		fastener.bottom_radius=.016
		fastener.height=.01
		fastener.radial_segments=6
		mesh(fastener,at+turn*Vector3(width*.477*side,0,.008),"pipe",Vector3(PI*.5,yaw,0))

func _portal(p: Vector3,id: int,clock_above:=false) -> void:
	var z := p.z
	var y := 2.43 if clock_above else (2.20 if id==6 else 2.33)
	var w := 2.01 if clock_above else 2.50
	box(Vector3(p.x,y-.04,z-.10),Vector3(w+.27,w*(144.0/496.0)+.08,.27),"pipe")
	for x in [-1,1]:
		box(Vector3(p.x+x*w*.43,2.71,z-.16),Vector3(.066,.60,.09),"pipe")
		box(Vector3(p.x+x*w*.52,y-.035,z-.03),Vector3(.06,.39,.23),"trim")
	plate(id,Vector3(p.x,y-.04,z+.045),w)
	if clock_above:
		box(Vector3(p.x,2.895,z-.069),Vector3(.87,.27,.26),"ink")
		plate(1,Vector3(p.x,2.895,z+.075),.80)

func _shutter(at: Vector3,yaw: float,tag: int) -> void:
	var root := Node3D.new()
	root.position=at
	root.rotation.y=yaw
	add_child(root)
	mesh(_part(Vector3(2.22,1.72,.12)),Vector3(0,1.57,0),"ink",Vector3.ZERO,root)
	for i in 13:
		mesh(_part(Vector3(2.15,.092,.048)),Vector3(0,.91+i*.108,.081),"pipe",Vector3.ZERO,root)
	for x in [-1.12,1.12]:
		mesh(_part(Vector3(.093,1.84,.22)),Vector3(x,1.58,.097),"trim",Vector3.ZERO,root)
	mesh(_part(Vector3(2.48,.13,.41)),Vector3(0,.79,.175),"stone",Vector3.ZERO,root)
	mesh(_part(Vector3(2.39,.22,.33)),Vector3(0,2.49,.07),"pipe",Vector3.ZERO,root)
	plate(tag,at+Basis(Vector3.UP,yaw)*Vector3(0,1.86,.126),.86,yaw)

func _part(size: Vector3) -> BoxMesh:
	var part := BoxMesh.new()
	part.size=size
	return part

func _glass(at: Vector3,yaw: float) -> void:
	var root := Node3D.new()
	root.position=at
	root.rotation.y=yaw
	add_child(root)
	mesh(_part(Vector3(2.25,1.33,.105)),Vector3(0,1.94,0),"ink",Vector3.ZERO,root)
	for i in range(-9,10):
		mesh(_part(Vector3(.105,1.15,.045)),Vector3(i*.112,1.94,.049),"window" if i%3 else "pipe",Vector3.ZERO,root)
	for i in 12:
		mesh(_part(Vector3(2.15,.021,.021)),Vector3(0,1.39+i*.097,.077),"socket",Vector3.ZERO,root)
	for i in [-1,0,1]:
		mesh(_part(Vector3(.055,1.34,.081)),Vector3(i*1.08,1.94,.09),"trim",Vector3.ZERO,root)
	for y in [1.28,1.94,2.60]:
		mesh(_part(Vector3(2.24,.061,.10)),Vector3(0,y,.083),"pipe",Vector3.ZERO,root)
	mesh(_part(Vector3(2.36,.09,.28)),Vector3(0,1.245,.103),"stone",Vector3.ZERO,root)

func _solid_fixture(at: Vector3, size: Vector2) -> void:
	major_fixtures.append(Rect2(Vector2(at.x,at.z)-size*.5,size))

func _barrier(at: Vector3) -> void:
	_solid_fixture(at,Vector2(3.75,.10))
	for sx in [-1.82,1.82]:
		box(at+Vector3(sx,.70,0),Vector3(.08,1.40,.10),"pipe")
		box(at+Vector3(sx,.035,0),Vector3(.29,.07,.24),"trim")
	for y in [.79,1.30]:
		box(at+Vector3(0,y,0),Vector3(3.72,.056,.069),"pipe")
	for i in range(-5,6):
		box(at+Vector3(i*.31,1.30,.038),Vector3(.13,.058,.013),"hazard")

func _seat_tube(a: Vector3,b: Vector3,diameter: float,key:String,root:Node3D) -> void:
	var line := b-a
	var part:=mesh(seat_rail,(a+b)*.5,key,Vector3.ZERO,root)
	part.basis=Basis(Quaternion(Vector3.UP,line.normalized())).scaled_local(Vector3(diameter,line.length(),diameter))

func _bench(origin:Vector3,yaw:float=0.0) -> void:
	var root := Node3D.new()
	root.position=origin
	root.rotation.y=yaw
	add_child(root)
	_seat_tube(Vector3(-1.04,.435,-.024),Vector3(1.04,.435,-.024),.077,"steel",root)
	for x in [-.66,0.0,.66]:
		mesh(seat_shell,Vector3(x,0,0),"seat",Vector3.ZERO,root)
		_seat_tube(Vector3(x,.428,-.105),Vector3(x,.701,-.367),.043,"pipe",root)
		_seat_tube(Vector3(x-.115,.456,.11),Vector3(x+.115,.456,.11),.023,"trim",root)
		for dx in [-.18,.18]:
			var fastener := _part(Vector3(.027,.019,.038))
			mesh(fastener,Vector3(x+dx,.495,.203),"steel",Vector3.ZERO,root)
	for x in [-.74,.74]:
		_seat_tube(Vector3(x,.42,-.018),Vector3(x-.018,.048,.066),.066,"steel",root)
		_seat_tube(Vector3(x-.018,.043,-.186),Vector3(x-.018,.043,.263),.050,"trim",root)
		for z in [-.165,.235]:
			mesh(_part(Vector3(.078,.033,.064)),Vector3(x-.018,.017,z),"rubber",Vector3.ZERO,root)
	for x in [-.997,-.332,.332,.997]:
		_seat_tube(Vector3(x,.425,-.114),Vector3(x,.657,-.124),.033,"steel",root)
		_seat_tube(Vector3(x,.657,-.124),Vector3(x,.683,.131),.040,"steel",root)
		_seat_tube(Vector3(x,.683,.025),Vector3(x,.683,.172),.051,"rubber",root)
	var extent := Vector2(.64,2.12) if absf(sin(yaw))>.5 else Vector2(2.12,.64)
	_solid_fixture(origin,extent)

func _bollard(p: Vector3) -> void:
	_solid_fixture(p,Vector2(.14,.14))
	box(p+Vector3.UP*.025,Vector3(.29,.05,.29),"trim")
	var steel := CylinderMesh.new()
	steel.top_radius=.062
	steel.bottom_radius=.070
	steel.height=1.01
	steel.radial_segments=10
	mesh(steel,p+Vector3.UP*.54,"pipe")
	var cap := SphereMesh.new()
	cap.radius=.064
	cap.height=.105
	mesh(cap,p+Vector3.UP*1.03,"brass")
	var belt := CylinderMesh.new()
	belt.top_radius=.065
	belt.bottom_radius=.065
	belt.height=.115
	belt.radial_segments=10
	mesh(belt,p+Vector3.UP*.89,"hazard")

func _service_units(p: Vector3) -> void:
	# Wall-mounted switch gear, vents and conductor lines around the radio desk.
	box(p+Vector3(0,1.41,0),Vector3(1.13,1.20,.32),"trim")
	box(p+Vector3(0,1.43,.153),Vector3(1.03,1.10,.060),"pipe")
	for row in range(5):
		box(p+Vector3(-.28,1.15+row*.075,.201),Vector3(.31,.030,.022),"ink")
	for col in range(3):
		box(p+Vector3(-.21+col*.20,1.74,.196),Vector3(.072,.057,.028),"socket")
		box(p+Vector3(-.21+col*.20,1.75,.217),Vector3(.036,.018,.017),"red" if col==1 else "cool")
	plate(12,p+Vector3(.17,1.44,.20),.48)
	for x in [-.37,-.23,.32]:
		box(p+Vector3(x,2.52,.04),Vector3(.043,1.03,.056),"pipe")
		box(p+Vector3(x,2.64,.055),Vector3(.072,.048,.072),"trim")
		box(p+Vector3(x,.47,.036),Vector3(.041,.76,.059),"pipe")

func _dress_terminal() -> void:
	_glass(pos(Vector2i(7,13))+Vector3(-1.174,0,0),PI*.5)
	_shutter(pos(Vector2i(11,14))+Vector3(1.174,0,-.36),-PI*.5,10)
	_shutter(pos(Vector2i(16,12))+Vector3(1.174,0,0),-PI*.5,10)
	_glass(pos(Vector2i(13,2))+Vector3(0,0,-1.174),0)
	_glass(pos(Vector2i(10,7))+Vector3(1.174,0,0),-PI*.5)
	var control_wall := pos(Vector2i(15,2))+Vector3(0,0,-1.12)
	_service_units(control_wall)
	_service_units(pos(Vector2i(12,2))+Vector3(-.19,0,-1.10))
	for i in [-1,1]:
		_bollard(pos(Vector2i(9,13))+Vector3(i*1.73,0,-.62))
		_bollard(pos(Vector2i(9,10))+Vector3(i*1.72,0,-.64))
	var span := pos(Vector2i(9,13))
	for x in [-6.12,6.12]:
		box(span+Vector3(x,1.16,-1.14),Vector3(.15,2.32,.34),"pipe")
		box(span+Vector3(x,2.34,-1.14),Vector3(.24,.13,.38),"trim")
		box(span+Vector3(x,.57,-1.20),Vector3(.21,.09,.57),"rubber")
	for z in [3,7,10,13]:
		var ceiling := pos(Vector2i(9,z))
		box(ceiling+Vector3(0,2.975,.43),Vector3(7.46,.13,.21),"pipe")
		box(ceiling+Vector3(-2.53,2.87,.43),Vector3(.87,.14,.34),"trim")
		box(ceiling+Vector3(2.53,2.87,.43),Vector3(.87,.14,.34),"trim")
	plate(14,pos(Vector2i(7,14))+Vector3(-1.175,1.71,-.43),1.12,PI*.5)
	plate(12,pos(RADIO)+Vector3(.49,.67,-.012),.53)
	for z in range(2,15):
		var f := pos(Vector2i(9,z))
		for sx in [-1,1]:
			box(f+Vector3(sx*1.85,.006,0),Vector3(.038,.012,2.53),"hazard")
		for k in range(-4,5):
			box(f+Vector3(k*.27,.011,-.74),Vector3(.17,.018,.055),"trim")
	# Title-screen dressing is all in the same playable terminal.
	var booth := pos(Vector2i(11,13))
	_barrier(booth+Vector3(.30,0,-.89))
	_bench(pos(Vector2i(7,12))+Vector3(-.72,0,.22),PI*.5)
	_bench(pos(Vector2i(8,14))+Vector3(.12,0,.93),PI)
	_glass(pos(Vector2i(7,12))+Vector3(-1.174,0,0),PI*.5)
	plate(4,booth+Vector3(.03,1.88,1.11),1.13)
	box(booth+Vector3(.03,1.38,.96),Vector3(1.76,1.79,.22),"dado")
	box(booth+Vector3(.03,.94,1.07),Vector3(1.88,.106,.38),"stone")
	_solid_fixture(booth+Vector3(.03,0,.98),Vector2(1.88,.40))
	light(booth+Vector3(-.18,2.33,.45),Color("#cf9a60"),1.14,6.4)
	entry_lamp=light(pos(Vector2i(7,13))+Vector3(.46,2.42,-.19),Color("#94b3b9"),ENTRY_LAMP_ENERGY,6.4)
	light(pos(Vector2i(7,13))+Vector3(.96,1.31,.05),Color("#bbc3b1"),.29,3.72)
	light(pos(Vector2i(9,13))+Vector3(1.7,2.23,-.65),Color("#62aebb"),1.45,8.0)
	light(pos(Vector2i(10,12))+Vector3(-.5,1.95,-.68),Color("#e98e53"),1.20,6.1)
	for st in [Vector2i(7,13),Vector2i(11,14),Vector2i(8,9),Vector2i(10,7),Vector2i(2,11),Vector2i(16,12)]:
		var p := pos(st)
		var side:= -1.0 if st.x<=8 else 1.0
		_bench(p+Vector3(side*.87,0,.2),-PI*.5*side)
	for z in [6,9,12]:
		var p := pos(Vector2i(9,z))
		for side in [-1,1]:
			box(p+Vector3(side*3.61,1.48,.08),Vector3(.36,2.96,.42),"pipe")
			box(p+Vector3(side*3.38,.86,.09),Vector3(.13,.24,.56),"band")
			box(p+Vector3(side*3.58,2.73,.10),Vector3(.41,.16,.53),"trim")
	for z in [5,11]:
		var p := pos(Vector2i(9,z))
		box(p+Vector3(0,2.84,.12),Vector3(7.3,.24,.25),"pipe")
		for sx in [-3.2,3.2]:
			box(p+Vector3(sx,2.29,.09),Vector3(.27,.13,.26),"red")
			light(p+Vector3(sx,2.19,.20),Color("#d46855"),.55,3.8)
	var t := pos(Vector2i(13,3))
	for y in [.31,.55,.76]:
		box(t+Vector3(.48,y,-.085),Vector3(.99,.163,.065),"pipe")
		box(t+Vector3(.48,y+.035,-.036),Vector3(.23,.036,.038),"band")
	var e := pos(EXIT)
	for sx in [-.75,-.45,-.15,.15,.45,.75]:
		box(e+Vector3(sx,.014,.83),Vector3(.14,.028,.37),"band")

func _dress_ticket() -> void:
	var at:=pos(RETURN_TICKET)+Vector3(.63,0,-.62)
	box(at+Vector3.UP*.33,Vector3(.76,.65,.58),"trim")
	box(at+Vector3.UP*.671,Vector3(.69,.035,.48),"pipe")
	ticket_node=Node3D.new()
	ticket_node.position=at+Vector3(-.02,.70,0)
	ticket_node.rotation.y=-.22
	add_child(ticket_node)
	var paper:=StandardMaterial3D.new()
	paper.albedo_color=Color("#50868e")
	paper.roughness=.96
	var face:=mesh(_part(Vector3(.27,.009,.126)),Vector3.ZERO,"paper",Vector3.ZERO,ticket_node)
	face.material_override=paper
	for x in [-.045,.03,.082]:
		mesh(_part(Vector3(.013,.002,.090)),Vector3(x,.006,0),"ink",Vector3.ZERO,ticket_node)
	ticket_node.hide()

func _dress_dispatch() -> void:
	var at:=pos(DISPATCH)+Vector3(-1.140,1.37,.04)
	box(at,Vector3(.14,.56,.42),"trim")
	box(at+Vector3(.074,.004,0),Vector3(.042,.51,.37),"pipe")
	for i in 5:
		box(at+Vector3(.103,.115+i*.023,-.084),Vector3(.028,.011,.125),"ink")
	box(at+Vector3(.097,-.035,.106),Vector3(.082,.249,.068),"ink")
	for y in [.097,-.166]:
		box(at+Vector3(.129,y,.106),Vector3(.09,.072,.094),"rubber")
	for i in 3:
		box(at+Vector3(.102,-.152,-.10+i*.057),Vector3(.032,.038,.033),"bone")
	dispatch_lamp=mesh(_part(Vector3(.034,.032,.048)),at+Vector3(.102,.191,.045),"ink")
	plate(5,at+Vector3(.103,.421,0),.70,PI*.5)

func set_dispatch(state:int) -> void:
	dispatch_lamp.material_override=materials[["ink","amber","cool"][clampi(state,0,2)]]

func _dress_evidence() -> void:
	for i in EVIDENCE.size():
		var p := pos(EVIDENCE[i])
		# Put the desktop at the edge of the tile; the player can reach the papers from the aisle.
		var place := p+Vector3(.73,0,-.64) if i!=0 else p+Vector3(.79,0,-.53)
		box(place+Vector3.UP*.84,Vector3(.75,.105,.53),"pipe")
		for side in [-.31,.31]:
			for z in [-.19,.19]:
				box(place+Vector3(side,.397,z),Vector3(.064,.794,.06),"trim")
		var item:=Node3D.new()
		item.position=place+Vector3(-.08,.915,.035)
		item.rotation.y=.12*(i-1)
		add_child(item)
		mesh(_part(Vector3(.294,.014,.224)),Vector3.ZERO,"paper_dark",Vector3.ZERO,item)
		mesh(_part(Vector3(.278,.009,.205)),Vector3(0,.012,0),"paper",Vector3.ZERO,item)
		for row in 5:
			mesh(_part(Vector3(.11+.018*(row%3),.002,.008)),Vector3(-.031,.018,-.060+row*.030),"paper_dark",Vector3.ZERO,item)
		mesh(_part(Vector3(.023,.003,.022)),Vector3(.091,.018,-.051),"band",Vector3.ZERO,item)
		light(place+Vector3(-.18,1.52,.29),Color("#e2b381"),.35,2.8)
		evidence_nodes.append(item)
	var b := pos(BEACON)+Vector3(1.04,0,-.18)
	box(b+Vector3(0,.96,0),Vector3(.27,1.92,.36),"pipe")
	box(b+Vector3(-.18,1.20,.015),Vector3(.21,.47,.28),"trim")
	plate(12,b+Vector3(-.277,1.36,-.012),.23,-PI*.5)
	beacon_indicator=mesh(_part(Vector3(.056,.043,.121)),b+Vector3(-.284,1.27,-.018),"red")
	box(b+Vector3(-.27,1.13,-.018),Vector3(.07,.075,.061),"bone")
	beacon_light=light(b+Vector3(-.38,1.39,-.018),Color("#d86b4e"),.31,2.8)
	var head := pos(EXIT)+Vector3(-.82,2.56,.54)
	box(head,Vector3(.25,.20,.29),"pipe")
	box(head+Vector3(0,-.07,.13),Vector3(.15,.075,.030),"bone")
	beacon_spill=light(head+Vector3(0,-.20,.24),Color("#86e1cd"),0.0,7.6)

func set_beacon(on: bool) -> void:
	beacon_indicator.material_override=materials["cool" if on else "red"]
	beacon_light.light_color=Color("#8ce6cc") if on else Color("#d86b4e")
	beacon_light.light_energy=1.65 if on else .31
	beacon_spill.light_energy=2.0 if on else 0.0

func _cassette(at: Vector3,i: int) -> Node3D:
	var obj := Node3D.new()
	obj.position = at
	add_child(obj)
	var shape := BoxMesh.new()
	shape.size=Vector3(.35,.077,.23)
	mesh(shape,Vector3.ZERO,"ink",Vector3(0,0,-.08),obj)
	var decal := BoxMesh.new()
	decal.size=Vector3(.14,.009,.12)
	mesh(decal,Vector3(0,.042,0),"amber" if i<2 else "cool",Vector3(0,0,-.08),obj)
	return obj

func _gate() -> void:
	var p := pos(EXIT)
	gate = Node3D.new()
	gate.position = p+Vector3(0,0,.16)
	add_child(gate)
	var q := BoxMesh.new()
	q.size=Vector3(2.30,2.46,.17)
	mesh(q,Vector3.UP*1.23,"trim",Vector3.ZERO,gate)
	for x in [-1,1]:
		box(p+Vector3(x*1.21,1.30,.19),Vector3(.19,2.6,.26),"pipe")
	box(p+Vector3(0,2.72,.19),Vector3(2.6,.20,.28),"pipe")
	box(p+Vector3(-2.62,1.50,.16),Vector3(2.46,3.00,.20),"wall")
	box(p+Vector3(2.62,1.50,.16),Vector3(2.46,3.00,.20),"wall")
	box(p+Vector3(.94,1.19,.37),Vector3(.42,.53,.21),"pipe")
	plate(11,p+Vector3(.94,1.31,.487),.36)
	for row in range(3):
		for col in range(3):
			box(p+Vector3(.86+col*.076,1.09+row*.047,.492),Vector3(.041,.026,.022),"bone")
	box(p+Vector3(.94,1.42,.487),Vector3(.11,.028,.022),"red")
	for i in range(12):
		var rib := _part(Vector3(2.22,.033,.041))
		mesh(rib,Vector3(0,.28+i*.168,.10),"pipe",Vector3.ZERO,gate)
	plate(13,p+Vector3(-1.52,1.76,.279),.50)
	switch_light = light(p+Vector3(0,2.52,.77),Color("#ff6355"),1.43,5.7)

func _load_models() -> void:
	for key in SLOTS:
		for ext in [".gltf",".glb"]:
			var p := "res://harbor/imported/"+str(key)+"/scene"+str(ext)
			if ResourceLoader.exists(p,"PackedScene"):
				assets[key]=load(p)
				break

func _bounds(node: Node,xform: Transform3D) -> AABB:
	var xf := xform
	if node is Node3D: xf = xform*node.transform
	var found := AABB()
	if node is MeshInstance3D and node.mesh: found=xf*node.get_aabb()
	for n in node.get_children():
		var b := _bounds(n,xf)
		if b.has_volume(): found=found.merge(b) if found.has_volume() else b
	return found

func model_at(key: String,at: Vector3,height:float,yaw:float=0) -> bool:
	if not assets.has(key): return false
	var item: Node3D = assets[key].instantiate()
	var bbox := _bounds(item,Transform3D.IDENTITY)
	if not bbox.has_volume():
		item.free()
		return false
	var wrapper := Node3D.new()
	wrapper.position=at
	wrapper.rotation.y=yaw
	add_child(wrapper)
	wrapper.add_child(item)
	var center := bbox.get_center()
	var k := height/bbox.size.y
	item.scale *= k
	item.position = -Vector3(center.x,bbox.position.y,center.z)*k
	used[key] = int(used.get(key,0))+1
	return true

func _ghost() -> void:
	ghost=Node3D.new()
	ghost.position=pos(GHOST)
	add_child(ghost)
	if assets.has("walker"):
		var body: Node3D = assets["walker"].instantiate()
		body.rotation.y=PI
		body.scale=Vector3.ONE*1.21
		ghost.add_child(body)
		for n in body.find_children("*","MeshInstance3D",true,false):
			n.material_override=materials["ink"]
		for a in body.find_children("*","AnimationPlayer",true,false):
			ghost_player=a
			if ghost_player.has_animation("Walk"):
				ghost_player.get_animation("Walk").loop_mode=Animation.LOOP_LINEAR
				ghost_player.play("Walk",.15,.76)
		used["walker"]=1
	else:
		var figure := CapsuleMesh.new()
		figure.radius=.19
		figure.height=1.79
		mesh(figure,Vector3.UP*.90,"ink",Vector3.ZERO,ghost)
		var h := SphereMesh.new()
		h.radius=.15
		h.height=.32
		mesh(h,Vector3.UP*1.88,"ink",Vector3.ZERO,ghost)
	var eye := OmniLight3D.new()
	eye.position=Vector3(0,1.52,.05)
	eye.light_color=Color("#df5845")
	eye.light_energy=.53
	eye.omni_range=2.40
	ghost.add_child(eye)
	ghost.hide()
	if ghost_player: ghost_player.active=false
