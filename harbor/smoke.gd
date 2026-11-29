extends SceneTree
## Run using an isolated XDG_DATA_HOME; this exercises save and restore.
var failed := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL: " + label)
	else:
		print("PASS: " + label)

func key(code: Key, game: Node3D) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	game._input(event)

func _test() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var g := current_scene as Node3D
	g.set_physics_process(false)
	if "--require-sketchfab" in OS.get_cmdline_user_args():
		for slot in ["coupe", "lamp", "container", "signal","sedan","compact"]:
			check(int(g.city.imported_counts[slot]) > 0, "real Sketchfab model rendered in slot " + slot)
		for slot in ["spruce","broadleaf"]:
			check(int(g.city.forest.actual_counts[slot]) >= 26,"textured tree is instanced in park and woodland: "+slot)
		check(g.city.forest.draw_batches > 10,"woodland uses spatially grouped shared meshes")
		check(g.city.panorama_loaded and g.city.terrain_ready,"verified outdoor panorama and ground photo loaded")
		check(g.person.using_import and g.person.clip_states.size()==3,"actual avatar has separate idle, walk and run playback")
		if g.person.using_import:
			var rig := g.person.get_child(0).get_child(0) as Node3D
			check(rig.scale.y > 0.9 and rig.scale.y < 1.2 and absf(rig.position.y) < 0.08,"walker uses the authored standing height rather than the sideways bind AABB")
		check(g.city.imported_counts["sedan"] + g.city.imported_counts["compact"] == g.traffic.size(),"all street traffic uses downloaded vehicles")
	check(g.city.mounted_signs >= 16 and g.city.sign_materials.size() >= 9,"wall-mounted signage uses imported textures across town")
	check(g.city.sign_materials["vesper"].get_shader_parameter("art") is Texture2D,"Vesper sign face is a real artwork texture")
	check(g.city.crossing_signs == 5 and g.city.materials["shopglass"].albedo_texture is Texture2D,"real street signs and shop-window textures are installed")
	check(g.city.materials["wall1"].get_shader_parameter("roman_window") is Texture2D,"facades use the licensed window photo")
	check(g.city.obstacles.size() > 45 and g.traffic.size() == 8,"production entry point builds the city and moving traffic")
	check(g.city.blocked(Vector3(19,0,-102),0.33),"building collision geometry")
	check(not g.city.blocked(Vector3(-4,0,-30),1),"avenue is drivable")
	var t0: Vector3 = g.traffic[0]["car"].position
	g._traffic_tick(0.10)
	check(g.traffic[0]["car"].position.distance_to(t0) > 0.45,"traffic moves")
	var y0: float = g.charge
	var z0: float = g.car.position.z
	for i in range(44):
		g._drive(1.0/60.0,Vector2(0,-1),false,true)
	check(g.car.position.z < z0-3 and g.charge < y0,"drive forward and consume nitro")
	g.car.position = g.SPAWN
	g.car_velocity = Vector3.ZERO
	key(KEY_F,g)
	check(not g.driving and g.person.visible,"exit car from a stop")
	var walk0: Vector3 = g.person.position
	g._walk(0.14,Vector2(0,-1),false)
	check(g.person.position.distance_to(walk0)>0.4,"player moves on foot")
	check(g.person.movement_state=="walk","movement triggers walk animation")
	g._walk(0.045,Vector2(0,-1),true)
	check(g.person.movement_state=="run","sprinting switches to run animation")
	g._walk(0.045,Vector2.ZERO,false)
	check(g.person.movement_state=="idle","release returns to idle animation")
	key(KEY_P,g)
	check(g.get_viewport().scaling_3d_scale==1.0,"graphics profiles retain native pixel scale")
	key(KEY_P,g)
	check(not g.get_viewport().use_taa,"Ultra avoids temporal smear")
	key(KEY_E,g)
	check(g.driving and not g.person.visible,"re-enter from within reach")
	key(KEY_V,g)
	check(g.camera_mode==1,"wide chase camera toggles")
	key(KEY_V,g)
	check(g.camera_mode==0,"close chase camera toggles back")
	g.contract = 0
	g.gold = 0
	g.records = [0.0,0.0,0.0]
	key(KEY_E,g)
	check(g.active and g.checkpoint.visible and g.checkpoint_ix == 0,"keyboard starts a contract and shows checkpoint")
	var position: Vector3 = g.car.position
	var duration: float = g.timer
	key(KEY_ESCAPE,g)
	g._physics_process(0.3)
	check(g.map_open and g.pause_menu.visible and g.active and g.timer==duration and g.car.position==position,"pause map freezes the scene and does not abandon the job")
	g.pause_menu.show_tab(1)
	check(g.pause_menu.jobs_view.visible and not g.pause_menu.map_view.visible,"contracts tab replaces the atlas")
	g.pause_menu.show_tab(2)
	check(g.pause_menu.options_view.visible,"settings tab shows graphics controls")
	key(KEY_ESCAPE,g)
	check(not g.map_open and g.active,"return to streets resumes without resetting the job")
	g._abandon_from_map()
	check(not g.active and not g.checkpoint.visible,"explicit abandon returns to free roam")
	g._set_waypoint(Vector3(71,0,44))
	check(g.waypoint is Vector3 and (g.waypoint.x==60 or g.waypoint.z==60),"waypoint snaps to a street")
	check(g._navigation_path().size()>=2,"free roam GPS follows road grid")
	for n in range(g.waypoint_path.size()-1):
		check(g.waypoint_path[n].x==g.waypoint_path[n+1].x or g.waypoint_path[n].z==g.waypoint_path[n+1].z,"route segment stays on orthogonal roads")
	g._clear_waypoint()
	check(g._navigation_target()==null,"clearing waypoint removes free roam navigation")
	key(KEY_E,g)
	g.timer = 0.02
	g._physics_process(0.03)
	check(not g.active and g.timer == 0 and not g.checkpoint.visible,"timer expiry returns to free roam")
	for index in range(3):
		check(g.contract==index,"expected next route %d" % index)
		key(KEY_E,g)
		var route_size: int = g.route.size()
		var prev: Vector3 = g.SPAWN
		for dest: Vector3 in g.route:
			for sample in range(21):
				if g.city.blocked(prev.lerp(dest,float(sample)/20.0),1.15):
					check(false,"route %d crosses a solid block at %s" % [index+1,prev.lerp(dest,float(sample)/20.0)])
					break
			prev = dest
		for gate in range(route_size):
			var pos: Vector3 = g.route[gate]
			check(not g.city.blocked(pos,1.4),"route %d gate %d is on drivable ground" % [index+1,gate+1])
			g.car.position = pos+Vector3.UP*0.04
			g._physics_process(0.016)
		check(not g.active and g.records[index]>0.0,"route %d completes and records a time" % (index+1))
	check(g.gold>0 and g.contract==0,"all three payouts and progression")
	var sum: int = g.gold
	g.gold=0
	g._load_records()
	check(g.gold==sum and g.records[0]>0,"best times and credits reload from disk")
	await process_frame
	var job: Control = g.touch_buttons["USE"]
	var point := job.get_global_rect().get_center()
	key(KEY_C,g)
	check(g.credits.visible,"model credits opens")
	key(KEY_C,g)
	check(not g.credits.visible,"model credits closes")
	check(g._touch_key(point)=="USE","touch location maps to JOB")
	var touch := InputEventScreenTouch.new()
	touch.position = point
	touch.pressed = true
	g._input(touch)
	check(g.active,"touch starts job")
	touch.pressed = false
	g._input(touch)
	check(g.touches.is_empty(),"touch release is not sticky")
	var map_button: Control = g.touch_buttons["MAP"]
	var map_touch := InputEventScreenTouch.new()
	map_touch.position = map_button.get_global_rect().get_center()
	map_touch.pressed = true
	g._input(map_touch)
	check(g.map_open and g.active,"Android MAP button opens the atlas without cancelling")
	check(g.touches.is_empty(),"opening atlas clears held gameplay controls")
	g._toggle_pause()
	quit(1 if failed > 0 else 0)
