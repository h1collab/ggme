extends SceneTree
## Use a fresh XDG_DATA_HOME. Tests the actual world, movement, prompts and save entry points.
const Game=preload("res://backrooms/game.gd")
const Level=preload("res://backrooms/afterlight/route.gd")
const Scene=preload("res://backrooms/main.tscn")
var game:Game
var failures:=0
var checks:=0
var capture_path:=""

func _initialize()->void:
	call_deferred("_run")

func require(satisfied:bool,message:String)->void:
	checks+=1
	if not satisfied:
		failures+=1
		push_error(message)

func _item(kind:String,idx:int=-1)->Dictionary:
	for item:Dictionary in game.world.items:
		if item.kind==kind and (idx<0 or int(item.get("i",-1))==idx): return item
	return {}

func _new_scene()->void:
	game=Scene.instantiate() as Game
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game.studio.dismiss()
	game._title()

func _loading(expected:int)->void:
	require(game.state==Game.State.LOADING,"Standard loading screen opens")
	for i in 12:
		await process_frame
		game._loading_tick(.72)
		if game.state!=Game.State.LOADING: break
	require(game.state==Game.State.PLAY and game.zone==expected,"Loading enters level %d"%expected)

func _key(k:int)->void:
	var input:=InputEventKey.new()
	input.physical_keycode=k;input.pressed=true
	game._input(input)


func _light()->void:
	if not game.display_touch:
		_key(KEY_F)
		return
	var visible:=root.get_visible_rect().size
	var p:=Vector2(visible.x*.74,visible.y*.50)
	_touch(1,p,true)
	_touch(2,p+Vector2(50,0),true)
	_touch(2,p+Vector2(50,0),false)
	_touch(1,p,false)

func _touch(idx:int,p:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=idx;e.position=p;e.pressed=pressed
	game._input(e)

func _use(kind:String,idx:int=-1)->bool:
	var item:=_item(kind,idx)
	require(not item.is_empty(),"Fixture is present: %s %d"%[kind,idx])
	if item.is_empty(): return false
	var at:Vector2=item.at
	var world:=game.world
	# Find an open walking path through the collider grid, then walk it in-game.
	var start:=Vector2i((game.position2*2.).round())
	var queue:Array[Vector2i]=[start]
	var previous:Dictionary={start:start}
	var head:=0
	var goal:=start
	var reached:=false
	while head<queue.size():
		var here:=queue[head];head+=1
		var point:=Vector2(here)*.5
		var delta:=at-point
		if delta.length_squared()<3.35 and delta.length_squared()>.50 and world.clear_line(point,at-delta.normalized()*.55):
			goal=here;reached=true;break
		for d:Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next:=here+d
			if previous.has(next) or not world.walkable(Vector2(next)*.5,.30): continue
			if not world.walkable((Vector2(here)+Vector2(next))*.25,.30): continue
			previous[next]=here;queue.append(next)
	require(reached,"Reachable prop: %s %d"%[kind,idx])
	if not reached: return false
	var track:Array[Vector2i]=[]
	while goal!=start:
		track.push_front(goal);goal=previous[goal]
	for point in track:
		if not _walk(Vector2(point)*.5): return false
	var direction:=at-game.position2
	game.yaw=atan2(-direction.x,-direction.y)
	game.pitch=0.
	game._camera(0.)
	game._refresh()
	var near:=game._near()
	var found:bool=game.prompt_ready and near.get("kind")==kind and int(near.get("i",-1))==idx
	require(found,"Accessible prompt: %s %d"%[kind,idx])
	if found:
		if game.display_touch:
			var view:=root.get_visible_rect().size
			var target:=Vector2(view.x*.74,view.y*.50)
			_touch(1,target,true)
			_touch(1,target,false)
		else: _key(KEY_E)
	return found

func _walk(at:Vector2)->bool:
	for i in 120:
		var delta:=at-game.position2
		if delta.length()<.045: return true
		var distance:=minf(delta.length(),.27)
		var heading:=delta.normalized()
		game.yaw=atan2(-heading.x,-heading.y)
		game._play_tick(Vector2(0,-1),false,distance/3.28)
	require(false,"Collision blocked centre route to "+str(at))
	return false

func _capture(name:String)->void:
	if capture_path.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	require(root.get_texture().get_image().save_png(capture_path+"/"+name)==OK, "Actual render: "+name)

func _run()->void:
	if FileAccess.file_exists(Game.SAVE_PATH):
		push_error("Isolated, empty save directory required.")
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture_path=arg.trim_prefix("--capture=")
			DirAccess.make_dir_recursive_absolute(capture_path)
	await _new_scene()
	game._begin_afterlight()
	require(game.after_stage==-1 and game.state==Game.State.TITLE,"Before Floor 1000, chapter stays locked")
	# Fixture is equivalent to an existing completed campaign save.
	game.campaign_done=true
	game.saved_stage=Game.C324
	game.c324_at_landing=true
	game.field_secret_revealed=true
	game.field_secret_open=true
	game.field_secret_signal=true
	game._mode(Game.State.END)
	var after_button:Button
	for button:Node in game.core.find_children("*","Button",true,false):
		if button.text.begins_with("AFTERLIGHT"): after_button=button
	require(is_instance_valid(after_button),"Floor 1000 provides real chapter button")
	if not is_instance_valid(after_button): quit(1);return
	after_button.pressed.emit()
	await _loading(Level.IDS[0])
	for i in Level.IDS.size():
		if game.state!=Game.State.PLAY or game.zone!=Level.IDS[i]: quit(1);return
		require(game.world.walkable(game.position2),"Level spawn is collision free")
		require(game.world.afterlight.index==i and game.chapter.text==Level.header(i),"Unique authored set and HUD")
		require(game.survey.title==Level.header(i),"New level is wired to fog-of-war map")
		for box:Label in [game.chapter,game.objective]:
			var font:=box.get_theme_font("font")
			var measured:=font.get_string_size(box.text,HORIZONTAL_ALIGNMENT_LEFT,-1,box.get_theme_font_size("font_size"))
			require(measured.x+25.<game.objective_plate.size.x,"Full text fits its HUD panel")
		game.arrival_fade=0.
		game.dim.color=Color(0,0,0,0)
		await _capture("afterlight-%02d.png"%(i+1))
		_key(KEY_M)
		require(game.state==Game.State.MAP and game.survey.visible,"Map opens from actual key")
		_key(KEY_ESCAPE)
		require(game.state==Game.State.PLAY,"Close map returns to active level")
		_use("after_exit")
		require(game.state==Game.State.PLAY and not game.world.afterlight.open,"Unsolved door cannot be used")
		_use("after_log")
		match i:
			0:
				_use("after_panel",0)
				require(game.after_step==0,"Wrong case stays locked")
				_use("after_panel",1)
			1:
				_use("after_panel",1)
				require(game.after_step==0,"No pressure without intake")
				_use("after_panel",0)
				require(game.after_step==1 and game.after_timer>0.,"Intake starts a countdown")
				game._tick_afterlight(31.)
				require(game.after_step==0 and game.after_timer==0.,"Timeout clears armed state but leaves a retry")
				_use("after_panel",0)
				game._save()
				game.queue_free()
				await process_frame
				await _new_scene()
				require(game.after_stage==Level.IDS[i] and game.after_step==0 and game.after_timer==0.,"Reload safely restarts pressure puzzle")
				game._mode(Game.State.END)
				game._begin_afterlight()
				await _loading(Level.IDS[i])
				_use("after_panel",0)
				_use("after_panel",1)
			2:
				_use("after_panel",1)
				require(game.after_step==0,"Dispenser requires blackout shutter")
				_use("after_panel",0)
				if not game.torch_on: _light()
				require(game.torch_on and game.torch.visible,"Real flashlight control is available")
				_use("after_panel",1)
				require(game.after_step==1,"Glare prevents finding the safe dispenser")
				_light()
				require(not game.torch_on and not game.torch.visible,"Light switches off")
				_use("after_panel",1)
			3:
				_use("after_panel",1)
				_use("after_panel",0)
				require(game.after_step==0,"Wrong order restarts reply")
				_use("after_panel",1)
				_use("after_panel",2)
				_use("after_panel",0)
			4:
				_use("after_panel",2)
				require(game.after_step==0,"Loopback does not send the recording")
				_use("after_panel",0)
		require(game.after_step==Level.READY[i] and game.world.afterlight.open,"Solved panel state opens exit")
		if i==2:
			game._save()
			game.queue_free()
			await process_frame
			await _new_scene()
			require(game.after_step==2,"A solved puzzle survives a real game reload")
			game._mode(Game.State.END)
			game._begin_afterlight()
			await _loading(Level.IDS[i])
			require(game.world.afterlight.open,"The solved door restores open")
		_use("after_exit")
		if i<4:
			require(game.state==Game.State.TRANSIT,"Solved exit triggers narrative transition")
			game._transit(1.42)
			await _loading(Level.IDS[i+1])
		else: require(game.after_complete and game.state==Game.State.AFTER_END,"Distinct Afterlight finish")
	await _capture("afterlight-ending.png")
	for button:Node in game.core.find_children("*","Button",true,false):
		if button.text=="WIKI LEVEL CREDITS": button.pressed.emit();break
	require(game.state==Game.State.AFTER_CREDITS,"In-game credits are accessible")
	require(game.core.find_children("*","Button",true,false).size()==6,"Credits contain all five sources")
	_key(KEY_ESCAPE)
	require(game.state==Game.State.AFTER_END,"Credits return to the new ending")
	game.queue_free()
	await process_frame
	await _new_scene()
	require(game.after_complete and game.campaign_done and game.field_secret_signal,"Chapter finish, original ending, and hidden ending survive together")
	game._continue()
	require(game.state==Game.State.END,"Original ending still opens from Continue")
	game._start_secret_ending()
	require(game.state==Game.State.SECRET_END,"Hidden ending still accessible")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	require(game.state==Game.State.END,"Hidden ending returns to original ending")
	game._begin_afterlight()
	await _loading(Level.IDS[0])
	require(not game.after_complete and game.campaign_done and game.field_secret_signal,"Replay only resets Afterlight")
	print("AFTERLIGHT_TEST: %d checks, %d failures."%[checks,failures])
	quit(0 if failures==0 else 1)
