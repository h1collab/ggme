extends SceneTree

const Game=preload("res://backrooms/game.gd")
const Scene=preload("res://backrooms/main.tscn")
var game:Game
var output:String

func _initialize()->void:
	call_deferred("_run")

func _tap(p:Vector2,id:int,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.position=game.survey.get_global_transform_with_canvas()*p
	e.index=id
	e.pressed=pressed
	game._input(e)

func _drag(p:Vector2,id:int)->void:
	var e:=InputEventScreenDrag.new()
	e.position=game.survey.get_global_transform_with_canvas()*p
	e.index=id
	game._input(e)

func _run()->void:
	output=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output)
	game=Scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	game.studio.dismiss()
	game._enter(0)
	# Traverse the actual map so that this is a genuine discovery state.
	for at in [Vector2(0,0),Vector2(0,3),Vector2(0,6),Vector2(2,6),Vector2(4,6),Vector2(6,6),Vector2(6,9),Vector2(6,12),Vector2(6,15)]:
		if game.world.walkable(at): game.survey.reveal(at,game._survey_here())
	game.position2=Vector2(6,9)
	game.yaw=.75
	game._open_survey()
	await create_timer(.36).timeout
	await _frame("survey-default")
	var base:=game.survey._focus()
	_tap(base-Vector2(115,40),4,true)
	_tap(base+Vector2(115,40),5,true)
	_drag(base+Vector2(220,70),5)
	_drag(base-Vector2(190,65),4)
	_tap(base-Vector2(190,65),4,false)
	_tap(base+Vector2(220,70),5,false)
	await create_timer(.44).timeout
	await _frame("survey-pinched")
	var p:=base-Vector2(60,50)
	_tap(p,6,true)
	_drag(p+Vector2(160,-100),6)
	_tap(p+Vector2(160,-100),6,false)
	await create_timer(.52).timeout
	await _frame("survey-panned")
	game._close_survey()
	game._enter(2)
	game._open_survey()
	await create_timer(.32).timeout
	await _frame("survey-level-1")
	print("In-game survey frame capture complete")
	quit()

func _frame(key:String)->void:
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.save_png(output.path_join(key+".png"))!=OK:
		push_error("Cannot save survey frame")
		quit(1)
