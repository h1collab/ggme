extends SceneTree

const Game=preload("res://backrooms/game.gd")
const Scene=preload("res://backrooms/main.tscn")
const Pad=preload("res://backrooms/switch_profile.gd")
var failures:=0
var checks:=0
var game:Game

func _initialize()->void:
	call_deferred("_run")

func require(satisfied:bool,message:String)->void:
	checks+=1
	if not satisfied:
		failures+=1
		push_error(message)

func button(which:JoyButton,device:int=0)->void:
	var event:=InputEventJoypadButton.new()
	event.device=device
	event.button_index=which
	event.pressed=true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event=event.duplicate()
	event.pressed=false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func axis(which:JoyAxis,value:float)->void:
	var event:=InputEventJoypadMotion.new()
	event.device=0
	event.axis=which
	event.axis_value=value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _run()->void:
	if FileAccess.file_exists(Game.SAVE_PATH) or not Pad.enabled():
		push_error("Fresh XDG_DATA_HOME and --switch-preview are required.")
		quit(2)
		return
	root.size=Vector2i(1920,1080) if "--preview-1080" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	game=Scene.instantiate() as Game
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	require(game.switch_mode and not game.display_touch,"Preview is pad-first")
	require(Engine.max_fps==30 and is_equal_approx(Pad.scale_for(Vector2(1280,720)),1.),"720p profile and 30-fps cap")
	require(is_equal_approx(Pad.scale_for(Vector2(1920,1080)),2./3.),"1080p output keeps an approximately 720p 3D budget")
	require(Pad.deadzone(Vector2(.06,.09)).is_zero_approx(),"Stick drift ignored")
	require(is_equal_approx(Pad.deadzone(Vector2(1,1)).length(),1.),"Full diagonal normalized")
	require(game.state==Game.State.STUDIO,"Starts on studio card")
	button(Pad.CONFIRM)
	require(game.studio_skipped,"Nintendo A skips studio")
	game.studio.dismiss()
	game._title()
	await process_frame
	require(root.gui_get_focus_owner()==game.title_front.primary,"Start screen has initial focus")
	button(JOY_BUTTON_DPAD_DOWN)
	require(root.gui_get_focus_owner()==game.title_front.actions["new"],"D-pad moves focus")
	button(JOY_BUTTON_DPAD_DOWN)
	require(root.gui_get_focus_owner()==game.title_front.actions["achievements"],"D-pad reaches achievements")
	button(Pad.CONFIRM)
	require(game.state==Game.State.ACHIEVEMENTS,"Nintendo A opens offline achievement list")
	button(Pad.BACK)
	require(game.state==Game.State.TITLE,"Nintendo B returns to title")
	button(Pad.CONFIRM)
	require(game.state in [Game.State.INTRO,Game.State.LOADING],"Start game without mouse")
	game._enter(0)
	require(game.state==Game.State.PLAY,"Original Level 0 starts")
	var prev_yaw:=game.yaw
	axis(Pad.LOOK_X,.8)
	game._physics_process(1./60.)
	require(absf(wrapf(game.yaw-prev_yaw,-PI,PI))>.01,"Right stick turns camera")
	axis(Pad.LOOK_X,0.)
	var prev_position:=game.position2
	axis(Pad.MOVE_Y,-.75)
	for i in 12: game._physics_process(1./60.)
	require(game.position2.distance_to(prev_position)>.05,"Left stick walks through actual level")
	axis(Pad.MOVE_Y,0.)
	var lamp:=game.torch_on
	button(Pad.LIGHT)
	require(game.torch_on!=lamp,"Nintendo Y toggles flashlight")
	button(Pad.MAP,1)
	require(game.state==Game.State.PLAY,"Second player cannot control the active game")
	button(Pad.MAP)
	require(game.state==Game.State.MAP and game.survey.visible,"Nintendo X opens real survey map")
	var old_pan:=game.survey._goal_pan
	axis(Pad.MOVE_X,.9)
	for i in 12: game._physics_process(1./60.)
	axis(Pad.MOVE_X,0.)
	require(not old_pan.is_equal_approx(game.survey._goal_pan),"Left stick pans survey")
	var zoom:=game.survey._goal_zoom
	button(JOY_BUTTON_RIGHT_SHOULDER)
	require(game.survey._goal_zoom>zoom,"R zooms survey")
	button(Pad.SPRINT)
	require(is_equal_approx(game.survey._goal_zoom,zoom),"L zooms out")
	button(JOY_BUTTON_RIGHT_STICK)
	require(is_equal_approx(game.survey._goal_zoom,1.),"Right stick click recenters map")
	button(Pad.BACK)
	require(game.state==Game.State.PLAY,"Nintendo B closes map")
	button(Pad.PAUSE)
	require(game.state==Game.State.PAUSE,"Plus pauses")
	await process_frame
	var paused_focus:=root.gui_get_focus_owner() as Button
	require(paused_focus!=null and paused_focus.text=="RESUME","Pause defaults to Resume")
	button(JOY_BUTTON_DPAD_DOWN)
	button(Pad.CONFIRM)
	require(game.state==Game.State.ARCHIVE,"Opens archive from pause with pad")
	button(Pad.BACK)
	require(game.state==Game.State.PAUSE,"Back returns to pause")
	button(Pad.CONFIRM)
	require(game.state==Game.State.PLAY,"Nintendo A resumes")
	var record:Dictionary={}
	for i:Dictionary in game.world.items:
		if i.kind=="recorder": record=i; break
	if record.is_empty():
		for i:Dictionary in game.world.items:
			if i.kind not in ["exit","door"]: record=i; break
	require(not record.is_empty(),"Level 0 contains an interactable item")
	if not record.is_empty():
		var at:Vector2=record.at
		var reached:=false
		for heading in range(8):
			var stand:=at+Vector2.UP.rotated(TAU*heading/8.)*.85
			if not game.world.walkable(stand): continue
			game.position2=stand
			var toward:=at-stand
			game.yaw=atan2(-toward.x,-toward.y)
			game._refresh()
			if game.prompt_ready and game._near().get("kind","")==record.kind: reached=true; break
		require(reached,"Gets to a real interaction prompt")
		if reached:
			button(Pad.CONFIRM)
			require(game.state!=Game.State.PLAY or game.collected.has(true),"Nintendo A triggers real interaction")
	game._mode(Game.State.PLAY)
	game._switch_pad_changed(0,false)
	require(game.switch_pad==-1 and game.state==Game.State.PAUSE,"Disconnect pauses gameplay")
	button(Pad.CONFIRM,2)
	require(game.switch_pad==2 and game.state==Game.State.PLAY,"Replacement pad can resume")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	require(game.app_suspended and game.state==Game.State.PAUSE,"Suspend safely pauses gameplay")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	require(not game.app_suspended and game.state==Game.State.PAUSE,"Resume does not resume player control automatically")
	print("SWITCH_PREVIEW: %d checks; %d failures"%[checks,failures])
	quit(1 if failures>0 else 0)
