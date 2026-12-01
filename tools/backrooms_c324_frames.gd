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
	game._c324_ride(2.26)
	await _frame("01-car-997")
	game._c324_ride(4.5)
	await _frame("02-passenger-memo")
	game._c324_ride(7.16)
	await _frame("03-passenger-manifest")
	game._c324_ride(12.5)
	await _frame("04-arrival")
	game._c324_ride(Game.C324_RIDE_LENGTH+.02)
	assert(game.state==Game.State.C324_FINALE and game.world.c324.door_fraction==1.)
	game._c324_finale(1.0)
	await _frame("05-open-landing")
	game._c324_finale(4.8)
	assert(game.c324_cleared_sill and game.read_mask==0)
	await _frame("06-first-line")
	game._c324_finale(7.5)
	await _frame("07-both-lines")
	game._c324_finale(Game.C324_FINALE_LENGTH+.02)
	await _frame("08-credits")
	game._archive(Game.State.END,5)
	await _frame("09-optional-memo")
	game._mode(Game.State.CLASS_GUIDE)
	await _frame("10-survival-index")
	print("In-game C-324 frame capture complete")
	quit()

func _frame(key:String)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.save_png(output.path_join(key+".png"))!=OK:
		push_error("Cannot save C-324 frame")
		quit(1)
