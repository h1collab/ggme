extends Node3D

const ROAD := [-120, -60, 0, 60, 120]
const LIMIT := 138.0
var obstacles: Array[Rect2] = []
var districts: Array[Rect2] = []
var district_names: Array[String] = []
var materials := {}
var batches := {}
var rng := RandomNumberGenerator.new()

func build() -> void:
	rng.seed = 93042
	_setup_light()
	_paint()
	box_at(Vector3(0,-0.50,0), Vector3(280,1,280), "road")
	box_at(Vector3(423,-0.48,0), Vector3(566,0.08,1120), "water")
	box_at(Vector3(-410,-0.58,0), Vector3(540,1,780), "ground")
	box_at(Vector3(0,-0.56,-405), Vector3(300,1,536), "ground")
	box_at(Vector3(0,-0.56,405), Vector3(300,1,536), "ground")
	for i in range(32):
		var angle := TAU * float(i) / 32.0
		if cos(angle) > 0.32 and abs(sin(angle)) < 0.92:
			continue
		var h := rng.randf_range(13,57)
		var at := Vector3(cos(angle)*rng.randf_range(290,440),-3,sin(angle)*rng.randf_range(290,450))
		var hill := CylinderMesh.new()
		hill.top_radius = rng.randf_range(11,26)
		hill.bottom_radius = rng.randf_range(44,74)
		hill.height = h
		hill.radial_segments = 6
		piece(self,hill,at+Vector3.UP*h*0.47,materials["hill"],Vector3(0,angle,0))
	for road in ROAD:
		for along in range(-132,133,4):
			var nearest: float = 999.0
			for crossing in ROAD:
				nearest = minf(nearest,absf(float(along-crossing)))
			if nearest > 9.0:
				box_at(Vector3(road,0.014,along),Vector3(0.13,0.02,1.85),"line")
				box_at(Vector3(along,0.014,road),Vector3(1.85,0.02,0.13),"line")
		for cross in ROAD:
			for step in range(-3,4):
				box_at(Vector3(road+step*1.5,0.024,cross+8),Vector3(0.68,0.018,1.80),"cross")
				box_at(Vector3(cross+8,0.024,road+step*1.5),Vector3(1.80,0.018,0.68),"cross")
	for x in range(4):
		for z in range(4):
			var center := Vector3(-90+60*x,0,-90+60*z)
			box_at(center+Vector3.UP*0.12,Vector3(43,0.24,43),"curb")
			box_at(center+Vector3.UP*0.24,Vector3(41.4,0.11,41.4),"paver")
			districts.append(Rect2(Vector2(center.x-22,center.z-22),Vector2(44,44)))
			district_names.append("PORT" if x == 3 else ("VECCHIA" if z < 2 else "AFTERSHIFT"))
			if (x == 1 and z == 1) or (x == 0 and z == 3):
				park(center)
			elif x == 3:
				shipping(center,z)
			else:
				block(center,x,z)
			for side in [-1,1]:
				var v := center+Vector3(21.1*side,0,20.9)
				lamp(v,x == 3 or (x == 2 and z == 1))
				tree(center+Vector3(17.2*side,0,-17.0),rng.randf_range(0.75,1.19))
	for z in range(-132,133,6):
		box_at(Vector3(138,0.20,z),Vector3(4.0,0.4,6),"quay")
		box_at(Vector3(139.5,0.80,z),Vector3(0.16,1.25,0.16),"post")
		box_at(Vector3(139.5,1.37,z),Vector3(0.13,0.13,6),"steel")
		if z%24 == 12 or z%24 == -12: lamp(Vector3(136,0,z),true)
	for z in [-92, 34, 98]:
		crane(Vector3(149,0,z))
		for i in range(4):
			box_at(Vector3(145+i*7,-0.16,z+17),Vector3(7,0.68,5),"quay")
	for i in range(14):
		var z := rng.randf_range(-136.0,136.0)
		var x := rng.randf_range(149,182)
		box_at(Vector3(x,-0.06,z),Vector3(3.2,0.85,8.2),"boat")
		box_at(Vector3(x,0.69,z+1),Vector3(2.5,0.67,2.9),"cross")
		box_at(Vector3(x,1.85,z+0.8),Vector3(0.07,2.1,0.07),"steel")
	for i in range(96):
		var x: float = rng.randf_range(-135,135)
		var z: float = float(ROAD[rng.randi_range(0,4)]) + rng.randf_range(-7,7)
		var puddle := PlaneMesh.new()
		puddle.size = Vector2(rng.randf_range(0.27,2.3),rng.randf_range(0.18,1.07))
		piece(self,puddle,Vector3(x,0.035,z),materials["wet"],Vector3(0,rng.randf()*TAU,0))
	garage()
	_build_batches()

func _setup_light() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://harbor/sky.gdshader")
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#829ac6")
	env.ambient_light_energy = 0.73
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.38
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color("#576180")
	env.fog_density = 0.0034
	env.fog_light_energy = 0.65
	env.glow_enabled = true
	env.glow_intensity = 0.52
	env.glow_bloom = 0.12
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-36,-45,0)
	moon.light_color = Color("#edd2c6")
	moon.light_energy = 1.58
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 105
	add_child(moon)

func make_mat(col: Color, rough: float = 0.6, metal: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if glow > 0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _paint() -> void:
	var palette := {
		"ground":"182139","line":"f5bf76","cross":"b4b3b9","curb":"666a80","quay":"374156",
		"rail":"1c2740","steel":"283148","roof":"36374a","trim":"848499","post":"b87832",
		"teal":"53f9e4","pink":"ff5685","amber":"ffbe73","blue":"73aafa","white":"e4edfb","red":"ff3f52",
		"soil":"213640","leaf":"245f59","leaf2":"347765","wood":"493f4e","hill":"253657","boat":"233b60",
		"barrel":"246484","cargo0":"963a4d","cargo1":"296c78","cargo2":"aa743f","cargo3":"53648e",
	}
	for key in palette:
		var glow := 2.15 if key in ["teal","pink","amber","white","red","blue"] else 0.0
		materials[key] = make_mat(Color(palette[key]),0.59,0.13,glow)
	for key in ["road","paver","wet"]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://harbor/surface.gdshader")
		mat.set_shader_parameter("surface",Color("#202836") if key == "road" else (Color("#45485b") if key == "paver" else Color("#151e2c")))
		mat.set_shader_parameter("rough",0.51 if key == "road" else (0.80 if key == "paver" else 0.17))
		materials[key] = mat
	for i in range(5):
		var m := ShaderMaterial.new()
		m.shader = preload("res://harbor/facade.gdshader")
		m.set_shader_parameter("masonry",Color(["#5d6883","#786a75","#556877","#8c726a","#59637b"][i]))
		m.set_shader_parameter("tint",Color(["#ffc086","#ffd79b","#ffc483","#a8ebff","#f8e7ba"][i]))
		materials["wall"+str(i)] = m
	var water := ShaderMaterial.new()
	water.shader = preload("res://harbor/water.gdshader")
	materials["water"] = water

func box_at(at: Vector3, size: Vector3, key: String, yaw: float = 0) -> void:
	if not batches.has(key):
		batches[key] = []
	batches[key].append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),at))

func _build_batches() -> void:
	for key in batches:
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = materials[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[key][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		if key in ["road","line","cross","paver","trim","teal","pink","amber","blue","white","red","water"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	batches.clear()

func piece(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material, angles: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	item.position = at
	item.rotation = angles
	parent.add_child(item)
	return item

func solid(at: Vector3, size: Vector3) -> void:
	obstacles.append(Rect2(Vector2(at.x-size.x/2,at.z-size.z/2),Vector2(size.x,size.z)))

func building(at: Vector3, sx: float, sz: float, h: float, style: int) -> void:
	box_at(at+Vector3.UP*(h*0.5+0.26),Vector3(sx,h,sz),"wall"+str(style))
	box_at(at+Vector3.UP*(h+0.31),Vector3(sx+0.59,0.42,sz+0.59),"trim")
	box_at(at+Vector3.UP*(h+0.71),Vector3(sx*0.66,0.65,sz*0.64),"roof")
	box_at(at+Vector3(sx*0.2,h+1.15,-sz*0.22),Vector3(1.6,1.4,2.1),"steel")
	box_at(at+Vector3(0,0.85,sz/2.0+0.17),Vector3(sx-0.14,1.05,0.21),"rail")
	box_at(at+Vector3(0,2.44,sz/2.0+0.48),Vector3(sx*0.76,0.16,1.0),"roof")
	for edge in [-1,1]:
		box_at(at+Vector3(sx*0.5*edge,1.85,sz/2.0+0.08),Vector3(0.17,3.3,0.19),"trim")
	solid(at, Vector3(sx,h,sz))

func block(c: Vector3, x: int, z: int) -> void:
	for dx in [-1,1]:
		for dz in [-1,1]:
			var sx := rng.randf_range(13,17)
			var sz := rng.randf_range(12,16)
			var h := rng.randf_range(6,17)
			if x == 2 and z < 2:
				h += rng.randf_range(9,19)
			var pos := c+Vector3(dx*10.2,0,dz*10.3)
			building(pos,sx,sz,h,rng.randi_range(0,4))
			if dz == 1 and (dx == -1 or x == 2):
				var front := pos+Vector3(0,3.43,sz*0.5+0.25)
				var key := "teal" if x == 2 else ("pink" if z == 0 else "amber")
				box_at(front,Vector3(sx*0.65,0.11,0.12),key)
				label(front+Vector3(0,0.71,0.04),["VETRO","BAR LUNA","STAZIONE","MOTORI","NOTTURNO","VAPORE"][(x*4+z*2+dx+7)%6],colors(key),0.021)
	if x == 2 and z == 1:
		var at := c+Vector3(-10,20.4,16)
		box_at(at,Vector3(0.13,7,0.15),"pink")
		box_at(at+Vector3(1.8,3.46,0),Vector3(3.7,0.14,0.14),"pink")

func park(c: Vector3) -> void:
	box_at(c+Vector3.UP*0.34,Vector3(35,0.12,35),"soil")
	box_at(c+Vector3.UP*0.41,Vector3(5,0.05,42),"paver")
	box_at(c+Vector3.UP*0.41,Vector3(42,0.05,5),"paver")
	for x in [-13,-7,7,13]:
		for z in [-13,-7,7,13]:
			tree(c+Vector3(x,0,z),rng.randf_range(0.80,1.45))
	for x in [-11,11]:
		for z in [-4,4]:
			box_at(c+Vector3(x,0.75,z),Vector3(2.5,0.17,0.7),"wood")
			box_at(c+Vector3(x,0.48,z),Vector3(1.75,0.43,0.35),"steel")
	box_at(c+Vector3.UP*0.62,Vector3(5.6,0.45,5.6),"quay")
	box_at(c+Vector3.UP*0.88,Vector3(4.6,0.07,4.6),"water")
	box_at(c+Vector3.UP*2.22,Vector3(0.36,2.75,0.36),"blue")
	solid(c,Vector3(5.6,0.6,5.6))
	label(c+Vector3(0,3.4,19.3),"GIARDINI DEL LAGO",colors("teal"),0.025)

func shipping(c: Vector3, no: int) -> void:
	building(c+Vector3(0,0,-11),33.0,15,5.3+no,2)
	for i in range(4):
		var at := c+Vector3(-13.4+i*9.0,1.80,8.9)
		var key := "cargo"+str((i+no)%4)
		box_at(at,Vector3(7,2.8,5.4),key)
		for rib in range(-5,6):
			box_at(at+Vector3(rib*0.59,0,2.71),Vector3(0.065,2.58,0.062),"rail")
		box_at(at+Vector3(0,1.44,0),Vector3(7.05,0.09,5.45),"steel")
		solid(at,Vector3(7,3,5.4))
		if (i+no)%3 == 0:
			box_at(at+Vector3(0,2.82,0),Vector3(6.94,2.8,5.35),"cargo"+str((i+no+1)%4))
	label(c+Vector3(0,4.7,-3.1),"PORTO  /  0"+str(no+1),colors("blue"),0.029)

func tree(pos: Vector3, s: float) -> void:
	box_at(pos+Vector3.UP*1.19*s,Vector3(0.19,2.38,0.21)*s,"wood")
	box_at(pos+Vector3.UP*2.72*s,Vector3(1.52,1.75,1.48)*s,"leaf",0.76)
	box_at(pos+Vector3(0.45,3.08,-0.22)*s,Vector3(1.15,1.4,1.02)*s,"leaf2",0.27)
	box_at(pos+Vector3(-0.38,2.50,0.24)*s,Vector3(1.08,1.02,1.1)*s,"leaf",1.05)

func colors(key: String) -> Color:
	return materials[key].albedo_color

func lamp(pos: Vector3, cool: bool) -> void:
	var tone := "teal" if cool else "amber"
	box_at(pos+Vector3.UP*2.81,Vector3(0.11,5.62,0.11),"steel")
	box_at(pos+Vector3(0.51,5.55,0),Vector3(1.05,0.1,0.1),"steel")
	box_at(pos+Vector3(0.95,5.46,0),Vector3(0.43,0.16,0.34),tone)
	if (absf(pos.x) < 75 and absf(pos.z) < 29) or (cool and absf(pos.z) < 50):
		var light := OmniLight3D.new()
		light.position = pos+Vector3(0.95,5.15,0)
		light.light_color = colors(tone)
		light.light_energy = 1.35
		light.omni_range = 12
		add_child(light)

func crane(p: Vector3) -> void:
	for z in [-3,3]:
		box_at(p+Vector3(0,8,z),Vector3(0.65,16,0.65),"post")
		box_at(p+Vector3(0,15.5,z),Vector3(10.7,0.56,0.58),"post")
		box_at(p+Vector3(0,8,z),Vector3(0.55,0.54,8.7),"post")
		box_at(p+Vector3(4.9,9,z),Vector3(0.11,13.7,0.11),"steel")
	box_at(p+Vector3(4.9,15.7,0),Vector3(0.62,0.53,6.8),"teal")
	box_at(p+Vector3(-3.9,15.8,0),Vector3(2.9,1.5,3.4),"steel")
	box_at(p+Vector3(4.9,2.6,0),Vector3(2.8,1.65,4.0),"cargo2")

func label(pos: Vector3, title: String, tint: Color, px: float) -> void:
	var tag := Label3D.new()
	tag.text = title
	tag.position = pos
	tag.font_size = 44
	tag.pixel_size = px
	tag.modulate = tint
	tag.outline_size = 3
	add_child(tag)

func garage() -> void:
	var p := Vector3(15,0,15)
	for dx in [-4.0,4.0]:
		box_at(p+Vector3(dx,1.4,-3.5),Vector3(0.23,2.8,0.24),"steel")
		box_at(p+Vector3(dx,0.24,0),Vector3(0.13,0.06,7.2),"teal")
	box_at(p+Vector3(0,2.81,-3.5),Vector3(8.3,0.18,0.23),"teal")
	label(p+Vector3(0,3.4,-3.5),"AFTERSHIFT GARAGE",colors("teal"),0.025)
	box_at(p+Vector3(0,0.13,0),Vector3(8.0,0.20,7.2),"quay")

func blocked(at: Vector3, radius: float) -> bool:
	if absf(at.x) > LIMIT-radius or absf(at.z) > LIMIT-radius:
		return true
	var pt := Vector2(at.x,at.z)
	for rect in obstacles:
		if rect.grow(radius).has_point(pt):
			return true
	return false
