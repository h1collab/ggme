extends SceneTree

const Salvage = preload("res://backrooms/salvage.gd")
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
	game=Scene.instantiate()
	root.add_child(game)
	game.set_physics_process(false);game.set_process(false)
	await process_frame
	check(game.state==Game.State.TITLE,"Boot must show the title")
	check(game.archive_ui.visible and game.archive_ui.design==0,"Title has the field-recording layout")
	check(game.display_touch,"Landscape touch mode did not activate")
	game._begin()
	game._intro(1.1)
	var ceiling_height:=game.cam.position.y
	game._intro(3.51)
	check(game.fall_played and game.intro_radio and game.cam.position.y<ceiling_height-.8,"Dispatch call, opening impact and first-person fall")
	check(game.intro_arms.size()==2 and absf(game.cam.rotation.z)>.15,"Both arms and camera tilt")
	game._intro(5.15)
	check(game.intro_switched and game.zone==0 and game.cam.position.y<.45,"The character wakes at carpet height")
	game._intro(8.40)
	check(game.state==Game.State.PLAY and game.zone==0 and game.intro_arms.is_empty(),"Gameplay follows opening")
	check(game.saved_stage==0,"Level 0 saved")
	var m:=InputEventScreenTouch.new();m.index=2;m.pressed=true;m.position=Vector2(100,270);game._input(m)
	var s:=InputEventScreenTouch.new();s.index=4;s.pressed=true;s.position=Vector2(700,200);game._input(s)
	var d:=InputEventScreenDrag.new();d.index=2;d.position=Vector2(100,208);game._input(d)
	var old_yaw:=game.yaw
	d=InputEventScreenDrag.new();d.index=4;d.position=Vector2(700,200);d.relative=Vector2(45,15);game._input(d)
	check(game.movement.y<-.6 and game.yaw!=old_yaw,"Two-finger move and look should be independent")
	m.pressed=false;game._input(m)
	check(game.movement==Vector2.ZERO and game.look_id==4,"Release of move finger must not clear look")
	s.pressed=false;game._input(s)
	check(not game.world.zero_event.triggered and not game.torch_on,"Start with lights on and flashlight put away")
	walk(Vector2(6,18),false)
	check(not game.world.zero_event.triggered,"Blackout does not start on first entering Level 0")
	walk(Vector2(12.6,18),false)
	var event:=game.world.zero_event
	check(event.triggered and event.waves>0 and event.waves<5,"Stepping into the east corridor starts separate lamp groups")
	for i in 120: game._play_tick(Vector2.ZERO,false,1./60.)
	check(event.waves==5 and event.face.visible and event.intensity>.65 and event.burn==0.,"Five groups go dark before the smiler appears")
	check(game.world.breaker_env.ambient_light_energy<.035,"Level 0 loses its ambient and baked lighting")
	walk(Vector2(19.0,18),false)
	var light:=InputEventScreenTouch.new();light.index=8;light.pressed=true
	light.position=game.light_button.get_global_rect().get_center()
	game._input(light)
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
	check(game.world.breaker_env.ambient_light_energy>.40,"Ceiling circuits restore after encounter")
	game._title()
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
				if game.state==Game.State.READING: game._mode(Game.State.PLAY)
	check(game.unlocked==7,"All three Nora recordings were archived")
	game._archive(Game.State.PLAY,3)
	check(game.state==Game.State.ARCHIVE and game.archive_page==3 and game._archive_count()==3,"Unfound archive entry remains locked")
	game._mode(Game.State.PLAY)
	approach(finish)
	press_use()
	check(game.state==Game.State.TRANSIT and game.next_stage==1,"Level 0 must open into Level !")
	game._transit(1.5)
	check(game.zone==1 and game.saved_stage==1,"Level ! checkpoint")
	for cart in World.COURSE:
		check(not game.world.walkable(cart),"Medical cart must block movement")
		check(game.world.walkable(Vector2(-signf(cart.x)*1.40,cart.y)),"Medical cart needs running gap")
	for tick in 350:
		if game.deaths>0: break
		game.grace=maxf(0,game.grace-1./60.)
		game._play_tick(Vector2.ZERO,false,1./60.)
	check(game.deaths==1 and game.zone==1 and game.position2==game.world.spawn,"Getting caught restarts the chase")
	for cart in World.COURSE:
		var x: float=-signf(cart.x)*1.44
		walk(Vector2(x,cart.y-3.40),true)
		walk(Vector2(x,cart.y+1.81),true)
	walk(Vector2(0,125.1),true)
	check(game.deaths==1 and game.state==Game.State.TRANSIT and game.next_stage==2,"Full chase can be completed without shortcuts")
	check(game.dialogue_flag==2,"Both red hallway announcements play before the steel door")
	game._transit(1.5)
	check(game.state==Game.State.PLAY and game.zone==2 and game.saved_stage==2,"Level 1 checkpoint")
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
	check(game.state==Game.State.LIFT and game.zone==3 and game.world.lift_floor.text=="01","Lift cutscene renders a cabin and floor counter")
	game._lift_tick(4.8)
	check(game.world.lift_floor.text=="--" and "GROUND" in game.subtitle.text,"Nora warns about the wrong caller")
	game._lift_tick(7.1)
	check(game.world.lift_floor.text=="G","The lift receives the Ground call")
	check(absf(game.world.lift_panels[0].position.x)<.64,"Doors close while the cabin is moving")
	game._lift_tick(10.0)
	check(game.world.lift_floor.text=="94" and absf(game.world.lift_panels[0].position.x)>1.45,"Lift opens at 94 with daylight")
	game._lift_tick(12.0)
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
	walk(house+Vector2(0.,.9),false)
	walk(house+Vector2(1.72,.16),false)
	game.yaw=-1.
	game._refresh()
	var before_tape:=game.position2
	check(game._near().get("kind","")=="field_future","Second tape is playable at the opposite cabinet")
	press_use()
	check(game.state==Game.State.FUTURE and game.future_stamp.visible and not game.controls.visible,"Tape takes over camera and controls")
	game._future_tick(3.)
	var first_cam:=game.cam.position
	check("03:17:45" in game.future_stamp.text and "MAR. 08 1991" in game.future_stamp.text,"Time appears in large white text for the following day")
	game._future_tick(8.)
	check(game.cam.position.distance_to(first_cam)>1.3 and game.future_chapter==1 and game.future.actor.visible and "Nora" in game.future_caption.text,"Future plays a second shot with a moving protagonist")
	game._future_tick(15.)
	check(game.state==Game.State.PLAY and game.position2==before_tape and game.future==null and not game.future_stamp.visible,"Film finishes at the same player position and clears overlays")
	press_use()
	game.future_exit.pressed.emit()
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
	check(game.state==Game.State.END and game.field_done,"Station completes Level 94")
	var continued:=false
	for line in game.core.get_children():
		if line is Label and line.text=="TO BE CONTINUED": continued=true
	check(continued,"Specific ending text")
	game.saved_stage=-1;game.unlocked=0;game.field_done=false
	game._load_save()
	check(game.saved_stage==94 and game.field_done and game.unlocked==31,"Persistent field ending and five archive entries")
	game._continue()
	check(game.state==Game.State.END,"Completed field checkpoint returns to the end card")
	var cfg:=ConfigFile.new()
	cfg.set_value("game","stage",3);cfg.set_value("game","archive_mask",15)
	cfg.set_value("options","reduced_motion",true);cfg.set_value("options","sound",false)
	cfg.save(Game.SAVE_PATH)
	game._load_save()
	check(game.saved_stage==-1 and game.chapter_one_done and not game.field_done and game.unlocked==15 and game.reduced and not game.selected_music,"Legacy completed chapter separates completion from Level 94 and retains options")
	game._continue()
	check(game.state==Game.State.LIFT,"Legacy completed save resumes through upgraded lift")
	_salvage_smoke()
	game.sound.bed.stop();game.sound.fx.stop();game.sound.foot.stop()
	print("Backrooms smoke: %d checks, %d failures."%[checks,failures])
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)

func press_use() -> void:
	var event:=InputEventScreenTouch.new();event.index=6;event.pressed=true
	event.position=game.use_button.get_global_rect().get_center()
	game._input(event)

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
	for i in (2100 if game.zone==94 else 340):
		var delta:=goal-game.position2
		if delta.length()<.120 or game.state!=Game.State.PLAY: return
		game.grace=maxf(0,game.grace-1./60.)
		game._play_tick(delta.normalized().rotated(game.yaw),running,1./60.)
		check(game.world.walkable(game.position2),"Player movement must never enter solid geometry")
	check(false,"Route blocked where moving to "+str(goal)+" from "+str(game.position2))


func _press_menu(label: String) -> bool:
	for node in game.core.get_children():
		if node is Button and label in node.text:
			node.pressed.emit()
			return true
	return false

func _salvage_smoke() -> void:
	game._title()
	check(_press_menu("OTHER MODES") and game.state==Game.State.MODES,"Treasure Hunt has a separate title entry")
	for map_id in Salvage.MAPS.size():
		var map_data: Dictionary=Salvage.MAPS[map_id]
		check(_press_menu(map_data.name) and game.zone==Salvage.ZONE and game.world.salvage_map==map_id,"Each menu button loads its own map")
		check(game.world.map==map_data.layout and game.world.hunter==null,"Hunt maps are distinct and have no creatures")
		check(game.scan_button.visible and game.map_button.visible and game.salvage_stats.visible,"Mobile shows scan, map, time, bank and inventory")
		var loot: Array[Dictionary]=[]
		var dock: Dictionary={}
		var gate: Dictionary={}
		var tiers: Dictionary={}
		for item in game.world.items:
			match item.kind:
				"loot":
					loot.append(item)
					tiers[item.tier]=true
					check(not game.world.route(game.world.cell(game.world.spawn),game.world.cell(item.at)).is_empty(),"Every randomized chest has a route")
					check(game.world.walkable(item.at+Vector2(-.78,0.)),"Each chest can be approached")
				"deposit": dock=item
				"extract": gate=item
		check(loot.size()==8 and tiers.size()==3 and not dock.is_empty() and not gate.is_empty(),"Eight chests of three types, plus dock and exit")
		for cell in map_data.sites:
			var p: Vector2=game.world.center(cell)
			check(not game.world.route(game.world.cell(game.world.spawn),cell).is_empty() and game.world.walkable(p+Vector2(.77,-.82)),"Every potential spawn can be reached in all three layouts")
		for x in range(60,121,2):
			check(game.world.walkable(Vector2(x*.10,game.world.spawn.y)),"Return dock does not block the main aisle")
		var scan:=InputEventScreenTouch.new();scan.index=12;scan.pressed=true
		scan.position=game.scan_button.get_global_rect().get_center()
		game._input(scan)
		check(game.salvage.scan>0. and "CACHE" in game._salvage_scan_text(),"Touch scan yields a cache distance and direction")
		var clock:=game.salvage.left
		scan.position=game.map_button.get_global_rect().get_center()
		game._input(scan)
		var board: Salvage.Blueprint
		for n in game.core.get_children():
			if n is Salvage.Blueprint: board=n
		check(game.state==Game.State.BLUEPRINT and board!=null and board.layout==map_data.layout and board.player==game.position2/World.CELL,"Touch opens correct map with player marker")
		game._physics_process(2.)
		check(game.salvage.left==clock,"Looking at the map pauses the clock")
		check(_press_menu("BACK TO HUNT") and game.state==Game.State.PLAY,"Resume from the map")
		_hunt_touch(gate,Vector2(0,1),0.)
		check(game.state==Game.State.PLAY and "LOCKED" in game.subtitle.text,"Exit denies extraction before quota")
		for i in [3,4,6,5]:
			var chest: Salvage.Chest=loot[i].node
			_hunt_touch(loot[i],Vector2(-.78,0),-PI/2)
			check(chest.opening and chest.open_fraction==0. and not loot[i].taken and not chest.treasure.visible,"First tap unlatches, does not pick up")
			for frame in 9: game._play_tick(Vector2.ZERO,false,1./60.)
			check(chest.phase==0 and not chest.treasure.visible and absf(chest.lid_angle)<.01 and game.chest_status.visible,"Latch stage hides the loot and keeps the lid closed")
			_hunt_touch(loot[i],Vector2(-.78,0),-PI/2)
			check(not loot[i].taken,"Repeated tap during animation cannot collect the reward early")
			for frame in 25: game._play_tick(Vector2.ZERO,false,1./60.)
			check(chest.lid_angle<-.4,"Main hinged motion starts before the reveal finishes")
			for frame in 52: game._play_tick(Vector2.ZERO,false,1./60.)
			check(chest.open_fraction==1. and chest.treasure.visible and chest.bloom.visible and loot[i].name in game.chest_card.text,"Final phase reveals the physical loot and its value before pickup")
			check(absf(chest.lid.rotation.y)>1.4 if loot[i].tier==1 else absf(chest.lid.rotation.x)>1.7,"Safe swings horizontally while other lids lift up")
			if loot[i].tier==1: check(chest.treasure.position.z>chest.depth*.5+.20,"Safe reward moves clear of the solid roof")
			_hunt_touch(loot[i],Vector2(-.78,0),-PI/2)
		check(game.salvage.slots==3 and game.salvage.bank==0 and loot[3].taken and loot[3].node.visible and not loot[3].node.treasure.visible,"Taking fills the bag and leaves an empty open chest")
		check(not loot[5].taken and loot[5].node.treasure.visible and "BAG FULL" in game.subtitle.text,"Fourth item stays in the open chest when the bag is full")
		_hunt_touch(dock,Vector2(0,1),0.)
		check(game.salvage.bank==502 and game.salvage.slots==0 and game.salvage.ready_to_leave(),"Dock banks 502 credits and enables the lift")
		_hunt_touch(gate,Vector2(0,1),0.)
		check(game.state==Game.State.SALVAGE_END and game.salvage.won and game.salvage_best==502,"Each map can be cleared")
		check(_press_menu("CHANGE MAP"),"Can select another map after extraction")
	game._start_salvage()
	check(game.salvage.left==Salvage.LIMIT and game.salvage.bank==0 and game.salvage.slots==0,"Retry resets the round")
	game.enemy=game.position2;game.grace=0.
	game._play_tick(Vector2.ZERO,false,1./60.)
	check(game.state==Game.State.PLAY,"No hidden pursuit or contact loss")
	game.salvage.left=.01
	game._play_tick(Vector2.ZERO,false,1./60.)
	check(game.state==Game.State.SALVAGE_END and not game.salvage.won and game.salvage_best==502,"Time-out loses and leaves saved best alone")
	game._title()
	game._load_save()
	check(game.saved_stage==-1 and game.chapter_one_done and game.unlocked==15 and game.salvage_best==502,"Hunt best persists without taking over the campaign save")

func _hunt_touch(item: Dictionary,offset: Vector2,angle: float) -> void:
	game.position2=item.at+offset
	game.yaw=angle
	game._refresh()
	check(game.use_button.visible and game._near().get("at")==item.at,"Hunt action is reachable: "+item.kind)
	press_use()
