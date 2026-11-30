extends SceneTree
## Capture actual game resources under the game's own light, not a mockup.
const Game = preload("res://backrooms/game.gd")
const Scene = preload("res://backrooms/main.tscn")
var game:Game
var dest:String
var failed:=false

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	dest=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dest)
	game=Scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	game._enter(0)
	_hide_hud()
	for item in game.world.items:
		if item.kind=="task":
			var p:Vector2=item.at
			_camera(Vector3(p.x-.22,1.54,p.y-.69),Vector3(p.x,.99,p.y-.03))
			await _frame("recorder")
			item.recorder.play_mechanism()
			await create_timer(.38).timeout
			await _frame("recorder-playback")
			break
	game._enter(2)
	_hide_hud()
	for item in game.world.items:
		if item.kind=="task":
			var p:Vector2=item.at
			_camera(Vector3(p.x+.45,1.58,p.y-1.12),Vector3(p.x,1.25,p.y-.28))
			await _frame("breaker-off")
			game.world.activate(item.i,true)
			await create_timer(.85).timeout
			await _frame("breaker-on")
			break
	var p:Vector2=game.world.center(Vector2i(10,7))
	var viewing:=Vector2(0,-3.0)
	for side in [Vector2(0,-3.0),Vector2(3.0,0),Vector2(0,3.0),Vector2(-3.0,0)]:
		if game.world.walkable(p+side) and game.world.clear_line(p,p+side):
			viewing=side
			break
	var facing:=atan2(-viewing.x,-viewing.y)
	game.world.pose_enemy(p,facing,.73,.89)
	game.torch.visible=true
	_camera(Vector3(p.x+viewing.x,1.45,p.y+viewing.y),Vector3(p.x,1.20,p.y))
	await _frame("skinstealer-chase")
	game.world.pose_enemy(p,facing+.24,.95,.44)
	await _frame("skinstealer-patrol")
	quit(1 if failed else 0)

func _hide_hud()->void:
	for child in game.get_children():
		if child is CanvasLayer:
			child.visible=false

func _camera(where:Vector3,target:Vector3)->void:
	game.cam.position=where
	game.cam.look_at(target)
	game.cam.fov=55.

func _frame(name:String)->void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img==null or img.is_empty() or img.save_png(dest.path_join(name+".png"))!=OK:
		failed=true
		push_error("Failed to capture "+name)
