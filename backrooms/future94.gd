extends Node3D

const LENGTH := 14.2
const STAMP_SECONDS := 3*3600+17*60+42
var actor: Node3D
var limbs: Array[Node3D]=[]
var lamp: SpotLight3D
var field: Node

func setup(source: Node) -> void:
	field=source
	actor=Node3D.new();add_child(actor)
	actor.rotation.y=PI
	var coat:=_material("465456")
	var seams:=_material("293235")
	var skin:=_material("a8836d")
	var boots:=_material("222826")
	_part(actor,Vector3(0,1.24,0),Vector3(.50,.67,.32),coat)
	_part(actor,Vector3(0,1.65,-.015),Vector3(.246,.31,.236),skin)
	_part(actor,Vector3(0,1.74,.025),Vector3(.257,.16,.241),seams)
	_part(actor,Vector3(0,1.33,.176),Vector3(.32,.47,.15),seams)
	_part(actor,Vector3(0,1.40,.251),Vector3(.24,.073,.01),_material("ded2a8"))
	for i in 4:
		var side: float=-1. if i%2==0 else 1.
		var arm:=i<2
		var pivot:=Node3D.new();actor.add_child(pivot);limbs.append(pivot)
		pivot.position=Vector3(side*(.275 if arm else .13),1.47 if arm else .93,0)
		pivot.rotation.z=side*.11 if arm else 0.
		_part(pivot,Vector3(0,-.23,0),Vector3(.151 if arm else .215,.52,.17),coat if arm else seams)
		_part(pivot,Vector3(0,-.51,-.008),Vector3(.115 if arm else .178,.25 if arm else .52,.17),skin if arm else seams)
		if not arm: _part(pivot,Vector3(0,-.80,-.055),Vector3(.176,.27,.27),boots)
		else: _part(pivot,Vector3(0,-.42,-.018),Vector3(.138,.275,.152),coat)
	var flashlight:=CylinderMesh.new()
	flashlight.top_radius=.038;flashlight.bottom_radius=.03;flashlight.height=.16
	flashlight.material=boots
	var shell:=MeshInstance3D.new();shell.mesh=flashlight;shell.rotation.x=-PI/2
	shell.position=Vector3(0,-.57,-.065);limbs[1].add_child(shell)
	lamp=SpotLight3D.new();lamp.position=shell.position+Vector3(0,0,-.11)
	lamp.light_color=Color("d8e3dc");lamp.light_energy=2.2;lamp.spot_range=10.;lamp.spot_angle=23.
	limbs[1].add_child(lamp)

func _material(hex: String) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=Color(hex);m.roughness=.88
	return m

func _part(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> void:
	var shape:=SphereMesh.new()
	shape.radial_segments=14;shape.rings=8;shape.material=mat
	var part:=MeshInstance3D.new();part.mesh=shape;parent.add_child(part)
	part.position=at;part.scale=size

func frame(camera: Camera3D,t: float,still: bool) -> void:
	var house: Vector3=field.bedroom.position
	var motion:=0. if still else .027*sin(t*3.)
	var actor_p:=Vector2(house.x,house.z)+Vector2(.08,.44+t*.29)
	var walk_weight:=.65
	var cam_p:=house+Vector3(1.72+motion,1.66+.015*t,.30)
	var gaze:=house+Vector3(.01,1.39,.62+.30*t)
	actor.rotation.y=PI
	lamp.visible=t>=5.0
	if t>=5.:
		var v:=minf(1.,(t-5.)/6.6)
		var along:=Vector2(house.x,house.z)+Vector2(.48+1.35*v,4.16+5.30*v)
		actor_p=along
		cam_p=Vector3(house.x-2.10+motion,field.elevation(Vector2(house.x-2.10,house.z+3.45))+1.62,house.z+3.45)
		gaze=Vector3(along.x,field.elevation(along)+1.41,along.y)
		walk_weight=(1.-smoothstep(.69,1.,v))*.68
		actor.rotation.y=lerpf(-2.9,.15,smoothstep(.85,1.,v))
	if t>=11.4:
		var stop:=Vector2(house.x,house.z)+Vector2(1.83,9.46)
		actor_p=stop
		cam_p=Vector3(stop.x-1.60+motion,field.elevation(stop+Vector2(-1.60,2.26))+1.76,stop.y+2.26)
		gaze=Vector3(stop.x,field.elevation(stop)+1.49,stop.y)
		actor.rotation.y=.15
		walk_weight=0.
	var rise: float=field.eye_ground(actor_p)
	actor.position=Vector3(actor_p.x,rise+absf(sin(t*6.8))*.045*walk_weight,actor_p.y)
	for i in 4: limbs[i].rotation.x=sin(t*6.8+i*PI+(PI if i>1 else 0.))*.64*walk_weight
	if t>=5.: limbs[1].rotation.x=-.92 if t>=11.4 else -.67
	camera.position=cam_p
	camera.look_at(gaze)
	if not still: camera.rotate_object_local(Vector3.BACK,.009*sin(t*2.2))

func timestamp(t: float) -> String:
	var clock:=STAMP_SECONDS+floori(t)
	return "%02d:%02d:%02d  AM\nMAR. 08 1991" %[clock/3600,(clock/60)%60,clock%60]
