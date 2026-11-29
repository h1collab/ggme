extends Node3D

const City = preload("res://harbor/city.gd")
const Car = preload("res://harbor/car.gd")
const Radar = preload("res://harbor/radar.gd")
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
	cam = Camera3D.new()
	cam.fov = 67
	cam.far = 990
	add_child(cam)
	cam.current = true
	_make_checkpoint()
	_make_hud()
	_make_traffic()
	_make_audio()
	_load_records()
	touch_enabled = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	touch_ui.visible = touch_enabled
	_update_camera(1.0)
	_message("FREE ROAM  /  Press E or tap JOB to start",6.0)
	render_check = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if render_check:
		if "--preview-contract" in OS.get_cmdline_user_args(): _start_contract()
		call_deferred("_capture")

func _capture() -> void:
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/neon-harbor-preview.png")
	get_tree().quit()

func _person() -> Node3D:
	var p := Node3D.new()
	add_child(p)
	var jacket: Material = city.make_mat(Color("#347f95"),0.78)
	var trousers: Material = city.make_mat(Color("#22283e"),0.8)
	var helmet: Material = city.make_mat(Color("#e7b074"),0.36,0.19)
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.29
	mesh.height = 0.86
	city.piece(p,mesh,Vector3(0,1.04,0),jacket)
	var head := SphereMesh.new()
	head.radius = 0.185
	head.height = 0.38
	city.piece(p,head,Vector3(0,1.66,0),helmet)
	for x in [-1,1]:
		var leg := CapsuleMesh.new()
		leg.radius = 0.10
		leg.height = 0.73
		var limb: MeshInstance3D = city.piece(p,leg,Vector3(x*0.14,0.43,0),trousers)
		limb.name = "Leg%d" % x
		var arm := CapsuleMesh.new()
		arm.radius = 0.088
		arm.height = 0.64
		city.piece(p,arm,Vector3(x*0.30,1.1,0),jacket,Vector3(0,0,x*0.18))
	return p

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
	pole.height = 10.5
	var left: MeshInstance3D = city.piece(checkpoint,pole,Vector3(-3.55,5.25,0),city.materials["teal"])
	var right: MeshInstance3D = city.piece(checkpoint,pole,Vector3(3.55,5.25,0),city.materials["teal"])
	left.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	right.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var marker := Label3D.new()
	marker.position.y = 8.1
	marker.text = "NEXT CHECKPOINT"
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
		vehicle.construct(city, Color(tints[i]),false)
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
		if dir.length() <= step:
			vehicle.position = dest
			t["next"] = (int(t["next"])+1)%t["path"].size()
		else:
			vehicle.position += dir.normalized()*step
			var target := atan2(-dir.x,-dir.z)
			vehicle.animate(lerp_angle(vehicle.rotation.y,target,minf(1.0,dt*4)),t["speed"],0,dt)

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
	cam.position = SPAWN + Vector3(0,4.1,7.9)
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
			_message("Walk back to the cyan coupe to drive",2.6)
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
		_message("DRIVING  /  E starts the next contract",2.5)
	else:
		_message("Your coupe is marked on the radar",2.3)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_E: _interact()
			KEY_F: _switch_driver()
			KEY_R:
				if driving: _start_contract()
			KEY_ESCAPE:
				if active:
					active = false
					checkpoint.hide()
					_message("CONTRACT CANCELLED  /  Free roam",3)
				else:
					_message("FREE ROAM  /  E starts the next contract",2.5)
			KEY_C: _toggle_credits()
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
	if credits.visible:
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
	for x in [-1,1]:
		var leg := person.get_node("Leg%d" % x) as Node3D
		leg.rotation.x = lerpf(leg.rotation.x,sin(clock*(15.0 if sprint else 10.0))*0.54*x if moving else 0.0,dt*10)
	engine.volume_db = lerpf(engine.volume_db,-46.0,dt*6.0)

func _update_camera(dt: float) -> void:
	var focus: Vector3 = car.position if driving else person.position
	var heading := car_yaw if driving else 0.0
	cam_yaw = lerp_angle(cam_yaw,heading,minf(dt*(5.2 if driving else 6.0),1))
	var backwards := Vector3.BACK.rotated(Vector3.UP,cam_yaw)
	var s := car_velocity.length()
	var dist := (7.25+minf(s*0.026,0.95)) if driving else 4.65
	var lift := 3.4 if driving else 3.0
	desired_cam = focus + backwards*dist + Vector3.UP*lift
	var edge := desired_cam
	for i in range(5):
		if not city.blocked(edge,0.20): break
		edge = edge.lerp(focus+Vector3.UP*3.9,0.35)
	cam.position = cam.position.lerp(edge,minf(dt*8.5,1))
	cam.look_at(focus-backwards*(4.35 if driving else 1.35)+Vector3.UP*(1.04 if driving else 1.22),Vector3.UP)
	cam.fov = lerpf(cam.fov,67.0+minf(s*0.29,12.0) if driving else 66.0,minf(dt*4.5,1))

func _message(value: String, duration: float) -> void:
	toast_line.text = value
	toast_seconds = duration
	toast_line.show()

func _update_hud(dt: float) -> void:
	toast_seconds = maxf(0,toast_seconds-dt)
	toast_line.visible = toast_seconds > 0
	var magn := car_velocity.length()
	var best := "  /  PB %.1fs" % records[contract] if records[contract] > 0 else ""
	contract_line.text = TITLE[contract]+best
	status_line.text = "%04d CR     /     %s" % [gold,"CONTRACT ACTIVE" if active else ("FREE ROAM" if driving else "ON FOOT")]
	speed_line.text = "%03d  KM/H" % roundi(magn*3.6) if driving else "ON FOOT"
	charge_line.text = "NITRO %3d%%" % roundi(charge*100) if driving else "NEON HARBOR"
	action_line.text = ("%02d:%02d    /    %02d OF %02d" % [int(ceil(timer))/60,int(ceil(timer))%60,checkpoint_ix+1,route.size()]) if active else ("E / JOB TO START" if driving else "E / F TO ENTER COUPE")
	nav_line.text = ""
	if active:
		var diff: Vector3 = route[checkpoint_ix]-car.position
		var angle := wrapf(atan2(-diff.x,-diff.z)-car_yaw,-PI,PI)
		var arrow := "↑" if absf(angle)<0.38 else ("←" if angle>0 else "→")
		if absf(angle)>2.38: arrow = "↓"
		nav_line.text = "%s   %d m" % [arrow,roundi(diff.length())]
	radar.car = car.position if driving else person.position
	radar.yaw = car_yaw if driving else facing
	radar.active = active
	radar.route = route
	radar.next = checkpoint_ix
	radar.target = route[checkpoint_ix] if active else car.position
	radar.queue_redraw()

func _text(parent: Control, p: Vector2, value: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.position = p
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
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

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	screen = Control.new()
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dark := Color(0.03,0.065,0.12,0.90)
	var border := Color("#395674")
	var white := Color("#fff1dc")
	var soft := Color("#b1c3dc")
	var aqua := Color("#76ffe1")
	var main := _panel(screen,Vector2(23,22),Vector2(375,126),dark,border)
	_text(main,Vector2(17,10),"NEON HARBOR",32,white)
	_text(main,Vector2(19,51),"A F T E R S H I F T   /   0 0 : 4 7",14,aqua)
	contract_line = _text(main,Vector2(19,76),"",19,white)
	status_line = _text(main,Vector2(19,101),"",13,soft)
	radar = Radar.new()
	screen.add_child(radar)
	radar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	radar.position += Vector2(-220,23)
	radar.size = Vector2(196,191)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lower := _panel(screen,Vector2.ZERO,Vector2(268,92),dark,border)
	lower.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT,Control.PRESET_MODE_KEEP_SIZE)
	lower.position += Vector2(-25,-25)
	speed_line = _text(lower,Vector2(16,5),"",33,white)
	charge_line = _text(lower,Vector2(18,48),"",17,aqua)
	action_line = _text(lower,Vector2(18,69),"",13,soft)
	nav_line = _text(screen,Vector2.ZERO,"",27,aqua)
	nav_line.add_theme_color_override("font_shadow_color",Color("#192344"))
	nav_line.add_theme_constant_override("shadow_offset_x",2)
	nav_line.add_theme_constant_override("shadow_offset_y",2)
	nav_line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	nav_line.position += Vector2(-80,24)
	nav_line.custom_minimum_size.x = 160
	nav_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_line = _text(screen,Vector2.ZERO,"",21,white)
	toast_line.add_theme_color_override("font_shadow_color",Color("#101629"))
	toast_line.add_theme_constant_override("shadow_offset_x",2)
	toast_line.add_theme_constant_override("shadow_offset_y",2)
	toast_line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_line.position += Vector2(-310,-107)
	toast_line.custom_minimum_size.x = 620
	toast_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var help := _text(screen,Vector2.ZERO,"WASD  Drive/Walk    SPACE  Drift    SHIFT  Nitro/Run    E  Job    F  Enter/Exit    R  Restart    M  Audio    C  Credits",14,soft)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	help.position += Vector2(25,-33)
	touch_ui = Control.new()
	screen.add_child(touch_ui)
	touch_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for entry in [
		["LEFT","◀",Vector2(22,-113),false],["RIGHT","▶",Vector2(108,-113),false],
		["GO","▲",Vector2(-101,-213),true],["BRAKE","▼",Vector2(-189,-213),true],
		["DRIFT","DRIFT",Vector2(22,-196),false],["BOOST","NITRO",Vector2(108,-196),false],
		["USE","JOB",Vector2(-105,-296),true],["EXIT","CAR",Vector2(-192,-296),true],
		["RETRY","ESC",Vector2(-279,-296),true],
		["INFO","INFO",Vector2(-107,-376),true],
	]:
		var key := _panel(touch_ui,Vector2.ZERO,Vector2(78,65),Color(0.06,0.13,0.22,0.75),border)
		key.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT if entry[3] else Control.PRESET_BOTTOM_LEFT,Control.PRESET_MODE_KEEP_SIZE)
		key.position = Vector2(1280 if entry[3] else 0,720)+entry[2]
		var name_tag := _text(key,Vector2(0,0),entry[1],18,white)
		name_tag.size = key.size
		name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		touch_buttons[entry[0]] = key
	if DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args():
		help.hide()
	_make_credits()

func _make_credits() -> void:
	credits = _panel(screen,Vector2.ZERO,Vector2(740,325),Color("#102139"),Color("#5796a7"))
	credits.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	_text(credits,Vector2(24,19),"3D MODEL CREDITS",25,Color("#fff1dc"))
	_text(credits,Vector2(24,57),"Sketchfab  ·  Creative Commons Attribution 4.0  ·  C / INFO to close",16,Color("#a7d8de"))
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://harbor/sketchfab.json"))
	if data is Array:
		for i in range(data.size()):
			var item: Dictionary = data[i]
			if int(city.imported_counts.get(item["slot"],0)) == 0:
				continue
			var row := Button.new()
			row.position = Vector2(24,93+i*59)
			row.size = Vector2(692,36)
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.text = str(item["label"])+"  /  @"+str(item["author"])
			row.pressed.connect(func() -> void: OS.shell_open(str(item["url"])))
			credits.add_child(row)
			_text(credits,Vector2(27,128+i*59),str(item["changes"]),13,Color("#b0c3db"))
	if city.imported_counts.values().all(func(value: int) -> bool: return value == 0):
		_text(credits,Vector2(24,109),"Local preview: this build has no downloaded Sketchfab assets.",17,Color("#b0c3db"))
	var license := Button.new()
	license.text = "Read CC BY 4.0"
	license.position = Vector2(24,279)
	license.pressed.connect(func() -> void: OS.shell_open("https://creativecommons.org/licenses/by/4.0/"))
	credits.add_child(license)
	credits.hide()

func _toggle_credits() -> void:
	credits.visible = not credits.visible
