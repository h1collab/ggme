extends SceneTree

const Depths = preload("res://backrooms/liminal.gd")
const Blackout = preload("res://backrooms/blackout0.gd")
const Scene = preload("res://backrooms/main.tscn")
const Game = preload("res://backrooms/game.gd")
const World = preload("res://backrooms/world.gd")
var game: Game
var failures:=0
var checks:=0

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> void:
	checks+=1
	if not value:
		failures+=1
		push_error(message)

func run() -> void:
	await verify_brand_skip()
	await verify_android_title()
	await verify_interrupted_recording()
	await verify_interrupted_transfer()
	game=Scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false);game.set_process(false)
	await process_frame
	check(game.state==Game.State.STUDIO and game.studio.visible and game.world==null,"Real application startup shows the studio ident before creating the 3D world")
	check(game.studio.CREDIT=="Made By Zorix Game Team" and game.studio.targets.size()>730,"The supplied logo is assembled from a dense particle mask")
	game._studio_tick(2.68)
	check(game.studio.logo.modulate.a>.99 and not game.title_front.visible and game.world==null,"Completed logo is held before handing off")
	game._studio_tick(3.75)
	check(game.state==Game.State.STUDIO and game.world.is_title_set and game.studio.modulate.a<1.,"The ident fades into the live title scene")
	game._studio_tick(4.5)
	check(game.state==Game.State.TITLE and not game.studio.visible,"Boot finishes on the title exactly once")
	check(game.title_front.visible and not game.archive_ui.visible,"Title has the field-recording layout")
	check(game.world.is_title_set and game.world.zero_event==null,"Title uses a compact live 3D set, not the whole campaign map")
	game.age=0.
	game._title_camera()
	var home_camera:=game.cam.global_transform
	game.age=4.
	game._title_camera()
	check(home_camera.origin.distance_to(game.cam.position)>.5,"Live lobby camera has clearly visible parallax")
	game.reduced=true
	game._title_camera()
	check(home_camera.is_equal_approx(game.cam.global_transform),"Reduced motion holds the exact still camera shot")
	game.reduced=false
	check(game.display_touch,"Landscape touch mode did not activate")
	check(not game.hints.visible,"Menu has no gameplay hints")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--layout="): game.layout_seed=int(arg.trim_prefix("--layout="))-1
	# Layout refresh itself must be deterministic and keep old puzzles in-place.
	var layouts: Array=[[World.MAP_ZERO,World.Layout.LOBBY],[World.MAP_ONE,World.Layout.GARAGE],[Depths.PLAN,World.Layout.POOLS]]
	for spec in layouts:
		var last:Array=spec[0]
		for variant in range(1,43):
			var current:=World.Layout.grid(spec[0],spec[1],variant)
			check(current!=last and current==World.Layout.grid(spec[0],spec[1],variant),"Successive runs change layout while Continue is stable")
			last=current
	var front:=game.title_front
	var menu_entry:=front.primary
	check(menu_entry.visible and menu_entry.text=="START RECORDING" and front.actions["new"].text=="PLAY LEVEL 94","Fresh title prioritizes starting and keeps shortcut available")
	check(front.primary.get_global_rect().size.y>=44. and front.primary.get_global_rect().position.y>=0.,"Primary title target has mobile-readable sizing")
	front.actions["settings"].pressed.emit()
	check(front.page==front.OPTIONS and front.visible and front.actions.has("camera"),"Title opens audio and motion options")
	front.actions["audio"].pressed.emit()
	check(not game.selected_music and game.sound.quiet,"Sound setting applies immediately")
	front.actions["audio"].pressed.emit()
	front.actions["camera"].pressed.emit()
	check(game.reduced,"Reduced motion can be enabled before entering")
	front.actions["camera"].pressed.emit()
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(front.page==front.NORMAL and not game.reduced and game.selected_music,"Android Back returns from settings")
	front.primary.pressed.emit()
	check(game.loading.serial=="PROLOGUE" and game.loading.sector=="THE TERMINAL" and game.loading.IMAGES.has(game.loading.image_id),"Loading screen announces the destination and displays one archive still")
	await verify_loading()
	check(game.state==Game.State.INTRO,"Menu loading delivers its requested prologue")

	var prologue:WeakRef=weakref(game.world)
	check(game.world.terminal!=null and game.world.terminal.windows.size()==4,"Portal wakes up inside the desktop-style CRT room")
	var crt:=game.world.terminal.get_node("CurvedCRTGlass") as MeshInstance3D
	check(crt!=null and crt.mesh.get_aabb().size.z>.06 and crt.mesh.get_aabb().size.y>.9,"The portal screen is a physically curved mesh, not a flat quad")
	game._intro(1.1)
	var first_camera:Vector3=game.cam.position
	game._intro(2.1)
	check(game.cam.position.z<first_camera.z and not game.hints.action.visible and game.state==Game.State.INTRO,"The cinematic frames the terminal without an action prompt")
	for obj in game.world.terminal.get_children():
		check(not (obj is Label3D and absf(obj.position.x)<.89 and obj.position.y>1.10 and obj.position.y<2.24),"No text node overlays the CRT glass")
	var ignored_touch:=InputEventScreenTouch.new()
	ignored_touch.pressed=true
	ignored_touch.position=game.get_viewport().get_visible_rect().get_center()
	var previous_clock:=game.state_time
	game._input(ignored_touch)
	check(game.state_time==previous_clock and not game.intro_tone_played,"Tapping the CRT does not control the cutscene")
	game._intro(3.55)
	check(game.intro_tone_played and not game.hints.action.visible and float(game.world.terminal.monitor.get_shader_parameter("progress"))>.82 and game.cam.position.z<0.,"The CRT feed and camera automatically advance on the cinematic timeline")
	game._intro(2.1)
	check(game.subtitle_card.visible and not game.subtitle.visible and game.speaker_tag.text=="NORA'S RECORDING" and game.subtitle_line.text=="The signal is coming through on its own.","Story card separates the unchanged speaker and caption")
	check(not game.hints.action_hit(game.subtitle_card.get_global_rect().get_center()),"Story subtitles do not intercept gameplay input")
	game._intro(4.10)
	check(game.world==null and game.dim.color.a==1.,"Real world is retired during an opaque cut")
	game._intro(4.10)
	check(game.world==null,"No overlapping rebuild in the outgoing frame")
	var disk:=ConfigFile.new()
	check(disk.load(Game.SAVE_PATH)==OK and disk.get_value("game","stage")==0,"Cold launch can resume Level 0 if the OS closes the app during the black cut")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	for frame in 4:
		await process_frame
		game._intro(4.60)
	check(game.world==null and game.app_suspended,"Backgrounding during the cut cannot begin graphics uploads")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(prologue.get_ref()==null and game.intro_arms.is_empty(),"The service set and first-person materials are freed before the lobby loads")
	for j in 18:
		await process_frame
		game._intro(4.61)
		if game.intro_switched: break
	game._intro(5.15)
	check(game.intro_switched and game.zone==0 and game.cam.position.y>1.45,"The character arrives upright after Level 0 is prepared behind the cut")
	var lobby_id:=game.world.get_instance_id()
	game._intro(8.40)
	check(game.world.get_instance_id()==lobby_id,"Finishing the intro does not assemble the lobby twice")
	check(game.state==Game.State.PLAY and game.zone==0 and game.intro_arms.is_empty(),"Gameplay follows opening")
	check(game.survey_last==game.world.spawn and game.sound.hits[0]!=null,"Visibility and step sound are warm before control first returns")
	verify_lobby_collision_index(game.world)
	var before_move:=game.position2
	var before_note:=game.subtitle.text
	game._finish_intro()
	check(game.state==Game.State.PLAY and game.subtitle.text==before_note,"Duplicate finish callback cannot reset live controls or HUD")
	game._play_tick(Vector2(0.,-1.),false,.016)
	check(game.position2.distance_to(before_move)>.01 and game.state==Game.State.PLAY,"First movement advances immediately after the original cutscene")
	check(game.saved_stage==0,"Level 0 saved")
	check(not ProjectSettings.get_setting("application/config/quit_on_go_back",true),"Android Back never exits directly")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.state==Game.State.PAUSE,"Android Back pauses the actual game")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.state==Game.State.PLAY,"Android Back resumes from the pause menu")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(game.state==Game.State.PAUSE and game.app_suspended,"Backgrounding Android pauses without leaking touch state")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game._mode(Game.State.PLAY)

	check(game.world.materials[0].get_shader_parameter("surface")==0 and game.world.materials[1].get_shader_parameter("surface")==1,"Lobby uses separate wallpaper and carpet materials")
	if "--lobby-compatible" in OS.get_cmdline_user_args():
		var wall:ShaderMaterial=game.world.materials[0]
		game.torch_on=true
		game._camera(0.)
		check(game.world.compat_lobby and wall.shader==World.COMPAT and game.torch.visible and not game.torch.shadow_enabled,"Android keeps the flashlight without the expensive shadow pass")
		game.torch_on=false
		game._camera(0.)
		var carpet:Texture2D=game.world.materials[1].get_shader_parameter("carpet_data")
		check(carpet==World.CARPET and carpet.get_size()==Vector2(512,512) and carpet.get_image().has_mipmaps(),"Android uses the shared small, mipmapped carpet texture")
		check(game.world.materials[1].get_shader_parameter("carpet_edges")==game.world.lobby_contact_map,"New carpet retains the staged contact map after the intro")
	var paper:=game.world.materials[0].get_shader_parameter("room_finish") as Texture2D
	var panel:=game.world.materials[2].get_shader_parameter("room_finish") as Texture2D
	check(paper==World.WALLPAPER and paper.get_width()==768 and paper.get_image().has_mipmaps(),"Dedicated wall film is loaded with distance filtering")
	check(panel==World.CEILING_TILE and panel.get_width()==512 and panel.get_image().has_mipmaps(),"Acoustic panel detail is loaded with distance filtering")
	var lamp_layout:=game.world.lobby_lightmap.get_image()
	check(lamp_layout.get_size()==Vector2i(15,11) and game.world.materials[0].get_shader_parameter("lobby_fixtures")==game.world.lobby_lightmap,"Lobby surfaces are wired to the actual light layout")
	for z in game.world.map.size():
		for x in game.world.map[z].length():
			var entry:=lamp_layout.get_pixel(x,z)
			var open_cell:bool=game.world.map[z][x]!="#"
			check((entry.a>.5)==open_cell and (entry.r>.1)==(open_cell and (x+z*2)%7!=1),"Lamp map fits the rooms and real fixture positions")
			if open_cell: check(roundi(entry.b*4.)==World.Blackout.band(Vector2(x,z)*6.),"Light spill and fixture share the existing breaker band")
	check(game.world.materials[9].get_shader_parameter("surface")==6 and game.world.zero_lamps.size()>15,"Lobby tubes use the scene's blackout-aware lamp material")
	var hints:=game.hints
	check(hints.visible and hints.mode==2 and hints.corner.visible and not hints.action.visible,"Gameplay is clean until an object is usable")
	await process_frame
	var map_target:=hints.map_key.get_global_transform_with_canvas()*hints._target(hints.map_key)
	var pause_target:=hints.corner.get_global_transform_with_canvas()*hints._target(hints.corner)
	check(not map_target.intersects(pause_target) and map_target.size.y>=50. and pause_target.size.y>=50.,"Map and Pause have large separate visible hit plates")
	check(not hints.corner_hit(Vector2(120.,300.)) and not hints.map_hit(Vector2(120.,300.)),"Touch plates do not capture the movement area")
	var map_cap:=hints.map_key.get_child(0) as Control
	var map_touch:=InputEventScreenTouch.new()
	map_touch.index=19
	map_touch.pressed=true
	map_touch.position=map_cap.get_global_rect().get_center()
	game._input(map_touch)
	check(game.state==Game.State.MAP and game.survey.visible and game.movement_id==-1 and game.look_id==-1,"Map button consumes touch rather than looking")
	check(game.survey.seen.size()>0 and game.survey.seen.size()<game.survey.dimensions.x*game.survey.dimensions.y,"Map starts gray outside the first region")
	var survey:=game.survey
	var survey_paper:=survey.get_child(0) as ColorRect
	check(survey_paper!=null and survey_paper.size.is_equal_approx(survey.size),"Survey paper covers the complete landscape viewport")
	check(survey._tiles.size()==survey.seen.size() and not survey._tiles.is_empty(),"Only discovered tiles have geometry and terrain cached")
	var snapshot:=survey._tiles.duplicate(true)
	var start_pan:=survey._pan
	var start_zoom:=survey._zoom
	var direct_touch:=InputEventScreenTouch.new()
	direct_touch.index=31;direct_touch.pressed=true
	direct_touch.position=survey.get_global_transform_with_canvas()*survey._focus()
	game._input(direct_touch)
	var swipe:=InputEventScreenDrag.new()
	swipe.index=31;swipe.position=direct_touch.position+Vector2(90,35)
	game._input(swipe)
	check(survey._goal_pan.distance_to(start_pan)>20. and (survey.reduced_motion or survey._pan==start_pan),"Touch drag moves the goal without snapping")
	survey._process(.05)
	check(survey._pan.distance_to(start_pan)>1. and survey._tiles==snapshot,"Map animates by transforming cached terrain")
	var pinch:=InputEventScreenTouch.new()
	pinch.index=32;pinch.pressed=true;pinch.position=swipe.position+Vector2(110,0)
	game._input(pinch)
	var spread:=InputEventScreenDrag.new()
	spread.index=32;spread.position=pinch.position+Vector2(75,0)
	var pinned:Vector2=(survey._local(swipe.position)-survey._focus()-survey._goal_pan)/survey._goal_zoom
	game._input(spread)
	var pinned_after:Vector2=(survey._local(swipe.position)-survey._focus()-survey._goal_pan)/survey._goal_zoom
	check(survey._goal_zoom>start_zoom and pinned.distance_to(pinned_after)<.1,"Two-finger zoom preserves the world point under the stationary finger")
	direct_touch.pressed=false;direct_touch.canceled=true;game._input(direct_touch)
	pinch.pressed=false;game._input(pinch)
	check(survey._touches.is_empty() and survey._velocity==Vector2.ZERO,"Cancelled gestures do not leave a stuck drag")
	var plus:=InputEventScreenTouch.new()
	plus.index=33;plus.pressed=true
	plus.position=survey.get_global_transform_with_canvas()*Vector2(survey._zoom_bar().end.x-20.,survey._zoom_bar().get_center().y)
	var before_plus:float=survey._goal_zoom
	game._input(plus)
	check(survey._goal_zoom>before_plus,"Zoom plus is reachable by touch")
	plus.pressed=false;game._input(plus)
	var home:=InputEventScreenTouch.new()
	home.index=34;home.pressed=true;home.position=survey.get_global_transform_with_canvas()*survey.center_zone.get_center()
	game._input(home)
	check(survey._goal_pan==Vector2.ZERO and survey._goal_zoom==1.,"Recenter restores position and default zoom")
	for frame in 50: survey._process(.016)
	check(not survey.is_processing() and survey._tiles==snapshot,"Idle map settles and stops processing without recomputing fog")
	check(game.movement_id==-1 and game.look_id==-1,"Survey gestures never leak into aim or movement")
	var original_seed:=game.layout_seed
	var original_fog:Dictionary=game.survey.seen.duplicate()
	var original_map:Array=game.world.map.duplicate()
	var chosen_cell:=game.survey._tile(Vector2(6,12))
	var chosen_id:=chosen_cell.x+chosen_cell.y*game.survey.dimensions.x
	check(not original_fog.has(chosen_id),"Unvisited nearby corridor starts covered")
	map_touch.position=game.survey.get_global_transform_with_canvas()*game.survey.close_zone.get_center()
	game._input(map_touch)
	check(game.state==Game.State.PLAY and not game.survey.visible,"Touch Close resumes the game")
	var m_key:=InputEventKey.new();m_key.physical_keycode=KEY_M;m_key.pressed=true
	game._input(m_key)
	check(game.state==Game.State.MAP,"Desktop M opens the same survey")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.state==Game.State.PLAY,"Android Back closes map before pausing")
	game._load_save()
	check(game.layout_seed==original_seed and game.explored[0]==original_fog,"Continue restores seed and discovered cells")
	check(game.world.map==original_map and original_seed>0,"Fresh recording has a stable non-legacy layout")
	walk(Vector2(6.,12.),false)
	check(game.explored[0].has(chosen_id) and game.explored[0].size()>original_fog.size(),"Walking uncovers the corridor while retaining earlier discoveries")
	game._build(0,false,true)
	var keycap:=hints.corner.get_child(0) as Control
	check(keycap.get_child(0).text=="ESC","Pause is a keyboard-style prompt")
	var touch:=InputEventScreenTouch.new()
	touch.index=23;touch.pressed=true;touch.position=keycap.get_global_rect().get_center()
	game._input(touch)
	check(game.state==Game.State.PAUSE and not hints.visible,"Touch Escape opens the actual pause menu")
	game._mode(Game.State.PLAY)
	touch.index=24;touch.position=Vector2(100,315);game._input(touch)
	var jitter:=InputEventScreenDrag.new()
	jitter.index=24;jitter.position=touch.position+Vector2(2,1);game._input(jitter)
	check(game.movement_id==24 and game.movement==Vector2.ZERO,"Invisible touch movement has a dead zone")
	jitter.position=touch.position+Vector2(0,-71);game._input(jitter)
	game._pace_touch(.08)
	check(not game.sprint_touch,"Brief full deflection does not sprint")
	game._pace_touch(.10)
	check(game.sprint_touch,"Holding full movement engages touch sprint")
	touch.canceled=true;touch.pressed=false;game._input(touch)
	check(game.movement_id==-1 and game.movement==Vector2.ZERO and not game.sprint_touch,"Cancelled touch cannot leave movement or sprint stuck")

	var m:=InputEventScreenTouch.new();m.index=2;m.pressed=true;m.position=Vector2(100,270);game._input(m)
	var s:=InputEventScreenTouch.new();s.index=4;s.pressed=true;s.position=Vector2(700,200);game._input(s)
	var d:=InputEventScreenDrag.new();d.index=2;d.position=Vector2(100,208);game._input(d)
	var old_yaw:=game.yaw
	d=InputEventScreenDrag.new();d.index=4;d.position=Vector2(745,215);d.relative=Vector2(45,15);game._input(d)
	check(game.movement.y<-.6 and game.yaw!=old_yaw,"Two-finger move and look should be independent")
	m.pressed=false;game._input(m)
	check(game.movement==Vector2.ZERO and game.look_id==4,"Release of move finger must not clear look")
	s.pressed=false;game._input(s)
	check(not game.world.zero_event.triggered and not game.torch_on,"Start with lights on and flashlight put away")
	walk(Vector2(6,18),false)
	check(not game.world.zero_event.triggered,"Blackout does not start on first entering Level 0")
	var baseline_ambient:float=game.world.breaker_env.ambient_light_energy
	walk(Vector2(12.6,18),false)
	var event:=game.world.zero_event
	check(event.triggered and event.waves>0 and event.waves<5,"Stepping into the east corridor starts separate lamp groups")
	for i in 120: game._play_tick(Vector2.ZERO,false,1./60.)
	check(event.waves==5 and event.face.visible and event.intensity>.65 and event.burn==0.,"Five groups go dark before the smiler appears")
	check(game.world.breaker_env.ambient_light_energy<.035,"Level 0 loses its ambient and baked lighting")
	check(float(game.world.materials[9].get_shader_parameter("breaker_clock"))>=2.24,"New tube faces follow the original blackout timing")
	walk(Vector2(19.0,18),false)
	var view:=game.get_viewport().get_visible_rect().size
	var one:=InputEventScreenTouch.new();one.index=8;one.pressed=true;one.position=view*Vector2(.71,.65)
	var two:=InputEventScreenTouch.new();two.index=9;two.pressed=true;two.position=view*Vector2(.76,.67)
	game._input(one);game._input(two)
	one.pressed=false;game._input(one)
	two.pressed=false;game._input(two)
	game.yaw=PI*.5
	for i in 45: game._play_tick(Vector2.ZERO,false,1./60.)
	check(game.torch_on and game.torch.visible and event.burn==0.,"Handheld light on but pointed away does not disperse the face")
	game.yaw=-PI*.5
	for i in 75: game._play_tick(Vector2.ZERO,false,1./60.)
	check(event.intensity>.30 and event.intensity<.9 and not event.dismissed,"On-target light fades the smiler gradually")
	var frozen:=event.burn
	game.yaw=PI*.5
	for i in 27: game._play_tick(Vector2.ZERO,false,1./60.)
	check(is_equal_approx(frozen,event.burn),"Turning away pauses progress")
	game.yaw=-PI*.5
	for i in 205: game._play_tick(Vector2.ZERO,false,1./60.)
	check(event.dismissed and not event.face.visible and game.zero_cleared,"Sustained beam removes the smiler")
	check(baseline_ambient>.10 and is_equal_approx(game.world.breaker_env.ambient_light_energy,baseline_ambient) and game.world.zero_lamps.all(func(record):return record.node.visible),"Ambient and ceiling circuits restore to their pre-encounter state")
	game._title()
	check(game.title_front.primary.text=="CONTINUE" and game.title_front.actions.has("new"),"Existing recording gets Continue on the new title")
	var checkpoint:=game.saved_stage
	game.title_front.actions["new"].pressed.emit()
	check(game.title_front.page==game.title_front.CONFIRM and game.saved_stage==checkpoint,"Opening new recording confirmation does not change current checkpoint")
	game.title_front.actions["back"].pressed.emit()
	check(game.title_front.page==game.title_front.NORMAL and game.saved_stage==checkpoint,"Cancel keeps recording")
	game._load_save()
	game._continue()
	check(game.world.zero_event.dismissed and not game.world.zero_event.triggered and game.zero_cleared,"Resuming saved Level 0 does not replay the encounter")
	for item in game.world.items:
		check(not game.world.route(game.world.cell(game.world.spawn),game.world.cell(item.at)).is_empty(),"Level 0 route to "+str(item.at))
	var finish: Dictionary={}
	for item in game.world.items:
		if item.kind=="exit": finish=item
	approach(finish)
	press_use()
	check(game.state==Game.State.PLAY and game.note_timer>0.,"Exit must stay locked before three tapes")
	for i in 3:
		for item in game.world.items:
			if item.kind=="task" and item.i==i:
				approach(item)
				press_use()
				check(game.state==Game.State.READING and game.collected[i],"Playback and progress for tape "+str(i+1))
				var recorder:Node3D=item.get("recorder")
				check(is_instance_valid(recorder) and recorder.reels.size()==2 and recorder.moving,"Original interaction activates both modeled cassette spindles")
				var reel_angle:float=recorder.reels[0].rotation.y
				recorder._process(.25)
				check(not is_equal_approx(reel_angle,recorder.reels[0].rotation.y),"Playing cassette advances actual 3D reel motion")
				if game.state==Game.State.READING: game._mode(Game.State.PLAY)
	check(game.unlocked==7,"All three Nora recordings were archived")
	game._archive(Game.State.PLAY,3)
	check(game.state==Game.State.ARCHIVE and game.archive_page==3 and game._archive_count()==3,"Unfound archive entry remains locked")
	game._mode(Game.State.PLAY)
	approach(finish)
	press_use()
	check(game.state==Game.State.TRANSIT and game.next_stage==1,"Level 0 must open into Level !")
	game._transit(.84)
	check(game.cam.position.y<1.66 and game.transfer_bands[1].visible,"First-person signal drops as the exit opens")
	game._transit(1.5)
	await verify_loading()
	check(game.zone==1 and game.state==Game.State.CHASE_INTRO and game.saved_stage==0,"Opening the exit shows the chase intro before writing a checkpoint")
	check(game.world.hunter.name=="HallSmilerPursuer" and game.world.hall_smiler.get_parent()==game.world.hunter and game.world.pieces.is_empty(),"The entrance uses the Smiler alone instead of a humanoid pursuer")
	check(not game.transfer_bands[1].visible and game.sound.last_mode==2,"The transfer tear disappears and the chase music waits")
	var height_before:=game.cam.position.y
	game._chase_intro_tick(.97)
	check(game.cam.position.y+1.<height_before and (game.chase_cues&1)!=0,"First-person fall reaches the hallway floor with an impact cue")
	game._chase_intro_tick(2.34)
	check(cos(game.cam.rotation.y)>.95 and game.sound.last_mode==9 and (game.chase_cues&2)!=0,"Player looks behind before the chase score enters")
	game._chase_intro_tick(3.02)
	check("Run!" in game.subtitle.text and game.grace>=2.4 and game.enemy==Vector2(0.,-5.),"Nora warns the player without starting the chase clock")
	game._chase_intro_tick(4.27)
	check(game.zone==1 and game.state==Game.State.PLAY and game.saved_stage==1 and cos(game.yaw)<-.95 and game.grace>=2.4,"The shot hands control back facing forward at the proper checkpoint")
	game._start_chase_intro()
	var original_reduced:=game.reduced
	game.reduced=true
	game._chase_intro_tick(2.4)
	check(is_equal_approx(game.cam.position.y,1.68) and is_zero_approx(game.cam.rotation.z),"Reduced motion uses stable cameras")
	game._film_action()
	check(game.state==Game.State.PLAY and game.sound.last_mode==9,"Skipping the scene starts the chase cleanly")
	game.reduced=original_reduced
	game.world.pulse_hall(0.,false)
	var red_before:float=game.world.red_lamps[0].light_energy
	game.world.pulse_hall(.39,false)
	check(not is_equal_approx(game.world.red_lamps[0].light_energy,red_before) and game.world.red_lamps[0].light_energy>0.,"Slow emergency light pulse never switches fully off")
	check(game.world.materials[18].get_shader_parameter("hall_clock")>.3,"The tube, local light and floor use synchronized pulse timing")
	game.world.pulse_hall(.8,true)
	check(game.world.materials[18].get_shader_parameter("hall_clock")<0. and is_equal_approx(game.world.red_lamps[0].light_energy,game.world.red_base[0]),"Reduced motion keeps the lights steady")
	check(game.world.materials[16].get_shader_parameter("surface")==7 and game.world.materials[17].get_shader_parameter("surface")==8,"Emergency corridor uses distinct brushed metal and glass materials")
	check(game.world.materials[18].get_shader_parameter("surface")==9,"Emergency lamp lenses have the red emissive finish")
	if "--require-photo94" in OS.get_cmdline_user_args(): verify_wall_photo(game.world.materials[3],"emergency corridor")
	var doors:=0
	for child in game.world.get_children():
		if child is MultiMeshInstance3D and child.multimesh.mesh.material==game.world.materials[16]: doors+=child.multimesh.instance_count
	check(doors>120,"Door frames, cart rails and conduits have actual batched geometry")
	var smile:=game.world.hall_smiler
	check(smile!=null and smile.mesh is QuadMesh and smile.visible,"Level ! uses an independent 3D face plane parented to the chaser")
	var face:=game.world.hall_smiler_material.get_shader_parameter("face") as Texture2D
	check(face!=null and face.get_size()==Vector2(1280.,1018.),"Level ! uses the supplied Smiler photograph as the source texture")
	if "--require-photo94" in OS.get_cmdline_user_args():
		var floor_map:=game.world.materials[4].get_shader_parameter("wall_scan") as Texture2D
		check(floor_map!=null and floor_map.get_size()==Vector2(1024.,1024.) and floor_map.get_image().has_mipmaps(),"Hall floor has the shipped terrazzo photo and mipmaps")
	var trims:=0
	var carts:=0
	for child in game.world.get_children():
		if child is MultiMeshInstance3D and child.multimesh.mesh.material==game.world.materials[20]:
			trims+=child.multimesh.instance_count
		elif child is MeshInstance3D and child.mesh is CylinderMesh:
			carts+=1
	check(trims>110 and carts==World.COURSE.size()*4,"Clinical ceiling rails, door trim and all 32 cart wheels are modeled")
	for cart in game.world.hall_course:
		check(not game.world.walkable(cart),"Medical cart must block movement")
		check(game.world.walkable(Vector2(-signf(cart.x)*1.40,cart.y)),"Medical cart needs running gap")
	for tick in 350:
		if game.deaths>0: break
		game.grace=maxf(0,game.grace-1./60.)
		game._play_tick(Vector2.ZERO,false,1./60.)
	check(game.deaths==1 and game.zone==1 and game.position2==game.world.spawn,"Getting caught restarts the chase")
	for cart in game.world.hall_course:
		var x: float=-signf(cart.x)*1.44
		walk(Vector2(x,cart.y-3.40),true)
		walk(Vector2(x,cart.y+1.81),true)
	walk(Vector2(0,125.1),true)
	check(game.deaths==1 and game.state==Game.State.TRANSIT and game.next_stage==2,"Full chase can be completed without shortcuts")
	check(game.dialogue_flag==2,"Both red hallway announcements play before the steel door")
	game._transit(1.5)
	await verify_loading()
	check(game.state==Game.State.PLAY and game.zone==2 and game.saved_stage==2,"Level 1 checkpoint")
	check(game.survey.title.begins_with("LEVEL 1") and game._survey_here().is_empty(),"A different level has a separate unopened map")
	check(game.world.hall_smiler==null and game.world.pieces.is_empty() and game.world.hunter==game.world.skinstealer,"Level 1 uses the original patrol AI with a separate skeletal Skinstealer")
	var patrol=game.world.skinstealer
	check(is_instance_valid(patrol.rig) and patrol.rig.get_bone_count()>=30,"Skinstealer has a full weighted bone rig")
	var body=patrol.find_children("*","MeshInstance3D",true,false)
	check(body.size()==1 and body[0].mesh is ArrayMesh and body[0].mesh.get_surface_count()==1 and is_instance_valid(body[0].skin),"Skinstealer body is one skinned mesh and one material")
	var skin_finish:=body[0].get_active_material(0) as StandardMaterial3D
	check(skin_finish.vertex_color_use_as_albedo and skin_finish.normal_enabled and is_instance_valid(skin_finish.normal_texture),"Skinstealer's painted face and pores are active in the actual Godot material")
	check(patrol.locomotion.has_animation(&"Watch") and patrol.locomotion.has_animation(&"Patrol") and patrol.locomotion.has_animation(&"Pursuit"),"Skinstealer has separate skeletal search, patrol and pursuit loops")
	game.world.pose_enemy(game.enemy,0,0,.44)
	check(patrol.active_clip==&"Patrol","Quiet patrol selects walking gait")
	var thigh:int=patrol.rig.find_bone("Thigh.L")
	patrol.locomotion.advance(.36)
	var first_knee:Quaternion=patrol.rig.get_bone_pose_rotation(thigh)
	patrol.locomotion.advance(.29)
	check(first_knee.angle_to(patrol.rig.get_bone_pose_rotation(thigh))>.09,"Walk animation actually rotates the skinned leg bones")
	game.world.pose_enemy(game.enemy,0,0,.89)
	check(patrol.active_clip==&"Pursuit","Alert patrol selects pursuit gait")
	game.world.pose_enemy(game.enemy,0,0,0.)
	game.torch_on=false
	var elevator: Dictionary={}
	var report: Dictionary={}
	for item in game.world.items:
		if item.kind=="exit": elevator=item
		elif item.kind=="report": report=item
		else: check(not game.world.route(game.world.cell(game.world.spawn),game.world.cell(item.at)).is_empty(),"Warehouse route to "+str(item.at))
	for i in 3:
		for item in game.world.items:
			if item.kind=="task" and item.i==i:
				game.grace=120.0
				approach(item)
				press_use()
				check(game.collected[i],"Warehouse power breaker "+str(i+1))
				var active_breakers:=0
				for control in game.world.switches:
					if control.engaged: active_breakers+=1
				check(active_breakers==i+1,"Breaker lever and status-light state match saved gameplay progress")
				if i==0:
					game._retry("test")
					check(game.collected[0],"Captured players keep restored breakers")
	check(game.stored_mask==7,"All three garage circuits are saved")
	game._title()
	game._load_save()
	game._continue()
	check(game.zone==2 and game.collected.count(true)==3,"Continue restores garage progress")
	check(game._archive_count()==3,"Archive survives a level restart and Continue")
	game.grace=120.
	approach(report)
	press_use()
	check(game.state==Game.State.READING and game.unlocked==15,"Optional garage report is archived")
	game._mode(Game.State.PLAY)
	approach(elevator)
	press_use()
	check(game.state==Game.State.TRANSIT and game.next_stage==3,"Powered lift starts the chapter outro")
	game._transit(1.5)
	await verify_loading()
	check(game.state==Game.State.LIFT and game.zone==3 and game.world.lift_floor.text=="01","Lift cutscene renders a cabin and floor counter")
	game._lift_tick(4.8)
	check(game.world.lift_floor.text=="--" and "GROUND" in game.subtitle.text,"Nora warns about the wrong caller")
	game._lift_tick(7.1)
	check(game.world.lift_floor.text=="G","The lift receives the Ground call")
	check(absf(game.world.lift_panels[0].position.x)<.64,"Doors close while the cabin is moving")
	game._lift_tick(10.0)
	check(game.world.lift_floor.text=="94" and absf(game.world.lift_panels[0].position.x)>1.45,"Lift opens at 94 with daylight")
	game._lift_tick(12.0)
	await verify_loading()
	check(game.state==Game.State.PLAY and game.zone==94 and game.saved_stage==94 and game.chapter_one_done,"Elevator flows into playable Level 94")
	check(game.world.field.grass_mat.shader!=null,"Grass uses physical blade geometry and a wind shader")
	check(game.world.field.road_center(-38.)>10. and game.world.field.road_center(-94.)<2.,"Paved road curves right and returns toward the station")
	if "--require-photo94" in OS.get_cmdline_user_args():
		check(game.world.field.photos,"All Level 94 photographic materials are installed")
		check(game.world.field.meadow_material.get_shader_parameter("use_photo"),"Photographic road/meadow and detail normals are active")
		check(game.world.field.geometry_grass.detail_meshes.size()==3,"Three procedural blade meshes")
		check(game.world.field.geometry_grass.coarse_meshes.size()==3,"Distance tiers use lower face-count geometry, not cards")
		var detail: ArrayMesh=game.world.field.geometry_grass.detail_meshes[0]
		var base: ArrayMesh=game.world.field.geometry_grass.coarse_meshes[0]
		check(detail.surface_get_array_index_len(0)>base.surface_get_array_index_len(0),"Near foliage has additional cross sections")
		var n: PackedVector3Array=detail.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		check(n.size()>50 and absf(n[0].dot(n[14]))<.999,"Leaf blades present different side and keel normals")
		check(not game.world.field.grass_mat.shader.code.contains("sampler2D"),"No grass image sampler")
		var day: Texture2D=game.world.field.sky_mat.get_shader_parameter("day_photo")
		check(day!=null and day.get_width()==4096,"Photographic 4K sky panorama is packaged at full width")
	var setting:=game.world.field
	check(setting.scene_env.fog_mode==Environment.FOG_MODE_DEPTH and setting.scene_env.fog_depth_begin>=15.,"Clear foreground and depth-based horizon haze")
	var gravel:=setting.get_node_or_null("ShoulderGravel94") as MeshInstance3D
	check(gravel!=null and gravel.mesh.surface_get_array_len(0)>3000,"The shoulder has a batched scattering of individual stones")
	var castle:=setting.distant_castle
	check(castle.tower_count==4 and castle.count>150 and castle.get_child_count()==2,"A geometric castle replaces the old distant stand-in")
	check(castle.mesh.get_surface_count()<=12 and castle.mesh.get_aabb().size.y>14.,"Castle remains a batched, full 3D skyline silhouette")
	check(not game.world.walkable(Vector2(castle.position.x,castle.position.z)),"Castle is outside the existing level boundary")
	var castle_site:=Vector2(castle.position.x,castle.position.z)
	check(castle_site.distance_to(game.world.field.STATION)>82.,"Castle reads as a distant landmark well behind the broadcast station")
	for edge in [Vector2(-46.,10.),Vector2(46.,10.),Vector2(-46.,-100.),Vector2(46.,-100.)]:
		check(edge.distance_to(castle_site)+26.<game.cam.far,"Level 94 camera range includes the castle silhouette from the playable bounds")
	var castle_foot:=castle.mesh.get_aabb().position.y+castle.position.y
	for offset in [Vector3(-12.5,0,-6.1),Vector3(-12.5,0,6.1),Vector3(12.5,0,-6.1),Vector3(12.5,0,6.1)]:
		var foot:=castle.to_global(offset)
		check(castle_foot<game.world.field.elevation(Vector2(foot.x,foot.z)),"Castle foundation is embedded at each hilltop corner")
	castle.update_dusk(.83)
	check(castle.lamp_materials.size()==3 and castle.lamp_materials[0].emission_energy_multiplier>1.,"A few castle windows light in dusk")
	castle.update_dusk(0.)
	check(castle.lamp_materials[0].emission_energy_multiplier==0.,"Castle lighting returns to daytime state")
	var facades:=game.world.field.facades
	check(facades.size()==7,"All seven Level 94 houses have modeled facade details")
	for index in facades.size():
		var facade:=facades[index]
		check(facade.window_count==(8 if index==0 else 14) and facade.count>=220,"Recessed window assemblies and individual brick geometry are present")
		check(facade.mesh.get_surface_count()<=14 and facade.mesh.get_surface_count()>=8,"Facade details are batched by material rather than separate draw calls per part")
		var glass:=false
		for surface in facade.mesh.get_surface_count():
			var mat:=facade.mesh.surface_get_material(surface) as ShaderMaterial
			if mat!=null and mat.get_shader_parameter("finish")==3: glass=true
		check(glass,"Facade uses angle-dependent glazed material")
	var bedroom:=game.world.field.bedroom
	var house:=Vector2(bedroom.position.x,bedroom.position.z)
	check(bedroom.glass_count==3 and bedroom.quilt.mesh.surface_get_array_len(0)>600,"Bedroom has three real openings and draped cloth geometry")
	check(not game.world.walkable(house+Vector2(0.,2.51)),"Closed door blocks movement")
	check(not game.world.walkable(house+Vector2(2.96,0.)),"Bedroom has solid walls")
	check(not game.world.walkable(house+Vector2(0.,-1.34)),"The 3D bed blocks the player")
	walk(Vector2(0,-17.1),false)
	walk(house+Vector2(0.,4.9),false)
	walk(house+Vector2(0.,3.08),false)
	game.yaw=0.
	game._refresh()
	check(game._near().get("kind","")=="field_house","Door can be selected from the front step")
	press_use()
	check(bedroom.opened and bedroom.swing<.72,"Door starts its hinge animation")
	game.world.field._atmosphere(.65,game.position2,0,0.)
	check(game.world.walkable(house+Vector2(0.,2.51)) and bedroom.door.rotation.y>1.1,"Opened door swings clear of the threshold")
	walk(house+Vector2(0.,.90),false)
	game._process(.1)
	check(game.in_bedroom and game.room_stamp.visible and "1991" in game.room_stamp.text,"VHS timestamp appears only inside")
	check(is_equal_approx(game.world.ground(game.position2),bedroom.position.y+.25),"Player stands on actual interior floor")
	walk(house+Vector2(-1.3,.6),false)
	var tape_goal:=house+Vector2(-1.5,-.22)
	walk(tape_goal,false)
	game.yaw=.72
	game._refresh()
	check(game._near().get("kind","")=="field_bedside","Bedside tape can be selected inside")
	press_use()
	check("NORA'S TAPE" in game.subtitle.text,"Bedside tape gives a new optional line")
	check(bedroom.bedside_recorder.moving,"Bedside playback spins the physical cassette")
	walk(house+Vector2(0.,.9),false)
	walk(house+Vector2(1.72,.16),false)
	game.yaw=-1.
	game._refresh()
	var before_tape:=game.position2
	check(game._near().get("kind","")=="field_future","Second tape is playable at the opposite cabinet")
	check(game.hints.action_caption.text=="PLAY FUTURE TAPE" and game.hints.action.get_child(0).get_child(0).text=="E","Contextual PC keycap names the current action")
	var e_tap:=InputEventScreenTouch.new();e_tap.index=19;e_tap.pressed=true
	e_tap.position=game.hints.action.get_child(0).get_global_rect().get_center()
	game._input(e_tap);e_tap.pressed=false;game._input(e_tap)
	check(game.state==Game.State.FUTURE and game.future_stamp.visible and not game.hints.action.visible and game.hints.mode==4,"Tape takes over camera and controls")
	check(bedroom.future_recorder.reels.size()==2 and bedroom.future_recorder.moving,"Future tape preserves its cutscene and animates physical reels")
	game._future_tick(3.)
	var first_cam:=game.cam.position
	check("03:17:45" in game.future_stamp.text and "MAR. 08 1991" in game.future_stamp.text,"Time appears in large white text for the following day")
	game._future_tick(8.)
	check(game.cam.position.distance_to(first_cam)>1.3 and game.future_chapter==1 and game.future.actor.visible and "Nora" in game.future_caption.text,"Future plays a second shot with a moving protagonist")
	game._future_tick(15.)
	check(game.state==Game.State.PLAY and game.position2==before_tape and game.future==null and not game.future_stamp.visible,"Film finishes at the same player position and clears overlays")
	press_use()
	check(game.hints.mode==4 and game.hints.corner_caption.text=="STOP PLAYBACK","Tape uses the Escape keycap")
	var stop_touch:=InputEventScreenTouch.new();stop_touch.index=17;stop_touch.pressed=true
	stop_touch.position=game.hints.corner_caption.get_global_rect().get_center();game._input(stop_touch)
	check(game.state==Game.State.PLAY and game.position2==before_tape,"Tape can be replayed and stopped")

	walk(house+Vector2(0.,.9),false)
	walk(house+Vector2(0.,4.95),false)
	game._process(.1)
	check(not game.in_bedroom and not game.room_stamp.visible,"Walk out and HUD returns to normal")
	walk(Vector2(0,-17.05),false)
	var relays: Array[Dictionary]=[]
	var station: Dictionary={}
	for item in game.world.items:
		if item.kind=="field_task": relays.append(item)
		elif item.kind=="field_exit": station=item
	check(relays.size()==3 and not station.is_empty(),"Three separate relays and an interactive station")
	field_approach(station)
	press_use()
	check(game.state==Game.State.PLAY and not game.field_done,"Broadcast needs all relays")
	walk(Vector2(0,0),true)
	for i in relays.size():
		field_approach(relays[i])
		press_use()
		check(game.collected[i],"Relay %d tunes from its physical stand"%(i+1))
		if i==0:
			game._title()
			game._load_save()
			game._continue()
			check(game.zone==94 and game.collected[0] and game.unlocked==15,"Continue preserves relay and existing archives")
		else:
			var p: Vector2=relays[i].at
			walk(Vector2(p.x,p.y+5.6),false)
			walk(Vector2(0,p.y+5.6),true)
	game.world.field._atmosphere(8.0,game.position2,3,5.5)
	check(game.world.field.dusk>.75 and game.world.field.shadow_actor.visible,"Relays reveal dusk and distant figure")
	check(game.world.field.grass_mat.get_shader_parameter("walker")==game.position2,"Blades receive the player's location for local bending")
	check(is_equal_approx(game.world.field.grass_mat.get_shader_parameter("wind_clock"),5.5),"Wind has an elapsed clock even when a player stands still")
	field_approach(station)
	press_use()
	check(game.state==Game.State.TRANSIT and game.next_stage==Depths.POOL and game.field_done,"Level 94 now opens the path into Level 37")
	game._transit(1.45)
	await verify_loading()
	check(game.state==Game.State.PLAY and game.zone==Depths.POOL and game.saved_stage==37,"The transfer enters Poolrooms and creates a checkpoint")
	await _depths_smoke()
	var cfg:=ConfigFile.new()
	cfg.set_value("game","stage",3);cfg.set_value("game","archive_mask",15)
	cfg.set_value("options","reduced_motion",true);cfg.set_value("options","sound",false)
	cfg.save(Game.SAVE_PATH)
	game._load_save()
	check(game.saved_stage==-1 and game.chapter_one_done and not game.field_done and game.unlocked==15 and game.reduced and not game.selected_music,"Legacy completed chapter separates completion from Level 94 and retains options")
	game._menu_continue()
	check(game.loading.serial=="ACCESS TRANSFER" and game.loading.sector=="LIFT 01","Legacy chapter save still labels the lift as the destination")
	await verify_loading()
	check(game.state==Game.State.LIFT,"Legacy completed save resumes through upgraded lift")
	verify_loading_images()
	game.sound.bed.stop();game.sound.fx.stop();game.sound.foot.stop()
	print("Backrooms smoke: %d checks, %d failures."%[checks,failures])
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)

func verify_android_title()->void:
	var target:Game=Scene.instantiate()
	root.add_child(target)
	target.set_process(false);target.set_physics_process(false)
	target.mobile_title=true
	target._arm_startup()
	target._studio_tick(5.)
	check(target.state==Game.State.TITLE and target.world==null and target.title_front.flat_title,"Android menu is interactive before creating any 3D scene")
	check(target.title_front.still.texture!=null and target.title_front.primary.text=="START RECORDING","Android uses the packaged lobby still without changing the primary action")
	target._settle_title(3.0)
	check(FileAccess.file_exists(Game.STARTUP_GUARD),"A delayed startup frame cannot clear the title guard")
	for i in 15:
		await process_frame
		target._settle_title(.10)
	check(not FileAccess.file_exists(Game.STARTUP_GUARD),"A settled menu clears the title guard")
	target._archive(Game.State.TITLE)
	check(target.title_front.still.texture==null,"Background image is released away from the menu")
	target._mode(Game.State.TITLE)
	check(target.title_front.still.texture!=null,"Back to the menu restores the image")
	target.title_front.primary.pressed.emit()
	check(target.state==Game.State.LOADING and target.loading.serial=="PROLOGUE" and target.title_front.still.texture==null,"Real Start Recording still requests the full prologue")
	for i in 9:
		await process_frame
		target._loading_tick(.81)
		if target.state==Game.State.INTRO: break
	check(target.state==Game.State.INTRO and is_instance_valid(target.world.terminal),"Android launches the actual 3D recording after the menu tap")
	target.queue_free()
	await process_frame
	DirAccess.remove_absolute(Game.STARTUP_GUARD)
	DirAccess.remove_absolute(Game.TRANSFER_GUARD)

func verify_lobby_collision_index(w:World)->void:
	check(not w.lobby_collision_bins.is_empty(),"Original collision rectangles are indexed before PLAY")
	var largest:=0
	for bin in w.lobby_collision_bins.values(): largest=maxi(largest,bin.size())
	check(largest*3<w.blocks.size(),"Local collision probes avoid scanning most of Level 0")
	var same:=true
	for y in range(-6,130):
		for x in range(-6,178):
			var point:=Vector2(float(x)*.48,float(y)*.48)
			if not w.open(w.cell(point)): continue
			for radius in [.05,.27,.75,.91]:
				var clear:=true
				for bound in w.blocks:
					if bound.grow(radius).has_point(point):
						clear=false
						break
				if w.walkable(point,radius)!=clear:
					same=false
					break
	check(same,"Indexed collision agrees with the original full rectangle scan, even on bin edges")

func verify_interrupted_recording()->void:
	var first:Game=Scene.instantiate()
	root.add_child(first)
	first.set_process(false);first.set_physics_process(false)
	first._studio_tick(5.)
	first._arm_transfer(-1)
	first._begin()
	for i in 14:
		await process_frame
		first._check_transfer(.10)
	check(FileAccess.file_exists(Game.TRANSFER_GUARD),"Rendering the terminal alone must not count as a finished transfer")
	first.queue_free()
	await process_frame
	var retry:Game=Scene.instantiate()
	root.add_child(retry)
	retry.set_process(false);retry.set_physics_process(false)
	check(retry.interrupted_destination==-1 and retry.recovery_mode,"Relaunch recognizes the unfinished opening")
	retry._studio_tick(5.)
	retry._menu_new_recording()
	check(retry.loading.serial=="PROLOGUE" and not retry.load_lobby,"Retry preserves the original prologue")
	for i in 10:
		await process_frame
		retry._loading_tick(.78)
		if retry.state==Game.State.INTRO: break
	check(retry.state==Game.State.INTRO and is_instance_valid(retry.world.terminal),"Recovery starts in the same real-world CRT set")
	retry._intro(3.55)
	check(retry.intro_tone_played,"Recovery plays the original terminal feed")
	for i in 30:
		await process_frame
		retry._intro(4.22)
		if retry.intro_switched: break
	retry._intro(6.5)
	check(retry.state==Game.State.PLAY and retry.zone==0 and retry.world.recovery_profile,"Recovery hands control to the same Level 0")
	if retry.state==Game.State.PLAY:
		if "--require-photo94" in OS.get_cmdline_user_args():
			check(retry.world.materials[0].get_shader_parameter("room_finish")==World.WALLPAPER,"Recovery preserves dedicated wallpaper")
		check(retry.world.map==World.Layout.grid(World.MAP_ZERO,World.Layout.LOBBY,retry.layout_seed),"Recovery preserves the exact seeded layout")
		retry._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		retry._check_transfer(2.0)
		check(FileAccess.file_exists(Game.TRANSFER_GUARD),"Pausing during first playable frames keeps the guard")
		retry._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		retry._mode(Game.State.PLAY)
		for i in 15:
			await process_frame
			retry._check_transfer(.10)
		check(not FileAccess.file_exists(Game.TRANSFER_GUARD),"Guard clears after recovery actually reached stable play")
	retry.queue_free()
	await process_frame
	# The rest of the campaign smoke starts with a genuinely clean save.
	DirAccess.remove_absolute(Game.SAVE_PATH)
	DirAccess.remove_absolute(Game.TRANSFER_GUARD)

func verify_interrupted_transfer()->void:
	var first:Game=Scene.instantiate()
	root.add_child(first)
	first.set_process(false);first.set_physics_process(false)
	first._studio_tick(5.)
	first._arm_transfer(Game.FIELD_ZONE)
	check(FileAccess.file_exists(Game.TRANSFER_GUARD),"An interrupted transfer has a persistent local checkpoint marker")
	first.queue_free()
	await process_frame
	var next:Game=Scene.instantiate()
	root.add_child(next)
	next.set_process(false);next.set_physics_process(false)
	check(next.recovery_mode,"A fresh launch after unfinished loading activates lightweight recovery")
	next._studio_tick(5.)
	next._request_loading(Game.FIELD_ZONE,func(): next._enter(Game.FIELD_ZONE,false,true))
	check(next.loading.detail=="LIGHTWEIGHT RECOVERY ACTIVE","Recovery status is shown during the retry")
	next._loading_tick(.75)
	for i in 4: await process_frame
	next._loading_tick(.76)
	next._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await process_frame
	next._loading_tick(.78)
	check(next.world.field.phase==0 and FileAccess.file_exists(Game.TRANSFER_GUARD),"Paused outdoors preparation cannot allocate another batch or clear recovery")
	next._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	for i in 24:
		await process_frame
		next._loading_tick(.79)
		if next.state==Game.State.PLAY: break
	check(next.state==Game.State.PLAY and next.world.field.phase>=9 and next.world.field.geometry_grass.light_profile and not next.world.field.sun.shadow_enabled,"Recovered Level 94 retains playable geometry using its lower-memory profile")
	check(next.world.field.geometry_grass.cells[0].batch.multimesh.instance_count<=144 and FileAccess.file_exists(Game.TRANSFER_GUARD),"Recovery caps foliage instances and protects the first rendered frames")
	check(not next.world.field.photos,"Recovery defers full-resolution photos and retains the procedural level")
	next._check_transfer(2.0)
	check(FileAccess.file_exists(Game.TRANSFER_GUARD),"One long or stalled frame cannot clear recovery")
	for i in 15:
		await process_frame
		next._check_transfer(.10)
	check(not FileAccess.file_exists(Game.TRANSFER_GUARD),"Only a timed series of distinct playable frames clears the unfinished transfer marker")
	next.queue_free()
	await process_frame

func verify_brand_skip()->void:
	var instance:Game=Scene.instantiate()
	root.add_child(instance)
	instance.set_physics_process(false)
	instance.set_process(false)
	await process_frame
	instance.studio.begin(true)
	instance.reduced=true
	instance._studio_tick(.41)
	check(instance.studio.steady and not instance.studio.played and instance.studio.logo.modulate.a>.99 and instance.world==null,"Reduced-motion startup is still and silent")
	var click:=InputEventScreenTouch.new()
	click.pressed=true
	click.position=instance.studio.get_global_transform_with_canvas()*instance.studio._skip_rect().get_center()
	instance._input(click)
	instance._studio_tick(.42)
	check(instance.studio_skipped and instance.state==Game.State.TITLE and instance.world.is_title_set,"Skip touch exits directly into the title without a second startup")
	instance.queue_free()
	await process_frame

func press_use() -> void:
	var event:=InputEventScreenTouch.new();event.index=6;event.pressed=true
	event.position=game.get_viewport().get_visible_rect().size*Vector2(.68,.60)
	game._input(event)
	event.pressed=false;game._input(event)

func approach(item: Dictionary) -> void:
	var dest: Vector2=item.at
	var center:=game.world.center(game.world.cell(dest))
	var route:=game.world.route(game.world.cell(game.position2),game.world.cell(dest))
	for c in route: walk(game.world.center(c),false)
	walk(center,false)
	game.yaw=PI
	game._refresh()
	check(game._near().get("at",Vector2.ZERO)==dest,"Correct prompt at "+str(dest))

func field_approach(item: Dictionary) -> void:
	var d: Vector2=item.at
	walk(Vector2(0,d.y+5.6),true)
	walk(Vector2(d.x,d.y+5.6),false)
	walk(Vector2(d.x,d.y+1.8),false)
	game.yaw=0.
	game._refresh()
	check(game._near().get("at",Vector2.ZERO)==d,"Interactable field object is visible")

func walk(goal: Vector2, running: bool) -> void:
	for i in (2100 if game.zone in [94,188] else 400):
		var delta:=goal-game.position2
		if delta.length()<.120 or game.state!=Game.State.PLAY: return
		game.grace=maxf(0,game.grace-1./60.)
		game._play_tick(delta.normalized().rotated(game.yaw),running,1./60.)
		check(game.world.walkable(game.position2),"Player movement must never enter solid geometry")
	check(false,"Route blocked where moving to "+str(goal)+" from "+str(game.position2))


func _depths_smoke() -> void:
	check(game.world.depths.pool_water.size()>4 and game.world.ground(Vector2(18,12))<-.32 and is_zero_approx(game.world.ground(game.world.spawn)),"Level 37 has real tiled basins and lowered wading height")
	check(game.world.depths.indicator.size()==2 and game.sound.last_mode==7 and game.unlocked==31,"Pool has its own objectives and audio, with prior archive intact")
	var fluid:=game.world.depths.flow
	check(fluid!=null and fluid.water_materials.size()==3 and fluid.stream_materials.size()==3,"Three connected surfaces each have a dedicated inlet and drain")
	check(fluid.water_materials[0].shader.code.contains("hint_screen_texture") and fluid.water_materials[0].shader.code.contains("hint_depth_texture"),"Real opaque scene and depth are inputs to refraction")
	var dry_p:=game.position2
	var wet_p:=Vector2(18.0,12.0)
	fluid.update_water(.12,dry_p,dry_p,false)
	check(fluid.impulses==0 and fluid.clock>.1,"Water advances without motion; standing on a dry tile does not splash")
	fluid.update_water(.10,dry_p,wet_p,false)
	fluid.update_water(.23,wet_p,wet_p+Vector2(.88,0.),false)
	check(fluid.impulses==2 and fluid.ring[0].w>0. and fluid.ring[1].z>fluid.ring[0].z,"Different footfalls seed expanding disturbances at world coordinates")
	check(fluid.water_materials[0].get_shader_parameter("impact")[1]==fluid.ring[1],"Ripple uniforms propagate to render surface")
	var p0:float=fluid.water_materials[0].get_shader_parameter("pump")
	var p2:float=fluid.water_materials[2].get_shader_parameter("pump")
	game.world.depths.set_progress(1)
	fluid.update_water(.11,dry_p,dry_p,false)
	check(fluid.water_materials[0].get_shader_parameter("pump")>p0 and is_equal_approx(float(fluid.water_materials[2].get_shader_parameter("pump")),p2),"Intake increases its actual current, not the independent return feed")
	game.world.depths.set_progress(0)

	_depth_use("pool_exit")
	check(game.state==Game.State.PLAY and "LOCKED" in game.subtitle.text,"Both intake and return must be primed")
	_depth_use("pool_log")
	check("NORA" in game.subtitle.text,"Pool dialogue connects to the existing future tape")
	_depth_use("valve",0)
	check(game.depth_progress==1 and not game.world.depths.gate_open,"One pump cannot open the gate")
	game._title();game._load_save();game._continue()
	check(game.zone==37 and game.depth_progress==1,"Pool pump state persists after Continue")
	_depth_use("valve",1)
	check(game.depth_progress==3 and game.world.depths.gate_open,"Opening begins when both pumps are primed")
	for i in 64: game._play_tick(Vector2.ZERO,false,1./60.)
	check(game.world.depths.gate_fraction>=.9,"The Poolrooms shutter physically rises")
	_depth_use("pool_exit")
	check(game.state==Game.State.TRANSIT and game.next_stage==Depths.COURT,"Playing through Level 37 opens Level 188")
	game._transit(1.45)
	await verify_loading()
	check(game.state==Game.State.PLAY and game.zone==188 and game.sound.last_mode==8 and game.saved_stage==188,"Courtyard is a separately saved scene with different audio")
	if "--require-photo94" in OS.get_cmdline_user_args():
		check(game.world.depths.court_backdrops.size()==2,"Level 188 uses two real packaged night photographs outside the glass")
		for exterior in game.world.depths.court_backdrops:
			var photo:=exterior.material_override.get_shader_parameter("photograph") as Texture2D
			check(photo!=null and photo.get_width()==2048,"Photo backdrop has the authored 2K asset")
	check(not game.world.walkable(Vector2(7.,4.)) and game.world.walkable(Vector2(0.,4.)),"188 is a walkable indoor hall; the other side of the glass is not a playable void")
	_depth_use("court_exit")
	check(game.state==Game.State.PLAY and not game.campaign_done,"Courtyard exit is locked before calls")
	_depth_use("court_log")
	check("03, then 01, then 02" in game.subtitle.text,"Directory gives an actionable clue")
	_depth_use("window",2)
	check(game.depth_progress==1 and game.world.depths.lamps[2].material_override==game.world.depths.mats.focus,"Correct call lights its actual window")
	_depth_use("window",1)
	check(game.depth_progress==0,"An incorrect call resets only this puzzle")
	_depth_use("window",2);_depth_use("window",0)
	game._title();game._load_save();game._continue()
	check(game.zone==188 and game.depth_progress==2 and game.unlocked==31,"Courtyard call progress and original archive survive Continue")
	_depth_use("window",1)
	for i in 64: game._play_tick(Vector2.ZERO,false,1./60.)
	_depth_use("court_exit")
	check(game.state==Game.State.TRANSIT and game.next_stage==Game.C324 and not game.campaign_done,"Level 188 opens the elevator chapter instead of ending the campaign")
	game._transit(1.45)
	await verify_loading()
	await _c324_smoke()
	var legacy:=ConfigFile.new()
	legacy.set_value("game","field_done",true);legacy.set_value("game","stage",94);legacy.set_value("game","archive_mask",31)
	legacy.save(Game.SAVE_PATH)
	game._title();game._load_save();game._menu_continue()
	check(game.loading.serial=="LEVEL 37" and game.loading.sector=="SUBLIMITY","Completed Level 94 resolves to the next destination label")
	await verify_loading()
	check(game.zone==Depths.POOL and game.saved_stage==37 and game.state==Game.State.PLAY,"Completed Level 94 saves from the old game can continue into the new levels")
	game._title()
	for control in game.title_front.actions.values():
		if control is Button: check("OTHER MODES" not in control.text and "TREASURE" not in control.text,"Treasure mode is absent from the title")

func _depth_use(kind:String,id:int=-9) -> void:
	var chosen: Dictionary={}
	for item in game.world.items:
		if item.kind==kind and (id==-9 or item.i==id): chosen=item
	check(not chosen.is_empty(),"Level has interactive "+kind)
	if chosen.is_empty(): return
	var d: Vector2=chosen.at
	if game.zone==Depths.POOL:
		var c:=game.world.cell(d)
		var route:=game.world.route(game.world.cell(game.position2),c)
		for tile in route: walk(game.world.center(tile),false)
		var center:=game.world.center(c)
		walk(center,false)
	else:
		walk(Vector2(0.,game.position2.y),false)
		walk(Vector2(0.,d.y+1.35),false)
		walk(Vector2(d.x,d.y+1.35),false)
	var facing: Vector2=d-game.position2
	game.yaw=atan2(-facing.x,-facing.y)
	game._refresh()
	check(game._near().get("at")==d and game.hints.action.visible and game.prompt_ready,"Physical touch interaction prompt reaches "+kind)
	press_use()


func verify_loading()->void:
	check(game.state==Game.State.LOADING and game.loading.visible,"A visible loading screen covers scene construction")
	var before:=game.zone
	check(game.loading.image!=null and game.loading.image.get_width()==1152,"The loading board resolves an actual packaged scene still")
	var active_image:=game.loading.image
	var active_id:=game.loading.image_id
	game._loading_tick(.18)
	check(game.zone==before and game.loading.visible and not game.load_built,"Loading art gets a frame before the next level is assembled")
	check(game.loading.image==active_image and game.loading.image_id==active_id,"One still remains fixed during a load")
	var previous:WeakRef=weakref(game.world)
	game._loading_tick(.61)
	check(game.world==null and game.loading.visible,"Old scene is detached behind the loading board")
	game._loading_tick(.68)
	check(game.world==null and not game.load_built,"Destination cannot start before the outgoing frame is retired")
	for frame in 3: await process_frame
	check(previous.get_ref()==null,"The old world was released before destination resources are built")
	check(game.loading.image==active_image and game.loading.image_id==active_id,"The still never rotates during scene preparation")
	for j in 27:
		game._loading_tick(.68)
		if game.state!=Game.State.LOADING: break
		await process_frame
	check(game.state!=Game.State.LOADING and not game.loading.visible and game.loading.image==null,"Completed loading switches to the requested scene and releases its image")


func verify_loading_images()->void:
	var used:Dictionary={}
	for name in game.loading.IMAGES:
		var t:Texture2D=ResourceLoader.load(game.loading.ART_DIR+name+".webp","Texture2D",ResourceLoader.CACHE_MODE_IGNORE)
		check(t!=null and t.get_size()==Vector2(1152,648),"Full landscape image is packaged for "+name)
		if t!=null:
			var bytes:=t.get_image().get_data().hex_encode().sha256_text()
			check(not used.has(bytes),"Scene still is distinct rather than duplicated: "+name)
			used[bytes]=name


	var board:=Game.Loading.new()
	root.add_child(board)
	var per_cycle:Dictionary={}
	var previous:=""
	for i in board.IMAGES.size()*3:
		board.prepare("LEVEL 94","MOTION","A town caught between daylight and dusk.",i%2==1)
		var chosen:=board.image_id
		check(chosen!=previous and not per_cycle.has(chosen),"Shuffle uses fresh stills, even across a deck boundary")
		check(board.serial=="LEVEL 94" and board.sector=="MOTION","Random picture never changes the actual destination label")
		check(board.image!=null and board.IMAGES.has(chosen),"Every presentation holds exactly one packaged still")
		per_cycle[chosen]=true
		previous=chosen
		board.dismiss()
		check(board.image==null and board.image_id.is_empty(),"Dismissing the board releases the selected texture")
		if (i+1)%board.IMAGES.size()==0:
			check(per_cycle.size()==board.IMAGES.size(),"Every archive still appears once in each shuffle cycle")
			per_cycle.clear()
	board.free()


func verify_wall_photo(mat:ShaderMaterial,sector:String)->void:
	var c:=mat.get_shader_parameter("wall_scan") as Texture2D
	var n:=mat.get_shader_parameter("wall_bump") as Texture2D
	check(mat.get_shader_parameter("use_wall_scan") and c!=null and n!=null and c.get_width()==2048 and n.get_width()==2048,"Pinned 2K wall color and scanned normal map for "+sector)
	if c!=null and n!=null: check(c.get_image().has_mipmaps() and n.get_image().has_mipmaps(),"Wall detail has mip levels for distance filtering: "+sector)


func _chapter_button(label:String)->bool:
	for child in game.core.get_children():
		if child is Button and child.text==label:
			child.pressed.emit()
			return true
	return false

func _c324_smoke()->void:
	check(game.zone==Game.C324 and game.state==Game.State.C324_RIDE and game.saved_stage==Game.C324,"Level 188 hands off directly into Car 324’s cinematic")
	check(game.world.c324.floor_number==997 and game.world.c324.door_fraction==0.,"Arrival is inside the closed car at Floor 997")
	check(not game.world.walkable(Vector2(0,-2.0)),"Closed door blocks the sill")
	check(game.c324_film.visible and not game.hints.visible and not game.hud.visible,"Cinematic has letterboxed subtitles and no input or objectives")
	game.unlocked=0
	game.read_mask=0
	game._save()
	game._arm_transfer(Game.C324)
	for i in 14:
		await process_frame
		game._process(.1)
	check(not game.transfer_guard_active and not FileAccess.file_exists(Game.TRANSFER_GUARD),"The automatically rendered destination clears crash recovery without entering PLAY")
	for i in 18: game._process(.1)
	check(game.state==Game.State.C324_RIDE and game.world.c324.floor_number==998,"The floor counter advances with no input")
	check(game.read_mask==0 and (game.unlocked & (1<<5))!=0,"The first visible note is discovered but not marked read")
	var paused_at:=game.state_time
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game._process(2.)
	check(is_equal_approx(game.state_time,paused_at) and game.state==Game.State.C324_RIDE,"Android backgrounding freezes the cinematic instead of skipping it or asking for input")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	for i in 38: game._process(.1)
	check(game.world.c324.floor_number==999 and game.c324_dialogue.modulate.a>.5,"Floor 999 and its subtitle play as part of the continuous ride")
	check(game.read_mask==0,"Passenger dialogue never marks optional dossiers read")
	for i in 65: game._process(.1)
	check(game.state==Game.State.C324_FINALE and game.world.c324.floor_number==1000 and not game.campaign_done,"Doors open and start the walkout without a relay press")
	check(game.c324_at_landing and game.world.c324.door_fraction>=.95 and game.world.walkable(Vector2(0,-2.)),"Floor 1000 is a real open landing")
	check(game.read_mask==0 and game.unlocked==224,"All three passenger dossiers unlock for later review while earlier missing records stay missing")
	check(game.c324_first_line.text=="They never made it out." and game.c324_second_line.text=="But because of them, you did.","Both requested lines are unchanged")
	check(game.c324_first_line.modulate.a<.01 and game.c324_second_line.modulate.a<.01,"Both lines begin invisible")
	for i in 23: game._process(.1)
	check(game.c324_first_line.modulate.a<.01 and game.c324_second_line.modulate.a<.01 and not game.campaign_done,"Neither ending line shows before the sill crossing")
	game._title();game._load_save();game._continue()
	check(game.state==Game.State.C324_FINALE and game.c324_at_landing and game.world.c324.door_fraction>=.95 and game.read_mask==0,"Continue resumes the automatic walkout without needing to read")
	for i in 46: game._process(.1)
	check(game.c324_cleared_sill and game.world.c324.crossed_threshold(game.position2),"Cinematic camera actually walks out of the doorway")
	check(game.c324_first_line.modulate.a>.5 and game.c324_second_line.modulate.a<.01,"The first line fades at the bottom before the second")
	check(game.c324_first_line.anchor_top==1. and game.c324_second_line.anchor_top==1.,"Final lines are anchored to the bottom letterbox")
	for i in 33: game._process(.1)
	check(game.c324_second_line.modulate.a>.99,"The second line slowly resolves after crossing")
	for i in 50: game._process(.1)
	check(game.state==Game.State.END and game.campaign_done and game.read_mask==0,"TO BE CONTINUED follows the new ending even with no read records")
	game._title();game._load_save();game._continue()
	check(game.state==Game.State.END and game.campaign_done,"C-324 completion survives Continue")
	check(_chapter_button("REVIEW FIELD ARCHIVE") and game.state==Game.State.ARCHIVE,"Archive is still available optionally after the ending")
	check(_chapter_button("RECOVER EARLIER RECORDINGS") and game.unlocked==Game.ALL_RECORDS and game.read_mask==0,"Optional recovery does not invent read history")
	check(_chapter_button("MARK AS READ") and game.read_mask!=0,"Optional dossiers can still be marked read")
	game._mode(Game.State.CLASS_GUIDE)
	check(game.state==Game.State.CLASS_GUIDE,"All eight survival categories remain available")
	var prior:=ConfigFile.new()
	prior.set_value("game","stage",188)
	prior.set_value("game","archive_mask",23)
	prior.set_value("game","campaign_done",true)
	prior.save(Game.SAVE_PATH)
	game._title();game._load_save();game._continue()
	check(game.zone==Game.C324 and game.state==Game.State.C324_RIDE and not game.campaign_done and game.unlocked==23 and game.read_mask==0,"Old completed saves continue into C-324 without inventing read history")
	await process_frame
