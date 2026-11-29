extends Node3D

const ROAD := [-120, -60, 0, 60, 120]
const LIMIT := 138.0
const Models = preload("res://harbor/model_kit.gd")
const Forest = preload("res://harbor/forest.gd")
var forest := Forest.new()
var forest_rng := RandomNumberGenerator.new()
var panorama_loaded := false
var terrain_ready := false
var world_lighting: Environment
var key_light: DirectionalLight3D
var model_kit := Models.new()
var imported_counts := {"coupe":0,"lamp":0,"container":0,"signal":0,"sedan":0,"compact":0}
var obstacles: Array[Rect2] = []
var districts: Array[Rect2] = []
var district_names: Array[String] = []
var materials := {}
var batches := {}
var sign_materials := {}
var mounted_signs := 0
var crossing_signs := 0
var rng := RandomNumberGenerator.new()

func build() -> void:
	rng.seed = 93042
	forest_rng.seed = 5611
	model_kit.load_models()
	_setup_light()
	_paint()
	box_at(Vector3(0,-0.50,0), Vector3(280,1,280), "road")
	box_at(Vector3(423,-0.48,0), Vector3(566,0.08,1120), "water")
	box_at(Vector3(-410,-0.58,0), Vector3(540,1,780), "ground")
	box_at(Vector3(0,-0.56,-405), Vector3(300,1,536), "ground")
	box_at(Vector3(0,-0.56,405), Vector3(300,1,536), "ground")
	_make_woodland()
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
	_streetfronts()
	_downtown_details()
	forest.build(self,model_kit)
	_build_batches()

func _setup_light() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var panorama_path := "res://harbor/environment/sunset.hdr"
	if ResourceLoader.exists(panorama_path):
		var photo := PanoramaSkyMaterial.new()
		photo.panorama = load(panorama_path) as Texture2D
		photo.energy_multiplier = 0.43
		sky.sky_material = photo
		panorama_loaded = photo.panorama != null
	else:
		var fallback := ShaderMaterial.new()
		fallback.shader = preload("res://harbor/sky.gdshader")
		sky.sky_material = fallback
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation.y = deg_to_rad(-24.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9db0c1")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.33
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color("#7b8b99")
	env.fog_density = 0.0031
	env.fog_sky_affect = 0.10
	env.fog_light_energy = 0.65
	env.glow_enabled = true
	env.glow_intensity = 0.61
	env.glow_bloom = 0.12
	we.environment = env
	world_lighting = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-21,-37,0)
	moon.light_color = Color("#f8d0a6")
	moon.light_energy = 1.58
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 105
	add_child(moon)
	key_light = moon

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
		"ground":"182139","line":"f5bf76","cross":"b4b3b9","curb":"666a80","quay":"374156","pole":"414d51","brick":"7c5c53","shopglass":"365867","signboard":"26393e","lane_white":"d1cbbd",
		"rail":"1c2740","steel":"283148","roof":"36374a","trim":"848499","post":"b87832",
		"teal":"53f9e4","pink":"ff5685","amber":"ffbe73","blue":"73aafa","white":"e4edfb","red":"ff3f52",
		"soil":"213640","leaf":"245f59","leaf2":"347765","wood":"493f4e","hill":"253657","boat":"233b60",
		"brass":"cf9970","pane":"3b5f80","asphalt_patch":"33394d","barrel":"246484","cargo0":"963a4d","cargo1":"296c78","cargo2":"aa743f","cargo3":"53648e",
	}
	for key in palette:
		var glow := 2.15 if key in ["teal","pink","amber","white","red","blue"] else 0.0
		materials[key] = make_mat(Color(palette[key]),0.59,0.13,glow)
	var terrain_photo := "res://harbor/environment/forest_floor.jpg"
	if ResourceLoader.exists(terrain_photo):
		var ground_tex := load(terrain_photo) as Texture2D
		if ground_tex != null:
			var terrain := ShaderMaterial.new()
			terrain.shader = preload("res://harbor/terrain.gdshader")
			terrain.set_shader_parameter("ground_photo",ground_tex)
			materials["soil"] = terrain
			terrain_ready = true
	var road_glass := make_mat(Color(0.68,0.75,0.77),0.22,0.17)
	road_glass.albedo_texture = preload("res://harbor/streetscape/shop_glass.webp")
	road_glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	materials["shopglass"] = road_glass
	materials["pane"] = road_glass
	for key in ["road","paver","wet"]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://harbor/surface.gdshader")
		mat.set_shader_parameter("surface",Color("#202836") if key == "road" else (Color("#45485b") if key == "paver" else Color("#151e2c")))
		mat.set_shader_parameter("rough",0.53 if key == "road" else (0.80 if key == "paver" else 0.17))
		mat.set_shader_parameter("street",key == "road")
		materials[key] = mat
	for i in range(5):
		var m := ShaderMaterial.new()
		m.shader = preload("res://harbor/facade.gdshader")
		m.set_shader_parameter("masonry",Color(["#6a7780","#795c56","#455f70","#9b7b64","#566372"][i]))
		m.set_shader_parameter("style",float(i))
		m.set_shader_parameter("roman_window",preload("res://harbor/streetscape/rome_window.webp"))
		m.set_shader_parameter("tower_glass",preload("res://harbor/streetscape/tower_glass.webp"))
		m.set_shader_parameter("tower_night",preload("res://harbor/streetscape/tower_night.webp"))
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
	for y in range(5, int(h), 5):
		box_at(at+Vector3(0,float(y),sz/2.0+0.01),Vector3(sx+0.21,0.15,0.22),"trim")
		box_at(at+Vector3(-sx/2.0,float(y),0),Vector3(0.22,0.15,sz+0.12),"trim")
	if h > 23.0:
		box_at(at+Vector3(sx*0.20,h+2.47,-sz*0.22),Vector3(0.09,3.6,0.12),"steel")
		box_at(at+Vector3(sx*0.20,h+4.29,-sz*0.22),Vector3(0.18,0.19,0.17),"red")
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
				var brand: String = ["vetro","luna","stazione","motori","notturno","vapore"][(x*5+z*3+(1 if dx==1 else 0))%6]
				signboard(brand,front+Vector3(0,0.82,0.025),minf(6.7,sx*0.54),0.0,0.19)
				storefront(pos+Vector3(0,0,sz*0.5+0.16),sx,key)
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
	for x in [-2.4,2.4]:
		box_at(c+Vector3(x,1.59,19.3),Vector3(0.12,2.71,0.12),"steel")
	signboard("giardini",c+Vector3(0,2.76,19.39),5.7,0.0,0.07)

func shipping(c: Vector3, no: int) -> void:
	building(c+Vector3(0,0,-11),33.0,15,5.3+no,2)
	for i in range(4):
		var at := c+Vector3(-13.4+i*9.0,1.80,8.9)
		var key := "cargo"+str((i+no)%4)
		if not place_asset(self,"container",at-Vector3.UP*1.40,Vector3(7,2.8,5.4)):
			box_at(at,Vector3(7,2.8,5.4),key)
			for rib in range(-5,6):
				box_at(at+Vector3(rib*0.59,0,2.71),Vector3(0.065,2.58,0.062),"rail")
			box_at(at+Vector3(0,1.44,0),Vector3(7.05,0.09,5.45),"steel")
		solid(at,Vector3(7,3,5.4))
		if (i+no)%3 == 0:
			if not place_asset(self,"container",at+Vector3.UP*1.42,Vector3(6.94,2.8,5.35)):
				box_at(at+Vector3(0,2.82,0),Vector3(6.94,2.8,5.35),"cargo"+str((i+no+1)%4))
	signboard("porto"+str(no+1),c+Vector3(0,4.75,-3.3),7.8,0.0,0.10)

func tree(pos: Vector3, s: float) -> void:
	var species := "broadleaf" if forest_rng.randf() < 0.66 else "spruce"
	forest.queue_tree(species,pos+Vector3.UP*0.32,s*5.4,forest_rng.randf()*TAU)

func _hill_height(x: float,z: float) -> float:
	var north := clampf((-z-141.0)/64.0,0.0,1.0)
	var west := clampf((-x-141.0)/68.0,0.0,1.0)
	var south := clampf((z-141.0)/62.0,0.0,1.0)
	var broads := 30.0+11.0*sin(x*0.022+z*0.014)+8.0*sin(x*0.009-z*0.021)+4.0*sin(x*0.055+z*0.037)
	return maxf(maxf(north*(broads+4),west*broads),south*(broads-10))-0.28

func _ridge(start: Vector2,size: Vector2,segments: Vector2i, material: Material) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in segments.x:
		for iz in segments.y:
			var x0 := start.x+size.x*ix/segments.x
			var x1 := start.x+size.x*(ix+1)/segments.x
			var z0 := start.y+size.y*iz/segments.y
			var z1 := start.y+size.y*(iz+1)/segments.y
			for o in [Vector2(x0,z0),Vector2(x1,z0),Vector2(x1,z1),Vector2(x0,z0),Vector2(x1,z1),Vector2(x0,z1)]:
				mesh.add_vertex(Vector3(o.x,_hill_height(o.x,o.y),o.y))
	mesh.generate_normals()
	var ridge := piece(self,mesh.commit(),Vector3.ZERO,material)
	ridge.name = "RollingWoodlandTerrain"
	ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _make_woodland() -> void:
	_ridge(Vector2(-389,-395),Vector2(529,255),Vector2i(56,28),materials["soil"])
	_ridge(Vector2(-389,-140),Vector2(249,280),Vector2i(29,31),materials["soil"])
	_ridge(Vector2(-389,140),Vector2(529,250),Vector2i(56,29),materials["soil"])
	for row in range(5):
		for col in range(20):
			var x := -251.0+col*18.0+forest_rng.randf_range(-6.5,6.5)
			var z := -148.0-row*20.4+forest_rng.randf_range(-5.4,5.4)
			if (row+col)%7 == 0: continue
			var at := Vector3(x,_hill_height(x,z)-0.19,z)
			var species := "spruce" if (row+col)%4!=0 else "broadleaf"
			forest.queue_tree(species,at,forest_rng.randf_range(5.3,11.5),forest_rng.randf()*TAU)
	for row in range(3):
		for col in range(14):
			var x := -151.0-row*17.0+forest_rng.randf_range(-5,5)
			var z := -123+col*16.0+forest_rng.randf_range(-5,5)
			var species := "spruce" if col%3==0 else "broadleaf"
			forest.queue_tree(species,Vector3(x,_hill_height(x,z)-0.12,z),forest_rng.randf_range(5.5,9.3),forest_rng.randf()*TAU)
	for col in range(19):
		var x := -242.0+col*18.0+forest_rng.randf_range(-5,5)
		var z := 159.0+forest_rng.randf_range(-7,24)
		forest.queue_tree("spruce",Vector3(x,_hill_height(x,z)-0.14,z),forest_rng.randf_range(5.1,10),forest_rng.randf()*TAU)

func colors(key: String) -> Color:
	return materials[key].albedo_color

func lamp(pos: Vector3, cool: bool) -> void:
	var tone := "teal" if cool else "amber"
	if not place_asset(self,"lamp",pos+Vector3.UP*0.26,Vector3(1.0,5.25,1.0)):
		box_at(pos+Vector3.UP*2.81,Vector3(0.11,5.62,0.11),"steel")
		box_at(pos+Vector3(0.51,5.55,0),Vector3(1.05,0.1,0.1),"steel")
		box_at(pos+Vector3(0.95,5.46,0),Vector3(0.43,0.16,0.34),tone)
	if (absf(pos.x) < 75 and absf(pos.z) < 51) or (cool and absf(pos.z) < 50):
		var light := OmniLight3D.new()
		light.position = pos+Vector3(0.95,5.15,0)
		light.light_color = colors(tone)
		light.light_energy = 2.55
		light.omni_range = 13.0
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

func signboard(slug: String, pos: Vector3, width: float, yaw: float, glow: float) -> void:
	var mat: ShaderMaterial
	if sign_materials.has(slug):
		mat = sign_materials[slug]
	else:
		var face := load("res://harbor/signs/"+slug+".svg") as Texture2D
		if face == null:
			push_error("Missing mounted sign texture: "+slug)
			return
		mat = textured_sign(face,glow)
		sign_materials[slug] = mat
	var height := width*0.1875
	var outer := Vector3(width+0.025,height+0.025,0.114)
	var normal := Vector3.BACK.rotated(Vector3.UP,yaw)
	var right := Vector3.RIGHT.rotated(Vector3.UP,yaw)
	box_at(pos,outer,"steel",yaw)
	for side in [-1,1]:
		box_at(pos+right*(side*width*0.415)-normal*0.104,Vector3(0.21,0.22,0.26),"brass",yaw)
		box_at(pos+right*(side*width*0.478)+normal*0.076+Vector3.UP*(height*0.41),Vector3(0.052,0.047,0.035),"brass",yaw)
	var quad := QuadMesh.new()
	quad.size = Vector2(width,height)
	var plane := piece(self,quad,pos+normal*0.060,mat,Vector3(0,yaw,0))
	plane.name = "PrintedShopSign_"+slug
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mounted_signs += 1

func textured_sign(face: Texture2D, glow: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://harbor/sign_face.gdshader")
	mat.set_shader_parameter("art",face)
	mat.set_shader_parameter("weather_color",preload("res://harbor/streetscape/paint_wear.webp"))
	mat.set_shader_parameter("weather_rough",preload("res://harbor/streetscape/paint_rough.webp"))
	mat.set_shader_parameter("accent_light",glow)
	return mat

func crossing_sign(at: Vector3, yaw: float) -> void:
	var key := "traffic_crossing"
	if not sign_materials.has(key):
		sign_materials[key] = textured_sign(preload("res://harbor/streetscape/crossing.svg"),0.055)
	var outward := Vector3.BACK.rotated(Vector3.UP,yaw)
	box_at(at+Vector3.UP*1.33,Vector3(0.079,2.59,0.079),"steel")
	box_at(at+Vector3.UP*2.60,Vector3(0.73,0.73,0.057),"steel",yaw)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.70,0.70)
	var plate := piece(self,quad,at+Vector3.UP*2.60+outward*0.030,sign_materials[key],Vector3(0,yaw,0))
	plate.name = "ItalianPedestrianCrossing"
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crossing_signs += 1

func garage() -> void:
	var p := Vector3(15,0,15)
	for dx in [-4.0,4.0]:
		box_at(p+Vector3(dx,1.4,-3.5),Vector3(0.23,2.8,0.24),"steel")
		box_at(p+Vector3(dx,0.24,0),Vector3(0.13,0.06,7.2),"teal")
	box_at(p+Vector3(0,2.81,-3.5),Vector3(8.3,0.18,0.23),"teal")
	signboard("garage",p+Vector3(0,3.53,-3.43),7.6,0.0,0.27)
	box_at(p+Vector3(0,0.13,0),Vector3(8.0,0.20,7.2),"quay")

func storefront(pos: Vector3, width: float, accent: String) -> void:
	box_at(pos+Vector3(0,1.31,0),Vector3(width*0.76,1.76,0.17),"rail")
	for i in range(-3,4):
		var x := i*width*0.104
		box_at(pos+Vector3(x,1.39,0.10),Vector3(width*0.097,1.47,0.036),"pane")
		box_at(pos+Vector3(x-width*0.045,1.31,0.13),Vector3(0.048,1.56,0.043),"trim")
	box_at(pos+Vector3(0,0.58,0.11),Vector3(width*0.77,0.09,0.21),"trim")
	box_at(pos+Vector3(0,2.30,0.26),Vector3(width*0.75,0.08,0.41),accent)
	for x in [-1,1]:
		box_at(pos+Vector3(x*width*0.388,1.40,0.21),Vector3(0.07,1.46,0.08),accent)

func _streetfronts() -> void:
	for at in [Vector3(9,0,9),Vector3(-9,0,9),Vector3(9,0,-9),Vector3(-9,0,-9),Vector3(69,0,-51),Vector3(68,0,9),Vector3(111,0,-51)]:
		for off in [-1.4,0.0,1.4]:
			box_at(at+Vector3(off,0.63,0),Vector3(0.13,0.79,0.13),"rail")
			box_at(at+Vector3(off,0.92,0),Vector3(0.15,0.14,0.15),"amber")
	for at in [Vector3(-8.6,0,13.0),Vector3(8.6,0,-14.0),Vector3(51,0,-12),Vector3(69,0,48),Vector3(111,0,18)]:
		box_at(at+Vector3.UP*0.45,Vector3(1.65,0.47,0.88),"quay")
		box_at(at+Vector3.UP*0.72,Vector3(1.48,0.12,0.76),"soil")
		for off in [-0.48,0.02,0.48]:
			forest.queue_tree("spruce",at+Vector3(off,0.76,0),0.62,off+0.33)
	# Actual PBR traffic-light model; all previous flat block lights are removed.
	for placement in [[Vector3(-8.45,0.28,8.05),0.0],[Vector3(8.46,0.28,-8.18),PI],[Vector3(67.95,0.28,-52.84),0.0],[Vector3(-68.95,0.28,52.26),PI/2.0]]:
		place_asset(self,"signal",placement[0],Vector3(1.3,4.55,0.85),placement[1])
	for placement in [[Vector3(8.75,0.26,7.57),0.0],[Vector3(-8.9,0.26,-7.65),PI],[Vector3(7.4,0.26,-68.9),PI*0.5],[Vector3(112.9,0.26,8.3),0.0],[Vector3(-67.8,0.26,51.8),0.0]]:
		crossing_sign(placement[0],placement[1])
	for at in [Vector3(-6.4,0,18.1),Vector3(4.7,0,11.2),Vector3(3,0,-18),Vector3(57,0,-32),Vector3(65,0,-70),Vector3(114,0,21)]:
		box_at(at+Vector3.UP*0.036,Vector3(0.72,0.015,0.72),"asphalt_patch",PI/4.0)
		for i in range(-3,4):
			box_at(at+Vector3(i*0.079,0.051,0),Vector3(0.022,0.015,0.39),"steel")
	for i in range(11):
		var at := Vector3(-32+i*5.9,0.025,-7.05)
		if absf(at.x)>9:
			box_at(at,Vector3(2.4,0.019,0.095),"cross")
	var kiosk := Vector3(-12,0,-11)
	box_at(kiosk+Vector3.UP*0.62,Vector3(3.6,0.69,1.43),"quay")
	box_at(kiosk+Vector3(0,1.78,-0.56),Vector3(3.5,1.82,0.19),"pane")
	for x in [-1.62,1.62]:
		box_at(kiosk+Vector3(x,1.65,0.56),Vector3(0.11,2.68,0.11),"steel")
	box_at(kiosk+Vector3.UP*2.74,Vector3(3.88,0.16,1.65),"roof")
	box_at(kiosk+Vector3(0,2.61,0.77),Vector3(3.57,0.075,0.05),"amber")
	signboard("chiosco",kiosk+Vector3(0,3.15,0.76),3.55,0.0,0.19)

func _downtown_details() -> void:
	# Historic brick shopfronts on both sides of the starting avenue.
	for t: Vector3 in [Vector3(-10.8,0,18.7),Vector3(-10.8,0,-15.4),Vector3(10.9,0,19.8),Vector3(10.9,0,-20.8)]:
		var direction := 1.0 if t.x<0.0 else -1.0
		var tone := "amber" if direction>0.0 else "teal"
		var yaw := direction*PI/2.0
		var sidewalk := t+Vector3(direction*0.72,0,0)
		box_at(t+Vector3(0,1.88,0),Vector3(10.3,3.24,0.24),"brick",yaw)
		box_at(t+Vector3(direction*0.16,1.55,0),Vector3(9.8,2.21,0.11),"rail",yaw)
		for n in range(-2,3):
			var front := t+Vector3(direction*0.248,1.55,n*1.9)
			box_at(front,Vector3(1.68,1.95,0.077),"shopglass",yaw)
			box_at(front+Vector3(direction*0.044,0,-0.82),Vector3(0.045,1.93,0.045),"trim",yaw)
			box_at(front+Vector3(direction*0.042,-0.10,0),Vector3(1.70,0.042,0.055),"steel",yaw)
		box_at(t+Vector3(direction*0.68,3.07,0),Vector3(10.55,0.164,1.32),"roof",yaw)
		box_at(t+Vector3(direction*1.32,3.03,0),Vector3(10.54,0.05,0.072),tone,yaw)
		var brand := "vesper" if t.z>16.0 else "binario"
		signboard(brand,t+Vector3(direction*0.23,3.75,0),7.1,yaw,0.20)
		for z in [-4.2,4.2]:
			box_at(sidewalk+Vector3(direction*0.54,0.60,z),Vector3(0.55,0.68,0.58),"quay",0.10)
			forest.queue_tree("spruce",sidewalk+Vector3(direction*0.54,0.76,z),0.73,0.48)
		var spill := OmniLight3D.new()
		spill.position = t+Vector3(direction*2.05,3.22,0)
		spill.light_color = colors(tone)
		spill.light_energy = 1.65
		spill.omni_range = 9.2
		add_child(spill)

	for along in range(-131,132,3):
		if posmod(along+10,60)<21: continue
		for x in [-6.9,6.9]:
			box_at(Vector3(x,0.023,along),Vector3(0.072,0.016,2.98),"lane_white")
	for pt in [Vector3(-3.9,0.037,14.0),Vector3(3.9,0.037,-14.0),Vector3(-4.0,0.037,-43.0)]:
		_turn_arrow(pt,pt.x>0.0)
	for z in [-40,-24,-12,12,26,42]:
		for x in [-10.2,10.2]:
			box_at(Vector3(x,0.53,z),Vector3(0.36,0.57,0.43),"post",0.05)
			box_at(Vector3(x,0.83,z),Vector3(0.41,0.085,0.47),"trim")
	for z in [-38,15]:
		var light := SpotLight3D.new()
		light.position = Vector3(-6.85,6.95,z)
		light.rotation_degrees.x = -74
		light.rotation_degrees.y = -54
		light.spot_range = 19.0
		light.spot_angle = 41
		light.light_energy = 2.6
		light.light_color = Color("#ffe1bb")
		add_child(light)

func _turn_arrow(pt: Vector3, reverse: bool) -> void:
	var shape := [Vector2(-0.13,0.98),Vector2(0.13,0.98),Vector2(0.13,-0.43),Vector2(0.47,-0.39),Vector2(0,-1.03),Vector2(-0.47,-0.39),Vector2(-0.13,-0.43)]
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(shape))
	for i in tris:
		var v: Vector2 = shape[i]
		mesh.add_vertex(Vector3(v.x,0,v.y)*(-1.0 if reverse else 1.0))
	mesh.generate_normals()
	var mat: StandardMaterial3D = materials["lane_white"].duplicate()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var arrow := piece(self,mesh.commit(),pt,mat)
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func blocked(at: Vector3, radius: float) -> bool:
	if absf(at.x) > LIMIT-radius or absf(at.z) > LIMIT-radius:
		return true
	var pt := Vector2(at.x,at.z)
	for rect in obstacles:
		if rect.grow(radius).has_point(pt):
			return true
	return false


func place_asset(parent: Node3D, slot: String, at: Vector3, size: Vector3, yaw: float = 0.0) -> bool:
	var result := model_kit.place(slot,size)
	if result == null:
		return false
	result.position = at
	result.rotation.y = yaw
	parent.add_child(result)
	imported_counts[slot] += 1
	return true


func apply_graphics_budget(profile: int) -> void:
	if world_lighting:
		world_lighting.glow_enabled = profile > 0
	if key_light:
		key_light.shadow_enabled = profile > 0
		key_light.directional_shadow_max_distance = 125 if profile==2 else 88
	for node in get_children():
		if node is MultiMeshInstance3D and String(node.name).begins_with("Woodland_"):
			node.visibility_range_end = 295.0 if profile==0 else 520.0
