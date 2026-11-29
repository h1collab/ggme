extends SceneTree
var fails:=0
func _initialize() -> void:
	call_deferred("_run")
func check(pass_:bool,label:String)->void:
	if pass_:print("PASS: "+label)
	else:
		printerr("FAIL: "+label)
		fails+=1
func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g:=current_scene as Node3D
	g.set_physics_process(false)
	g.set_process(false)
	check(g.mode==g.Mode.MENU and g.menu.visible,"starts on the cinematic horror title screen")
	check(g.depot.signs>=15 and g.depot.find_children("*","Label3D",true,false).is_empty(),"signage uses opaque printed mesh faces, not floating Label3D text")
	var enter: Button = g.menu.find_children("*","Button",true,false)[0]
	check("ENTER THE TERMINAL" in enter.text,"main menu exposes a button")

	check(ProjectSettings.get_setting("display/window/handheld/orientation")==DisplayServer.SCREEN_SENSOR_LANDSCAPE,"Android sensor landscape")
	var foyer: Vector3 = g.depot.pos(Vector2i(7,13))
	var partition: Vector3 = g.depot.pos(Vector2i(4,10))
	check(g.depot.walkable(foyer),"wider passenger waiting area is playable")
	check(not g.depot.walkable(partition),"the freight partition blocks movement")
	var queue: Vector3 = g.depot.pos(Vector2i(11,13))+Vector3(.30,0,-.89)
	check(not g._free_step(queue),"concourse queue railing blocks player movement")
	check(g._free_step(queue+Vector3(-2.46,0,0)),"the player can step around the queue railing")
	check(not g.depot.visible_from(g.depot.pos(Vector2i(3,10)),g.depot.pos(Vector2i(5,10))),"freight partition breaks Watchman line of sight")
	if "--require-photomaps" in OS.get_cmdline_user_args() or "--require-real" in OS.get_cmdline_user_args():
		check(g.depot.photo_sets==2,"both photographic PBR sets loaded at locked source sizes")
		if g.depot.photo_sets==2:
			var floor_tex: Texture2D=g.depot.materials["floor"].get_shader_parameter("photograph")
			var wall_tex: Texture2D=g.depot.materials["wall"].get_shader_parameter("photograph")
			check(floor_tex!=wall_tex and floor_tex.get_width()==2048 and wall_tex.get_width()==2048,"floor and wall use distinct native 2K photographs")
	if "--require-real" in OS.get_cmdline_user_args():
		for id in ["radio","crate","container","walker"]:
			check(int(g.depot.used.get(id,0))>0,"licensed Sketchfab asset is instanced: "+id)
		check(g.depot.ghost_player!=null,"watchman has the source walking rig")
	for c in g.Depot.TAPES+[g.Depot.RADIO,g.Depot.EXIT]+g.Depot.HIDES:
		check(not g.depot.route(g.Depot.SPAWN,c).is_empty(),"terminal tile is reachable: "+str(c))
	enter.pressed.emit()
	check(g.mode==g.Mode.INTRO and g.opening_ui.visible and not g.hud.visible,"main menu starts the cinematic before enabling player controls")
	g._physics_process(.6)
	check(g.attempt_time==0.0 and g.active_since==0.0,"cinematic cannot run down gameplay time or start the Watchman")
	g._sample_opening(1.8)
	var first_view: Vector3=g.camera.position
	g._sample_opening(2.78)
	check(g.opening.shot==0 and first_view.distance_to(g.camera.position)>.1 and g.camera.fov<48,"first shot pushes in toward the physical register")
	if "--require-actor" in OS.get_cmdline_user_args() or "--require-real" in OS.get_cmdline_user_args():
		check(is_instance_valid(g.opening.real_clerk) and g.opening.real_clerk.imported,"opening uses the textured skinned clerk, not the fallback")
		if is_instance_valid(g.opening.real_clerk):
			g._sample_opening(3.52)
			var first_foot: Quaternion=g.opening.real_clerk.skeleton.get_bone_pose_rotation(g.opening.real_clerk.skeleton.find_bone("thigh_l"))
			g._sample_opening(3.95)
			var next_foot: Quaternion=g.opening.real_clerk.skeleton.get_bone_pose_rotation(g.opening.real_clerk.skeleton.find_bone("thigh_l"))
			check(first_foot.angle_to(next_foot)>.04,"skeletal gait bends the leg, not just the actor root")
			var sk: Skeleton3D=g.opening.real_clerk.skeleton
			var foot:=sk.find_bone("foot_l")
			g._sample_opening(3.34)
			var plant:=sk.to_global(sk.get_bone_global_pose(foot).origin)
			g._sample_opening(3.74)
			var still:=sk.to_global(sk.get_bone_global_pose(foot).origin)
			check(plant.distance_to(still)<.005,"left sole stays on exactly one floor point through its stance")
			g._sample_opening(4.70)
			var stopped:=sk.to_global(sk.get_bone_global_pose(foot).origin)
			g._sample_opening(5.10)
			check(stopped.distance_to(sk.to_global(sk.get_bone_global_pose(foot).origin))<.005,"feet stay planted while head turns")
			g._sample_opening(5.11)
			check(g.opening.real_clerk.stride_mix==0.0 and g.opening.real_clerk.look_turn>.8,"walk blends into standing and separate head turn")
			check(g.opening.shadow_contact.visible and g.opening.silhouette_key.shadow_enabled,"character casts a floor shadow before vanishing")
	g._sample_opening(5.24)
	check(g.opening.figure.visible and g.opening.fog.visible and g.opening.shot==1,"black mist crosses the visible silhouette")
	g._sample_opening(5.29)
	check(g.opening.vanished and not g.opening.figure.visible and not g.opening.shadow_contact.visible and g.opening.fog.visible,"person and shadow are already gone at peak fog")
	for t in [5.38,5.62,5.89,6.12,6.37]:
		g._sample_opening(t)
		check(not g.opening.figure.visible and not g.opening.shadow_contact.visible,"no lingering actor or shadow at %.2f" % t)
	g._sample_opening(7.2)
	check(g.opening.shot==2 and g.opening.ledger.erased<.20,"register close-up shows the intact name before it fades")
	g._sample_opening(9.54)
	check(g.opening.ledger.erased>=.999,"the name vanishes from the register")
	g._sample_opening(11.52)
	check(g.opening.shot==3 and "MARA" in g.opening_caption.text,"new prologue chapter shows the unanswered call")
	if "--require-real" in OS.get_cmdline_user_args() or "--require-radio" in OS.get_cmdline_user_args():
		check(g.opening.real_radio,"opening uses the textured Sketchfab vintage radio, not a box")
	g._process(15.9)
	check(g.mode==g.Mode.PLAY and not g.opening.visible and g.camera.fov==71 and g.player_pos==g.depot.pos(g.Depot.SPAWN),"natural completion hands the camera back to gameplay")
	await process_frame
	var controls_view: Rect2=g.get_viewport().get_visible_rect()
	var center: Vector2=g.joystick.center_in_view()
	check(center.x<controls_view.size.x*.2 and center.y>controls_view.size.y*.65,"left stick is anchored inside the landscape safe margin")
	var move:=InputEventScreenTouch.new()
	move.index=4
	move.position=center
	move.pressed=true
	root.push_input(move,true)
	check(g.touch_axis==Vector2.ZERO and g.joystick.held,"tapping the center engages the joystick without drifting")
	var swipe:=InputEventScreenDrag.new()
	swipe.index=4
	swipe.position=center+Vector2(0,-22)
	root.push_input(swipe,true)
	check(g.touch_axis.length()>.2 and g.touch_axis.length()<.6,"short travel produces proportional movement")
	swipe.position=center+Vector2(0,-90)
	root.push_input(swipe,true)
	var start:Vector3=g.player_pos
	g._physics_process(.2)
	check(g.player_pos.distance_to(start)>.4 and g.joystick.axis.y<-.9,"landscape movement and thumb feedback follow the joystick")
	var aim:=InputEventScreenTouch.new()
	aim.index=5
	aim.position=controls_view.size*Vector2(.67,.48)
	aim.pressed=true
	root.push_input(aim,true)
	var pan:=InputEventScreenDrag.new()
	pan.index=5
	pan.position=g.action_buttons["USE"].center_in_view()
	pan.relative=Vector2(35,12)
	root.push_input(pan,true)
	check(g.yaw<-.10 and g.drag_left==4 and g.drag_right==5 and g.touch_axis.y<-.9,"looking across buttons does not steal the movement touch")
	var flash:=InputEventScreenTouch.new()
	flash.index=8
	flash.position=g.action_buttons["LIGHT"].center_in_view()
	flash.pressed=true
	root.push_input(flash,true)
	check(not g.light_on and g.drag_left==4 and g.drag_right==5 and g.action_buttons["LIGHT"].held,"third finger operates flashlight independently")
	flash.pressed=false
	root.push_input(flash,true)
	check(not g.action_buttons["LIGHT"].held,"action release clears visual feedback")
	move.pressed=false
	move.canceled=true
	root.push_input(move,true)
	check(g.touch_axis==Vector2.ZERO and not g.joystick.held and g.drag_right==5,"cancelling movement recenters joystick without cancelling look")
	aim.pressed=false
	root.push_input(aim,true)
	check(g.drag_right<0,"right-side release stops look input")
	var pause:=InputEventScreenTouch.new()
	pause.index=2
	pause.position=g.action_buttons["PAUSE"].center_in_view()
	pause.pressed=true
	root.push_input(pause,true)
	check(g.mode==g.Mode.PAUSE and g.button_touches.is_empty(),"pause clears gameplay touch ownership")
	g._mode(g.Mode.PLAY)
	var crouch_touch:=InputEventScreenTouch.new()
	crouch_touch.index=9
	crouch_touch.position=g.action_buttons["CROUCH"].center_in_view()
	crouch_touch.pressed=true
	root.push_input(crouch_touch,true)
	check(g.crouch and g.action_buttons["CROUCH"].lit,"crouch control toggles and exposes its active state")
	crouch_touch.pressed=false
	root.push_input(crouch_touch,true)
	crouch_touch.pressed=true
	root.push_input(crouch_touch,true)
	check(not g.crouch,"second press stands the player up")
	crouch_touch.pressed=false
	root.push_input(crouch_touch,true)
	check(g.depot.seat_shell.get_surface_count()==1 and g.depot.seat_shell.get_aabb().size.y>.47,"waiting seats use the shared curved shell mesh")
	var seat_at:Vector3=g.depot.pos(g.Depot.WRITING)+Vector3(.58,0,.44)
	g.player_pos=seat_at
	check(g.depot.walkable(seat_at),"player can stand in front of the writing desk")
	g._interact()
	check(g.mode==g.Mode.WRITE and g.write_field.virtual_keyboard_enabled and g.write_field.max_length==48,"writing desk opens a native-keyboard text field")
	if "--require-ink" in OS.get_cmdline_user_args() or "--require-real" in OS.get_cmdline_user_args():
		check(g.depot.writing.page.writing_font.has_char("雾".unicode_at(0)) and g.depot.writing.page.writing_font.has_char("玛".unicode_at(0)),"the imported handwriting font covers Simplified Chinese")
	g.write_field.text="夜雾遮住了港口"
	g.write_field.text_changed.emit(g.write_field.text)
	check(g.depot.writing.page.entered=="夜雾遮住了港口","committed Chinese text flows to the physical sheet")
	g._check_writing()
	check(not g.writing_solved and g.depot.writing.drawer.position.z==0.0,"incorrect name stays written but does not open the drawer")
	g.write_field.text="玛拉·文"
	g.write_field.text_changed.emit(g.write_field.text)
	g._check_writing()
	check(g.writing_solved and g.depot.writing.drawer.position.z>.30,"correct Chinese clue unlocks the drawer")
	g._leave_writing()
	check(g.mode==g.Mode.PLAY and g.camera.fov==71 and g.depot.writing.page.entered=="玛拉·文","the completed handwriting remains on the world prop after standing up")
	g.player_pos=g.depot.pos(g.Depot.EXIT)
	g._interact()
	check(g.mode==g.Mode.PLAY and not g.broadcast,"cannot skip directly to the gate")
	g.player_pos=g.depot.pos(g.Depot.TAPES[0])
	g._set_hud()
	check(g.action_buttons["USE"].lit,"the large action button highlights a nearby recording")
	var use_touch:=InputEventScreenTouch.new()
	use_touch.index=6
	use_touch.pressed=true
	use_touch.position=g.action_buttons["USE"].center_in_view()
	root.push_input(use_touch,true)
	check(g.tapes[0],"the large action button picks up the recording")
	use_touch.pressed=false
	root.push_input(use_touch,true)
	for c in g.Depot.TAPES.slice(1):
		g.player_pos=g.depot.pos(c)
		g._interact()
	check(g._all_tapes(),"player recovers all three tapes")
	g.active_since=8
	g._stalker(.4,false)
	check(g.depot.ghost.visible,"watchman enters after recordings")
	g.player_pos=g.depot.pos(g.Depot.HIDES[0])
	g._interact()
	check(g.hidden and not g.light_on,"hiding switches off flashlight")
	g._interact()
	check(not g.hidden,"can leave the hiding bay")
	g._caught()
	check(g.player_pos==g.depot.pos(g.Depot.SPAWN) and g._all_tapes(),"getting caught retains recordings")
	g.player_pos=g.depot.pos(g.Depot.RADIO)
	g._interact()
	check(g.broadcast,"radio reconstructs the message")
	g.player_pos=g.depot.pos(g.Depot.EXIT)
	g._interact()
	check(g.mode==g.Mode.KEYPAD,"radio unlocks the keypad")
	for d in "1111":g._keypad_digit(d)
	g._keypad_submit()
	check(g.mode==g.Mode.KEYPAD and g.code_entry.is_empty(),"incorrect code does not open gate")
	for d in g.CODE:g._keypad_digit(d)
	g._keypad_submit()
	check(g.mode==g.Mode.PLAY and g.code_entry==g.CODE,"correct clue order unlocks gate")
	g._physics_process(1.28)
	check(g.depot.gate.position.y>2.35,"pier gate raises after unlocking")
	g._interact()
	check(g.mode==g.Mode.WIN and g.outcome=="outbound","original ending stays playable without optional evidence")
	g._start()
	await process_frame
	check(g.mode==g.Mode.INTRO and g.opening.ledger.erased==0.0,"replay restarts the cinematic with the name intact")
	var skip_rect: Rect2=g.opening_skip.get_global_rect()
	var skip_click:=InputEventMouseButton.new()
	skip_click.button_index=MOUSE_BUTTON_LEFT
	skip_click.position=skip_rect.get_center()
	skip_click.pressed=true
	root.push_input(skip_click,true)
	skip_click.pressed=false
	root.push_input(skip_click,true)
	check(g.mode==g.Mode.PLAY and not g.opening_ui.visible,"pressing the skip control enters gameplay immediately")
	check(not g.broadcast and g.code_entry.is_empty() and not g.tapes.has(true),"replay resets progress")
	check(g.get_script().TITLE_FACE!=g.get_script().TEXT_FACE and g.log_line.get_theme_font("font")==g.TEXT_FACE,"headline and subtitle font families are active")
	for i in g.Depot.EVIDENCE.size():
		var c: Vector2i=g.Depot.EVIDENCE[i]
		check(not g.depot.route(g.Depot.SPAWN,c).is_empty() and g.depot.walkable(g.depot.pos(c)),"optional document is accessible: "+str(c))
		g.player_pos=g.depot.pos(c)
		g._interact()
		check(g.mode==g.Mode.CASEFILE and g.evidence[i] and g.case_page==i,"document opens the correct journal page")
		var timer: float=g.active_since
		g._physics_process(.2)
		check(g.active_since==timer,"reading the case file pauses the Watchman")
		g._mode(g.case_return)
	g._caught()
	check(g.evidence.count(true)==3,"being caught preserves optional evidence")
	g.player_pos=g.depot.pos(g.Depot.BEACON)
	g._interact()
	check(not g.beacon_on,"beacon cannot be activated before radio and gate")
	g.player_pos=g.depot.pos(g.Depot.RADIO)
	g._interact()
	check(not g.archive_synced,"the documents alone cannot power the beacon")
	for c in g.Depot.TAPES:
		g.player_pos=g.depot.pos(c)
		g._interact()
	g.player_pos=g.depot.pos(g.Depot.RADIO)
	g._interact()
	check(g.archive_synced,"radio reconstructs the auxiliary circuit from the documents and tapes")
	g.player_pos=g.depot.pos(g.Depot.EXIT)
	g._interact()
	for d in g.CODE:g._keypad_digit(d)
	g._keypad_submit()
	g._physics_process(1.28)
	g.player_pos=g.depot.pos(g.Depot.BEACON)
	g._interact()
	check(g.beacon_on and g.depot.beacon_spill.light_energy>0.0,"physical beacon switch powers the harbor light")
	g.player_pos=g.depot.pos(g.Depot.EXIT)
	g._interact()
	check(g.mode==g.Mode.WIN and g.outcome=="home","beacon route unlocks the alternate epilogue")
	g._start()
	var skip_key:=InputEventKey.new()
	skip_key.physical_keycode=KEY_ESCAPE
	skip_key.pressed=true
	root.push_input(skip_key,true)
	check(g.mode==g.Mode.PLAY,"keyboard can skip the intro without opening pause")
	check(g.evidence.count(true)==0 and not g.beacon_on and not g.archive_synced and g.outcome.is_empty() and g.dispatch_stage==0,"new run resets the case and extra chapter")
	g.player_pos=g.depot.pos(g.Depot.DISPATCH)
	g._interact()
	check(g.dispatch_stage==0,"dispatch stays unpowered before the radio")
	for c in g.Depot.TAPES:
		g.player_pos=g.depot.pos(c)
		g._interact()
	for c in g.Depot.EVIDENCE:
		g.player_pos=g.depot.pos(c)
		g._interact()
		g._mode(g.case_return)
	g.player_pos=g.depot.pos(g.Depot.RADIO)
	g._interact()
	g.player_pos=g.depot.pos(g.Depot.DISPATCH)
	g._interact()
	check(g.dispatch_stage==1 and g.mode==g.Mode.CASEFILE and g.case_page==3,"dispatch handset opens the first return-line transcript")
	g._mode(g.case_return)
	g._interact()
	check(g.dispatch_stage==1,"re-reading the transcript does not resolve the call before the beacon")
	g._mode(g.case_return)
	g.player_pos=g.depot.pos(g.Depot.EXIT)
	g._interact()
	for d in g.CODE: g._keypad_digit(d)
	g._keypad_submit()
	g._physics_process(1.28)
	g.player_pos=g.depot.pos(g.Depot.BEACON)
	g._interact()
	g.player_pos=g.depot.pos(g.Depot.DISPATCH)
	g._interact()
	check(g.dispatch_stage==2 and g.case_page==3,"the still-open return line gets the second transcript after the beacon")
	g._mode(g.case_return)
	g.player_pos=g.depot.pos(g.Depot.EXIT)
	g._interact()
	check(g.mode==g.Mode.WIN and g.outcome=="return_line","answering the return line opens the third ending")
	quit(1 if fails else 0)
