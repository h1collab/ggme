extends SceneTree
# Diagnostic capture of the actual Level 94 future tape and its skinned actor.
const Scene=preload("res://backrooms/main.tscn")
const Game=preload("res://backrooms/game.gd")
var game:Game
var output:=""
var failures:=0

func _initialize()->void:
	call_deferred("_run")

func _require(test:bool,reason:String)->void:
	if test: return
	push_error(reason)
	failures+=1

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty(): output=args[0]
	if not output.is_empty(): DirAccess.make_dir_recursive_absolute(output)
	game=Scene.instantiate()
	root.add_child(game)
	await process_frame
	game.studio.dismiss()
	game.set_process(false)
	game.set_physics_process(false)
	game._enter(Game.FIELD_ZONE)
	_require(game.world.field.shadow_actor.rig.get_bone_count()==20,"Distant actor has the rigged PPE model")
	var house:=game.world.field.bedroom
	house.open_door()
	game.world.field._atmosphere(.88,Vector2(house.position.x,house.position.z),0,1.0)
	game.position2=Vector2(house.position.x+1.62,house.position.z+.17)
	game.yaw=-1.
	game._camera(0.)
	game._refresh()
	_require(game._near().get("kind","")=="field_future","Original future cassette reachable in the house")
	game._interact()
	_require(game.state==Game.State.FUTURE and game.future!=null,"Future cassette interaction opens the live film")
	if game.future==null:
		quit(1)
		return
	var before:=game.position2
	var ppe:=game.future.actor
	_require(ppe.rig.get_bone_count()==20 and ppe.motion.get_animation_list().size()>=4,"Tape actor has 20 bones and four motions")
	var meshes:=ppe.find_children("*","MeshInstance3D",true,false)
	_require(meshes.size()==1 and (meshes[0] as MeshInstance3D).skin!=null,"Tape actor uses one skinned artist mesh")
	game._future_tick(.8)
	var hand:=ppe.rig.find_bone("Hand.R")
	var first:=ppe.rig.get_bone_global_pose(hand)
	var tool:=ppe.tool_mount.transform
	await _frame("01-recorded-interior")
	game._future_tick(2.4)
	await _frame("02-researcher-close")
	game._future_tick(7.5)
	_require(ppe.current_clip==ppe.WALK_LAMP and game.future.lamp.visible,"Outdoor shot walking with held light")
	_require(first!=ppe.rig.get_bone_global_pose(hand) and ppe.tool_mount.transform!=tool,"Right hand and tool move with the imported skeleton")
	_require("03:17:49" in game.future_stamp.text and "MAR. 08 1991" in game.future_stamp.text,"Large original date/time writes the following day")
	await _frame("03-road-walk")
	game._future_tick(12.8)
	_require(ppe.current_clip==ppe.INSPECT,"Final shot after walk changes to inspection pose")
	await _frame("04-mask-inspection")
	game._future_tick(15.)
	_require(game.state==Game.State.PLAY and game.future==null and game.position2==before,"Film exits to the same player position")
	print("Level 94 PPE tape: %d failures."%failures)
	quit(failures)

func _frame(key:String)->void:
	if output.is_empty() or DisplayServer.get_name()=="headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	_require(img.save_png(output.path_join(key+".png"))==OK,"Frame failed: "+key)
