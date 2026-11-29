extends RefCounted
## Real-world service wing, built from simple batched architecture and small physical props.
const Photo=preload("res://backrooms/photo94.gd")
const Finish=preload("res://backrooms/service_finish.gdshader")

static func build(w) -> void:
	for d in [
		[30,"c5c2b4",.66,"hall_plaster",.83],
		[31,"bcac97",.42,"hall_terrazzo",1.0],
		[32,"aeafa3",.87,"lobby_cover",1.20],
		[33,"646d68",.50,"",1.],
		[34,"7e6450",.57,"siding",1.06],
		[35,"bec6c3",.35,"",1.],
		[36,"3b4341",.69,"",1.],
		[37,"667f8d",.59,"",1.],
		[38,"a39172",.83,"",1.],
		[39,"c79c48",.73,"",1.],
		[40,"1e2326",.79,"",1.],
		[41,"803e32",.56,"",1.],
		[42,"b0ad9b",.43,"hall_terrazzo",1.0],
		[43,"59625c",.87,"lobby_cover",.80],
	]:
		var m:=ShaderMaterial.new()
		m.shader=Finish
		m.set_shader_parameter("tint",Color(d[1]))
		m.set_shader_parameter("finish",d[2])
		m.set_shader_parameter("repeat_m",d[4])
		m.set_shader_parameter("kind",1 if d[0] in [31,42] else (2 if d[0]==34 else (3 if d[0]==32 else 0)))
		var key:String=d[3]
		if not key.is_empty() and ResourceLoader.exists(Photo.ROOT+key+".jpg"):
			m.set_shader_parameter("scan",Photo.get_map(key+".jpg"))
			m.set_shader_parameter("scan_normal",Photo.get_map(key+"_n.jpg"))
			m.set_shader_parameter("use_scan",true)
		w.materials[d[0]]=m
	w.materials[44]=w._flat(Color("#d7dcc4"),true)
	w.materials[45]=w._flat(Color("#9aae91"),true)
	w.materials[46]=w._flat(Color("#c34e37"),true)
	w.materials[47]=w._flat(Color("#33424c"))
	w.materials[47].transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	w.materials[47].albedo_color=Color(.59,.78,.82,.13)
	w.materials[47].roughness=.19
	w.materials[47].metallic=.32

	w._box(Vector3(0,-.13,-5.0),Vector3(5.38,.24,25.5),31)
	w._box(Vector3(0,2.95,-5.0),Vector3(5.38,.15,25.5),32)
	w._box(Vector3(-2.68,1.49,-5),Vector3(.18,2.98,25.5),30)
	for x in [-2.58,2.58]:
		w._box(Vector3(x,.083,-5),Vector3(.073,.18,25.5),33)
		w._box(Vector3(x,.178,-5),Vector3(.086,.017,25.5),36)
		w._box(Vector3(x,2.866,-5),Vector3(.065,.045,25.5),35)
	for x in [-1.83,-1.22,-.61,0.,.61,1.22,1.83]:
		w._box(Vector3(x,2.871,-5),Vector3(.016,.023,25.5),35)
	for i in 43:
		w._box(Vector3(0,2.869,7.7-i*.61),Vector3(5.25,.023,.016),35)
	# Open recess for the glass-fronted records office, rather than a texture stuck on the wall.
	for pair in [[4.4,6.7],[-9.95,15.6]]:
		w._box(Vector3(2.68,1.48,pair[0]),Vector3(.18,2.98,pair[1]),30)
	w._box(Vector3(2.68,.51,-.55),Vector3(.18,1.01,3.26),30)
	w._box(Vector3(2.68,2.61,-.55),Vector3(.18,.68,3.26),30)
	w._box(Vector3(3.65,-.117,-.55),Vector3(2.18,.22,3.23),43)
	w._box(Vector3(4.75,1.48,-.55),Vector3(.15,2.98,3.25),30)
	for z in [-2.18,1.08]:
		w._box(Vector3(3.71,1.48,z),Vector3(2.15,2.98,.14),30)
	for y in [1.04,2.27]:
		w._box(Vector3(2.59,y,-.55),Vector3(.20,.067,3.31),35)
	for z in [-2.18,-1.10,0.,1.08]:
		w._box(Vector3(2.59,1.65,z),Vector3(.146,1.23,.047),36)
	var booth:=Node3D.new()
	w.add_child(booth)
	w.prop(booth,Vector3(2.63,1.65,-.552),Vector3(.015,1.17,3.24),47).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w._box(Vector3(2.73,1.025,-.55),Vector3(.55,.06,3.35),42)
	w._box(Vector3(3.92,.83,-.65),Vector3(1.18,.065,1.76),34)
	for z in [-1.42,.10]:
		w._box(Vector3(3.93,.405,z),Vector3(1.04,.81,.058),37)
	w._box(Vector3(3.78,1.08,-1.19),Vector3(.37,.46,.55),40)
	w._box(Vector3(3.56,1.10,-1.19),Vector3(.06,.286,.407),33)
	for i in 5:
		w._box(Vector3(4.46,.91+i*.032,-.17+i*.013),Vector3(.29,.029,.38),38)
	for z in [-1.89,-.84,.21]:
		w._box(Vector3(4.636,1.87,z),Vector3(.035,.57,.87),33)
		w._box(Vector3(4.61,1.87,z),Vector3(.035,.51,.81),38)
		for j in 8:
			w._box(Vector3(4.583,2.063-j*.053,z),Vector3(.014,.004,.62-(j%3)*.08),35)
	for row in [1.21,1.47]:
		w._box(Vector3(4.406,row,.43),Vector3(.432,.036,1.06),33)
		for j in 9:
			w._box(Vector3(4.469,row+.106,.015+j*.097),Vector3(.26,.185,.075),[38,37,36,35][j%4])
	w._box(Vector3(3.61,2.47,-.84),Vector3(.7,.062,.12),44)
	w._light(Vector3(3.61,2.38,-.77),Color("c6dbd1"),.73,3.1)
	w._label(Vector3(2.52,2.49,.95),"RECORDS  /  047",.90,.19,-PI/2.,"eee5d3","304039")

	_door(w,-1.,1.47,"MAINTENANCE",false)
	_door(w,-1.,-3.24,"ELECTRICAL",true)
	_door(w,-1.,-8.55,"STAFF ONLY",false)
	_door(w,1.,-5.8,"SUPPLY",false)
	_door(w,1.,-11.7,"MECHANICAL",true)
	w._box(Vector3(0,1.48,-17.72),Vector3(5.38,2.97,.24),30)
	w._box(Vector3(0,1.18,-17.54),Vector3(2.07,2.38,.17),36)
	for x in [-.48,.48]:
		w._box(Vector3(x,1.14,-17.40),Vector3(.937,2.24,.056),37)
		w._box(Vector3(x,.34,-17.36),Vector3(.82,.29,.030),35)
		w._box(Vector3(x,1.03,-17.335),Vector3(.72,.056,.06),33)
		w._box(Vector3(x,1.64,-17.36),Vector3(.22,.40,.03),40)
	w._label(Vector3(0,2.52,-17.31),"EXIT",.72,.24,0.,"d8e9d8","246447")
	w._box(Vector3(0,2.39,-17.31),Vector3(.58,.023,.035),45)

	for z in [3.15,-1.0,-5.25,-9.5,-13.75]:
		_fixture(w,z)
	for z in [1.5,-4.1,-10.3,-15.25]:
		_vent(w,-1.69,z)
	for z in [5.,1.,-3.,-7.,-11.,-15.]:
		w._box(Vector3(-2.51,2.55,z),Vector3(.095,.24,.048),35)
	w._box(Vector3(-2.51,2.53,-5),Vector3(.055,.056,24.4),35)
	w._box(Vector3(-2.47,2.40,-4.1),Vector3(.047,.26,.05),35)
	w._box(Vector3(-2.47,2.20,-4.1),Vector3(.14,.13,.13),36)
	_trolley(w,1.96,-4.79)
	_cylinder(w,Vector3(-2.36,1.02,-4.52),.078,.372,41)
	_cylinder(w,Vector3(-2.36,1.226,-4.52),.033,.06,36)
	w._box(Vector3(-2.36,1.20,-4.52),Vector3(.118,.024,.040),36)
	w._label(Vector3(-2.44,1.50,-4.51),"FIRE POINT",.43,.14,PI/2.,"f5e6da","773833")
	# Boots catch the raised edge of a damaged service hatch. The camera falls through it.
	w._box(Vector3(.20,.004,-3.89),Vector3(1.57,.018,1.48),36)
	var lid:=w.prop(booth,Vector3(.20,.019,-3.90),Vector3(1.47,.036,1.39),42) as MeshInstance3D
	lid.rotation.x=-.031
	w._box(Vector3(.20,.021,-3.165),Vector3(1.49,.028,.048),33)
	for i in 4:
		w._box(Vector3(-.38+i*.383,.019,-3.125),Vector3(.058,.014,.075),39)
	for x in [-.36,.76]:
		w._box(Vector3(x,.022,-4.445),Vector3(.116,.012,.039),36)

static func _door(w,s:float,z:float,title:String,metal:bool)->void:
	var x:=s*2.57
	w._box(Vector3(x,1.137,z),Vector3(.13,2.275,1.182),36)
	w._box(Vector3(x-s*.079,1.084,z),Vector3(.044,2.142,1.008),37 if metal else 34)
	for dz in [-.557,.557]:
		w._box(Vector3(x-s*.070,1.12,z+dz),Vector3(.096,2.24,.054),33)
	w._box(Vector3(x-s*.070,2.244,z),Vector3(.096,.070,1.16),33)
	w._box(Vector3(x-s*.107,.251,z),Vector3(.024,.31,.922),35)
	w._box(Vector3(x-s*.109,1.02,z+.378),Vector3(.028,.137,.066),35)
	w._box(Vector3(x-s*.166,1.055,z+.32),Vector3(.086,.038,.181),35)
	for y in [.29,1.83]:
		w._box(Vector3(x-s*.125,y,z-.49),Vector3(.036,.084,.043),35)
	w._label(Vector3(x-s*.131,1.68,z),title,.67,.15,-s*PI/2.,"e0e0d3","3b4441")

static func _fixture(w,z:float)->void:
	w._box(Vector3(0,2.815,z),Vector3(.642,.102,1.288),33)
	w._box(Vector3(0,2.753,z),Vector3(.552,.034,1.20),40)
	for x in [-.165,.165]:
		w._box(Vector3(x,2.727,z),Vector3(.136,.038,1.045),44)
	for j in 10:
		w._box(Vector3(0,2.710,z+(j-4.5)*.115),Vector3(.552,.013,.016),35)
	w._light(Vector3(0,2.62,z),Color("e9efdb"),.95,6.7)

static func _vent(w,x:float,z:float)->void:
	w._box(Vector3(x,2.848,z),Vector3(.492,.041,.392),35)
	w._box(Vector3(x,2.823,z),Vector3(.421,.024,.329),40)
	for i in 8:
		w._box(Vector3(x,2.801,z+(i-3.5)*.038),Vector3(.420,.016,.014),33)

static func _cylinder(w,at:Vector3,r:float,h:float,id:int,axis_x:bool=false)->void:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=h
	mesh.radial_segments=12;mesh.rings=0;mesh.material=w.materials[id]
	var node:=MeshInstance3D.new()
	node.mesh=mesh;node.position=at
	if axis_x: node.rotation.z=PI/2.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(node)

static func _trolley(w,x:float,z:float)->void:
	for y in [.22,.57,.88]:
		w._box(Vector3(x,y,z),Vector3(.58,.037,.87),35)
		for dx in [-.283,.283]:
			w._box(Vector3(x+dx,y+.026,z),Vector3(.024,.051,.87),33)
	for dx in [-.246,.246]:
		for dz in [-.367,.367]:
			w._box(Vector3(x+dx,.53,z+dz),Vector3(.037,.83,.037),35)
			_cylinder(w,Vector3(x+dx,.073,z+dz),.074,.046,40,true)
	w._box(Vector3(x,1.01,z+.368),Vector3(.57,.04,.047),35)
	for i in 4:
		w._box(Vector3(x+.04,.915+i*.013,z+.019+i*.016),Vector3(.36,.013,.29),38)
	w._box(Vector3(x-.097,.307,z-.105),Vector3(.299,.13,.29),37)
