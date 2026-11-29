extends Node3D

const Salvage = preload("res://backrooms/salvage.gd")
const Future = preload("res://backrooms/future94.gd")
const VHS = preload("res://backrooms/vhs94.gdshader")
const Blackout = preload("res://backrooms/blackout0.gd")
const World = preload("res://backrooms/world.gd")
const Sound = preload("res://backrooms/sound.gd")
const HEAD = preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const BODY = preload("res://ferry/fonts/SourceSans3-Regular.otf")
const FIELD_ZONE := 94
const RECORD_TOTAL := 5
const STAGES := [
	{"code":"LEVEL 0","name":"THE YELLOW ROOMS"},
	{"code":"LEVEL !","name":"RUN FOR YOUR LIFE"},
	{"code":"LEVEL 1","name":"THE SERVICE GARAGE"}
]
const Archive = preload("res://backrooms/archive.gd")
const ArchiveUI = preload("res://backrooms/archive_ui.gd")
const GOLD := Color("e5bf78")
const INK := Color("0e1511")
const PAPER := Color("f2ebd7")
const SAVE_PATH := "user://below-zero.cfg"
const INTRO_DURATION := 8.35
enum State { TITLE, INTRO, PLAY, PAUSE, READING, TRANSIT, END, ARCHIVE, LIFT, MODES, SALVAGE_END, FUTURE, BLUEPRINT }

var state:=State.TITLE
var zone:=0
var salvage: Salvage
var salvage_map_id:=0
var map_button: Button
var chest_card: Label
var chest_status: ProgressBar
var chest_subject: Salvage.Chest
var salvage_best:=0
var salvage_result:=""
var scan_button: Button
var salvage_stats: Label
var future: Future
var future_filter: ColorRect
var future_stamp: Label
var future_rec: Label
var future_exit: Button
var future_caption: Label
var future_chapter:=-1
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
var zero_cleared:=false
var stamina:=1.0
var collected: Array[bool]=[false,false,false]
var enemy:=Vector2.ZERO
var enemy_nodes: Array[Vector2i]=[]
var enemy_tick:=0.0
var enemy_alarm:=0.0
var patrol_at:=0
var deaths:=0
var saved_stage:=-1
var chapter_one_done:=false
var field_done:=false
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
var unlocked:=0
var stored_mask:=0
var archive_page:=0
var archive_from:=State.PAUSE
var dialogue_flag:=0
var selected_music:=true
var intro_radio:=false
var archive_ui: ArchiveUI
var signal_label: Label
var objective_plate: Panel
var cue_label: Label
var chapter_plate: Label
var action_plate: Label
var progress_label: Label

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
var light_button: Button
var room_stamp: Label
var in_bedroom:=false
var room_time:=0.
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
	sound.mute(not selected_music)
	_interface()
	_build(0,false)
	sound.ambient(1)
	_mode(State.TITLE)

func _load_save() -> void:
	var c:=ConfigFile.new()
	if c.load(SAVE_PATH)==OK:
		var legacy:=int(c.get_value("game","stage",-1))
		chapter_one_done=bool(c.get_value("game","chapter_one_done",false)) or legacy==3
		field_done=bool(c.get_value("game","field_done",false))
		zero_cleared=bool(c.get_value("game","zero_blackout_cleared",false))
		saved_stage=legacy if legacy in [-1,0,1,2,FIELD_ZONE] else -1
		reduced=bool(c.get_value("options","reduced_motion",false))
		unlocked=int(c.get_value("game","archive_mask",0)) & 31
		stored_mask=int(c.get_value("game","stage_mask",0)) & 7
		selected_music=bool(c.get_value("options","sound",true))
		salvage_best=maxi(0,int(c.get_value("salvage","best",0)))

func _save() -> void:
	var c:=ConfigFile.new()
	c.set_value("game","stage",saved_stage)
	c.set_value("game","chapter_one_done",chapter_one_done)
	c.set_value("game","field_done",field_done)
	c.set_value("game","zero_blackout_cleared",zero_cleared)
	c.set_value("options","reduced_motion",reduced)
	c.set_value("options","sound",selected_music)
	c.set_value("game","archive_mask",unlocked)
	c.set_value("game","stage_mask",stored_mask)
	c.set_value("salvage","best",salvage_best)
	c.save(SAVE_PATH)

func _begin() -> void:
	deaths=0
	field_done=false
	chapter_one_done=false
	zero_cleared=false
	intro_radio=false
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
	chest_subject=null;cam.fov=73.
	world=World.new(zone,salvage_map_id)
	add_child(world)
	if zone==FIELD_ZONE: world.items=world.field.items
	position2=world.spawn
	yaw=world.spawn_yaw;pitch=.065 if zone==FIELD_ZONE else 0.0
	stride=0.0;pace=0.0
	sprint_touch=zone==1
	in_bedroom=false;room_time=0.
	stamina=1.0
	if reset:
		collected=[false,false,false]
		torch_on=zone!=0
	if zone==0 and zero_cleared:
		world.zero_event.complete_previously()
	enemy=Vector2(0,-5) if zone==1 else Vector2(60,42)
	enemy_tick=0.0; enemy_alarm=0.0; enemy_nodes.clear();patrol_at=0
	grace=2.40 if zone==1 else 1.8
	dialogue_flag=0
	if zone in [2,FIELD_ZONE]:
		for i in 3:
			if collected[i]: world.activate(i)
	if zone in [1,2]: world.pose_enemy(enemy,0,age,0)
	_camera(0.0)

func _enter(level: int, checkpoint: bool=true) -> void:
	_build(level,true)
	if checkpoint:
		saved_stage=level
		stored_mask=0
		_save()
	elif saved_stage==level:
		for i in 3:
			collected[i]=(stored_mask & (1<<i))!=0
			if collected[i] and level in [2,FIELD_ZONE]: world.activate(i)
	sound.ambient(5 if zone==FIELD_ZONE else zone+1)
	stage_card=2.6
	_mode(State.PLAY)
	match level:
		0: _note("YOU  /  Dispatch? My radio isn't receiving anything.",4.5)
		1: _note("NORA'S TAPE  /  Don't answer. Run to the steel door.",4.2)
		2: _note("YOU  /  Amber pipes. This has to be the garage Nora meant.",5.)
		FIELD_ZONE: _note("NORA  /  Follow the paved road. Check the three relays by the numbered houses.",6.)

func _continue() -> void:
	if field_done: _mode(State.END)
	elif saved_stage>=0: _enter(saved_stage,false)
	elif chapter_one_done: _start_lift()
	else: _begin()

func _field_shortcut() -> void:
	field_done=false
	_enter(FIELD_ZONE,true)

func _title() -> void:
	salvage=null
	_build(0,true)
	sound.ambient(1)
	_mode(State.TITLE)

func _archive(open_from: int, page: int=0) -> void:
	archive_from=open_from
	archive_page=clampi(page,0,RECORD_TOTAL-1)
	_mode(State.ARCHIVE)

func _mode(m: int) -> void:
	state=m
	state_time=0.0
	note_timer=0.0
	subtitle.text=""
	_reset_touch()
	var playable:=state==State.PLAY
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if playable and not display_touch else Input.MOUSE_MODE_VISIBLE
	hud.visible=playable or state in [State.INTRO,State.TRANSIT,State.LIFT]
	controls.visible=playable and display_touch
	room_stamp.visible=playable and in_bedroom
	salvage_stats.visible=playable and zone==Salvage.ZONE
	scan_button.visible=controls.visible and zone==Salvage.ZONE
	map_button.visible=scan_button.visible
	chest_card.hide();chest_status.hide()
	for element in [future_filter,future_stamp,future_rec,future_exit,future_caption]:
		element.visible=state==State.FUTURE
	objective_plate.visible=playable
	progress.visible=playable and zone==1
	progress_label.visible=playable and zone==1
	energy.visible=playable and zone!=1
	callout.visible=playable and not display_touch
	action_plate.visible=false
	marker.visible=playable
	skip.visible=state in [State.INTRO,State.LIFT]
	skip.text="SKIP" if display_touch else "ESC TO SKIP"
	chapter_plate.visible=state in [State.INTRO,State.TRANSIT,State.LIFT]
	chapter_plate.text="23:47   /   SERVICE LEVEL" if state==State.INTRO else ("SECTOR TRANSFER" if state==State.TRANSIT else "LIFT 01   /   SPEAKER CIRCUIT")
	shade.visible=state not in [State.PLAY,State.FUTURE]
	shade.color=Color(.025,.031,.026,.80)
	modal.visible=state in [State.TITLE,State.READING,State.PAUSE,State.END,State.ARCHIVE,State.MODES,State.SALVAGE_END,State.BLUEPRINT]
	signal_label.visible=state==State.TITLE
	archive_ui.mode(0 if state==State.TITLE else (1 if state in [State.ARCHIVE,State.READING] else (2 if state==State.END else -1)))
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if state==State.TITLE: modal.offset_right=-ui.size.x*.39
	dim.color=Color(0,0,0,0)
	for c in core.get_children():
		core.remove_child(c); c.queue_free()
	match state:
		State.TITLE:
			shade.color=Color(.055,.053,.031,.14)
			_text("ZORIX   /   FIELD ARCHIVE",22,GOLD)
			_text("BACKROOMS",104,PAPER,HEAD)
			_text("BELOW ZERO",54,GOLD,HEAD)
			_text("01   /   THE SERVICE FLOOR",27,PAPER)
			_button("CONTINUE  /  "+_checkpoint_name() if saved_stage>=0 or chapter_one_done else "START RECORDING",_continue,true)
			if saved_stage>=0 or chapter_one_done: _button("NEW RECORDING",_begin)
			if saved_stage<0 and not chapter_one_done: _button("PLAY LEVEL 94",_field_shortcut)
			_button("OTHER MODES  /  TREASURE HUNT",func():_mode(State.MODES))
			if unlocked!=0: _button("OPEN FIELD ARCHIVE",func():_archive(State.TITLE))
			_text("MOVE: LEFT STICK    LOOK: RIGHT SWIPE" if display_touch else "WASD MOVE    MOUSE LOOK    E USE    SHIFT RUN",18,Color("dfd4b5"))
		State.INTRO,State.TRANSIT,State.LIFT:
			shade.color=Color(0,0,0,0)
		State.MODES:
			_text("OTHER MODES   /   SOLO",23,GOLD)
			_text("TREASURE HUNT",81,PAPER,HEAD)
			_text("Choose a map. Open chests, collect loot, bank 320 CR and take the lift.",26,PAPER)
			_text("NO CREATURES   /   02:45   /   3 BAG SLOTS",23,GOLD)
			for i in Salvage.MAPS.size():
				_map_choice(i)
			_text("BEST EXTRACTION   /   %03d CR"%salvage_best,21,GOLD)
			_button("MAIN MENU",_title)
		State.BLUEPRINT: _draw_blueprint()
		State.SALVAGE_END:
			_text("SALVAGE SHIFT   /   FIELD REPORT",23,GOLD)
			_text("EXTRACTION COMPLETE" if salvage.won else "SHIFT LOST",72,PAPER,HEAD)
			_text(salvage_result,26,PAPER)
			_text("DEPOSITED  %03d CR    /    BEST  %03d CR"%[salvage.bank,salvage_best],23,GOLD)
			_button("HUNT AGAIN",_start_salvage,true)
			_button("CHANGE MAP",func():_mode(State.MODES))
			_button("MAIN MENU",_title)
		State.PAUSE:
			if zone==Salvage.ZONE:
				_text("SALVAGE SHIFT   /   CLOCK PAUSED",24,GOLD)
				_text("HUNT PAUSED",67,PAPER,HEAD)
				_button("RESUME HUNT",func():_mode(State.PLAY),true)
				_button("RESTART HUNT",_start_salvage)
				_button("CHANGE MAP",func():_mode(State.MODES))
				_button("MAIN MENU",_title)
				return
			_text("FIELD ARCHIVE   /   01",20,GOLD)
			_text("RECORDING PAUSED",64,PAPER,HEAD)
			_button("RESUME",func():_mode(State.PLAY),true)
			_button("FIELD ARCHIVE   /   %d OF %d"%[_archive_count(),RECORD_TOTAL],func():_archive(State.PAUSE))
			_button("AUDIO: "+("ON" if selected_music else "OFF"),func():selected_music=not selected_music;sound.mute(not selected_music);_save();_mode(State.PAUSE))
			_button("CAMERA MOTION: "+("REDUCED" if reduced else "FULL"),func():reduced=not reduced;_save();_mode(State.PAUSE))
			_button("MAIN MENU",_title)
		State.ARCHIVE: _archive_screen()
		State.END:
			shade.color=Color(.018,.026,.022,.93)
			_text("FIELD ARCHIVE   /   SIGNAL LOST",24,GOLD)
			_text("TO BE CONTINUED",91,PAPER,HEAD)
			_text("LEVEL 94  /  %d OF %d RECORDS"%[_archive_count(),RECORD_TOTAL],23,Color("c4d4bd"))
			_button("REVIEW FIELD ARCHIVE",func():_archive(State.END),true)
			_button("MAIN MENU",_title)
		_: pass
	if state==State.PLAY: _refresh()

func _checkpoint_name() -> String:
	if field_done: return "END OF RECORDING"
	if saved_stage==FIELD_ZONE: return "LEVEL 94"
	if saved_stage<0 and chapter_one_done: return "LIFT 01"
	return STAGES[clampi(saved_stage,0,2)].code

func _archive_count() -> int:
	var n:=0
	for i in RECORD_TOTAL:
		if (unlocked & (1<<i))!=0: n+=1
	return n

func _archive_screen() -> void:
	_text("FIELD ARCHIVE   /   %d OF %d"%[_archive_count(),RECORD_TOTAL],20,GOLD)
	var tabs:=HBoxContainer.new()
	tabs.alignment=BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation",9)
	core.add_child(tabs)
	for i in RECORD_TOTAL:
		var b:=_btn(("%02d"%[i+1])+("  •" if (unlocked & (1<<i))!=0 else ""),Vector2(99,46),i==archive_page)
		tabs.add_child(b)
		b.pressed.connect(func():_archive(archive_from,i))
	if (unlocked & (1<<archive_page))==0:
		_text("SIGNAL MISSING",52,PAPER,HEAD)
		var hint:=_text(("Check the maintenance nook near the garage lift." if archive_page==3 else ("Complete the broadcast at Station 94." if archive_page==4 else "Find this recorder in the yellow rooms.")),25,Color("d1d7c6"))
		hint.custom_minimum_size.x=600
	else: _record_lines(archive_page)
	_button("BACK",func():_mode(archive_from))

func _record_lines(i: int) -> void:
	var entry: Dictionary=Archive.RECORDS[i]
	_text(entry.title,54,PAPER,HEAD)
	_text(entry.source,18,GOLD)
	var words:=_text(entry.body,26,Color("e8ecdb"))
	words.custom_minimum_size.x=606
	words.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func _text(s: String,pixels: int,c: Color,typeface: Font=BODY) -> Label:
	var l:=Label.new()
	l.text=s;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",typeface)
	l.add_theme_font_size_override("font_size",pixels)
	l.add_theme_color_override("font_color",c)
	core.add_child(l)
	return l

func _button(s: String,f: Callable,primary: bool=false) -> void:
	var b:=_btn(s,Vector2(340,53),primary)
	b.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	core.add_child(b);b.pressed.connect(f)

func _btn(s: String,minsize: Vector2,primary: bool=false) -> Button:
	var b:=Button.new()
	b.text=s;b.custom_minimum_size=minsize;b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_override("font",BODY)
	b.add_theme_font_size_override("font_size",23)
	b.add_theme_color_override("font_color",INK if primary else PAPER)
	b.add_theme_color_override("font_hover_color",INK if primary else PAPER)
	b.add_theme_color_override("font_pressed_color",INK if primary else PAPER)
	for style in ["normal","hover","pressed"]:
		var box:=StyleBoxFlat.new()
		box.bg_color=(Color("d5ab61") if style=="normal" else Color("efd08c")) if primary else (Color(.075,.102,.081,.95) if style=="normal" else Color("4a4935"))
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
	objective_plate=Panel.new()
	objective_plate.offset_left=26;objective_plate.offset_top=22
	objective_plate.offset_right=385;objective_plate.offset_bottom=124
	objective_plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	objective_plate.add_theme_stylebox_override("panel",_panel(Color(.055,.075,.047,.91),Color("9c8150")))
	hud.add_child(objective_plate)
	room_stamp=_label_at(hud,Vector2(0,1),Rect2(34,-278,330,66),24,Color("e3e8db"))
	room_stamp.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	room_stamp.visible=false
	chapter=_label_at(objective_plate,Vector2.ZERO,Rect2(14,8,330,35),20,GOLD)
	chapter.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	objective=_label_at(objective_plate,Vector2.ZERO,Rect2(14,47,330,43),25,PAPER)
	objective.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	skip=_label_at(hud,Vector2(1,0),Rect2(-188,24,155,55),24,PAPER)
	skip.add_theme_stylebox_override("normal",_panel(Color(.055,.075,.047,.89),GOLD))
	chapter_plate=_label_at(hud,Vector2(0,0),Rect2(32,25,260,50),21,GOLD)
	chapter_plate.add_theme_stylebox_override("normal",_panel(Color(.055,.075,.047,.86),Color("786840")))
	subtitle=_label_at(hud,Vector2(.5,1),Rect2(-352,-112,704,74),27,PAPER)
	subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	subtitle_box=_panel(Color(0,0,0,0),Color(0,0,0,0),14)
	subtitle.add_theme_stylebox_override("normal",subtitle_box)
	callout=_label_at(hud,Vector2(.5,.62),Rect2(-318,-18,636,46),26,PAPER)
	action_plate=_label_at(hud,Vector2(1,1),Rect2(-322,-268,288,48),24,PAPER)
	action_plate.add_theme_stylebox_override("normal",_panel(Color(.047,.067,.045,.90),Color("9c8150"),6))
	marker=_label_at(hud,Vector2(.5,.5),Rect2(-10,-11,20,22),26,PAPER)
	marker.text="·"
	progress=_bar(hud,Vector2(.5,0),Rect2(-147,91,294,7),Color("f38e68"))
	progress_label=_label_at(hud,Vector2(.5,0),Rect2(-149,49,298,36),21,Color("fff0c4"))
	energy=_bar(hud,Vector2(.5,1),Rect2(-85,-22,170,6),Color("d6c089"))
	shade=ColorRect.new();_fill(shade,ui)
	archive_ui=ArchiveUI.new();_fill(archive_ui,ui)
	signal_label=_label_at(ui,Vector2(1,0),Rect2(-224,54,151,40),19,GOLD)
	signal_label.text="REC  /  23:47"
	modal=CenterContainer.new();_fill(modal,ui)
	core=VBoxContainer.new();modal.add_child(core)
	core.add_theme_constant_override("separation",7)
	dim=ColorRect.new();_fill(dim,ui)
	controls=Control.new();_fill(controls,hud)
	joy_center=_circle(controls,Vector2(0,1),Rect2(44,-202,160,160),Color(.05,.08,.06,.50),Color(.68,.71,.60,.54))
	joy_dot=_circle(joy_center,Vector2(.5,.5),Rect2(-28,-28,56,56),Color(.53,.56,.42,.76),Color(.74,.75,.60,.88))
	use_button=_touch_button("USE",Vector2(1,1),Rect2(-165,-206,131,65),_interact)
	run_button=_touch_button("RUN",Vector2(1,1),Rect2(-284,-116,110,65),func():sprint_touch=not sprint_touch)
	light_button=_touch_button("LIGHT",Vector2(1,1),Rect2(-165,-116,131,65),_toggle_light)
	_touch_button("II",Vector2(1,0),Rect2(-87,25,58,53),func():_mode(State.PAUSE))
	scan_button=_touch_button("SCAN",Vector2(1,1),Rect2(-284,-206,110,65),_scan_salvage)
	map_button=_touch_button("MAP",Vector2(1,0),Rect2(-112,91,83,56),_open_blueprint)
	salvage_stats=_label_at(hud,Vector2(1,0),Rect2(-460,25,340,55),25,PAPER)
	salvage_stats.add_theme_stylebox_override("normal",_panel(Color(.035,.055,.057,.94),Color("8d9f95"),6))
	chest_card=_label_at(hud,Vector2(.5,0),Rect2(-195,143,390,77),25,PAPER)
	chest_card.add_theme_stylebox_override("normal",_panel(Color(.026,.05,.054,.89),Color("86734d"),7))
	chest_status=_bar(hud,Vector2(.5,0),Rect2(-163,229,326,5),Color("dcca8f"))

	future_filter=ColorRect.new();_fill(future_filter,ui)
	var filter_mat:=ShaderMaterial.new();filter_mat.shader=VHS;future_filter.material=filter_mat
	future_stamp=_label_at(ui,Vector2(0,1),Rect2(46,-158,455,128),48,Color.WHITE)
	future_stamp.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	future_stamp.add_theme_font_override("font",ThemeDB.fallback_font)
	future_rec=_label_at(ui,Vector2.ZERO,Rect2(44,52,225,45),23,Color.WHITE)
	future_rec.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	future_rec.text="▶  PLAY     SP"
	future_caption=_label_at(ui,Vector2(.59,1),Rect2(-155,-124,490,66),24,Color.WHITE)
	future_caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	future_exit=_btn("STOP TAPE",Vector2(158,53))
	ui.add_child(future_exit)
	future_exit.anchor_left=1.;future_exit.anchor_right=1.
	future_exit.offset_left=-197;future_exit.offset_right=-39
	future_exit.offset_top=50;future_exit.offset_bottom=103
	future_exit.pressed.connect(_stop_future)
	ui.move_child(dim,-1)

func _panel(color: Color,border: Color,padding: int=0) -> StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=color
	box.border_color=border
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left=padding
	box.content_margin_right=padding
	return box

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
	b.add_theme_font_size_override("font_size",24)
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
				State.PAUSE,State.READING,State.BLUEPRINT: _mode(State.PLAY)
				State.ARCHIVE: _mode(archive_from)
				State.LIFT: _finish_chapter()
				State.INTRO: _finish_intro()
				State.FUTURE: _stop_future()
				State.MODES,State.SALVAGE_END: _title()
			return
		if event.physical_keycode==KEY_M and state==State.BLUEPRINT:
			_mode(State.PLAY)
			return
		if state==State.PLAY:
			if event.physical_keycode==KEY_M: _open_blueprint()
			if event.physical_keycode==KEY_E: _interact()
			if event.physical_keycode==KEY_F: _toggle_light()
			if event.physical_keycode==KEY_Q: _scan_salvage()
	if state in [State.INTRO,State.LIFT]:
		if event is InputEventScreenTouch and event.pressed and skip.get_global_rect().has_point(event.position):
			if state==State.LIFT: _finish_chapter()
			else: _finish_intro()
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
	if state==State.PLAY: _camera(.55)

func _process(dt: float) -> void:
	age+=dt;state_time+=dt
	match state:
		State.TITLE:
			cam.position=Vector3(24.1,1.61,18.1)
			cam.rotation=Vector3(-.014,-1.11+(0. if reduced else sin(age*.225)*.06),0)
			torch.hide()
			modal.offset_right=-ui.size.x*.39
		State.INTRO: _intro(state_time)
		State.TRANSIT: _transit(state_time)
		State.LIFT: _lift_tick(state_time)
		State.FUTURE: _future_tick(state_time)
		State.PLAY:
			note_timer=maxf(0,note_timer-dt)
			if note_timer<=0: subtitle.text=""
			stage_card=maxf(0,stage_card-dt)
			if zone==FIELD_ZONE:
				world.field._atmosphere(dt,position2,collected.count(true),age)
				var now:=world.field.inside_house(position2)
				if now!=in_bedroom:
					in_bedroom=now
					if now: room_time=0.
					sound.indoor_mix(now)
				room_stamp.visible=now
				if now:
					room_time+=dt
					room_stamp.text="REC   23:47:%02d\nMAR. 07 1991"%posmod(int(room_time),60)
	var speaking:=not subtitle.text.is_empty()
	subtitle_box.bg_color=Color(.035,.046,.030,.86 if speaking else 0.)
	subtitle_box.border_color=Color(.63,.55,.35,.43 if speaking else 0.)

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
		step_timer=0.;sound.step(zone==0,running,zone==FIELD_ZONE)
	if zone==0: _blackout_tick(dt)
	if zone==1:
		_chase(dt)
		if position2.y>76.0 and dialogue_flag<2:
			dialogue_flag=2
			_note("WARD SPEAKER  /  Maintenance? Come back. We found Nora.",3.8)
			sound.cue(4)
		elif position2.y>29.0 and dialogue_flag<1:
			dialogue_flag=1
			_note("WARD SPEAKER  /  Maintenance. Stop and identify yourself.",3.8)
			sound.cue(4)
		if position2.y>124.55: _start_transit(2,"The steel door closes. The voice cuts off.")
	if zone==2: _patrol(dt,running and moved>.002)
	if zone==Salvage.ZONE: _salvage_tick(dt)
	if state!=State.PLAY: return
	_camera(1.0 if running else .55)
	_refresh()

func _blackout_tick(dt: float) -> void:
	var event:=world.zero_event
	if not event.triggered:
		if event.dismissed or not Blackout.TRIGGER.has_point(position2): return
		event.begin()
		_note("YOU  /  The lights are going out.",3.2)
	var used_to_be_done:=event.dismissed
	var forward:=Vector3(-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))
	var delta:=Vector2(Blackout.MARK.x,Blackout.MARK.z)-position2
	var facing: bool=false
	if torch_on and delta.length_squared()<256.:
		facing=world.clear_line(position2,Vector2(Blackout.MARK.x,Blackout.MARK.z))
	event.advance(dt,Vector3(position2.x,1.62,position2.y),forward,torch_on,facing)
	world.blackout_lights(event.power_clock)
	if not event.dismissed and event.waves<Blackout.GROUP_TICKS.size() and event.running_time>=Blackout.GROUP_TICKS[event.waves]:
		event.waves+=1
		sound.cue(9)
	if not event.dismissed and event.running_time-dt<Blackout.SHOW_AFTER and event.running_time>=Blackout.SHOW_AFTER:
		sound.ambient(6)
		sound.cue(10)
		_note("YOU  /  Something down there. Keep the beam on it.",5.9)
	if event.dismissed and not used_to_be_done:
		zero_cleared=true
		_save()
		sound.cue(11)
		_note("YOU  /  It's gone. The lights are coming back.",4.9)
	if event.dismissed and event.finish_time-dt<1.65 and event.finish_time>=1.65: sound.ambient(1)

func _camera(run: float) -> void:
	var bob:=0.0 if reduced else sin(stride)*pace*(.025+.033*run)
	var sway:=0.0 if reduced else cos(stride*.54)*pace*.008
	cam.position=Vector3(position2.x,world.ground(position2)+1.66+bob,position2.y)
	cam.rotation=Vector3(pitch,yaw,sway)
	torch.visible=torch_on and zone in [0,2,Salvage.ZONE] and state not in [State.INTRO,State.TITLE,State.END]
	torch.shadow_enabled=torch.visible and zone==0
	torch.light_energy=2.35 if zone==0 else 1.68
	torch.spot_angle=19. if zone==0 else 31.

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
		if item.get("taken",false): continue
		if item.kind=="field_house" and world.field.bedroom.opened: continue
		if size<best and (size<.66 or facing.dot(delta.normalized())>.2):
			var approach: Vector2=item.at-delta.normalized()*minf(.55,size)
			if world.clear_line(position2,approach):
				found=item;best=size
	return found

func _interact() -> void:
	if state!=State.PLAY or zone==1: return
	var item:=_near()
	if item.is_empty(): return
	if zone==Salvage.ZONE:
		_salvage_use(item)
	elif item.kind=="field_future":
		_start_future()
	elif item.kind=="field_house":
		world.field.bedroom.open_door()
		sound.cue(12)
		_note("HOUSE 01  /  The latch gives way.",3.7)
	elif item.kind=="field_bedside":
		sound.cue(4)
		_note("NORA'S TAPE  /  If the windows look like home, check the date first.",5.7)
	elif item.kind=="field_task":
		var n: int=item.i
		if not collected[n]:
			collected[n]=true
			world.activate(n)
			stored_mask|=1<<n
			_save()
			sound.cue(7)
			_note(Archive.FIELD_LINES[collected.count(true)-1],5.4)
	elif item.kind=="field_exit":
		if collected.count(true)<3:
			sound.cue(1)
			_note("STATION 94  /  Waiting for the signal from all three relays.",4.1)
		else:
			_unlock_record(4)
			_end_field()
	elif item.kind=="report":
		_unlock_record(3)
		_recording(3)
	elif item.kind=="task":
		var i: int=item.i
		var newly:=not collected[i]
		collected[i]=true
		if zone==0:
			_unlock_record(i)
			_recording(i)
		elif newly:
			world.activate(i)
			sound.cue(3)
			_note("LIFT 01  /  Ready. Passenger request: Nora Vale." if collected.count(true)==3 else Archive.BREAKERS[i],4.)
		if newly and saved_stage==zone:
			stored_mask|=1<<i
			_save()
	else:
		if zone==0 and world.zero_event.triggered and not world.zero_event.dismissed:
			_note("YOU  /  I should check the dark hallway with the flashlight first.",4.0)
		elif collected.count(true)<3:
			_note("Nora left three recordings. The last one explains what's past this door." if zone==0 else "No lift power. Find all three breakers.",3.8)
			sound.cue(1)
		else:
			_start_transit(1,"The green sign clicks off. A red light comes on.") if zone==0 else _start_transit(3,"LIFT 01  /  Door opening.")

func _unlock_record(i: int) -> void:
	var flag:=1<<i
	if (unlocked & flag)==0:
		unlocked|=flag
		_save()

func _recording(i: int) -> void:
	sound.cue(4)
	_mode(State.READING)
	_text(Archive.RECORDS[i].key,22,GOLD)
	_record_lines(i)
	_button("KEEP MOVING",func():_mode(State.PLAY),true)

func _refresh() -> void:
	if zone==Salvage.ZONE:
		_refresh_salvage()
		return
	var count:=collected.count(true)
	if zone==1:
		objective.text="KEEP RUNNING  /  EXIT AHEAD"
	elif zone==FIELD_ZONE:
		objective.text=("TUNE RELAYS  /  %d OF 3"%count) if count<3 else "REACH BROADCAST STATION"
	elif zone==0:
		objective.text=("AIM THE FLASHLIGHT" if torch_on else ("TURN ON FLASHLIGHT" if display_touch else "F  /  TURN ON FLASHLIGHT")) if world.zero_event.triggered and not world.zero_event.dismissed else (("FIND RECORDERS  /  %d OF 3"%count) if count<3 else "FIND THE GREEN EXIT SIGN")
	else:
		objective.text=("POWER BREAKERS  /  %d OF 3"%count) if count<3 else "TAKE LIFT 01"
	chapter.text="LEVEL 94   /   MOTION" if zone==FIELD_ZONE else STAGES[zone].code+"   /   "+STAGES[zone].name
	progress_label.text="%03d M   /   STEEL DOOR"%maxi(0,ceili(124.55-position2.y))
	progress.value=clampf(position2.y/124.55,0,1)
	energy.value=stamina
	var item:=_near() if zone!=1 else {}
	var prompt:=""
	if not item.is_empty():
		if item.kind=="exit": prompt="OPEN EXIT" if zone==0 else "CALL LIFT"
		elif item.kind=="field_exit": prompt="OPEN STATION 94"
		elif item.kind=="field_house": prompt="OPEN HOUSE 01"
		elif item.kind=="field_bedside": prompt="PLAY BEDSIDE TAPE"
		elif item.kind=="field_future": prompt="PLAY FUTURE TAPE"
		elif item.kind=="field_task" and not collected[item.i]: prompt="TUNE RELAY %02d"%(item.i+1)
		elif item.kind=="report": prompt="READ LIFT LOG"
		elif zone==0: prompt=("REPLAY 0%d" if collected[item.i] else "PLAY TAPE 0%d")%(item.i+1)
		elif item.kind=="task" and not collected[item.i]: prompt="RESET BREAKER"
	callout.text="E  /  "+prompt if not prompt.is_empty() else ""
	use_button.visible=display_touch and zone!=1 and not prompt.is_empty()
	use_button.text="USE"
	action_plate.text=prompt
	action_plate.visible=use_button.visible
	run_button.text="RUN ON" if sprint_touch else "RUN"
	light_button.text="LIGHT ON" if zone in [0,2] and torch_on else "LIGHT"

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
		if t>.66 and not intro_radio:
			intro_radio=true
			sound.cue(3)
		subtitle.text="DISPATCH  /  Nora missed her check-in. Is anyone on the service floor?" if t<2.19 else ("YOU  /  I'm here. Hang on—" if t<3.30 else "")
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
		chapter_plate.text="23:47   /   NO SIGNAL"
		subtitle.text="YOU  /  Dispatch? That isn't the service floor." if t>6.17 else ""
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
		if next_stage>=STAGES.size(): _start_lift()
		else: _enter(next_stage)

func _start_lift() -> void:
	_build(3,false)
	sound.ambient(4)
	_mode(State.LIFT)
	sound.cue(6)
	_lift_tick(0.)

func _lift_tick(t: float) -> void:
	var rise:=smoothstep(0.,1.85,t)
	cam.position=Vector3(.03,1.64+(0. if reduced else sin(t*7.)*.016),.62-rise*.52-smoothstep(9.6,11.,t)*.86)
	cam.rotation=Vector3(.02,.012+(0. if reduced else sin(t*.9)*.012),0)
	torch.hide()
	var stop:=0 if t<2.10 else (1 if t<4.35 else (2 if t<6.65 else (3 if t<8.7 else 4)))
	if stop!=dialogue_flag:
		dialogue_flag=stop
		sound.cue(7 if stop==1 else (6 if stop==4 else 4))
	var door_open:=1.-smoothstep(.15,1.65,t)+smoothstep(8.80,10.60,t)
	world.move_lift(door_open,stop>=3)
	world.lift_floor.text=["01","02","--","G","94"][stop]
	world.lift_floor.modulate=Color("f0bb62") if stop<3 else (Color("ff836b") if stop==3 else Color("d4e993"))
	subtitle.text=Archive.LIFT_LINES[stop] if stop<3 else ("LIFT 01  /  Incoming call: GROUND." if stop==3 else "NORA  /  If the doors open on grass, follow the road.")
	dim.color=Color(.012,.018,.013,maxf(1.-smoothstep(0.,.67,t),smoothstep(10.30,11.15,t)))
	if t>=11.24: _finish_chapter()

func _finish_chapter() -> void:
	chapter_one_done=true
	field_done=false
	_enter(FIELD_ZONE)

func _end_field() -> void:
	field_done=true
	_save()
	sound.cue(5)
	_mode(State.END)

func _map_choice(id: int) -> void:
	var data: Dictionary=Salvage.MAPS[id]
	var b:=_btn("%02d   /   %s     ·     %s"%[id+1,data.name,data.tag],Vector2(738,64),false)
	b.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	b.add_theme_color_override("font_color",Color(data.tone))
	core.add_child(b)
	b.pressed.connect(func():salvage_map_id=id;_start_salvage())

func _start_salvage() -> void:
	salvage=Salvage.new()
	_build(Salvage.ZONE,true)
	sound.ambient(3)
	_mode(State.PLAY)
	_note("SALVAGE SHIFT  /  Open a chest, then take its treasure. Deposit 320 CR to unlock the lift.",5.5)

func _scan_salvage() -> void:
	if state!=State.PLAY or zone!=Salvage.ZONE: return
	if not salvage.pulse(): return
	sound.cue(3)

func _salvage_tick(dt: float) -> void:
	salvage.tick(dt)
	if salvage.left<=0.:
		_finish_salvage(false,"Time ran out before you reached the lift.")
		return
	var pull:=0.
	for item in world.items:
		if item.kind=="loot" and item.node.opening and not item.taken:
			var chest: Salvage.Chest=item.node
			var was:=chest.phase
			chest.animate(dt,age)
			if chest==chest_subject and position2.distance_to(item.at)<2.7:
				if was!=chest.phase:
					if chest.phase==1: sound.cue(14 if item.tier==1 else 13)
					if chest.phase==2: sound.cue(17 if item.tier==2 else 16)
				var t:=chest.open_fraction
				pull=smoothstep(.005,.35,t)*(1.-smoothstep(.73,1.,t))
	cam.fov=lerpf(cam.fov,73.-(0. if reduced else 4.6*pull),minf(1.,dt*9.))

func _open_blueprint() -> void:
	if state==State.PLAY and zone==Salvage.ZONE: _mode(State.BLUEPRINT)

func _draw_blueprint() -> void:
	var map_data: Dictionary=Salvage.MAPS[salvage_map_id]
	_text("SALVAGE SHIFT   /   MAP   /   CLOCK PAUSED",21,GOLD)
	_text(map_data.name,57,PAPER,HEAD)
	var board:=Salvage.Blueprint.new()
	board.custom_minimum_size=Vector2(665,390)
	board.layout=world.map
	board.player=position2/World.CELL
	board.heading=yaw
	board.unlocked=salvage.ready_to_leave()
	for item in world.items:
		if item.kind=="deposit": board.dock=item.at/World.CELL
		if item.kind=="extract": board.exit=item.at/World.CELL
		if item.kind=="loot" and salvage.scan>0. and not item.taken and position2.distance_to(item.at)<18.: board.pings.append(item.at/World.CELL)
	core.add_child(board)
	_text("WHITE: YOU    /    GOLD: DEPOSIT    /    PINK OR GREEN: LIFT    /    BLUE: SCAN",19,PAPER)
	_button("BACK TO HUNT",func():_mode(State.PLAY),true)

func _salvage_use(item: Dictionary) -> void:
	match item.kind:
		"loot":
			if not item.node.opening:
				item.node.opening=true
				item.node.reduce_fx=reduced
				chest_subject=item.node
				sound.cue(15)
			elif item.node.open_fraction<1.: return
			elif salvage.collect(item.value):
				item.taken=true
				item.node.empty()
				sound.cue(5)
				_note("%s  /  +%d CR TO BAG"%[item.name,item.value],2.6)
			else:
				sound.cue(1)
				_note("BAG FULL  /  Take your loot back to the deposit dock.",3.3)
		"deposit":
			var amount:=salvage.deposit()
			if salvage.ready_to_leave(): world.arm_salvage_exit()
			if amount>0:
				sound.cue(7)
				_note("LIFT UNLOCKED  /  Extract now, or open more chests if there is time." if salvage.ready_to_leave() else "DEPOSITED  /  +%d CR"%amount,4.)
			else: _note("DEPOSIT DOCK  /  Your bag is empty.",2.6)
		"extract":
			if salvage.ready_to_leave(): _finish_salvage(true,"You took the lift with your recovered credits.")
			else:
				sound.cue(1)
				_note("LIFT LOCKED  /  Deposit %d more credits."%(Salvage.QUOTA-salvage.bank),3.)
	if state==State.PLAY: _refresh()

func _finish_salvage(win: bool,reason: String) -> void:
	salvage.won=win
	if win and salvage.bank>salvage_best:
		salvage_best=salvage.bank
		_save()
	salvage_result=reason
	sound.cue(5 if win else 2)
	_mode(State.SALVAGE_END)

func _refresh_salvage() -> void:
	chapter.text=Salvage.MAPS[salvage_map_id].name+"   /   SOLO"
	objective.text="FIND CACHES  /  BANK 320 CR" if not salvage.ready_to_leave() else "LIFT READY  /  EXTRACT"
	salvage_stats.text="%s   |   BANK %03d   |   BAG %d/3"%[salvage.clock_text(),salvage.bank,salvage.slots]
	salvage_stats.add_theme_color_override("font_color",Color("ffae8a") if salvage.left<25. else PAPER)
	energy.value=stamina
	var item:=_near()
	var prompt:=""
	chest_card.hide();chest_status.hide()
	if not item.is_empty():
		match item.kind:
			"loot":
				var chest: Salvage.Chest=item.node
				if not chest.opening: prompt="OPEN  /  "+item.chest
				elif chest.open_fraction<1.:
					prompt=["RELEASING LATCH","LIFTING LID" if item.tier!=1 else "SWINGING DOOR","REVEALING LOOT"][mini(chest.phase,2)]
					chest_status.visible=true;chest_status.value=chest.open_fraction
				else: prompt="%s  /  %d CR"%[item.name,item.value]
				if chest.opening:
					chest_card.visible=true
					chest_card.add_theme_color_override("font_color",chest.glow)
					var grade: String=["FIELD SUPPLY","RESTRICTED","RARE FIND"][item.tier]
					chest_card.text=item.chest+"\n"+prompt if chest.phase<2 else grade+"\n"+(item.name+"  /  %d CR"%item.value)

			"deposit": prompt="DEPOSIT  /  %d CR"%salvage.bag
			"extract": prompt="TAKE LIFT" if salvage.ready_to_leave() else "CHECK LIFT"
	var cue:=_salvage_scan_text()
	callout.text="E  /  "+prompt if not prompt.is_empty() else (cue if not cue.is_empty() else "Q  /  SCAN    M  /  MAP")
	use_button.visible=display_touch and not prompt.is_empty()
	use_button.text=("OPEN" if not item.node.opening else ("TAKE" if item.node.open_fraction>=1. else "WAIT")) if item.get("kind","")=="loot" else "USE"
	action_plate.text=prompt if use_button.visible else cue
	action_plate.visible=display_touch and not action_plate.text.is_empty()
	run_button.text="RUN ON" if sprint_touch else "RUN"
	light_button.text="LIGHT ON" if torch_on else "LIGHT"
	scan_button.text=("SCAN %ds"%ceili(salvage.cooldown)) if salvage.cooldown>0. else "SCAN"

func _salvage_scan_text() -> String:
	if salvage.scan<=0.: return ""
	var closest: Vector2=world.spawn
	var distance:=INF
	for item in world.items:
		if item.kind=="loot" and not item.taken:
			var d:=position2.distance_to(item.at)
			if d<distance:
				distance=d;closest=item.at
	var label:="DOCK" if is_inf(distance) else "CACHE"
	var relative:=(closest-position2).rotated(yaw)
	var direction:="AHEAD" if relative.y<0. else "BEHIND"
	if absf(relative.x)>absf(relative.y)*.72: direction="LEFT" if relative.x<0. else "RIGHT"
	return "%s  /  %d M  %s"%[label,roundi(relative.length()),direction]

func _start_future() -> void:
	if state!=State.PLAY or zone!=FIELD_ZONE: return
	future=Future.new()
	world.add_child(future)
	future.setup(world.field)
	future_chapter=-1
	sound.ambient(6)
	_mode(State.FUTURE)
	_future_tick(0.)

func _stop_future() -> void:
	if state!=State.FUTURE: return
	world.remove_child(future)
	future.queue_free()
	future=null
	sound.ambient(5)
	sound.indoor_mix(in_bedroom)
	_mode(State.PLAY)
	_camera(0.)
	_note("YOU  /  That was my jacket. The tape is dated tomorrow.",4.8)

func _future_tick(t: float) -> void:
	if t>=Future.LENGTH:
		_stop_future()
		return
	var shot:=0 if t<5. else (1 if t<11.4 else 2)
	if shot!=future_chapter:
		future_chapter=shot
		sound.cue(4 if shot<2 else 10)
	future.frame(cam,t,reduced)
	torch.hide()
	var tape_fx:=future_filter.material as ShaderMaterial
	tape_fx.set_shader_parameter("clock",t)
	tape_fx.set_shader_parameter("still",1. if reduced else 0.)
	future_stamp.text=future.timestamp(t)
	future_caption.text=""
	if t>1.5 and t<4.65: future_caption.text="MAINTENANCE  /  If this is still March seventh, that's me tomorrow."
	if t>7.0 and t<11.4: future_caption.text="MAINTENANCE  /  Nora, don't follow my light."
	if t>12.1: future_caption.text="RADIO  /  You left this tape for yourself."
	dim.color=Color(0,0,0,clampf(maxf(1.-t/.45,(t-(Future.LENGTH-.70))/.70),0.,1.))
