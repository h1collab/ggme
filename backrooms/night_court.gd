extends RefCounted

const Photo=preload("res://backrooms/photo94.gd")
const EXTERIOR=preload("res://backrooms/court_photo.gdshader")
const GLASS=preload("res://backrooms/court_glass.gdshader")

static func assemble(d)->void:
	d.spawn=Vector2(1.85,10.9)
	d.mats["night_plaster"]=d._sh("747b78",3)
	d.mats["night_floor"]=d._sh("606b6e",5)
	d.mats["ceiling"]=d._sh("464f51",3)
	d.mats["night_frame"]=d._std("424e55",.41)
	d.mats["iron"]=d._std("191e24",.62)
	d.mats["seat"]=d._std("5f584b",.81)
	d.mats["soft_tube"]=d._std("f3d5a5",.57,true,1.1)
	d.mats["blue_tube"]=d._std("adcfdc",.55,true,.63)
	d._box(Vector3(0,-.12,-1.9),Vector3(14.3,.24,33.5),"night_floor")
	d._box(Vector3(0,3.38,-1.9),Vector3(14.3,.25,33.5),"ceiling")
	for z in [-14.,-7.,0.,7.,13.]:
		d._box(Vector3(0,3.188,z),Vector3(13.15,.215,.25),"night_frame")
	d._box(Vector3(0,1.65,13.04),Vector3(13.15,3.3,.26),"night_plaster")
	d._box(Vector3(0,1.65,-17.08),Vector3(13.15,3.3,.29),"night_plaster")
	for side in [-1.,1.]:
		_windows(d,side)
		for z in [-4.6,6.1]:
			_seat(d,side*5.50,z)
		_ceiling_duct(d,side*4.8)
	for z in [-11.6,-4.0,3.5,10.3]:
		var warm:bool=z>1.
		d._box(Vector3(0,3.18,z),Vector3(1.78,.12,.44),"night_frame")
		d._box(Vector3(0,3.102,z),Vector3(1.58,.044,.27),"soft_tube" if warm else "blue_tube")
		d._light(Vector3(0,2.90,z),"ffe1b6" if warm else "bccfe5",.95,9.75)
	for side in [-1.,1.]:
		for z in [-13.0,-5.5,2.5,9.]:
			d._light(Vector3(side*5.75,1.87,z),"a4c9de" if side>0 else "ffd297",.28,4.90)
	var offset:=float(posmod(d.layout_seed,5)-2)*.24 if d.layout_seed>0 else 0.
	d._box(Vector3(0,.009,2.90),Vector3(9.4,.018,2.18),"night_frame")
	for i in 3:
		var x:float=(i-1)*3.65
		d._panel(Vector2(x,2.9+offset),"WINDOW %02d"%(i+1),"window",i)
		var lamp:=d._part(d,Vector3(x,2.53,2.56),Vector3(.42,.10,.16),"dark_glass") as MeshInstance3D
		d.lamps.append(lamp)
		d._box(Vector3(x,2.83,2.56),Vector3(.035,.48,.035),"iron")
	d._panel(Vector2(0,7.55),"DIRECTORY","court_log",-1)
	d._plaque(Vector3(0,2.27,12.87),"188   /   NIGHT OBSERVATION",4.38,.54,.008,PI)
	d._plaque(Vector3(0,2.99,-15.70),"RECEPTION   /   03:17 AM",3.83,.44,.007,0.)
	d._gate(Vector2(0,-15.68),"SERVICE WINDOW")
	for side in [-1.,1.]:
		d._box(Vector3(side*3.81,1.19,-16.22),Vector3(2.48,2.39,.24),"night_plaster")
		d._light(Vector3(side*1.34,2.66,-15.49),"edb485",.57,4.7)

static func _windows(d,s:float)->void:
	var x:=s*6.47
	d._box(Vector3(x,.37,-2.),Vector3(.27,.74,30.3),"night_plaster",true)
	d._box(Vector3(x,3.015,-2.),Vector3(.28,.52,30.3),"night_plaster")
	d._box(Vector3(x-s*.096,.73,-2.),Vector3(.44,.088,30.3),"night_frame")
	d._box(Vector3(x-s*.12,.08,-2.),Vector3(.093,.14,30.3),"iron")
	d._box(Vector3(x-s*.07,2.76,-2.),Vector3(.25,.073,30.3),"night_frame")
	d._box(Vector3(x-s*.048,2.05,-2.),Vector3(.13,.068,30.3),"night_frame")
	var material:=ShaderMaterial.new()
	material.shader=GLASS
	for index in 8:
		var ed:float=13.-float(index)*4.28
		d._box(Vector3(x,1.75,ed),Vector3(.31,2.12,.114 if index%2 else .19),"night_frame")
		d._box(Vector3(x-s*.166,1.75,ed),Vector3(.027,2.08,.043),"iron")
		for height in [.82,2.68]:
			d._box(Vector3(x-s*.189,height,ed),Vector3(.018,.021,.022),"night_frame")
		if index<7:
			var z:=ed-2.14
			var plane:=_quad(d,Vector3(x+s*.073,1.748,z),Vector2(4.17,2.03),-s*PI/2.)
			plane.material_override=material
			for y in [.80,2.72]:
				d._box(Vector3(x-s*.093,y,z),Vector3(.038,.021,4.14),"iron")
			for y in [.89,1.04]:
				d._box(Vector3(x-s*.155,y,z),Vector3(.052,.041,4.15),"night_frame")
	var image_name:="court_night.jpg" if s<0. else "court_facade.jpg"
	if not ResourceLoader.exists(Photo.ROOT+image_name): return
	var backdrop:=ShaderMaterial.new()
	backdrop.shader=EXTERIOR
	backdrop.set_shader_parameter("photograph",Photo.get_map(image_name))
	backdrop.set_shader_parameter("exposure",1.03 if s<0. else .82)
	var exterior:=_quad(d,Vector3(s*11.5,4.3,-2.0),Vector2(56.0,37.33 if s<0. else 31.0),-s*PI/2.)
	exterior.name="NightComplexPhoto" if s<0. else "NightFacadePhoto"
	exterior.material_override=backdrop
	d.court_backdrops.append(exterior)

static func _quad(d,p:Vector3,extent:Vector2,angle:float)->MeshInstance3D:
	var mesh:=QuadMesh.new();mesh.size=extent
	var node:=MeshInstance3D.new();node.mesh=mesh;node.position=p
	node.rotation.y=angle
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(node)
	return node

static func _seat(d,x:float,z:float)->void:
	for offset in [-.82,.82]:
		d._box(Vector3(x,.22,z+offset),Vector3(.54,.45,.076),"iron")
	for width in [-.22,0.,.22]:
		d._box(Vector3(x+width,.47,z),Vector3(.19,.071,2.15),"seat")
		d._box(Vector3(x+signf(x)*.22,.71+width*.51,z),Vector3(.063,.09,2.15),"seat")
	d.blocks.append(Rect2(x-.33,z-1.11,.66,2.22))

static func _ceiling_duct(d,x:float)->void:
	d._box(Vector3(x,3.13,-2.),Vector3(.64,.26,29.4),"night_frame")
	for z in [-9.,1.7,8.5]:
		d._box(Vector3(x,2.980,z),Vector3(.54,.041,.88),"iron")
		for i in 8:
			d._box(Vector3(x,2.948,z+(i-3.5)*.095),Vector3(.48,.019,.027),"night_frame")
