extends Node3D

const ASSET := "res://ferry/actor/harbor-clerk.glb"
var skeleton: Skeleton3D
var walk: Animation
var idle: Animation
var standing: Array = []
var walking: Array = []
var neutral: Array[Transform3D] = []
var imported := false
var head := -1
var neck := -1
var shoulder_left := -1
var shoulder_right := -1
var chest := -1
var look_turn := 0.0
var stride_mix := 0.0

func build(depot: Node3D) -> bool:
	if not ResourceLoader.exists(ASSET,"PackedScene"): return false
	var scene:=load(ASSET) as PackedScene
	if scene==null: return false
	var figure:=scene.instantiate() as Node3D
	if figure==null: return false
	var sk:=figure.find_children("*","Skeleton3D",true,false)
	var ap:=figure.find_children("*","AnimationPlayer",true,false)
	var bound: AABB=depot._bounds(figure,Transform3D.IDENTITY)
	if sk.is_empty() or ap.is_empty() or not bound.has_volume() or not ap[0].has_animation("Walk_Relaxed") or not ap[0].has_animation("Idle_Standing"):
		figure.free()
		return false
	skeleton=sk[0]
	var player:=ap[0] as AnimationPlayer
	walk=player.get_animation("Walk_Relaxed")
	idle=player.get_animation("Idle_Standing")
	head=skeleton.find_bone("head")
	neck=skeleton.find_bone("neck_01")
	chest=skeleton.find_bone("spine_03")
	shoulder_left=skeleton.find_bone("upperarm_l")
	shoulder_right=skeleton.find_bone("upperarm_r")
	if head<0 or neck<0 or chest<0:
		figure.free()
		return false
	player.active=false
	add_child(figure)
	var size:=1.73/bound.size.y
	var middle:=bound.get_center()
	figure.scale*=size
	figure.position=-Vector3(middle.x,bound.position.y,middle.z)*size
	for piece in figure.find_children("*","MeshInstance3D",true,false):
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in piece.get_surface_override_material_count():
			var m: Material=piece.mesh.surface_get_material(i)
			if m is BaseMaterial3D and "business fabric" in m.resource_name:
				var fabric:=m.duplicate() as BaseMaterial3D
				fabric.albedo_color*=Color(.79,.88,.88)
				piece.set_surface_override_material(i,fabric)
	for i in skeleton.get_bone_count(): neutral.append(skeleton.get_bone_pose(i))
	standing=_track_map(idle)
	walking=_track_map(walk)
	imported=true
	return true

func _track_map(clip:Animation) -> Array:
	var result: Array=[]
	for bone in skeleton.get_bone_count(): result.append(Vector3i(-1,-1,-1))
	for i in clip.get_track_count():
		var path:=clip.track_get_path(i)
		if path.get_subname_count()==0: continue
		var j:=skeleton.find_bone(path.get_subname(0))
		if j<0: continue
		var targets: Vector3i=result[j]
		match clip.track_get_type(i):
			Animation.TYPE_POSITION_3D: targets.x=i
			Animation.TYPE_ROTATION_3D: targets.y=i
			Animation.TYPE_SCALE_3D: targets.z=i
		result[j]=targets
	return result

func _pose(bone: int,clip: Animation,tracks:Vector3i,t:float) -> Transform3D:
	var x:=neutral[bone]
	if tracks.x>=0: x.origin=clip.position_track_interpolate(tracks.x,t)
	var q:=x.basis.get_rotation_quaternion()
	var k:=x.basis.get_scale()
	if tracks.y>=0: q=clip.rotation_track_interpolate(tracks.y,t)
	if tracks.z>=0: k=clip.scale_track_interpolate(tracks.z,t)
	x.basis=Basis(q).scaled_local(k)
	return x

func animate(at:float) -> void:
	if not imported: return
	stride_mix=1.0-smoothstep(4.18,4.64,at)
	var phase:=fposmod(.32+clampf(at-3.10,0.0,1.41)*1.10,walk.length)
	var breath:=fposmod(.23+maxf(at-4.32,0.0)*.74,idle.length)
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i)=="held_accessory": continue
		var frame:=_pose(i,walk,walking[i],phase)
		if stride_mix<1.0:
			var still:=_pose(i,idle,standing[i],breath)
			frame=still.interpolate_with(frame,stride_mix)
		skeleton.set_bone_pose_position(i,frame.origin)
		skeleton.set_bone_pose_rotation(i,frame.basis.get_rotation_quaternion())
		skeleton.set_bone_pose_scale(i,frame.basis.get_scale())
	# Take some of the authored A-pose width out of the shoulders rather
	# than exaggerating the arm swing. Offset the two sides in phase.
	_relax_arm(shoulder_left,"l",sin(phase*TAU/walk.length)*.055)
	_relax_arm(shoulder_right,"r",-sin(phase*TAU/walk.length)*.055)
	var breathing:=sin((at-3.10)*4.2)*.018
	_add_look(chest,sin(phase*TAU/walk.length)*.048*stride_mix+breathing)
	look_turn=smoothstep(4.49,5.10,at)*(1.0-.11*smoothstep(5.30,5.60,at))
	if look_turn>.001:
		_add_look(chest,-.17*look_turn)
		_add_look(neck,-.22*look_turn)
		_add_look(head,-.41*look_turn)

func _relax_arm(upper:int,side:String,offset:float) -> void:
	if upper<0: return
	var lower:=skeleton.find_bone("lowerarm_"+side)
	if lower<0: return
	var arm:=skeleton.get_bone_global_pose(lower).origin-skeleton.get_bone_global_pose(upper).origin
	var lateral:Vector3=skeleton.global_basis.inverse()*global_basis.x.normalized()
	lateral=lateral.normalized()
	var forward:Vector3=(skeleton.global_basis.inverse()*global_basis.z.normalized()).normalized()
	var relaxed:=arm-lateral*arm.dot(lateral)*.58+forward*offset*arm.length()
	if relaxed.length_squared()>.001:
		_apply_world_twist(upper,Quaternion(arm.normalized(),relaxed.normalized()))

func _add_look(index:int,angle:float) -> void:
	var parent:=skeleton.get_bone_parent(index)
	var rest_parent:=skeleton.get_bone_global_pose(parent).basis if parent>=0 else Basis.IDENTITY
	var up: Vector3=(rest_parent.inverse()*(skeleton.global_basis.inverse()*Vector3.UP)).normalized()
	var original:=skeleton.get_bone_pose_rotation(index)
	skeleton.set_bone_pose_rotation(index,(Quaternion(up,angle)*original).normalized())

# Pin the two independent foot roots to stage-space contacts, then solve the
# visible thigh/calf chain back to each ankle. Deterministic for any frame rate.
func pin_walk(stage: Node3D, mark: Vector3, at: float) -> void:
	var left_a:=mark+Vector3(-.394,.073,-.972)
	var left_b:=mark+Vector3(.137,.073,-.146)
	var right_a:=mark+Vector3(-.939,.073,-1.165)
	var right_b:=mark+Vector3(-.426,.073,-.343)
	var right_c:=mark+Vector3(-.128,.073,-.036)
	var left:=_swing(left_a+Vector3(.018,0,.038),left_a,at,3.12,3.305,.052)
	if at>=3.305: left=_swing(left_a,left_b,at,3.79,4.230,.080)
	var right:=_swing(right_a,right_b,at,3.32,3.730,.083)
	if at>=3.91: right=_swing(right_b,right_c,at,4.220,4.650,.061)
	_plant("l",skeleton.to_local(stage.to_global(left)))
	_plant("r",skeleton.to_local(stage.to_global(right)))

func _swing(a:Vector3,b:Vector3,t:float,from:float,to:float,lift:float) -> Vector3:
	var u:=clampf((t-from)/(to-from),0.0,1.0)
	return a.lerp(b,smoothstep(0.0,1.0,u))+Vector3.UP*(sin(u*PI)*lift)

func _plant(side:String, target:Vector3) -> void:
	var ankle:=skeleton.find_bone("foot_"+side)
	var knee:=skeleton.find_bone("calf_"+side)
	var hip:=skeleton.find_bone("thigh_"+side)
	var h:=skeleton.get_bone_global_pose(hip).origin
	var k:=skeleton.get_bone_global_pose(knee).origin
	var a:=skeleton.get_bone_global_pose(ankle).origin
	var u:=k-h
	var v:=a-k
	var len_a:=u.length()
	var len_b:=v.length()
	if len_a<.001 or len_b<.001: return
	var axis:=(target-h).normalized()
	var reach:=clampf(target.distance_to(h),absf(len_a-len_b)+.001,len_a+len_b-.002)
	var projection:=(len_a*len_a+reach*reach-len_b*len_b)/(2.0*reach)
	var bend:=(u-axis*u.dot(axis)).normalized()
	if bend.length_squared()<.1: return
	var wanted_knee:=h+axis*projection+bend*sqrt(maxf(0,len_a*len_a-projection*projection))
	var upper_delta:=Quaternion(u.normalized(),(wanted_knee-h).normalized())
	_apply_world_twist(hip,upper_delta)
	var lower_delta:=Quaternion((upper_delta*v.normalized()).normalized(),(target-wanted_knee).normalized())
	_apply_world_twist(knee,lower_delta)
	var parent:=skeleton.get_bone_parent(ankle)
	var pin:=target if parent<0 else skeleton.get_bone_global_pose(parent).affine_inverse()*target
	skeleton.set_bone_pose_position(ankle,pin)

func _apply_world_twist(bone:int,delta:Quaternion) -> void:
	var parent:=skeleton.get_bone_parent(bone)
	var basis:=skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent>=0 else Basis.IDENTITY
	var relative:=basis.get_rotation_quaternion()
	var pose:=skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone,(relative.inverse()*delta*relative*pose).normalized())
