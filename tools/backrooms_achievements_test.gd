extends SceneTree

const Game=preload("res://backrooms/game.gd")
const Scene=preload("res://backrooms/main.tscn")
const Store=preload("res://backrooms/achievements.gd")
const House=preload("res://backrooms/house94.gd")
const Future=preload("res://backrooms/future94.gd")
var failures:=0
var checks:=0
var game:Game
var store:Store
var awards:Array[String]=[]
var capture_path:=""

func _initialize()->void:
	call_deferred("_run")

func require(satisfied:bool,message:String)->void:
	checks+=1
	if not satisfied:
		failures+=1
		push_error(message)

func _item(kind:String,index:int=-1)->Dictionary:
	for item:Dictionary in game.world.items:
		if item.kind==kind and (index<0 or int(item.i)==index): return item
	push_error("Missing fixture: "+kind)
	return {}

func _use_at(item:Dictionary,origin:Vector2)->void:
	if item.is_empty():
		require(false,"Missing item in interaction")
		return
	game.position2=origin
	var toward:Vector2=item.at-origin
	game.yaw=atan2(-toward.x,-toward.y)
	game._refresh()
	require(game.prompt_ready and game._near().get("kind","")==item.kind,"Real action prompt for "+item.kind)
	game._interact()

func _capture(name:String)->void:
	if capture_path.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	require(root.get_texture().get_image().save_png(capture_path+"/"+name)==OK, "Actual render: "+name)

func _run()->void:
	for item in OS.get_cmdline_user_args():
		if item.begins_with("--capture="):
			capture_path=item.trim_prefix("--capture=")
			DirAccess.make_dir_recursive_absolute(capture_path)
	store=root.get_node("BackroomsAchievements") as Store
	if not store.unlocked_ids().is_empty() or FileAccess.file_exists(Game.SAVE_PATH):
		push_error("This test requires a fresh XDG_DATA_HOME; leaving existing saves untouched.")
		quit(2)
		return
	root.size=Vector2i(1280,720)
	store.unlocked.connect(func(id:String):awards.append(id))
	game=Scene.instantiate() as Game
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.studio.dismiss()
	game._title()
	game.title_front.actions["achievements"].pressed.emit()
	require(game.state==Game.State.ACHIEVEMENTS,"Open achievements from the actual title button")
	await process_frame
	var grid:GridContainer=game.core.get_child(2)
	require(grid.get_child_count()==10 and grid.columns==2,"All ten achievements use a compact two-column screen")
	await _capture("01-achievements.png")
	for name:String in ["Don't Look Back","That Door Wasn't There","It Saw You","You Never Left"]:
		for item in grid.find_children("*","Label",true,false):
			require(not name in item.text,"Locked title never leaks the hidden "+name+" milestone")
	require(not store.unlock("not_a_real_event"),"Ignore an unknown achievement ID")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	require(game.state==Game.State.TITLE and game.title_front.visible,"Android Back restores title")
	game._enter(0)
	var first_exit:=_item("exit")
	var stand:Vector2=first_exit.at-Vector2(0,.84)
	_use_at(first_exit,stand)
	require(not store.has_unlocked("first_exit"),"A locked exit does not grant the achievement")
	game.collected=[true,true,true]
	_use_at(first_exit,stand)
	require(store.has_unlocked("first_exit") and game.state==Game.State.TRANSIT,"Using the actual unlocked exit grants First Exit")
	game._start_chase_intro()
	game._chase_intro_tick(2.4)
	require(store.has_unlocked("it_saw_you"),"The player sees a fully rendered entity in the chase introduction")
	require(not store.has_unlocked("dont_look_back"),"Scripted look-back does not grant the voluntary hidden milestone")
	game._finish_chase_intro()
	game.position2=Vector2(0,7)
	game.enemy=Vector2(0,2)
	game.yaw=PI
	game._try_back_echo()
	require(not store.has_unlocked("dont_look_back"),"Continuing to look forward does not trigger the hidden event")
	game.yaw=0.
	game._try_back_echo()
	require(store.has_unlocked("dont_look_back") and game.back_echo,"Turn and see the enemy to trigger the optional scare")
	game._tick_achievement_notice(.12)
	require(game.achievement_panel.visible and game.achievement_title.text.begins_with("First Exit"),"Queued unlocks render a gameplay notice")
	require(not store.unlock("first_exit"),"Already earned achievements neither re-award nor re-notify")
	game.position2=Vector2(0,124.59)
	game._play_tick(Vector2.ZERO,true,.017)
	require(store.has_unlocked("steel_door") and game.state==Game.State.TRANSIT,"Reaching the steel door unlocks it")
	game._enter(2)
	for i in 3:
		var item:=_item("task",i)
		var stage_pos:Vector2=item.at
		var candidate:=stage_pos
		for heading in range(8):
			var attempt:=stage_pos+Vector2.UP.rotated(TAU*heading/8.)*1.14
			if game.world.walkable(attempt) and game.world.clear_line(attempt,stage_pos):
				candidate=attempt
				break
		_use_at(item,candidate)
	require(store.has_unlocked("power_restored"),"Three actual breakers trigger Power Restored")
	game._enter(94)
	var house:=game.world.field.bedroom
	var anchor:=Vector2(house.position.x,house.position.z)
	require(not house.secret_revealed and house.secret_wall.visible and not game.world.walkable(anchor+Vector2(3.0,1.35)),"Before tape there is only a collidable wall")
	for i in 3:
		var item:=_item("field_task",i)
		_use_at(item,item.at+Vector2(0,.86))
	require(store.has_unlocked("on_the_air"),"Three relay controls unlock On the Air")
	var future:=_item("field_future")
	_use_at(future,anchor+Vector2(1.72,.16))
	game._stop_future()
	require(not house.secret_revealed,"Skipping the tape does not unlock the secret room")
	_use_at(future,anchor+Vector2(1.72,.16))
	game._future_tick(Future.LENGTH+.05)
	await process_frame
	require(house.secret_revealed and house.secret_room.visible and not house.secret_wall.visible,"Watching the footage makes a real room appear")
	var door:=_item("field_secret_door")
	var entry_left:=anchor+Vector2(2.15,1.35)
	_use_at(door,entry_left)
	require(house.secret_open and not store.has_unlocked("that_door_wasnt_there"),"Opening a door is not yet a room discovery")
	house.animate(1.,.45)
	require(game.world.walkable(anchor+Vector2(3.0,1.35)),"Hidden door opens a genuinely walkable passage")
	var inside:=anchor+Vector2(3.82,1.35)
	for step in 16:
		game._play_tick(Vector2(0,-1),false,.033)
	require(game.position2.distance_to(inside)<.33,"Walk through the threshold using live movement and world collision")
	require(house.inside_secret(game.position2) and store.has_unlocked("that_door_wasnt_there"),"Standing in the new room grants its hidden achievement")
	game.pitch=-.25
	game._camera(0.)
	game._update_aimed_name()
	for i in 12: game._tick_achievement_notice(3.55)
	await _capture("02-secret-room.png")
	var receiver:=_item("field_secret_receiver")
	_use_at(receiver,inside)
	require(game.field_secret_signal,"Tuning the receiver queues the alternate post-credit call")
	game._load_save()
	game._continue()
	require(game.field_secret_signal and game.world.field.bedroom.inside_secret(inside),"Hidden room and tuned call survive Continue")
	game._enter(37)
	for i in 2:
		var item:=_item("valve",i)
		game._depth_action(item)
	require(store.has_unlocked("below_the_surface"),"Both pumps grant Below the Surface")
	game._enter(Game.C324)
	game._c324_ride(Game.C324_RIDE_LENGTH+.02)
	game._c324_finale(Game.C324_FINALE_LENGTH+.02)
	require(game.state==Game.State.END and game.campaign_done and store.has_unlocked("floor_1000"),"Normal zero-read ending grants Floor 1000")
	require(not store.has_unlocked("you_never_left"),"Normal automatic ending never grants the alternate milestone")
	var answer:Button
	for node in game.core.find_children("*","Button",true,false):
		if node.text=="ANSWER THE SECOND CALL": answer=node
	require(is_instance_valid(answer),"Normal ending offers optional second call only after tuning")
	if is_instance_valid(answer): answer.pressed.emit()
	require(game.state==Game.State.SECRET_END,"The second call starts the alternate ending")
	for i in 8: game._tick_achievement_notice(3.55)
	game._tick_secret_ending(9.12)
	game._tick_achievement_notice(.12)
	await _capture("03-secret-ending.png")
	require(store.has_unlocked("you_never_left") and game.secret_end_back.visible,"Full alternate ending grants its own achievement")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	require(game.state==Game.State.END and game.campaign_done,"Leaving optional branch preserves the normal completion")
	require(store.unlocked_ids().size()==10 and awards.size()==10,"Every milestone emitted exactly once")
	var reloaded:=Store.new()
	root.add_child(reloaded)
	require(reloaded.unlocked_ids()==store.unlocked_ids(),"Unlocks survive an independent file reload")
	game._reset_recording()
	require(store.unlocked_ids().size()==10 and not game.field_secret_signal,"New recording resets route, not profile achievements")
	reloaded.queue_free()
	game.queue_free()
	await process_frame
	print("ACHIEVEMENTS_TEST: %d checks, %d failures."%[checks,failures])
	quit(1 if failures>0 else 0)
