extends Node3D

var city: Node3D
var wheels: Array[Node3D] = []
var body := Node3D.new()

func construct(source: Node3D, color: Color, hero: bool, traffic_slot: String = "") -> void:
	city = source
	add_child(body)
	if hero and city.place_asset(body,"coupe",Vector3.ZERO,Vector3(1.85,1.39,4.12)):
		_hero_lighting()
		return
	if not traffic_slot.is_empty():
		var length := 4.22 if traffic_slot=="sedan" else 3.66
		if city.place_asset(body,traffic_slot,Vector3.ZERO,Vector3(1.82,1.39,length)):
			_disable_far_shadows(body)
			return
	var finish: StandardMaterial3D = city.make_mat(color,0.24,0.62)
	finish.clearcoat_enabled = true
	finish.clearcoat = 0.82
	finish.clearcoat_roughness = 0.20
	var edge: Material = city.make_mat(color.lightened(0.25),0.28,0.50)
	var dark: Material = city.make_mat(Color("#111626"),0.58,0.24)
	var glass: Material = city.make_mat(Color("#152b46"),0.15,0.49)
	var silver: Material = city.make_mat(Color("#b3bdd6"),0.32,0.7)
	var rubber: Material = city.make_mat(Color("#171822"),0.86)
	var glow: Dictionary = city.materials
	boxy(Vector3(0,0.55,0),Vector3(1.88,0.47,4.15),finish)
	boxy(Vector3(0,0.38,0),Vector3(1.78,0.22,4.04),dark)
	boxy(Vector3(0,0.78,-1.30),Vector3(1.76,0.13,1.46),finish)
	boxy(Vector3(0,0.77,1.31),Vector3(1.81,0.21,1.32),finish)
	prism(Vector3(0,0.88,0.16),glass)
	boxy(Vector3(0,1.392,0.20),Vector3(1.45,0.09,1.31),finish)
	boxy(Vector3(0,0.52,-2.091),Vector3(1.19,0.26,0.13),dark)
	boxy(Vector3(0,0.34,-2.112),Vector3(1.77,0.08,0.22),dark)
	boxy(Vector3(0,0.38,2.105),Vector3(1.82,0.16,0.18),dark)
	boxy(Vector3(0,0.59,2.11),Vector3(0.43,0.16,0.055),silver)
	boxy(Vector3(0,0.56,2.084),Vector3(1.32,0.22,0.047),dark)
	for x in [-1,1]:
		boxy(Vector3(x*0.60,0.33,2.18),Vector3(0.21,0.13,0.15),silver)
		boxy(Vector3(x*0.60,0.33,2.261),Vector3(0.15,0.091,0.015),dark)
	boxy(Vector3(0,0.85,1.36),Vector3(0.057,0.014,1.19),edge)
	for x in [-1,1]:
		boxy(Vector3(x*0.699,0.67,-2.085),Vector3(0.46,0.12,0.075),glow["white"])
		boxy(Vector3(x*0.697,0.69,2.091),Vector3(0.43,0.123,0.08),glow["red"])
		boxy(Vector3(x*0.95,0.72,-0.64),Vector3(0.23,0.15,0.31),edge)
		boxy(Vector3(x*0.95,0.74,0.53),Vector3(0.04,0.055,0.26),silver)
		boxy(Vector3(x*0.95,0.50,0),Vector3(0.039,0.07,2.24),edge)
		for z in [-1.32,1.33]:
			var wheel := Node3D.new()
			wheel.position = Vector3(x*0.93,0.34,z)
			add_child(wheel)
			wheels.append(wheel)
			cyl(wheel,Vector3.ZERO,0.35,0.25,rubber)
			cyl(wheel,Vector3(x*0.14,0,0),0.229,0.045,silver)
			cyl(wheel,Vector3(x*0.168,0,0),0.103,0.015,dark)
	if hero:
		boxy(Vector3(0,1.04,1.83),Vector3(1.66,0.069,0.35),dark)
		for x in [-1,1]:
			boxy(Vector3(x*0.53,0.94,1.82),Vector3(0.081,0.20,0.125),dark)
		boxy(Vector3(0,0.29,1.99),Vector3(1.39,0.06,0.21),glow["teal"])
		_hero_lighting()

func _disable_far_shadows(root: Node) -> void:
	if root is GeometryInstance3D:
		root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in root.get_children():
		_disable_far_shadows(n)

func _hero_lighting() -> void:
	var under := OmniLight3D.new()
	under.position = Vector3(0,0.32,0.44)
	under.light_color = Color("#61ecd8")
	under.light_energy = 0.87
	under.omni_range = 3.4
	add_child(under)
	var front := SpotLight3D.new()
	front.position = Vector3(0,0.72,-1.96)
	front.rotation_degrees.x = -6
	front.light_color = Color("#d8edff")
	front.light_energy = 2.1
	front.spot_range = 23
	front.spot_angle = 30
	add_child(front)

func boxy(p: Vector3, s: Vector3, mat: Material) -> void:
	var b := BoxMesh.new()
	b.size = s
	city.piece(body,b,p,mat)

func cyl(parent: Node3D, p: Vector3, r: float, height: float, mat: Material) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = height
	m.radial_segments = 14
	city.piece(parent,m,p,mat,Vector3(0,0,PI/2.0))

func prism(p: Vector3, mat: Material) -> void:
	var verts := [
		Vector3(-0.88,0,-1.08),Vector3(0.88,0,-1.08),Vector3(0.88,0,0.94),Vector3(-0.88,0,0.94),
		Vector3(-0.69,0.50,-0.59),Vector3(0.69,0.50,-0.59),Vector3(0.69,0.50,0.68),Vector3(-0.69,0.50,0.68),
	]
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7],[4,5,6,7]]:
		for i in [q[0],q[1],q[2],q[0],q[2],q[3]]:
			builder.add_vertex(verts[i])
	builder.generate_normals()
	city.piece(body,builder.commit(),p,mat)

func animate(yaw: float, speed: float, slide: float, dt: float) -> void:
	rotation.y = yaw
	body.rotation.z = lerpf(body.rotation.z,-slide*0.14,dt*6)
	for wheel in wheels:
		wheel.rotation.x += speed * dt * -2.88
