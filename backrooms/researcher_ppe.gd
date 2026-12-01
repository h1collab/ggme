extends Node3D
## Reusable sealed-suit researcher. Asset is loaded when an actor is created,
## not during the boot screens. Forward is local -Z; feet sit at local y=0.
const MODEL:="res://backrooms/models/researcher_ppe.glb"
const IDLE:=&"Breathe"
const WALK:=&"Walk"
const WALK_LAMP:=&"WalkLamp"
const INSPECT:=&"Inspect"
var rig:Skeleton3D
var motion:AnimationPlayer
var tool_mount:Marker3D
var current_clip:StringName=&""
var _hand:=-1
# Model-space location of the beam opening in the rest pose.
var _tool_origin:=Vector3(.302,.866,-.211)
var _tool_forward:=Vector3(0.,-.08,-1.).normalized()

func _init()->void:
	name="FieldResearcherPPE"
	var packed:=load(MODEL) as PackedScene
	tool_mount=Marker3D.new()
	tool_mount.name="InspectionLampSocket"
	add_child(tool_mount)
	if packed==null:
		push_error("Missing sealed-suit researcher GLB")
		return
	var asset:=packed.instantiate() as Node3D
	add_child(asset)
	var skeletons:=asset.find_children("*","Skeleton3D",true,false)
	var players:=asset.find_children("*","AnimationPlayer",true,false)
	if skeletons.is_empty() or players.is_empty():
		push_error("Researcher scene missing skeleton or animated motion")
		return
	rig=skeletons[0] as Skeleton3D
	motion=players[0] as AnimationPlayer
	_hand=rig.find_bone("Hand.R")
	for clip in [IDLE,WALK,WALK_LAMP,INSPECT]:
		if motion.has_animation(clip): motion.get_animation(clip).loop_mode=Animation.LOOP_LINEAR

func _ready()->void:
	pose(0.,0.,false)

func pose(seconds:float,gait:float=0.,inspect:bool=false)->void:
	if not is_instance_valid(motion): return
	var clip:= (WALK_LAMP if inspect else WALK) if gait>.08 else (INSPECT if inspect else IDLE)
	if not motion.has_animation(clip): return
	if clip!=current_clip:
		current_clip=clip
		motion.play(clip)
		motion.pause()
	var length:=motion.get_animation(clip).length
	var pace:=clampf(gait,.45,1.35) if gait>.08 else 1.
	motion.seek(fposmod(seconds*pace,length),true)
	if is_instance_valid(rig) and _hand>=0:
		var hand_space:=rig.get_bone_global_pose(_hand)*rig.get_bone_global_rest(_hand).affine_inverse()
		var mount:=rig.transform*hand_space
		var point:=mount*_tool_origin
		var aim:Vector3=(mount.basis*_tool_forward).normalized()
		if absf(aim.dot(Vector3.UP))<.995:
			tool_mount.transform=Transform3D(Basis.looking_at(aim,Vector3.UP),point)
		else: tool_mount.position=point

func static_shadows(enabled:bool)->void:
	for child in find_children("*","MeshInstance3D",true,false):
		(child as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
