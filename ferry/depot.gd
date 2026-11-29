extends Node3D

const CELL := 2.6
const SPAWN := Vector2i(9,14)
const TAPES := [Vector2i(3,11),Vector2i(14,10),Vector2i(4,3)]
const RADIO := Vector2i(13,3)
const EXIT := Vector2i(9,1)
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
var gate: Node3D
var ghost: Node3D
var ghost_player: AnimationPlayer
var switch_light: OmniLight3D
var cube: BoxMesh
var batch := {}

func init_depot() -> void:
	cube = BoxMesh.new()
	_carve()
	_environment()
	_materials()
	_load_models()
	for flat in cells:
		var c: Vector2i = flat
		var p := pos(c)
		box(p+Vector3.DOWN*0.18,Vector3(CELL+.02,.36,CELL+.02),"floor")
		box(p+Vector3.UP*3.08,Vector3(CELL+.04,.20,CELL+.04),"ceiling")
		for d: Vector2i in DIRS:
			if not cells.has(c+d):
				var n := Vector3(d.x,0,d.y)
				var l := p+n*CELL*.5
				var wide := d.x==0
				var size := Vector3(CELL+.055,3.04,.18) if wide else Vector3(.18,3.04,CELL+.055)
				box(l+Vector3.UP*1.49,size,"wall")
				box(l+Vector3.UP*.16,size*Vector3(1,.087,1),"trim")
				box(l+Vector3.UP*.73,size*Vector3(1,.023,1)+Vector3(.02,0,.02),"band")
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
	notice("TERMINAL 04",pos(SPAWN)+Vector3(0,2.30,-4.39),.0085,Color("#d7ded2"))
	notice("03 : 17",pos(SPAWN)+Vector3(0,2.71,-4.37),.005,Color("#d6a063"))
	notice("PUMP // C",pos(Vector2i(4,4))+Vector3(0,1.95,-.88),.008,Color("#c5d8d4"))
	notice("FREIGHT // A",pos(Vector2i(3,12))+Vector3(0,1.98,-1.1),.008,Color("#d2b08e"))
	notice("TICKETS // B",pos(Vector2i(14,11))+Vector3(0,1.98,-1.1),.008,Color("#d2b08e"))
	notice("CONTROL  /  RADIO",pos(Vector2i(13,3))+Vector3(0.38,2.33,-1.31),.0059,Color("#b5d9d1"))
	notice("← FREIGHT     /     TICKETS →",pos(Vector2i(9,11))+Vector3(0,2.24,-.68),.007,Color("#cab08e"))
	notice("← PUMP     /     CONTROL →",pos(Vector2i(9,5))+Vector3(0,2.24,-.70),.007,Color("#a7cbc8"))
	notice("PIER 04    /    GATE",pos(EXIT)+Vector3(0,2.57,.61),.009,Color("#dce4c9"))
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
		notice("HIDE",p+Vector3(-.25,1.62,-1.01),.006,Color("#5c6e69"))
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
	_gate()
	_ghost()
	_flush()

func _carve() -> void:
	_rect(8,1,10,14)
	_rect(2,8,6,12)
	_rect(12,8,16,13)
	_rect(2,2,6,5)
	_rect(12,2,16,5)
	_rect(4,5,14,5)
	_rect(4,10,14,11)
	_rect(6,5,6,10)
	_rect(12,5,12,10)
	_rect(9,12,12,13)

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
	env.ambient_light_energy = .52
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.35
	env.fog_enabled = true
	env.fog_light_color = Color("#172930")
	env.fog_density = .031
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
		s.set_shader_parameter("tint",Color(p[1]))
		s.set_shader_parameter("roughness",p[2])
		s.set_shader_parameter("worn",p[3])
		s.set_shader_parameter("tiled",p[0]=="floor" or p[0]=="wall")
		materials[p[0]] = s
	for row in [["trim","#293238",0.0],["cool","#84d2d0",1.49],["amber","#ffc080",1.64],["red","#ea5149",1.69],["band","#76534b",0.0],["ink","#11191c",0.0],["bone","#738585",0.0]]:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(row[1])
		m.roughness = .68
		m.metallic = .13
		if float(row[2])>0:
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = row[2]
		materials[row[0]]=m

func box(at: Vector3,size: Vector3,key: String) -> void:
	if not batch.has(key): batch[key] = []
	batch[key].append(Transform3D(Basis.IDENTITY.scaled(size),at))

func _flush() -> void:
	for key in batch:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = batch[key].size()
		for i in mm.instance_count: mm.set_instance_transform(i,batch[key][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = materials[key]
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

func notice(title: String,at: Vector3,scale_px:float,tone: Color) -> void:
	var is_hide := title=="HIDE"
	var scaled := scale_px*.63 if not is_hide else scale_px*.56
	var width := maxf(.45,title.length()*scaled*53*.61+.24)
	var height := scaled*52+.15
	box(at+Vector3(0,0,-.038),Vector3(width,height,.084),"trim")
	box(at+Vector3(0,-height*.5,-.014),Vector3(width,.026,.078),"band")
	for side in [-1,1]:
		box(at+Vector3(width*.464*side,0,.006),Vector3(.054,.047,.030),"pipe")
		if not is_hide and title!="03 : 17":
			var length := maxf(.14,3.0-at.y-height*.5)
			box(at+Vector3(width*.37*side,height*.5+length*.5,-.045),Vector3(.037,length,.037),"pipe")
	var sign := Label3D.new()
	sign.text=title
	sign.position=at+Vector3(0,0,.012)
	sign.pixel_size=scaled
	sign.font_size=53
	sign.outline_size=1
	sign.modulate=tone
	add_child(sign)

func _bench(origin:Vector3,yaw:float=0.0) -> void:
	var root := Node3D.new()
	root.position=origin
	root.rotation.y=yaw
	add_child(root)
	for row in [[Vector3(0,.51,0),Vector3(2.05,.09,.56),"pipe"],[Vector3(0,.87,-.23),Vector3(2.05,.44,.12),"pipe"],[Vector3(-.79,.26,0),Vector3(.08,.52,.48),"trim"],[Vector3(.79,.26,0),Vector3(.08,.52,.48),"trim"]]:
		var shape:=BoxMesh.new()
		shape.size=row[1]
		mesh(shape,row[0],row[2],Vector3.ZERO,root)

func _dress_terminal() -> void:
	for st in [Vector2i(8,13),Vector2i(10,13),Vector2i(8,9),Vector2i(10,7),Vector2i(2,11),Vector2i(16,12)]:
		var p := pos(st)
		var side:= -1.0 if st.x<=8 else 1.0
		_bench(p+Vector3(side*.87,0,.2),PI*.5*side)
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
	box(p+Vector3(.87,1.12,.47),Vector3(.25,.36,.10),"red")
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
