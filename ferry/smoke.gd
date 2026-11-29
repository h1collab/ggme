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
	check(g.mode==g.Mode.PLAY and not g.menu.visible,"main menu button starts the playable terminal")
	var move:=InputEventScreenTouch.new()
	move.index=4
	move.position=Vector2(190,492)
	move.pressed=true
	g._input(move)
	var swipe:=InputEventScreenDrag.new()
	swipe.index=4
	swipe.position=Vector2(190,408)
	g._input(swipe)
	var start:Vector3=g.player_pos
	g._physics_process(.2)
	check(g.player_pos.distance_to(start)>.4,"landscape touch movement")
	move.pressed=false
	g._input(move)
	check(g.touch_axis==Vector2.ZERO,"releasing movement clears input")
	await process_frame
	var flash:Control=g.action_buttons["LIGHT"]
	var press:=InputEventScreenTouch.new()
	press.index=8
	press.position=flash.get_global_rect().get_center()
	press.pressed=true
	g._input(press)
	check(not g.light_on,"touch flashlight button")
	g.player_pos=g.depot.pos(g.Depot.EXIT)
	g._interact()
	check(g.mode==g.Mode.PLAY and not g.broadcast,"cannot skip directly to the gate")
	for c in g.Depot.TAPES:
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
	check(g.mode==g.Mode.WIN,"boarding finishes the story")
	g._start()
	check(not g.broadcast and g.code_entry.is_empty() and not g.tapes.has(true),"replay resets progress")
	quit(1 if fails else 0)
