extends Node3D

const City = preload("res://harbor/city.gd")
const Car = preload("res://harbor/car.gd")
const Radar = preload("res://harbor/radar.gd")
const Walker = preload("res://harbor/walker.gd")
const Quality = preload("res://harbor/quality.gd")
const PauseMenu = preload("res://harbor/pause_menu.gd")
var pause_menu: Control
var map_open := false
var pause_audio_muted := false
var waypoint: Variant
var waypoint_path: Array = []
var landmark_banner: Label
var control_hint: Label
var last_district := ""
var district_time := 0.0
var quality := Quality.new()
var hud_elapsed := 0.0
const TITLE := ["01 / NIGHT DELIVERY","02 / QUAYSIDE SPRINT","03 / LAST LIGHT"]
const TIMES := [54.0, 67.0, 78.0]
const ROUTES := [
	[Vector3(-4,0,-30),Vector3(-4,0,-59),Vector3(36,0,-64),Vector3(61,0,-64),Vector3(64,0,-22),Vector3(65,0,-4)],
	[Vector3(-4,0,-21),Vector3(0,0,-60),Vector3(40,0,-64),Vector3(117,0,-64),Vector3(124,0,-22),Vector3(124,0,35),Vector3(119,0,60),Vector3(81,0,64),Vector3(32,0,64)],
	[Vector3(-4,0,-25),Vector3(-4,0,-95),Vector3(2,0,-119),Vector3(39,0,-124),Vector3(120,0,-123),Vector3(124,0,-77),Vector3(124,0,-3),Vector3(86,0,4),Vector3(35,0,4),Vector3(4,0,4),Vector3(0,0,22)],
]
const SPAWN := Vector3(-4,0.035,24)
const SAVE := "user://neon_harbor_records.cfg"

var city: Node3D
var car: Node3D
var person: Node3D
var cam: Camera3D
var radar: Control
var checkpoint: Node3D
var ring: MeshInstance3D
var screen: Control
var contract_line: Label
var status_line: Label
var nav_line: Label
var speed_line: Label
var charge_line: Label
var nitro_bar: ColorRect
var nitro_track: ColorRect
var tuning_text: Label
var camera_mode := 0
var action_line: Label
var toast_line: Label
var touch_ui: Control
var credits: Panel
var engine: AudioStreamPlayer
var beep: AudioStreamPlayer
var car_velocity := Vector3.ZERO
var car_yaw := 0.0
var facing := 0.0
var cam_yaw := 0.0
var driving := true
var desired_cam := Vector3.ZERO
var traffic: Array[Dictionary] = []
var route: Array = []
var contract := 0
var timer := 0.0
var elapsed := 0.0
var checkpoint_ix := 0
var active := false
var gold := 0
var charge := 0.85
var drift_points := 0.0
var toast_seconds := 0.0
var clock := 0.0
var hit_cd := 0.0
var records := [0.0,0.0,0.0]
var touches := {}
var touch_buttons := {}
var touch_enabled := false
var render_check := false

func _ready() -> void:
	city = City.new()
	add_child(city)
	city.build()
	car = Car.new()
	add_child(car)
	car.construct(city, Color("#2dacc0"),true)
	car.position = SPAWN
	person = _person()
	person.visible = false
	person.pause_motion()
	cam = Camera3D.new()
	cam.fov = 67
	cam.far = 990
	add_child(cam)
	cam.current = true
	_make_checkpoint()
	touch_enabled = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	_make_hud()
	_make_traffic()
	_make_audio()
	_load_records()
	pause_menu = PauseMenu.new()
	screen.add_child(pause_menu)
	pause_menu.construct(self)
	touch_ui.visible = touch_enabled
	quality.load_choice(touch_enabled)
	if "--capture-4k" in OS.get_cmdline_user_args():
		quality.index = 2
	quality.apply(self,false)
	_update_camera(1.0)
	_message("Free roam  ·  E / JOB to start a contract",6.0)
	render_check = ("--capture" in OS.get_cmdline_user_args() or "--capture-4k" in OS.get_cmdline_user_args()) and DisplayServer.get_name() != "headless"
	if render_check:
		if "--preview-contract" in OS.get_cmdline_user_args(): _start_contract()
		call_deferred("_capture")

func _capture() -> void:
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	if "--capture-4k" in OS.get_cmdline_user_args():
		var still := get_viewport().get_texture().get_image()
		if still.get_size()!=Quality.UHD:
			push_error("Expected a native 3840x2160 render, got "+str(still.get_size()))
			get_tree().quit(2)
			return
		still.save_png("/tmp/neon-harbor-native-4k.png")
		print("Verified native render size: ",still.get_size())
		get_tree().quit()
		return
	get_viewport().get_texture().get_image().save_png("/tmp/neon-harbor-preview.png")
	set_physics_process(false)
	screen.hide()
	cam.position = Vector3(-3.4,2.72,23.25)
	cam.look_at(Vector3(-10.3,3.05,18.1),Vector3.UP)
	cam.fov = 58.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/neon-harbor-signs.png")
	cam.position = Vector3(-5.15,2.08,12.15)
	cam.look_at(Vector3(-7.50,2.76,7.45),Vector3.UP)
	cam.fov = 64.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/neon-harbor-intersection.png")
	cam.position = Vector3(-111,2.64,84)
	cam.look_at(Vector3(-85,2.75,102),Vector3.UP)
	cam.fov = 65
	checkpoint.hide()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/neon-harbor-woodland.png")
	person.position = Vector3(-6.25,0.04,2.7)
	person.rotation.y = -PI*0.5
	person.show()
	person.locomotion(0.17,4.4,false)
	if person.using_import:
		person.animation_player.advance(0.26)
	if traffic.size()>0:
		var vehicle: Node3D = traffic[0]["car"]
		vehicle.position = Vector3(1.7,0.04,-0.2)
		vehicle.rotation.y = -PI/2
		vehicle.show()
	cam.position = Vector3(-9.1,2.15,6.35)
	cam.look_at(Vector3(-3.0,1.0,0.7),Vector3.UP)
	cam.fov = 59
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/neon-harbor-on-foot.png")
	screen.show()
	_set_waypoint(Vector3(116,0,63))
	_toggle_pause()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/neon-harbor-city-atlas.png")
	get_tree().quit()

func _person() -> Node3D:
	var walker := Walker.new()
	add_child(walker)
	walker.construct(city)
	return walker

func _make_checkpoint() -> void:
	checkpoint = Node3D.new()
	add_child(checkpoint)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 3.55
	hoop.outer_radius = 3.70
	hoop.rings = 32
	hoop.ring_segments = 10
	ring = city.piece(checkpoint,hoop,Vector3(0,3.55,0),city.materials["teal"],Vector3(PI/2,0,0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pole := CylinderMesh.new()
	pole.top_radius = 0.065
	pole.bottom_radius = 0.065
	pole.height = 4.4
	var left: MeshInstance3D = city.piece(checkpoint,pole,Vector3(-3.55,2.2,0),city.materials["teal"])
	var right: MeshInstance3D = city.piece(checkpoint,pole,Vector3(3.55,2.2,0),city.materials["teal"])
	left.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	right.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var marker := Label3D.new()
	marker.position.y = 8.1
	marker.text = ""
	marker.font_size = 40
	marker.pixel_size = 0.025
	marker.modulate = Color("#b3fff3")
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	checkpoint.add_child(marker)
	checkpoint.hide()

func _make_traffic() -> void:
	var paths := [
		[Vector3(-124,0,-124),Vector3(-124,0,124),Vector3(124,0,124),Vector3(124,0,-124)],
		[Vector3(-55,0,-64),Vector3(64,0,-64),Vector3(64,0,64),Vector3(-55,0,64)],
		[Vector3(-116,0,4),Vector3(116,0,4),Vector3(116,0,-56),Vector3(-116,0,-56)],
		[Vector3(-4,0,116),Vector3(-4,0,-116),Vector3(-64,0,-116),Vector3(-64,0,116)],
	]
	var tints := ["#b2676c","#546a92","#bc8b55","#808998","#8a5b86","#477762","#d9a979","#372d54"]
	for i in range(8):
		var path: Array = paths[i%4]
		var vehicle := Car.new()
		add_child(vehicle)
		vehicle.construct(city, Color(tints[i]),false,"sedan" if i%3==0 else "compact")
		var from: Vector3 = path[0 if i < 4 else 2]
		var next: int = 1 if i < 4 else 3
		vehicle.position = from.lerp(path[next],0.26+float(i%4)*0.105)
		vehicle.position.y = 0.036
		var delta: Vector3 = path[next]-from
		vehicle.rotation.y = atan2(-delta.x,-delta.z)
		traffic.append({"car":vehicle,"path":path,"next":next,"speed":8.0+float(i%4)*1.25})

func _traffic_tick(dt: float) -> void:
	for t in traffic:
		var vehicle: Node3D = t["car"]
		var dest: Vector3 = t["path"][t["next"]]
		dest.y = vehicle.position.y
		var dir: Vector3 = dest-vehicle.position
		var step: float = t["speed"]*dt
		var focus: Vector3 = car.position if driving else person.position
		var max_visual := 102.0 if quality.index==0 else 190.0
		var nearby := focus.distance_squared_to(vehicle.position) <= max_visual * max_visual
		vehicle.visible = nearby
		if dir.length_squared() <= step*step:
			vehicle.position = dest
			t["next"] = (int(t["next"])+1)%t["path"].size()
		else:
			vehicle.position += dir.normalized()*step
			var target := atan2(-dir.x,-dir.z)
			var yaw := lerp_angle(vehicle.rotation.y,target,minf(1.0,dt*4))
			if nearby:
				vehicle.animate(yaw,t["speed"],0,dt)
			else:
				vehicle.rotation.y = yaw

func _make_audio() -> void:
	engine = AudioStreamPlayer.new()
	engine.stream = _tone(1.0,true)
	engine.volume_db = -23.0
	add_child(engine)
	engine.play()
	beep = AudioStreamPlayer.new()
	beep.stream = _tone(0.32,false)
	beep.volume_db = -16.0
	add_child(beep)

func _tone(length: float, loop: bool) -> AudioStreamWAV:
	var out := AudioStreamWAV.new()
	out.mix_rate = 16000
	out.format = AudioStreamWAV.FORMAT_16_BITS
	var count := int(out.mix_rate*length)
	var samples := PackedByteArray()
	samples.resize(count*2)
	for i in range(count):
		var t := float(i)/out.mix_rate
		var val := 0.0
		if loop:
			val = sin(TAU*43*t)*0.37+sin(TAU*86*t)*0.12+sin(TAU*129*t)*0.07
		else:
			val = (sin(TAU*630*t)+sin(TAU*944*t)*0.42)*minf(1.0,t*180)*exp(-t*13)*0.52
		samples.encode_s16(i*2,int(val*26000))
	out.data = samples
	if loop:
		out.loop_mode = AudioStreamWAV.LOOP_FORWARD
		out.loop_end = count
	return out

func _load_records() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return
	gold = maxi(0,int(cfg.get_value("garage","credits",0)))
	contract = clampi(int(cfg.get_value("garage","next",0)),0,2)
	for i in range(3):
		records[i] = maxf(0,float(cfg.get_value("records",str(i),0.0)))

func _save_records() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("garage","credits",gold)
	cfg.set_value("garage","next",contract)
	for i in range(3):
		cfg.set_value("records",str(i),records[i])
	cfg.save(SAVE)

func _start_contract() -> void:
	if not driving:
		_message("Get back in the car first",2.5)
		return
	car.position = SPAWN
	car_velocity = Vector3.ZERO
	car_yaw = 0
	cam_yaw = 0
	cam.position = SPAWN + Vector3(0,2.15,6.0)
	active = true
	timer = TIMES[contract]
	elapsed = 0.0
	drift_points = 0.0
	charge = 0.85
	route = ROUTES[contract]
	checkpoint_ix = 0
	_next_checkpoint()
	_message(TITLE[contract] + "  /  GO!",3.0)
	beep.play()

func _next_checkpoint() -> void:
	if not active or checkpoint_ix >= route.size():
		checkpoint.hide()
		return
	var at: Vector3 = route[checkpoint_ix]
	checkpoint.position = at
	var last: Vector3 = SPAWN if checkpoint_ix == 0 else route[checkpoint_ix-1]
	var leg := at-last
	checkpoint.rotation.y = atan2(leg.x,leg.z)
	checkpoint.show()

func _hit_checkpoint() -> void:
	checkpoint_ix += 1
	beep.pitch_scale = 1.0 + float(checkpoint_ix)*0.037
	beep.play()
	if checkpoint_ix < route.size():
		charge = minf(1.0,charge+0.17)
		_next_checkpoint()
		return
	active = false
	checkpoint.hide()
	var best := float(records[contract])
	var faster := best <= 0.0 or elapsed < best
	if faster:
		records[contract] = elapsed
	var payout := 150 + contract*125 + int(maxf(0,timer)*4) + int(drift_points/80)
	gold += payout
	_message(("NEW BEST  /  " if faster else "DELIVERED  /  ")+"%.1fs  +%d CR" % [elapsed,payout],6)
	contract = (contract+1)%3
	_save_records()

func _interact() -> void:
	if not driving:
		if person.position.distance_to(car.position) <= 3.5:
			_switch_driver()
		else:
			_message("Walk back to the coupe to drive",2.6)
	elif not active:
		_start_contract()
	else:
		_message("Follow the cyan checkpoints  /  R to restart",2.8)

func _switch_driver() -> void:
	if driving:
		if car_velocity.length() > 2.0:
			_message("Brake to a stop before exiting",2.1)
			return
		if active:
			_message("Finish or cancel this contract first",2.1)
			return
		var offset := Vector3.RIGHT.rotated(Vector3.UP,car_yaw)*2.45
		var exit := car.position+offset
		if city.blocked(exit,0.5):
			exit = car.position-offset
		if city.blocked(exit,0.5):
			_message("Park with space beside the car",2.1)
			return
		person.position = exit
		person.rotation.y = car_yaw
		facing = car_yaw
		car_velocity = Vector3.ZERO
		person.show()
		driving = false
		_message("ON FOOT  /  E or F near your coupe to drive",3.3)
	elif person.position.distance_to(car.position) <= 3.5:
		driving = true
		person.hide()
		person.pause_motion()
		_message("DRIVING  /  E starts the next contract",2.5)
	else:
		_message("Your coupe is marked on the radar",2.3)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode==KEY_TAB or event.physical_keycode==KEY_ESCAPE):
		if credits.visible:
			_toggle_credits()
		else:
			_toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if map_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_E: _interact()
			KEY_F: _switch_driver()
			KEY_R:
				if driving: _start_contract()

			KEY_C: _toggle_credits()
			KEY_V: _toggle_camera()
			KEY_P: _toggle_quality()
			KEY_M:
				engine.stream_paused = not engine.stream_paused
				beep.volume_db = -80 if engine.stream_paused else -16
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			_touch_once(event.position)
		else:
			touches.erase(event.index)
	if event is InputEventScreenDrag and touches.has(event.index):
		touches[event.index] = event.position

func _touch_key(pos: Vector2) -> String:
	var p := screen.get_global_transform_with_canvas().affine_inverse()*pos
	for name in touch_buttons:
		if touch_buttons[name].get_global_rect().has_point(p):
			return name
	return ""

func _touch_once(pos: Vector2) -> void:
	match _touch_key(pos):
		"INFO": _toggle_credits()
		"CAM": _toggle_camera()
		"GFX": _toggle_quality()
		"MAP": _toggle_pause()
		"USE": _interact()
		"EXIT": _switch_driver()
		"RETRY":
			if driving:
				if active:
					active = false
					checkpoint.hide()
					_message("CONTRACT CANCELLED  /  Free roam",2.8)
				else:
					_start_contract()

func _touch_hold(name: String) -> bool:
	for point in touches.values():
		if _touch_key(point) == name:
			return true
	return false

func _physics_process(dt: float) -> void:
	if credits.visible or map_open:
		return
	clock += dt
	hit_cd = maxf(0,hit_cd-dt)
	var input := Input.get_vector("move_left","move_right","move_forward","move_back")
	if _touch_hold("LEFT"): input.x = -1
	if _touch_hold("RIGHT"): input.x = 1
	if _touch_hold("GO"): input.y = -1
	if _touch_hold("BRAKE"): input.y = 1
	var handbrake := Input.is_physical_key_pressed(KEY_SPACE) or _touch_hold("DRIFT")
	var boost := Input.is_physical_key_pressed(KEY_SHIFT) or _touch_hold("BOOST")
	if driving:
		_drive(dt,input,handbrake,boost)
	else:
		_walk(dt,input,boost)
	_traffic_tick(dt)
	if active:
		timer -= dt
		elapsed += dt
		if timer <= 0:
			timer = 0
			active = false
			checkpoint.hide()
			_message("TIME UP  /  Press E or tap JOB to retry",5)
		elif car.position.distance_to(route[checkpoint_ix]) < 6.2:
			_hit_checkpoint()
	if active:
		ring.position.y = 3.55+sin(clock*3.2)*0.25
	_update_camera(dt)
	_update_hud(dt)

func _drive(dt: float, axis: Vector2, brake: bool, boost: bool) -> void:
	var forward := Vector3(0,0,-1).rotated(Vector3.UP,car_yaw)
	var speed := car_velocity.dot(forward)
	var nitro := boost and charge > 0.035 and axis.y < -0.24 and speed > 5.0 and not brake
	if nitro:
		charge = maxf(0.0,charge-dt*0.33)
	else:
		charge = minf(1.0,charge+dt*(0.021 if brake else 0.013))
	if absf(speed) > 0.4:
		car_yaw -= axis.x * signf(speed) * dt * (1.82 if brake else 1.32) * clampf(absf(speed)/5,0.35,1.0)
	forward = Vector3(0,0,-1).rotated(Vector3.UP,car_yaw)
	var throttle := -axis.y
	if throttle > 0:
		speed = move_toward(speed,44.0 if nitro else 31.0,dt*(28.0 if nitro else 13.5))
	elif throttle < 0:
		speed = move_toward(speed,0.0 if speed > 1.25 else -9.0,dt*(26.0 if speed > 1.25 else 9.0))
	else:
		speed = move_toward(speed,0,dt*4.2)
	if brake:
		speed = move_toward(speed,0,dt*6.6)
	var side := Vector3.RIGHT.rotated(Vector3.UP,car_yaw)
	var drift := car_velocity.dot(side)
	if brake and absf(axis.x)>0.25 and absf(speed)>9:
		drift_points += absf(drift)*dt*32
	var grip := 1.25 if brake else 7.0
	car_velocity = forward*speed + side*lerpf(drift,0.0,minf(1.0,grip*dt))
	var next := car.position+car_velocity*dt
	var crash: bool = city.blocked(next+forward*1.40,0.97) or city.blocked(next-forward*1.33,0.97)
	if not crash:
		for t in traffic:
			var other: Node3D = t["car"]
			if next.distance_squared_to(other.position)<7.05 and next.distance_squared_to(other.position)<car.position.distance_squared_to(other.position)-0.005:
				crash = true
				break
	if crash:
		if car_velocity.length()>6 and hit_cd<=0:
			_message("CONTACT  /  Ease off and straighten",1.45)
			hit_cd = 1.1
		car_velocity *= -0.23
	else:
		car.position = next
	car.animate(car_yaw,speed,clampf(drift/7.0,-1,1),dt)
	engine.pitch_scale = clampf(0.63+car_velocity.length()*0.055,0.65,2.75)
	engine.volume_db = lerpf(engine.volume_db,-15.0 if nitro else (-21.5 if absf(throttle)>0.1 else -30),dt*6.0)

func _walk(dt: float, axis: Vector2, sprint: bool) -> void:
	var start: Vector3 = person.position
	var step := Vector3(axis.x,0,axis.y)
	var moving := step.length_squared()>0.02
	if moving:
		var target := person.position+step.normalized()*dt*(7.1 if sprint else 4.4)
		if not city.blocked(Vector3(target.x,target.y,person.position.z),0.33):
			person.position.x = target.x
		if not city.blocked(Vector3(person.position.x,target.y,target.z),0.33):
			person.position.z = target.z
		facing = lerp_angle(facing,atan2(-step.x,-step.z),minf(1,dt*9))
	person.rotation.y = facing
	person.locomotion(dt,person.position.distance_to(start)/maxf(dt,0.0001),sprint)
	engine.volume_db = lerpf(engine.volume_db,-46.0,dt*6.0)

func _toggle_pause() -> void:
	map_open = not map_open
	touches.clear()
	pause_menu.visible = map_open
	if map_open:
		pause_audio_muted = engine.stream_paused
		engine.stream_paused = true
		person.pause_motion()
		pause_menu.show_tab(0)
	else:
		engine.stream_paused = pause_audio_muted
		_update_hud(0.06)

func _abandon_from_map() -> void:
	if not active:
		return
	active = false
	checkpoint.hide()
	_message("Contract abandoned  /  Free roam",3.3)
	_refresh_route()
	pause_menu.refresh()

func _district(at: Vector3) -> String:
	if at.x > 72.0:
		return "PORTO INDUSTRIALE"
	if at.x < -58.0 and at.z > 62.0:
		return "GIARDINI DEL LAGO"
	if at.z < -16.0:
		return "CITTÀ VECCHIA"
	return "CENTRO"

func _nearest_grid(n: float) -> float:
	return clampf(roundf(n/60.0)*60.0,-120.0,120.0)

func _snap_road(at: Vector3) -> Vector3:
	var x := _nearest_grid(at.x)
	var z := _nearest_grid(at.z)
	if absf(x-at.x) < absf(z-at.z):
		return Vector3(x,0,clampf(at.z,-130.0,130.0))
	return Vector3(clampf(at.x,-130.0,130.0),0,z)

func _set_waypoint(at: Vector3) -> void:
	waypoint = _snap_road(at)
	_refresh_route()
	if is_instance_valid(pause_menu):
		pause_menu.refresh()

func _clear_waypoint() -> void:
	waypoint = null
	waypoint_path.clear()
	if is_instance_valid(pause_menu):
		pause_menu.refresh()

func _refresh_route() -> void:
	if not waypoint is Vector3:
		return
	var pos: Vector3 = car.position if driving else person.position
	var start := _snap_road(pos)
	var end: Vector3 = waypoint
	var a := Vector3(_nearest_grid(start.x),0,_nearest_grid(start.z))
	var b := Vector3(_nearest_grid(end.x),0,_nearest_grid(end.z))
	var plan: Array = [start,end] if is_equal_approx(start.x,end.x) or is_equal_approx(start.z,end.z) else [start,a,Vector3(a.x,0,b.z),b,end]
	waypoint_path = []
	for p in plan:
		if waypoint_path.is_empty() or waypoint_path.back().distance_squared_to(p)>0.5:
			waypoint_path.append(p)

func _navigation_target() -> Variant:
	if active:
		return route[checkpoint_ix]
	return waypoint

func _navigation_path() -> Array:
	if active:
		var start: Vector3 = car.position
		return [start]+route.slice(checkpoint_ix)
	return waypoint_path

func _toggle_quality() -> void:
	quality.index = (quality.index+1)%3
	var label := quality.apply(self)
	quality.save_choice()
	_message(label,3.0)

func _toggle_camera() -> void:
	camera_mode = (camera_mode+1)%2
	_message("Close chase camera" if camera_mode == 0 else "Wide chase camera",1.4)

func _update_camera(dt: float) -> void:
	var focus: Vector3 = car.position if driving else person.position
	var heading := car_yaw if driving else 0.0
	cam_yaw = lerp_angle(cam_yaw,heading,1.0-exp(-dt*(5.4 if driving else 6.0)))
	var back := Vector3.BACK.rotated(Vector3.UP,cam_yaw)
	var s := car_velocity.length()
	var wide := camera_mode == 1
	var distance := ((8.0 if wide else 5.9)+minf(s*0.037,1.38)) if driving else 4.65
	var height := (3.18 if wide else 2.07) if driving else 2.86
	var side := Vector3.RIGHT.rotated(Vector3.UP,cam_yaw)
	var slip := clampf(car_velocity.dot(side)*0.066,-0.53,0.53)
	desired_cam = focus + back*distance + Vector3.UP*height - side*slip
	var edge := desired_cam
	for i in range(6):
		if not city.blocked(edge,0.23): break
		edge = edge.lerp(focus+Vector3.UP*3.9,0.33)
	cam.position = cam.position.lerp(edge,1.0-exp(-dt*9.1))
	cam.look_at(focus-back*(5.6 if driving else 1.35)+Vector3.UP*(1.23 if driving else 1.22),Vector3.UP)
	cam.fov = lerpf(cam.fov,(66.0 if wide else 60.0)+minf(s*0.32,12.0) if driving else 66.0,1.0-exp(-dt*4.5))

func _message(value: String, duration: float) -> void:
	toast_line.text = value
	toast_seconds = duration
	toast_line.show()

func _update_hud(dt: float) -> void:
	toast_seconds = maxf(0,toast_seconds-dt)
	toast_line.visible = toast_seconds > 0
	hud_elapsed += dt
	if hud_elapsed < 0.055:
		return
	hud_elapsed = 0.0
	var magn := car_velocity.length()
	var location: Vector3 = car.position if driving else person.position
	var district := _district(location)
	if district != last_district:
		last_district = district
		district_time = 3.6
		landmark_banner.text = district
	district_time = maxf(0.0,district_time-0.055)
	landmark_banner.modulate.a = minf(1.0,district_time*1.35)
	landmark_banner.visible = district_time>0.0 and not touch_enabled
	control_hint.visible = not touch_enabled and clock < 10.0
	tuning_text.text = district
	contract_line.text = TITLE[contract].get_slice(" / ",1) if active else "NEON HARBOR"
	status_line.text = ("%02d:%02d   •   GATE %d/%d" % [int(ceil(timer))/60,int(ceil(timer))%60,checkpoint_ix+1,route.size()]) if active else "FREE ROAM"
	speed_line.text = "%03d" % roundi(magn*3.6) if driving else "WALK"
	charge_line.text = "KM/H" if driving else "ON FOOT"
	nitro_bar.size.x = 98.0*charge
	nitro_track.visible = driving
	action_line.text = "%s CR" % gold
	if waypoint is Vector3 and not active:
		if location.distance_to(waypoint)<5.4:
			_clear_waypoint()
			_message("Waypoint reached",2.5)
		else:
			_refresh_route()
	var nav_point: Variant = _navigation_target()
	var nav_path: Array = _navigation_path()
	nav_line.text = ""
	if nav_point is Vector3:
		var lead: Vector3 = nav_point
		if not active and nav_path.size()>1:
			lead = nav_path[1]
		var diff: Vector3 = lead-location
		var angle := wrapf(atan2(-diff.x,-diff.z)-(car_yaw if driving else facing),-PI,PI)
		var arrow := "↑" if absf(angle)<0.38 else ("←" if angle>0 else "→")
		if absf(angle)>2.38: arrow = "↓"
		nav_line.text = "%s   %d m" % [arrow,roundi(location.distance_to(nav_point))]
	radar.car = location
	radar.yaw = car_yaw if driving else facing
	radar.active = nav_point is Vector3
	radar.route = nav_path
	radar.next = 0
	radar.target = nav_point if nav_point is Vector3 else car.position
	radar.queue_redraw()

func _text(parent: Control, p: Vector2, value: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.position = p
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_shadow_color",Color(0.01,0.02,0.03,0.95))
	l.add_theme_constant_override("shadow_offset_x",1)
	l.add_theme_constant_override("shadow_offset_y",2)
	parent.add_child(l)
	return l

func _style(bg: Color, edge: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	return box

func _panel(parent: Control, p: Vector2, s: Vector2, bg: Color, edge: Color) -> Panel:
	var node := Panel.new()
	node.position = p
	node.size = s
	node.add_theme_stylebox_override("panel",_style(bg,edge,12))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _pin(control: Control, preset: int, offset: Vector2) -> void:
	control.set_anchors_and_offsets_preset(preset,Control.PRESET_MODE_KEEP_SIZE)
	control.position += offset

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	screen = Control.new()
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var white := Color("#fbf8ef")
	var soft := Color("#d5dfde")
	var aqua := Color("#8ff4c6")
	var radio := Control.new()
	screen.add_child(radio)
	radio.position = Vector2(32,26)
	radio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contract_line = _text(radio,Vector2.ZERO,"",23,white)
	status_line = _text(radio,Vector2(2,31),"",13,aqua)
	radar = Radar.new()
	screen.add_child(radar)
	radar.size = Vector2(188,188)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if touch_enabled:
		_pin(radar,Control.PRESET_TOP_RIGHT,Vector2(-28,22))
	else:
		_pin(radar,Control.PRESET_BOTTOM_LEFT,Vector2(22,-46))
	tuning_text = _text(screen,Vector2.ZERO,"",14,soft)
	tuning_text.custom_minimum_size.x = 188
	tuning_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if touch_enabled:
		_pin(tuning_text,Control.PRESET_TOP_RIGHT,Vector2(-28,207))
	else:
		_pin(tuning_text,Control.PRESET_BOTTOM_LEFT,Vector2(22,-25))
	var dial := Control.new()
	screen.add_child(dial)
	dial.size = Vector2(168,97)
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(dial,Control.PRESET_BOTTOM_RIGHT,Vector2(-30,-23 if not touch_enabled else -106))
	speed_line = _text(dial,Vector2(0,0),"000",42,white)
	speed_line.size.x = 165
	speed_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	charge_line = _text(dial,Vector2(0,49),"KM/H",13,soft)
	charge_line.size.x = 165
	charge_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	nitro_track = ColorRect.new()
	nitro_track.position = Vector2(66,70)
	nitro_track.size = Vector2(98,5)
	nitro_track.color = Color(0.06,0.10,0.13,0.80)
	nitro_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.add_child(nitro_track)
	nitro_bar = ColorRect.new()
	nitro_bar.size = Vector2(98,5)
	nitro_bar.color = aqua
	nitro_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nitro_track.add_child(nitro_bar)
	action_line = _text(dial,Vector2(0,78),"",14,soft)
	action_line.size.x = 164
	action_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	nav_line = _text(screen,Vector2.ZERO,"",25,white)
	nav_line.custom_minimum_size.x = 145
	nav_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pin(nav_line,Control.PRESET_CENTER_TOP,Vector2(0,22))

	toast_line = _text(screen,Vector2.ZERO,"",18,white)
	toast_line.custom_minimum_size.x = 560
	toast_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pin(toast_line,Control.PRESET_CENTER_BOTTOM,Vector2(0,-90))
	landmark_banner = _text(screen,Vector2.ZERO,"",25,white)
	_pin(landmark_banner,Control.PRESET_BOTTOM_LEFT,Vector2(29,-236))
	var help := _text(screen,Vector2.ZERO,"WASD  Drive   ·   SPACE  Drift   ·   SHIFT  Boost   ·   E  Job   ·   F  Exit   ·   TAB  City Atlas",13,soft)
	control_hint = help
	help.custom_minimum_size.x = 635
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pin(help,Control.PRESET_CENTER_BOTTOM,Vector2(0,-19))
	help.visible = not touch_enabled
	touch_ui = Control.new()
	screen.add_child(touch_ui)
	touch_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for entry in [
		["LEFT","◀",Vector2(22,-20),false],["RIGHT","▶",Vector2(105,-20),false],
		["GO","▲",Vector2(-22,-19),true],["BRAKE","▼",Vector2(-105,-19),true],
		["DRIFT","DRIFT",Vector2(22,-93),false],["BOOST","BOOST",Vector2(105,-93),false],
		["USE","JOB",Vector2(22,-166),false],["EXIT","CAR",Vector2(105,-166),false],
		["MAP","MAP",Vector2(-22,-250),true],["INFO","INFO",Vector2(-22,-323),true],["CAM","CAM",Vector2(-105,-250),true],["GFX","GFX",Vector2(-105,-323),true],
	]:
		var key := _panel(touch_ui,Vector2.ZERO,Vector2(72,61),Color(0.03,0.07,0.10,0.56),Color(0.67,0.79,0.77,0.64))
		_pin(key,Control.PRESET_BOTTOM_RIGHT if entry[3] else Control.PRESET_BOTTOM_LEFT,entry[2])
		var name_tag := _text(key,Vector2(0,0),entry[1],15,white)
		name_tag.size = key.size
		name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		touch_buttons[entry[0]] = key
	_make_credits()

func _make_credits() -> void:
	credits = _panel(screen,Vector2.ZERO,Vector2(740,527),Color("#102139"),Color("#5796a7"))
	credits.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	_text(credits,Vector2(24,19),"MODEL & MATERIAL CREDITS",25,Color("#fff1dc"))
	_text(credits,Vector2(24,57),"Sketchfab  ·  Creative Commons Attribution 4.0  ·  C / INFO to close",16,Color("#a7d8de"))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24,91)
	scroll.size = Vector2(692,342)
	credits.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.custom_minimum_size.x = 656
	scroll.add_child(entries)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://harbor/sketchfab.json"))
	if data is Array:
		for i in range(data.size()):
			var item: Dictionary = data[i]
			var slot := str(item["slot"])
			if int(city.imported_counts.get(slot,0)) == 0 and int(city.forest.actual_counts.get(slot,0)) == 0 and not (slot=="walker" and person.using_import):
				continue
			var row := Button.new()
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.text = str(item["label"])+"  /  @"+str(item["author"])
			row.pressed.connect(func() -> void: OS.shell_open(str(item["url"])))
			entries.add_child(row)
			var note := Label.new()
			note.text = str(item["changes"])
			note.add_theme_font_size_override("font_size",13)
			entries.add_child(note)

	if city.imported_counts.values().all(func(value: int) -> bool: return value == 0):
		_text(credits,Vector2(24,109),"Local preview: this build has no downloaded Sketchfab assets.",17,Color("#b0c3db"))
	var license := Button.new()
	license.text = "Read CC BY 4.0"
	license.position = Vector2(24,456)
	license.pressed.connect(func() -> void: OS.shell_open("https://creativecommons.org/licenses/by/4.0/"))
	credits.add_child(license)
	var surfaces := Button.new()
	surfaces.text = "Street texture sources"
	surfaces.position = Vector2(176,456)
	surfaces.pressed.connect(func() -> void: OS.shell_open("https://github.com/h1collab/ggme/blob/neon-harbor-aftershift/harbor/streetscape/SOURCES.md"))
	credits.add_child(surfaces)
	var sky_sources := Button.new()
	sky_sources.text = "Sky and woodland sources"
	sky_sources.position = Vector2(373,456)
	sky_sources.pressed.connect(func() -> void: OS.shell_open("https://github.com/h1collab/ggme/blob/neon-harbor-aftershift/harbor/environment/SOURCES.md"))
	credits.add_child(sky_sources)
	credits.hide()

func _toggle_credits() -> void:
	credits.visible = not credits.visible
	if credits.visible:
		person.pause_motion()
