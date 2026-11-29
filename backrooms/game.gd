extends Node3D

const World = preload("res://backrooms/world.gd")
const Sound = preload("res://backrooms/sound.gd")
const HEAD = preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const BODY = preload("res://ferry/fonts/SourceSans3-Regular.otf")
const STAGES := [
	{"code":"LEVEL 0","name":"THE YELLOW ROOMS"},
	{"code":"LEVEL !","name":"RUN FOR YOUR LIFE"},
	{"code":"LEVEL 1","name":"THE SERVICE GARAGE"}
]
const TAPE := [
	"I fell through the service floor. The room numbers keep changing, but that sound is always above me. — NORA",
	"The red hall isn't an exit. If it opens, keep moving. The steel door at the far end drops you somewhere quieter. — NORA",
	"If you reach the garage, find the three breakers. The lift says UP. That doesn't mean it goes back. — NORA"
]
const SAVE_PATH := "user://below-zero.cfg"
const INTRO_DURATION := 8.35
enum State { TITLE, INTRO, PLAY, PAUSE, READING, TRANSIT, END }

var state:=State.TITLE
var zone:=0
var world: World
var cam: Camera3D
var torch: SpotLight3D
var sound: Node
var position2:=Vector2.ZERO
var yaw:=0.0
var pitch:=0.0
var pace:=0.0
var stride:=0.0
var step_timer:=0.0
var age:=0.0
var state_time:=0.0
var note_timer:=0.0
var grace:=0.0
var stage_card:=0.0
var sprint_touch:=false
var torch_on:=true
var stamina:=1.0
var collected: Array[bool]=[false,false,false]
var enemy:=Vector2.ZERO
var enemy_nodes: Array[Vector2i]=[]
var enemy_tick:=0.0
var enemy_alarm:=0.0
var patrol_at:=0
var deaths:=0
var saved_stage:=-1
var reduced:=false
var display_touch:=false
var movement_id:=-1
var look_id:=-1
var movement_origin:=Vector2.ZERO
var movement:=Vector2.ZERO
var transition_label:=""
var next_stage:=0
var intro_arms: Array[Node3D]=[]
var intro_switched:=false
var fall_played:=false
var subtitle_box: StyleBoxFlat

var ui: Control
var hud: Control
var shade: ColorRect
var modal: CenterContainer
var core: VBoxContainer
var objective: Label
var callout: Label
var subtitle: Label
var marker: Label
var chapter: Label
var progress: ProgressBar
var energy: ProgressBar
var dim: ColorRect
var controls: Control
var use_button: Button
var run_button: Button
var skip: Label
var joy_center: Control
var joy_dot: Control

func _ready() -> void:
	display_touch=OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
	_load_save()
	cam=Camera3D.new()
	cam.fov=73;cam.near=.045;cam.far=165
	add_child(cam);cam.current=true
	torch=SpotLight3D.new()
	torch.position=Vector3(.075,-.10,0)
	torch.spot_range=21
	torch.spot_angle=31
	torch.spot_angle_attenuation=1.45
	torch.light_color=Color("d6eddc")
	torch.light_energy=1.68
	torch.shadow_enabled=false
	cam.add_child(torch)
	sound=Sound.new()
	add_child(sound)
	_interface()
	_build(0,false)
	sound.ambient(1)
	_mode(State.TITLE)

func _load_save() -> void:
	var c:=ConfigFile.new()
	if c.load(SAVE_PATH)==OK:
		saved_stage=clampi(int(c.get_value("game","stage",-1)),-1,3)
		reduced=bool(c.get_value("options","reduced_motion",false))

func _save() -> void:
	var c:=ConfigFile.new()
	c.set_value("game","stage",saved_stage)
	c.set_value("options","reduced_motion",reduced)
	c.save(SAVE_PATH)

func _begin() -> void:
	deaths=0
	_build(-1,true)
	_make_arms()
	intro_switched=false;fall_played=false
	sound.ambient(0)
	_mode(State.INTRO)

func _build(level: int, reset: bool) -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	zone=level
	world=World.new(zone)
	add_child(world)
	position2=world.spawn
	yaw=world.spawn_yaw;pitch=0.0
	stride=0.0;pace=0.0
	sprint_touch=zone==1
	stamina=1.0
	if reset:
		collected=[false,false,false]
		torch_on=true
	enemy=Vector2(0,-5) if zone==1 else Vector2(60,42)
	enemy_tick=0.0; enemy_alarm=0.0; enemy_nodes.clear();patrol_at=0
	grace=2.40 if zone==1 else 1.8
	if zone==2:
		for i in 3:
			if collected[i]: world.activate(i)
	if zone in [1,2]: world.pose_enemy(enemy,0,age,0)
	_camera(0.0)

func _enter(level: int, checkpoint: bool=true) -> void:
	_build(level,checkpoint)
	if checkpoint:
		saved_stage=level;_save()
	sound.ambient(zone+1)
	stage_card=2.6
	_mode(State.PLAY)
	match level:
		0: _note("My radio is dead. Someone left recorders in these rooms.",5.)
		1: _note("DON'T STOP. Find a gap around the carts.",4.2)
		2: _note("The red door is gone. Find three breakers to power the lift.",5.)

func _continue() -> void:
	if saved_stage==3: _mode(State.END)
	elif saved_stage>=0: _enter(saved_stage)
	else: _begin()

func _mode(m: int) -> void:
	state=m
	state_time=0.0
	note_timer=0.0
	subtitle.text=""
	_reset_touch()
	var playable:=state==State.PLAY
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if playable and not display_touch else Input.MOUSE_MODE_VISIBLE
	hud.visible=playable or state in [State.INTRO,State.TRANSIT]
	controls.visible=playable and display_touch
	chapter.visible=playable
	progress.visible=playable and zone==1
	energy.visible=playable and zone!=1
	callout.visible=playable and not display_touch
	marker.visible=playable
	objective.visible=playable
	skip.visible=state==State.INTRO
	shade.visible=state!=State.PLAY
	shade.color=Color(.025,.031,.026,.78)
	modal.visible=state in [State.TITLE,State.READING,State.PAUSE,State.END]
	dim.color=Color(0,0,0,0)
	for c in core.get_children():
		core.remove_child(c); c.queue_free()
	match state:
		State.TITLE:
			shade.color=Color(.055,.053,.031,.44)
			_text("ZORIX  /  FIELD RECORDINGS",23,Color("eac77d"))
			_text("BACKROOMS",105,Color("f7edd1"),HEAD)
			_text("BELOW ZERO",40,Color("f0d18e"),HEAD)
			_text("CHAPTER 01   /   THE SERVICE FLOOR",23,Color("f4edda"))
			_button("NEW RECORDING",_begin)
			if saved_stage>=0: _button("CONTINUE",_continue)
			_text("LEFT STICK TO MOVE   /   SWIPE RIGHT SIDE TO LOOK" if display_touch else "WASD  MOVE   /   MOUSE  LOOK   /   E  USE   /   SHIFT  RUN   /   F  LIGHT",19,Color("eee3c3"))
		State.INTRO,State.TRANSIT:
			shade.color=Color(0,0,0,0)
		State.PAUSE:
			_text("RECORDING PAUSED",56,Color("f1e4c5"),HEAD)
			_button("RESUME",func():_mode(State.PLAY))
			_button("AUDIO: "+("OFF" if sound.quiet else "ON"),func():sound.mute(not sound.quiet);_mode(State.PAUSE))
			_button("CAMERA MOTION: "+("REDUCED" if reduced else "FULL"),func():reduced=not reduced;_save();_mode(State.PAUSE))
			_button("MAIN MENU",func():_build(0,true);sound.ambient(1);_mode(State.TITLE))
		State.END:
			shade.color=Color(.016,.024,.021,.96)
			_text("CHAPTER 01  /  END OF RECORDING",24,Color("b5cdb8"))
			_text("TO BE CONTINUED",82,Color("f4ebd4"),HEAD)
			_text("The lift passes Level 1. Then the number changes again.",24,Color("d9e3d4"))
			_text('NORA, OVER THE SPEAKER: "Good. Now do not press GROUND."',22,Color("e7c883"))
			_button("MAIN MENU",func():_build(0,true);sound.ambient(1);_mode(State.TITLE))
		_: pass
	if state==State.PLAY: _refresh()

func _text(s: String,pixels: int,c: Color,typeface: Font=BODY) -> Label:
	var l:=Label.new()
	l.text=s;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",typeface)
	l.add_theme_font_size_override("font_size",pixels)
	l.add_theme_color_override("font_color",c)
	core.add_child(l)
	return l

func _button(s: String,f: Callable) -> void:
	var b:=_btn(s,Vector2(330,50));core.add_child(b);b.pressed.connect(f)

func _btn(s: String,minsize: Vector2) -> Button:
	var b:=Button.new()
	b.text=s;b.custom_minimum_size=minsize;b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_override("font",BODY)
	b.add_theme_font_size_override("font_size",23)
	b.add_theme_color_override("font_color",Color("f7edcf"))
	b.add_theme_color_override("font_hover_color",Color("fff8e2"))
	for style in ["normal","hover","pressed"]:
		var box:=StyleBoxFlat.new()
		box.bg_color=Color("222620") if style=="normal" else (Color("555039") if style=="hover" else Color("69512e"))
		box.border_color=Color("9c8354")
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		b.add_theme_stylebox_override(style,box)
	return b

func _label_at(parent: Control,a: Vector2,r: Rect2,px: int,text_color: Color) -> Label:
	var l:=Label.new()
	l.anchor_left=a.x;l.anchor_right=a.x;l.anchor_top=a.y;l.anchor_bottom=a.y
	l.offset_left=r.position.x;l.offset_top=r.position.y
	l.offset_right=r.end.x;l.offset_bottom=r.end.y
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",BODY);l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",text_color)
	l.add_theme_color_override("font_outline_color",Color("161814"))
	l.add_theme_constant_override("outline_size",5)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _fill(c: Control,parent: Node) -> void:
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _interface() -> void:
	var layer:=CanvasLayer.new();add_child(layer)
	ui=Control.new();_fill(ui,layer)
	hud=Control.new();_fill(hud,ui)
	objective=_label_at(hud,Vector2(.5,0),Rect2(-420,26,840,39),25,Color("fff0c8"))
	skip=_label_at(hud,Vector2(1,0),Rect2(-201,24,172,49),24,Color("f4e4bb"))
	skip.text="SKIP INTRO" if display_touch else "ESC TO SKIP"
	chapter=_label_at(hud,Vector2(.5,0),Rect2(-300,62,600,37),18,Color("eac78c"))
	subtitle=_label_at(hud,Vector2(.5,1),Rect2(-435,-101,870,52),24,Color("fff3cc"))
	subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	subtitle_box=StyleBoxFlat.new()
	subtitle_box.bg_color=Color(0,0,0,0)
	subtitle.add_theme_stylebox_override("normal",subtitle_box)
	callout=_label_at(hud,Vector2(.5,.62),Rect2(-300,-18,600,40),25,Color("fff3c5"))
	marker=_label_at(hud,Vector2(.5,.5),Rect2(-10,-10,20,20),24,Color("faebce"))
	marker.text="·"
	progress=_bar(hud,Vector2(.5,0),Rect2(-138,106,276,6),Color("ec8170"))
	energy=_bar(hud,Vector2(.5,1),Rect2(-86,-28,172,5),Color("d6c089"))
	shade=ColorRect.new();_fill(shade,ui)
	modal=CenterContainer.new();_fill(modal,ui)
	core=VBoxContainer.new();modal.add_child(core)
	core.add_theme_constant_override("separation",10)
	dim=ColorRect.new();_fill(dim,ui)
	controls=Control.new();_fill(controls,hud)
	joy_center=_circle(controls,Vector2(0,1),Rect2(44,-202,160,160),Color(.05,.08,.06,.50),Color(.68,.71,.60,.54))
	joy_dot=_circle(joy_center,Vector2(.5,.5),Rect2(-28,-28,56,56),Color(.53,.56,.42,.76),Color(.74,.75,.60,.88))
	use_button=_touch_button("USE",Vector2(1,1),Rect2(-136,-203,108,59),_interact)
	run_button=_touch_button("RUN",Vector2(1,1),Rect2(-256,-109,104,58),func():sprint_touch=not sprint_touch)
	_touch_button("LIGHT",Vector2(1,1),Rect2(-136,-109,108,58),_toggle_light)
	_touch_button("II",Vector2(1,0),Rect2(-87,25,58,53),func():_mode(State.PAUSE))

func _bar(parent: Control,a: Vector2,r: Rect2,c: Color) -> ProgressBar:
	var b:=ProgressBar.new();b.show_percentage=false;b.max_value=1
	b.anchor_left=a.x;b.anchor_right=a.x;b.anchor_top=a.y;b.anchor_bottom=a.y
	b.offset_left=r.position.x;b.offset_top=r.position.y;b.offset_right=r.end.x;b.offset_bottom=r.end.y
	var bg:=StyleBoxFlat.new();bg.bg_color=Color(.07,.09,.07,.77);b.add_theme_stylebox_override("background",bg)
	var fill:=StyleBoxFlat.new();fill.bg_color=c;b.add_theme_stylebox_override("fill",fill)
	b.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(b);return b

func _circle(parent: Control,a: Vector2,r: Rect2,c: Color,edge: Color) -> Control:
	var p:=Panel.new();p.anchor_left=a.x;p.anchor_right=a.x;p.anchor_top=a.y;p.anchor_bottom=a.y
	p.offset_left=r.position.x;p.offset_top=r.position.y;p.offset_right=r.end.x;p.offset_bottom=r.end.y
	var box:=StyleBoxFlat.new();box.bg_color=c;box.border_color=edge
	box.set_corner_radius_all(100);box.set_border_width_all(2)
	p.add_theme_stylebox_override("panel",box);p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(p);return p

func _touch_button(s: String,a: Vector2,r: Rect2,f: Callable) -> Button:
	var b:=_btn(s,Vector2.ZERO)
	b.anchor_left=a.x;b.anchor_right=a.x;b.anchor_top=a.y;b.anchor_bottom=a.y
	b.offset_left=r.position.x;b.offset_top=r.position.y;b.offset_right=r.end.x;b.offset_bottom=r.end.y
	controls.add_child(b)
	b.pressed.connect(f)
	return b

func _reset_touch() -> void:
	movement_id=-1;look_id=-1;movement=Vector2.ZERO
	if is_instance_valid(joy_dot): _move_dot(Vector2.ZERO)

func _move_dot(d: Vector2) -> void:
	joy_dot.offset_left=-28+d.x;joy_dot.offset_top=-28+d.y
	joy_dot.offset_right=28+d.x;joy_dot.offset_bottom=28+d.y

func _button_at(p: Vector2) -> Button:
	for c in controls.get_children():
		if c is Button and c.visible and c.get_global_rect().has_point(p): return c
	return null

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_ESCAPE:
			match state:
				State.PLAY: _mode(State.PAUSE)
				State.PAUSE,State.READING: _mode(State.PLAY)
				State.INTRO: _finish_intro()
			return
		if state==State.PLAY:
			if event.physical_keycode==KEY_E: _interact()
			if event.physical_keycode==KEY_F: _toggle_light()
	if state==State.INTRO:
		if event is InputEventScreenTouch and event.pressed and event.position.y<100.0 and event.position.x>get_viewport().get_visible_rect().size.x-230.0:
			_finish_intro()
		return
	if state!=State.PLAY: return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		_look(event.relative,.00235)
	if not display_touch: return
	var vw:=get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			var b:=_button_at(event.position)
			if b!=null:
				b.pressed.emit()
			elif event.position.x<vw.x*.46 and movement_id<0:
				movement_id=event.index
				movement_origin=event.position
			elif look_id<0 and event.position.x>=vw.x*.46:
				look_id=event.index
		else:
			if event.index==movement_id:
				movement_id=-1;movement=Vector2.ZERO;_move_dot(Vector2.ZERO)
			if event.index==look_id: look_id=-1
		get_viewport().set_input_as_handled()
	if event is InputEventScreenDrag:
		if event.index==movement_id:
			movement=(event.position-movement_origin).limit_length(72.0)/72.0
			if movement.length()<.13: movement=Vector2.ZERO
			_move_dot(movement*49)
		if event.index==look_id: _look(event.relative,.0041)
		get_viewport().set_input_as_handled()

func _look(d: Vector2,f: float) -> void:
	yaw=wrapf(yaw-d.x*f,-PI,PI)
	pitch=clampf(pitch-d.y*f,-1.32,1.27)

func _toggle_light() -> void:
	torch_on=not torch_on
	sound.cue(3)

func _process(dt: float) -> void:
	age+=dt;state_time+=dt
	match state:
		State.TITLE:
			cam.rotation=Vector3(-.025,sin(age*.22)*.09+2.39,0)
			torch.hide()
		State.INTRO: _intro(state_time)
		State.TRANSIT: _transit(state_time)
		State.PLAY:
			note_timer=maxf(0,note_timer-dt)
			if note_timer<=0: subtitle.text=""
			stage_card=maxf(0,stage_card-dt)
	subtitle_box.bg_color=Color(.045,.051,.036,0. if subtitle.text.is_empty() else .62)

func _physics_process(dt: float) -> void:
	if state!=State.PLAY: return
	grace=maxf(0,grace-dt)
	var key:=Vector2(
		float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	)
	_play_tick((movement+key).limit_length(),Input.is_physical_key_pressed(KEY_SHIFT) or sprint_touch or (zone==1 and not display_touch),dt)

func _play_tick(move: Vector2,running: bool,dt: float) -> void:
	if zone!=1:
		running=running and stamina>.035
		stamina=clampf(stamina+dt*(-.21 if running and move.length()>.2 else .30),0,1)
	else:
		stamina=1.0
	var requested:=move.rotated(-yaw)
	var speed:=((7.25 if zone==1 else 5.58) if running else (3.74 if zone==1 else 3.28))
	var before:=position2
	position2=world.slide(position2,requested*speed*dt)
	var moved:=position2.distance_to(before)
	pace=lerpf(pace,clampf(moved/maxf(dt,.001)/speed,0.,1.),minf(1.,dt*11.))
	stride+=moved*(2.65 if running else 3.35)
	step_timer+=moved
	if step_timer>(1.36 if running else 1.12):
		step_timer=0.;sound.step(zone==0,running)
	if zone==1:
		_chase(dt)
		if position2.y>124.55: _start_transit(2,"ACCESS TO LEVEL 1")
	if zone==2: _patrol(dt,running and moved>.002)
	if state!=State.PLAY: return
	_camera(1.0 if running else .55)
	_refresh()

func _camera(run: float) -> void:
	var bob:=0.0 if reduced else sin(stride)*pace*(.025+.033*run)
	var sway:=0.0 if reduced else cos(stride*.54)*pace*.008
	cam.position=Vector3(position2.x,1.66+bob,position2.y)
	cam.rotation=Vector3(pitch,yaw,sway)
	torch.visible=torch_on and zone==2 and state not in [State.INTRO,State.TITLE,State.END]

func _chase(dt: float) -> void:
	if grace<=0:
		# The pursuer is fast enough to catch a walker but briefly slows at carts.
		var speed:=6.22 if absf(enemy.y-position2.y)>3.5 else 5.60
		var lane:=position2.x
		for cart in World.COURSE:
			if enemy.y>=cart.y-3.15 and enemy.y<=cart.y+.91:
				lane=-signf(cart.x)*1.37
				break
		var forward:=clampf(position2.y-enemy.y,-speed*dt,speed*dt)
		enemy=world.slide(enemy,Vector2(move_toward(enemy.x,lane,dt*4.8)-enemy.x,forward),.15)
	world.pose_enemy(enemy,PI,age,.96 if grace<=0 else .0)
	if grace<=0 and enemy.distance_to(position2)<.98:
		_retry("The hall dragged the recording back. Run, then switch sides around the carts.")

func _patrol(dt: float,loud: bool) -> void:
	var seen:=enemy.distance_to(position2)<(9.8 if torch_on else 5.4) and world.clear_line(enemy,position2)
	if seen or (loud and enemy.distance_to(position2)<8.4): enemy_alarm=2.8
	else: enemy_alarm=maxf(0,enemy_alarm-dt)
	var loop: Array[Vector2i]=[Vector2i(10,7),Vector2i(10,3),Vector2i(6,3),Vector2i(3,7),Vector2i(8,7)]
	var close:=world.cell(enemy)
	var goal:=world.cell(position2) if enemy_alarm>0 else loop[patrol_at]
	if enemy_alarm<=0 and enemy.distance_to(world.center(goal))<.49:
		patrol_at=(patrol_at+1)%loop.size()
		goal=loop[patrol_at]
	enemy_tick-=dt
	if enemy_tick<=0:
		enemy_tick=.32
		enemy_nodes=world.route(close,goal)
	var next:=world.center(enemy_nodes[0]) if not enemy_nodes.is_empty() else world.center(goal)
	if seen or (close==world.cell(position2) and enemy_alarm>0): next=position2
	var d:=next-enemy
	if d.length()>.12:
		var travel:=minf(d.length(),(3.65 if enemy_alarm>0 else 1.72)*dt)
		var next_pos: Vector2=world.slide(enemy,d.normalized()*travel,.17)
		if next_pos.distance_squared_to(enemy)>.00000001: enemy=next_pos
		world.pose_enemy(enemy,atan2(-d.x,-d.y),age,.89 if enemy_alarm>0 else .44)
	if grace<=0 and enemy.distance_to(position2)<.89:
		_retry("Something found me. The breakers I switched on are still live.")

func _retry(msg: String) -> void:
	deaths+=1
	_build(zone,false)
	sound.cue(2)
	stage_card=1.8
	_note(msg,4.1)

func _near() -> Dictionary:
	var best:=2.62
	var found: Dictionary={}
	var facing:=Vector2(-sin(yaw),-cos(yaw))
	for item in world.items:
		var delta: Vector2=item.at-position2
		var size:=delta.length()
		if size<best and (size<.66 or facing.dot(delta.normalized())>.2):
			var approach: Vector2=item.at-delta.normalized()*minf(.55,size)
			if world.clear_line(position2,approach):
				found=item;best=size
	return found

func _interact() -> void:
	if state!=State.PLAY or zone==1: return
	var item:=_near()
	if item.is_empty(): return
	if item.kind=="task":
		var i: int=item.i
		if zone==0:
			collected[i]=true
			_recording(i)
		elif not collected[i]:
			collected[i]=true
			world.activate(i)
			sound.cue(3)
			_note("Lift power restored. Return to LIFT 01." if collected.count(true)==3 else "Breaker 0%d online."%(i+1),3.7)
	else:
		if collected.count(true)<3:
			_note("Find all three recorders before opening this door." if zone==0 else "No lift power. Find all three breakers.",3.2)
			sound.cue(1)
		else:
			_start_transit(1,"THE EXIT SIGN WAS WRONG") if zone==0 else _start_transit(3,"THE LIFT GOES UP")

func _recording(i: int) -> void:
	sound.cue(4)
	_mode(State.READING)
	_text("FOUND RECORDING  /  0%d"%(i+1),24,Color("e4bd73"))
	_text("NORA'S VOICE",60,Color("efe7cb"),HEAD)
	var words:=_text(TAPE[i],27,Color("f2edd8"))
	words.custom_minimum_size.x=670
	words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_button("KEEP MOVING",func():_mode(State.PLAY))

func _refresh() -> void:
	var count:=collected.count(true)
	if zone==1:
		objective.text="KEEP RUNNING  /  EXIT AHEAD"
	elif zone==0:
		objective.text=("FIND RECORDERS  /  %d OF 3"%count) if count<3 else "FIND THE GREEN EXIT SIGN"
	else:
		objective.text=("POWER BREAKERS  /  %d OF 3"%count) if count<3 else "TAKE LIFT 01"
	chapter.text=STAGES[zone].code+"   /   "+STAGES[zone].name if stage_card>0. else STAGES[zone].code
	progress.value=clampf(position2.y/124.55,0,1)
	energy.value=stamina
	var item:=_near() if zone!=1 else {}
	var prompt:=""
	if not item.is_empty():
		if item.kind=="exit": prompt="OPEN EXIT" if zone==0 else "CALL LIFT"
		elif zone==0: prompt=("REPLAY 0%d" if collected[item.i] else "PLAY TAPE 0%d")%(item.i+1)
		elif not collected[item.i]: prompt="RESET BREAKER"
	callout.text="E  /  "+prompt if not prompt.is_empty() else ""
	use_button.visible=display_touch and zone!=1 and not prompt.is_empty()
	use_button.text=prompt if prompt.length()<=10 else "USE"
	run_button.text="RUN ON" if sprint_touch else "RUN"

func _note(msg: String,t: float) -> void:
	subtitle.text=msg;note_timer=t

func _make_arms() -> void:
	_clear_arms()
	var coat:=StandardMaterial3D.new()
	coat.albedo_color=Color("3f4b4d");coat.roughness=.92
	var skin:=StandardMaterial3D.new()
	skin.albedo_color=Color("c48b6d");skin.roughness=.70
	for side in [-1,1]:
		var rig:=Node3D.new();cam.add_child(rig)
		rig.position=Vector3(side*.32,-.36,-.49)
		intro_arms.append(rig)
		_capsule(rig,Vector3(0,-.071,.086),.075,.42,coat).rotation.x=-1.0
		_capsule(rig,Vector3(-side*.007,.045,-.116),.058,.209,skin).rotation.x=-1.34
		_capsule(rig,Vector3(-side*.051,.07,-.125),.026,.114,skin).rotation=Vector3(-1.28,0,side*.48)
		for f in 4:
			_capsule(rig,Vector3((f-1.5)*.024,.067,-.18+absf(f-1.7)*.005),.013,.108-absf(f-1.5)*.013,skin).rotation.x=-1.51

func _capsule(parent: Node3D,p: Vector3,r: float,h: float,m: Material) -> MeshInstance3D:
	var capsule:=CapsuleMesh.new();capsule.radius=r;capsule.height=h
	capsule.radial_segments=12;capsule.rings=5;capsule.material=m
	var mesh:=MeshInstance3D.new();mesh.mesh=capsule;parent.add_child(mesh);mesh.position=p
	return mesh

func _clear_arms() -> void:
	for rig in intro_arms:
		cam.remove_child(rig);rig.queue_free()
	intro_arms.clear()

func _intro(t: float) -> void:
	if t>=INTRO_DURATION: _finish_intro();return
	torch.hide()
	var rot:=0.0
	var fade:=0.0
	if t<4.17:
		var walk:=minf(t,2.18)
		var fall:=smoothstep(2.21,3.40,t)
		var clip:=smoothstep(3.31,4.15,t)
		var x:=sin(walk*7.8)*(.0 if reduced else .062)+fall*.25
		var y:=1.67+(0.0 if reduced else cos(walk*9.5)*.038)-fall*1.46-clip*1.9
		var z:=.6-walk*1.63-fall*.96
		var angle: float=-.035-fall*(.39 if reduced else .73)
		rot=-fall*(.09 if reduced else .42)
		cam.position=Vector3(x,y,z)
		cam.rotation=Vector3(angle,.04,rot)
		for i in intro_arms.size():
			var side: float=-1.0 if i==0 else 1.0
			var reach:=smoothstep(2.23,2.86,t)
			intro_arms[i].position=Vector3(side*(.31-reach*.055),-.54+reach*.265,-.40-reach*.32)
			intro_arms[i].rotation=Vector3(-.33+reach*.71,side*.17,side*.17)
		if t>=3.0 and not fall_played:
			fall_played=true;sound.cue(2)
		fade=maxf(1.-smoothstep(0.,.58,t),smoothstep(3.49,4.11,t))
		subtitle.text="SERVICE FLOOR  /  23:47" if t<1.95 else ("What—" if t<3.30 else "")
	else:
		if not intro_switched:
			intro_switched=true;_build(0,true);sound.ambient(1);sound.cue(4)
		var wake:=smoothstep(5.16,7.83,t)
		cam.position=Vector3(position2.x,.30+wake*1.36,position2.y)
		cam.rotation=Vector3(-.36*(1.-wake),yaw,(-.15 if reduced else -.28)*(1.-wake))
		for i in intro_arms.size():
			var side: float=-1.0 if i==0 else 1.0
			intro_arms[i].position=Vector3(side*.32,-.29-wake*.36,-.65)
			intro_arms[i].rotation=Vector3(.25,side*.22,side*.12)
		fade=1.-smoothstep(4.41,5.26,t)
		subtitle.text="That isn't the service floor." if t>6.17 else ""
	dim.color=Color(.018,.02,.016,fade)

func _finish_intro() -> void:
	_clear_arms()
	_enter(0)

func _start_transit(level: int,label: String) -> void:
	next_stage=level;transition_label=label
	_mode(State.TRANSIT)
	sound.cue(5 if level==3 else 4)

func _transit(t: float) -> void:
	var factor:=smoothstep(0.,.69,t)
	if is_instance_valid(world.door):
		for i in 4:
			var child: Node3D=world.door.get_child(i)
			child.position.x=[-.43,-.14,.43,.14][i]+(-1. if i<2 else 1.)*factor*.83
	subtitle.text=transition_label if t>.42 else ""
	dim.color=Color(.015,.018,.015,factor*.78)
	if t>=1.41:
		if next_stage>=STAGES.size():
			saved_stage=next_stage;_save();sound.cue(5);_mode(State.END)
		else: _enter(next_stage)
