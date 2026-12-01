extends Node3D
## Future tape: three recorded angles using the live Level 94 bedroom and
## road, a skinned researcher, and practical handheld light.
const LENGTH:=14.2
const STAMP_SECONDS:=3*3600+17*60+42
const Researcher=preload("res://backrooms/researcher_ppe.gd")
var actor:Researcher
var lamp:SpotLight3D
var fill:OmniLight3D
var field:Node

func setup(source:Node)->void:
	field=source
	actor=Researcher.new()
	add_child(actor)
	actor.static_shadows(false)
	lamp=SpotLight3D.new()
	lamp.light_color=Color("f1e2c1")
	lamp.light_energy=2.2
	lamp.spot_range=9.4
	lamp.spot_angle=19.
	lamp.spot_attenuation=1.36
	lamp.light_specular=.6
	lamp.shadow_enabled=false
	actor.tool_mount.add_child(lamp)
	fill=OmniLight3D.new()
	fill.light_color=Color("d9e7ea")
	fill.light_energy=.45
	fill.omni_range=3.0
	fill.light_specular=.31
	fill.shadow_enabled=false
	add_child(fill)

func _facing(delta:Vector2)->float:
	return atan2(-delta.x,-delta.y)

func frame(camera:Camera3D,t:float,still:bool)->void:
	var house:Vector3=field.bedroom.position
	var base:=Vector2(house.x,house.z)
	var motion:=0. if still else .023*sin(t*3.)+.005*cos(t*5.7)
	var p:=base+Vector2(.06,.32+.33*t)
	var cam_p:=house+Vector3(1.70+motion,1.74+.012*t,1.87+.081*t)
	var target_y:=1.26
	var heading:=PI+smoothstep(.65,3.8,t)*.38
	var gait:=.65
	var inspect:=false
	var lens:=57.
	if t>=5. and t<11.4:
		var step:=clampf((t-5.)/6.4,0.,1.)
		var path_from:=base+Vector2(.34,3.42)
		var path_to:=base+Vector2(1.59,8.56)
		p=path_from.lerp(path_to,step)
		var track:=p+Vector2(-2.20+.40*step+motion,1.76-.68*step)
		cam_p=Vector3(track.x,maxf(float(field.elevation(track))+1.68,float(field.eye_ground(p))+1.49),track.y)
		heading=_facing(path_to-path_from)
		gait=1.04
		inspect=true
		lens=51.
		target_y=1.19
	elif t>=11.4:
		var step:=clampf((t-11.4)/(LENGTH-11.4),0.,1.)
		p=base+Vector2(1.59,8.56)
		var close:=p+Vector2(-1.26+motion,1.54-.37*step)
		cam_p=Vector3(close.x,maxf(float(field.elevation(close))+1.67,float(field.eye_ground(p))+1.54)+.015*step,close.y)
		heading=_facing(Vector2(-.83,1.2))
		lens=48.
		target_y=1.48
		gait=0.
		inspect=true
	actor.position=Vector3(p.x,float(field.eye_ground(p)),p.y)
	actor.rotation.y=heading
	actor.pose(t,gait,inspect)
	lamp.visible=inspect
	# A dim fill, positioned at the camera side of the housing, exposes the
	# respirator instead of painting a flat bright character over the shot.
	var gaze:=actor.position+Vector3(0.,target_y,0.)
	fill.position=gaze.lerp(cam_p,.43)+Vector3(0,.27,0.)
	fill.light_energy=.61 if t>=11.4 else (.37 if inspect else .44)
	camera.fov=lens
	camera.position=cam_p
	camera.look_at(gaze)
	if not still: camera.rotate_object_local(Vector3.BACK,.006*sin(t*2.2))

func timestamp(t:float)->String:
	var clock:=STAMP_SECONDS+floori(t)
	return "%02d:%02d:%02d  AM\nMAR. 08 1991"%[clock/3600,(clock/60)%60,clock%60]
