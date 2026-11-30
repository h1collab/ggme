extends SceneTree

const Game=preload("res://backrooms/game.gd")
const Scene=preload("res://backrooms/main.tscn")
var game:Game
var output:String

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	output=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output)
	game=Scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	game.studio.dismiss()
	game._enter(Game.C324)
	await _frame("01-car-997")
	game._unlock_record(5)
	game._archive(Game.State.PLAY,5)
	await _frame("02-recovered-memo")
	game._mode(Game.State.CLASS_GUIDE)
	await _frame("03-survival-index")
	game._mode(Game.State.PLAY)
	game.unlocked=Game.ALL_RECORDS
	game.read_mask=Game.ALL_RECORDS
	game._start_c324_ride()
	game._c324_ride(12.5)
	await _frame("04-arrival")
	game._c324_ride(Game.C324_RIDE_LENGTH+.02)
	await _frame("05-open-landing")
	for i in 145:
		if game.state!=Game.State.PLAY: break
		game._play_tick(Vector2(0,-1),false,1./60.)
	assert(game.state==Game.State.C324_FINALE)
	game._c324_finale(3.9)
	await _frame("06-first-line")
	game._c324_finale(7.5)
	await _frame("07-both-lines")
	game._c324_finale(12.5)
	await _frame("08-credits")
	print("In-game C-324 frame capture complete")
	quit()

func _frame(key:String)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.save_png(output.path_join(key+".png"))!=OK:
		push_error("Cannot save C-324 frame")
		quit(1)
