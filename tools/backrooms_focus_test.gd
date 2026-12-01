extends SceneTree

const Game = preload("res://backrooms/game.gd")
const Focus = preload("res://backrooms/focus_name.gd")
const Scene = preload("res://backrooms/main.tscn")
var failed:=false

class Targets extends Node3D:
	var items: Array[Dictionary] = []
	var zone:=2
	var wall:=false
	func ground(_p:Vector2)->float: return 0.
	func clear_line(_a:Vector2,_b:Vector2)->bool: return not wall

func _initialize()->void:
	call_deferred("_run")

func require(satisfied:bool,message:String)->void:
	if not satisfied:
		failed=true
		push_error(message)

func _run()->void:
	root.size=Vector2i(1280,720)
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.position=Vector3(0,1.66,0)
	var fixture:=Targets.new()
	root.add_child(fixture)
	fixture.items=[{"at":Vector2(0,-2.5),"kind":"task","i":0}]
	camera.look_at(Vector3(0,1.46,-2.5))
	require(Focus.pick(camera,fixture,Vector2.ZERO,0)=="Power Breaker 01","Aim at a power breaker")
	camera.look_at(Vector3(1.7,1.46,-2.5))
	require(Focus.pick(camera,fixture,Vector2.ZERO,0).is_empty(),"No label when the reticle moves off the object")
	camera.look_at(Vector3(0,1.46,-2.5))
	fixture.wall=true
	require(Focus.pick(camera,fixture,Vector2.ZERO,0).is_empty(),"No label through walls")
	fixture.wall=false
	fixture.items[0].at=Vector2(0,2.5)
	require(Focus.pick(camera,fixture,Vector2.ZERO,0).is_empty(),"No label for a target behind the camera")
	fixture.items[0].at=Vector2(0,-4.5)
	require(Focus.pick(camera,fixture,Vector2.ZERO,0).is_empty(),"No label for a far target")
	fixture.items[0]={"at":Vector2(0,-2.5),"kind":"c324_record","i":6}
	camera.look_at(Vector3(0,.95,-2.5))
	require(Focus.pick(camera,fixture,Vector2.ZERO,0)=="Passenger Record 07","Show an unrecovered archive prop")
	require(Focus.pick(camera,fixture,Vector2.ZERO,1<<6).is_empty(),"Hide the label of a removed archive prop")
	fixture.queue_free()
	camera.queue_free()
	await process_frame
	var game:Game=Scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game._enter(2)
	for item:Dictionary in game.world.items:
		if item.kind!="task" or item.i!=0: continue
		var point:Vector2=item.at
		var origin:=point+Vector2(0,-1.7)
		game.position2=origin
		game.cam.position=Vector3(origin.x,1.67,origin.y)
		game.cam.look_at(Vector3(point.x,1.46,point.y))
		game._update_aimed_name()
		require(game.aimed_name.visible and game.aimed_name.text=="Power Breaker 01","The running game shows the projected label")
		require(game.aimed_name.get_theme_color("font_color")==Focus.WHITE,"Gameplay label is white")
		require(game.aimed_name.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Reticle labels never capture Android touch")
		if OS.get_cmdline_user_args().size()==1:
			game.studio.dismiss()
			await process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			require(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])==OK,"Render the actual game reticle")
		game._mode(Game.State.PAUSE)
		require(not game.aimed_name.visible,"Pause clears the label before drawing menu")
		break
	game.queue_free()
	await process_frame
	if not failed: print("FOCUS_PASS: projected object names on real HUD, accurate aim, range, walls, archive removal and input-safe visibility")
	quit(1 if failed else 0)
