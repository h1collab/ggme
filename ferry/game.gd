extends Node3D

const Depot = preload("res://ferry/depot.gd")
const CaseFile = preload("res://ferry/case_file.gd")
const OpeningStage = preload("res://ferry/intro_stage.gd")
const TITLE_FACE = preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const TEXT_FACE = preload("res://ferry/fonts/SourceSans3-Regular.otf")
const TouchSurface = preload("res://ferry/touch_surface.gd")
const CODE := "0317"
const ENTRY_TIME := .90
const TAPE_NAMES := ["Freight: 03","Tickets: 1","Pump: 7"]
const TAPE_NOTES := [
	"LOG A / 03. The last ferry cleared the quay. Thirty seconds later I heard its horn from inside the terminal.",
	"LOG B / 1. The departure board kept showing yesterday. The same woman came back to ask whether we had counted everyone.",
	"LOG C / 7. Set the radio to the recall channel. Read A, B, C in order; Pier 04 should answer.",
]
enum Mode { MENU, PLAY, PAUSE, KEYPAD, WIN, CASEFILE, INTRO, WRITE, ENTRY }
var depot: Node3D
var camera: Camera3D
var torch: SpotLight3D
var mode := Mode.MENU
var player_pos := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var stride := 0.0
var clock := 0.0
var crouch := false
var light_on := true
var battery := 100.0
var fuel := 1.0
var tapes := [false,false,false]
var batteries := [false,false]
var broadcast := false
var evidence := [false,false,false]
var archive_synced := false
var beacon_on := false
var dispatch_stage := 0
var outcome := ""
var case_page := -1
var case_return := Mode.PAUSE
var hidden := false
var hide_pos := Vector3.ZERO
var grace := 0.0
var active_since := 0.0
var enemy_path: Array[Vector2i] = []
var enemy_refresh := 0.0
var chase := 0.0
var patrol := 0
var catches := 0
var target := ""
var target_index := -1
var code_entry := ""
var keypad_read: Label
var clue_read: Label
var drag_left := -1
var drag_right := -1
var button_touches := {}
var touch_axis := Vector2.ZERO
var touch_mode := false
var screen: Control
var hud: Control
var overlay: ColorRect
var modal: VBoxContainer
var menu: Control
var grade: ColorRect
var entry_fade: ColorRect
var entry_button: Button
var entry_radio: AudioStreamPlayer
var entry_elapsed := 0.0
var control_guide: PanelContainer
var guide_titles: Array[Label]=[]
var prompt: Label
var objective: Label
var log_line: Label
var subtitle_panel: PanelContainer
var meters: Label
var danger_text: Label
var joystick: TouchSurface
var action_buttons := {}
var vignette: ShaderMaterial
var signal_fx: AudioStreamPlayer
var room_tone: AudioStreamPlayer
var sound_off := false
var text_timer := 0.0
var footbeat := 0.0
var attempt_time := 0.0
var opening: OpeningStage
var opening_ui: Control
var opening_fade: ColorRect
var opening_caption: Label
var opening_meter: ProgressBar
var opening_skip: Button
var opening_elapsed := 0.0
var writing_ui: Control
var write_field: LineEdit
var write_status: Label
var written_text := ""
var writing_solved := false
var letter_found := false
var ticket_found := false
var letter_button: Button

func _ready() -> void:
	touch_mode = OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
	depot = Depot.new()
	add_child(depot)
	depot.init_depot()
	camera = Camera3D.new()
	camera.fov = 71
	camera.near = .065
	camera.far = 90
	add_child(camera)
	camera.current=true
	torch=SpotLight3D.new()
	torch.light_color=Color("#ecf5e5")
	torch.light_energy=2.3
	torch.spot_range=20
	torch.spot_angle=27
	torch.spot_angle_attenuation=1.0
	torch.position=Vector3(.09,-.12,0)
	camera.add_child(torch)
	_build_ui()
	_audio_setup()
	_reset_round()
	_mode(Mode.MENU)
	if "--capture-ferry" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		call_deferred("_capture")

func _capture() -> void:
	set_physics_process(false)
	set_process(false)
	print("Preview: starting capture")
	await _preview_png("/tmp/ferry-title.png")
	_begin_entry()
	_entry_picture(.20)
	await _preview_png("/tmp/ferry-entry.png")
	_process(ENTRY_TIME)
	for frame in [[2.78,"book"],[4.20,"actor"],[5.24,"mist"],[5.91,"after-mist"],[7.21,"name"],[9.54,"erased"],[11.52,"return-line"]]:
		_sample_opening(float(frame[0]))
		await _preview_png("/tmp/ferry-intro-%s.png" % frame[1])
	_finish_opening()
	_mode(Mode.PLAY)
	player_pos=depot.pos(Depot.SPAWN)
	_camera(1.0)
	_set_hud()
	await _preview_png("/tmp/ferry-terminal.png")
	if touch_mode:
		joystick.state(Vector2(.42,-.70),true)
		await _preview_png("/tmp/ferry-controls.png")
		joystick.state(Vector2.ZERO,false)
	# Open the first optional document through the same interaction used in gameplay.
	player_pos=depot.pos(Depot.EVIDENCE[0])
	_interact()
	await _preview_png("/tmp/ferry-case-file.png")
	_mode(Mode.PLAY)
	player_pos=depot.pos(Depot.WRITING)+Vector3(.56,0,.41)
	_interact()
	if mode==Mode.WRITE:
		write_field.text="夜雾遮住了港口"
		_write_content(write_field.text)
		await _preview_png("/tmp/ferry-writing.png")
		write_field.text="M. Venn"
		_check_writing()
		depot.writing.finish_drawer_motion()
		write_field.text="••••••"
		_write_content(write_field.text)
		_lift_writing_letter()
		depot.writing.letter_motion.custom_step(.54)
		await _preview_png("/tmp/ferry-letter-lift.png")
		depot.writing.finish_letter_motion()
		if mode==Mode.CASEFILE: _mode(Mode.WRITE)
		_leave_writing()
	player_pos=depot.pos(Vector2i(7,14))+Vector3(.73,0,-.28)
	yaw=1.04
	pitch=-.37
	_camera(1.0)
	_set_hud()
	await _preview_png("/tmp/ferry-material-closeup.png")
	player_pos=depot.pos(Vector2i(13,4))+Vector3(-.55,0,.26)
	yaw=-.22
	pitch=-.08
	_camera(1.0)
	_set_hud()
	await _preview_png("/tmp/ferry-radio.png")
	player_pos=depot.pos(Vector2i(9,8))
	depot.ghost.position=depot.pos(Vector2i(9,6))
	depot.ghost.rotation.y=PI
	depot.ghost.show()
	depot.switch_light.light_energy=1.9
	yaw=0
	pitch=0
	chase=.63
	_camera(1.0)
	_set_hud()
	await _preview_png("/tmp/ferry-watchman.png")
	get_tree().quit()

func _preview_png(path: String) -> void:
	print("Preview: rendering ",path.get_file())
	# Only read the viewport outside the renderer callback. Two completed
	# frames also flush the paper's one-shot SubViewport before readback.
	await get_tree().process_frame
	await get_tree().process_frame
	var render:=get_viewport().get_texture().get_image()
	if render==null or render.is_empty() or render.save_png(path)!=OK:
		push_error("Preview failed for "+path)
		get_tree().quit(1)
		return
	print("Preview: saved ",path.get_file())

func _reset_round() -> void:
	player_pos=depot.pos(Depot.SPAWN)
	yaw=0
	pitch=0
	clock=0
	stride=0
	tapes=[false,false,false]
	batteries=[false,false]
	evidence=[false,false,false]
	archive_synced=false
	beacon_on=false
	written_text=""
	writing_solved=false
	letter_found=false
	ticket_found=false
	depot.writing.reset_desk()
	depot.ticket_node.hide()
	dispatch_stage=0
	depot.set_dispatch(0)
	outcome=""
	case_page=-1
	case_return=Mode.PAUSE
	depot.set_beacon(false)
	for item in depot.evidence_nodes: item.show()
	broadcast=false
	hidden=false
	battery=100
	fuel=1
	light_on=true
	crouch=false
	active_since=0
	chase=0
	catches=0
	grace=0
	attempt_time=0
	code_entry=""
	patrol=0
	enemy_refresh=0
	footbeat=0
	enemy_path.clear()
	depot.gate.position.y=0
	depot.switch_light.light_color=Color("#ff6355")
	depot.ghost.position=depot.pos(Depot.GHOST)
	depot.ghost.hide()
	if depot.ghost_player: depot.ghost_player.active=false
	for n in depot.tapes: n.show()
	for n in depot.battery_nodes: n.show()
	_camera(1.0)

func _mode(value: Mode) -> void:
	mode=value
	_clear_touches()
	var title_mode:=mode==Mode.MENU or mode==Mode.ENTRY
	overlay.visible=mode!=Mode.PLAY and mode!=Mode.INTRO and mode!=Mode.WRITE
	entry_fade.visible=mode==Mode.ENTRY
	writing_ui.visible=mode==Mode.WRITE
	opening_ui.visible=mode==Mode.INTRO
	menu.visible=title_mode
	grade.visible=title_mode
	overlay.color=Color(0,0,0,0) if title_mode else Color(.026,.048,.055,.89)
	if mode==Mode.MENU:
		entry_button.disabled=false
		entry_button.text="ENTER THE TERMINAL    ›"
		camera.position=depot.pos(Depot.SPAWN)+Vector3(-1.81,1.49,.57)
		camera.rotation=Vector3(-.036,.22,0)
		torch.hide()
	hud.visible=mode==Mode.PLAY
	if not touch_mode and DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode==Mode.PLAY else Input.MOUSE_MODE_VISIBLE
	if mode==Mode.PLAY:
		if depot.ghost_player: depot.ghost_player.active=depot.ghost.visible
		return
	if mode==Mode.INTRO or mode==Mode.WRITE or mode==Mode.ENTRY: return
	if depot.ghost_player: depot.ghost_player.active=false
	for child in modal.get_children():
		modal.remove_child(child)
		child.queue_free()
	match mode:
		Mode.PAUSE:
			_headline(modal,"TERMINAL 04  /  PAUSED",47,Color("#f3e9d2"))
			_line(modal,"%d/3 tapes recovered    •    %d/3 documents in evidence" % [tapes.count(true),evidence.count(true)],19,Color("#a9d0ce"))
			_button(modal,"RESUME",func():_mode(Mode.PLAY))
			_button(modal,"OPEN CASE FILE",func():_open_case(-1,Mode.PAUSE))
			_button(modal,"AUDIO: "+("OFF" if sound_off else "ON"),_toggle_audio)
			_button(modal,"RESTART",_start)
			_button(modal,"ASSET CREDITS",func(): OS.shell_open("https://github.com/h1collab/ggme/blob/last-ferry-0317/ferry/CREDITS.md"))
		Mode.CASEFILE:
			_draw_case()
		Mode.KEYPAD:
			_headline(modal,"PIER 04  /  GATE OVERRIDE",46,Color("#eac292"))
			clue_read=_line(modal,"FREIGHT  →  TICKETS  →  PUMP",17,Color("#a9d0ce"))
			keypad_read=_headline(modal,"_ _ _ _",45,Color("#f5e7cb"))
			var row := HBoxContainer.new()
			row.alignment=BoxContainer.ALIGNMENT_CENTER
			modal.add_child(row)
			for i in range(10):
				_button(row,str(i),func():_keypad_digit(str(i)),Vector2(47,43))
			var actions:=HBoxContainer.new()
			actions.alignment=BoxContainer.ALIGNMENT_CENTER
			modal.add_child(actions)
			_button(actions,"CLEAR",_keypad_clear,Vector2(120,45))
			_button(actions,"OPEN",_keypad_submit,Vector2(120,45))
			_button(actions,"BACK",func():_mode(Mode.PLAY),Vector2(120,45))
		Mode.WIN:
			var resolved := outcome!="outbound"
			var proved:=outcome=="paper_trail"
			var recovered := outcome in ["return_line","paper_trail"]
			var tag: String={"outbound":"ENDING 01 / OUTBOUND","home":"ENDING 02 / BEACON HOME","return_line":"ENDING 03 / RETURN LINE","paper_trail":"ENDING 04 / PAPER TRAIL"}[outcome]
			_line(modal,tag,19,Color("#d4ad7e"))
			_headline(modal,("THE TICKET SURVIVED" if proved else "ALL NAMES ACCOUNTED FOR") if recovered else ("THE HARBOR ANSWERED" if resolved else "THE CLOCK MOVED"),57,Color("#f3e9d2"))
			var epilogue := "03:18. Two lights answered from the fog. Mara read forty-one names aloud. When the last passenger stepped ashore, the Watchman's footsteps stopped." if resolved else "03:18. The terminal slipped away behind the boat. From across the water, you heard the departure bell ring at 03:17 one more time."
			if recovered: epilogue="03:19. Mara signed the line herself. You let the transmitter stay open until the last set of footsteps reached the quay. Back at the desk, the ink on line 42 was still wet."
			if proved: epilogue="Mara placed the blue stub beside line 42. This time nobody could cross it out. As the shift ended, she left the unsent letter on the empty chair marked S. At 03:20 the watch bell finally fell silent."
			_prose(modal,epilogue,24,Color("#d5e1d7"),640)
			_line(modal,"TIME  /  %02d:%02d     CAUGHT  /  %d" % [int(attempt_time)/60,int(attempt_time)%60,catches],17,Color("#e8af77"))
			_button(modal,"PLAY AGAIN",_start)

func _open_case(page: int,back_to: Mode) -> void:
	case_page=page
	case_return=back_to
	_mode(Mode.CASEFILE)

func _draw_case() -> void:
	_line(modal,"PORT AUTHORITY  /  NIGHT LOG 04",15,Color("#c9a679"))
	_headline(modal,"THE 03:17 CASE FILE",56,Color("#efe6d3"))
	var tabs:=HBoxContainer.new()
	tabs.alignment=BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation",8)
	modal.add_child(tabs)
	_button(tabs,("•  " if case_page==-1 else "")+"INDEX",func():_open_case(-1,case_return),Vector2(99,43))
	for i in CaseFile.TABS.size():
		var tag: String=CaseFile.TABS[i]
		var mark := "•  " if i==case_page else ""
		_button(tabs,mark+tag,func():_open_case(i,case_return),Vector2(99,43))
	_button(tabs,("•  " if case_page==3 else "")+"DISPATCH",func():_open_case(3,case_return),Vector2(99,43))
	_button(tabs,("•  " if case_page==4 else "")+"LETTER 42",func():_open_case(4,case_return),Vector2(99,43))
	var frame:=PanelContainer.new()
	frame.custom_minimum_size=Vector2(660,258)
	var sheet:=_style(Color("#122729"),Color("#527069"))
	sheet.content_margin_left=25
	sheet.content_margin_right=25
	sheet.content_margin_top=20
	sheet.content_margin_bottom=16
	frame.add_theme_stylebox_override("panel",sheet)
	modal.add_child(frame)
	var page:=VBoxContainer.new()
	page.add_theme_constant_override("separation",11)
	frame.add_child(page)
	if case_page<0:
		_headline(page,"EVIDENCE INDEX",35,Color("#e9d5ac"))
		var notes:=PackedStringArray()
		for i in tapes.size():
			if tapes[i]: notes.append(TAPE_NAMES[i])
		_prose(page,"Recordings: "+("none recovered" if notes.is_empty() else "   /   ".join(notes))+".",21,Color("#d7e2d9"),610)
		var detail := "Three documents are still in the terminal. The tabs show where to look. You can leave at Pier 04 without solving the case."
		if evidence.count(true)==3:
			detail="The beacon is lit. Board at Pier 04 when you're ready." if beacon_on else ("The side circuit is ready. Open the pier gate and use the red switch on the right wall before boarding." if archive_synced else "The documents point to a side circuit. Bring them to the radio after recovering the tapes.")
		_prose(page,detail,21,Color("#b8d0c4"),610)
	elif case_page==3:
		_headline(page,CaseFile.DISPATCH_TITLE,35,Color("#e9d5ac"))
		_prose(page,CaseFile.DISPATCH_LOG[dispatch_stage],22,Color("#d7e2d9"),610)
		if writing_solved: _prose(page,"Recovered slip: keep the return line open after the beacon is lit.",17,Color("#e2c28b"),610)
		if dispatch_stage==1: _prose(page,"When the beacon answers, try the handset again.",19,Color("#b8d0c4"),610)
	elif case_page==4:
		_headline(page,CaseFile.SEALED_TITLE,35,Color("#e9d5ac"))
		_prose(page,CaseFile.SEALED_TEXT if letter_found else "A sealed envelope is locked in the correction desk. Restore the missing name and check the drawer.",22,Color("#d7e2d9"),610)
		if ticket_found: _prose(page,CaseFile.TICKET_TEXT,17,Color("#e2c28b"),610)
	else:
		_headline(page,CaseFile.TITLES[case_page] if evidence[case_page] else "UNRECOVERED DOCUMENT",35,Color("#e9d5ac"))
		_prose(page,CaseFile.TEXT[case_page] if evidence[case_page] else CaseFile.LOCATIONS[case_page],22,Color("#d7e2d9"),610)
	_line(modal,"%d / 3 DOCUMENTS RECOVERED" % evidence.count(true),16,Color("#b0cbbf"))
	_button(modal,"BACK TO THE DESK" if case_return==Mode.WRITE else ("BACK TO THE TERMINAL" if case_return==Mode.PLAY else "BACK TO PAUSE"),func():_mode(case_return),Vector2(260,48))

func _begin_entry() -> void:
	if mode!=Mode.MENU: return
	entry_elapsed=0.0
	_mode(Mode.ENTRY)
	entry_button.disabled=true
	entry_button.text="TUNING IN…"
	if not sound_off: entry_radio.play()
	_entry_picture(0.0)

func _entry_picture(at: float) -> void:
	# Two brief, soft dips in the actual terminal light, never a strobe.
	var a:=smoothstep(.07,.20,at)*(1.0-smoothstep(.20,.31,at))
	var b:=smoothstep(.34,.44,at)*(1.0-smoothstep(.44,.60,at))
	var flutter:=maxf(a*.37,b*.25)
	depot.entry_lamp.light_energy=Depot.ENTRY_LAMP_ENERGY*(1.0-flutter)
	entry_fade.color=Color(.011,.018,.020,smoothstep(.50,.88,at))

func _start() -> void:
	_reset_round()
	if not opening:
		opening=OpeningStage.new()
		add_child(opening)
		opening.build(depot)
	opening_elapsed=0
	_mode(Mode.INTRO)
	torch.hide()
	opening.start(camera)
	_sample_opening(0)

func _process(dt: float) -> void:
	if mode==Mode.ENTRY:
		entry_elapsed=minf(entry_elapsed+dt,ENTRY_TIME)
		_entry_picture(entry_elapsed)
		if entry_elapsed>=ENTRY_TIME:
			depot.entry_lamp.light_energy=Depot.ENTRY_LAMP_ENERGY
			_start()
		return
	if mode!=Mode.INTRO: return
	var previous:=opening_elapsed
	opening_elapsed=minf(OpeningStage.DURATION,opening_elapsed+dt)
	if previous<3.32 and opening_elapsed>=3.32: _cue(.48,-17)
	if previous<3.69 and opening_elapsed>=3.69: _cue(.62,-19)
	if previous<4.24 and opening_elapsed>=4.24: _cue(.53,-19)
	if previous<4.60 and opening_elapsed>=4.60: _cue(.34,-12)
	if previous<6.42 and opening_elapsed>=6.42: _cue(.83,-20)
	if previous<8.22 and opening_elapsed>=8.22: _cue(1.21,-26)
	if previous<10.66 and opening_elapsed>=10.66: _cue(.79,-16)
	if previous<12.54 and opening_elapsed>=12.54: _cue(.48,-20)
	if opening_elapsed>=OpeningStage.DURATION:
		_finish_opening()
	else:
		_sample_opening(opening_elapsed)

func _sample_opening(at: float) -> void:
	if at<OpeningStage.PLAYER_SHOT:
		opening.sample(at,camera)
	else:
		camera.fov=71
		_camera(1.0)
		torch.hide()
	var darkness:=1.0-smoothstep(0.0,.70,at)
	if at>=3.10 and at<3.68:
		darkness=maxf(darkness,1.0-absf(at-3.32)/(.22 if at<3.32 else .36))
	if at>=6.19 and at<6.74:
		darkness=maxf(darkness,1.0-absf(at-6.42)/(.23 if at<6.42 else .32))
	if at>=10.05 and at<10.60:
		darkness=maxf(darkness,1.0-absf(at-OpeningStage.RADIO_SHOT)/(.22 if at<OpeningStage.RADIO_SHOT else .33))
	darkness=maxf(darkness,smoothstep(13.98,14.56,at)*(1.0-smoothstep(14.69,OpeningStage.DURATION,at)))
	opening_fade.color=Color(.009,.014,.017,clampf(darkness,0.0,1.0))
	opening_meter.value=at
	if at<3.32:
		opening_caption.text="PROLOGUE  /  PIER 04"
	elif at<6.42:
		opening_caption.text="ONE MINUTE BEFORE DEPARTURE"
	elif at<9.52:
		opening_caption.text="ITEM 42  /  PASSENGER REGISTER"
	elif at<10.55:
		opening_caption.text="THERE WAS ONE MORE NAME."
	elif at<12.53:
		opening_caption.text="MARA / PIER FOUR, CAN YOU STILL HEAR ME?"
	elif at<14.41:
		opening_caption.text="DISPATCH / FORTY-ONE. CLOSE THE RETURN LEDGER."
	else:
		opening_caption.text=""

func _finish_opening() -> void:
	if mode!=Mode.INTRO: return
	opening.stop()
	camera.fov=71
	_camera(1.0)
	_note("03:17 / One voice is still calling Pier Four. Find the three night-shift recordings.",8)
	_mode(Mode.PLAY)

func _toggle_audio() -> void:
	sound_off=not sound_off
	room_tone.stream_paused=sound_off
	signal_fx.volume_db=-80 if sound_off else -16
	_mode(Mode.PAUSE)

func _input(event: InputEvent) -> void:
	if mode==Mode.WRITE:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
			if write_field.has_ime_text(): write_field.cancel_ime()
			else: _leave_writing()
			get_viewport().set_input_as_handled()
		return
	if mode==Mode.INTRO:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE,KEY_SPACE]:
			_finish_opening()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_ESCAPE:
			if mode==Mode.PLAY:_mode(Mode.PAUSE)
			elif mode==Mode.PAUSE or mode==Mode.KEYPAD:_mode(Mode.PLAY)
			elif mode==Mode.CASEFILE:_mode(case_return)
			return
		if event.physical_keycode==KEY_J:
			if mode==Mode.PLAY or mode==Mode.PAUSE: _open_case(-1,mode)
			elif mode==Mode.CASEFILE: _mode(case_return)
			return
		if mode==Mode.MENU and event.physical_keycode==KEY_ENTER:
			_begin_entry()
			return
		if mode==Mode.KEYPAD:
			var code: int = event.physical_keycode
			if code>=KEY_0 and code<=KEY_9:_keypad_digit(str(code-KEY_0))
			elif code==KEY_ENTER:_keypad_submit()
			elif code==KEY_BACKSPACE:_keypad_clear()
			return
		if mode==Mode.PLAY:
			match event.physical_keycode:
				KEY_E: _interact()
				KEY_F: _toggle_light()
				KEY_C: crouch=not crouch
	if mode!=Mode.PLAY:return
	if event is InputEventMouseMotion and not touch_mode:
		_look(event.relative*.0026)
	if not touch_mode: return
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			if event.index==drag_left:
				drag_left=-1
				touch_axis=Vector2.ZERO
				joystick.state(touch_axis,false)
			if event.index==drag_right: drag_right=-1
			button_touches.erase(event.index)
			_touch_feedback()
			return
		var dest := _control_at(event.position)
		if not dest.is_empty():
			button_touches[event.index]=dest
			_touch_action(dest)
			_touch_feedback()
		elif joystick.contains(event.position):
			if drag_left<0:
				drag_left=event.index
				_stick(event.position)
		elif drag_right<0 and event.position.x>get_viewport().get_visible_rect().size.x*.34:
			drag_right=event.index
	if event is InputEventScreenDrag:
		if event.index==drag_left:
			_stick(event.position)
		elif event.index==drag_right:
			_look(event.relative*.0041)

func _clear_touches() -> void:
	drag_left=-1
	drag_right=-1
	touch_axis=Vector2.ZERO
	button_touches.clear()
	if joystick:
		joystick.state(Vector2.ZERO,false)
		_touch_feedback()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_touches()

func _stick(at: Vector2) -> void:
	var offset:=joystick.local_offset(at)/47.0
	var magnitude:=offset.length()
	touch_axis=Vector2.ZERO if magnitude<.14 else offset.normalized()*clampf((magnitude-.14)/.86,0,1)
	joystick.state(touch_axis,true)

func _look(delta: Vector2) -> void:
	yaw -= delta.x
	pitch=clampf(pitch-delta.y,-1.30,1.30)

func _control_at(at: Vector2) -> String:
	for k in action_buttons:
		if action_buttons[k].contains(at): return k
	return ""

func _touch_feedback() -> void:
	if not is_instance_valid(joystick): return
	var pressed := button_touches.values()
	action_buttons["USE"].state(Vector2.ZERO,"USE" in pressed,not target.is_empty(),not target.is_empty())
	action_buttons["LIGHT"].state(Vector2.ZERO,"LIGHT" in pressed,light_on and not hidden and battery>0)
	action_buttons["CROUCH"].state(Vector2.ZERO,"CROUCH" in pressed,crouch)
	action_buttons["PAUSE"].state(Vector2.ZERO,"PAUSE" in pressed)

func _touch_action(k: String) -> void:
	match k:
		"USE":_interact()
		"LIGHT":_toggle_light()
		"CROUCH":crouch=not crouch
		"PAUSE":_mode(Mode.PAUSE)

func _toggle_light() -> void:
	light_on=not light_on if battery>0 else false

func _physics_process(dt: float) -> void:
	if mode!=Mode.PLAY: return
	clock+=dt
	attempt_time+=dt
	grace=maxf(0,grace-dt)
	var v:=touch_axis
	if not touch_mode:
		v=Vector2(
			float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
		).limit_length(1)
	var run:=not crouch and not touch_mode and Input.is_physical_key_pressed(KEY_SHIFT) and fuel>.07
	fuel=clampf(fuel+dt*(-.26 if run and v.length_squared()>.01 else .24),0,1)
	if not hidden:
		var speed:=1.38 if crouch else (4.95 if run else 3.18)
		var delta:=Vector3(v.x,0,v.y).rotated(Vector3.UP,yaw)*dt*speed
		if _free_step(player_pos+Vector3(delta.x,0,0)): player_pos.x+=delta.x
		if _free_step(player_pos+Vector3(0,0,delta.z)): player_pos.z+=delta.z
		stride+=dt*v.length()*(7.3 if run else (2.6 if crouch else 4.4))
		if v.length_squared()>.028:
			footbeat+=dt*(1.55 if run else .83)
			if footbeat>0.54:
				footbeat=0
				_cue(.61 if run else .74,-26 if crouch else -20)
	else:
		player_pos=hide_pos
	if light_on and not hidden:
		battery=maxf(0,battery-dt*.57)
		if battery<=0: light_on=false
	_camera(dt)
	_stalker(dt,run and v.length_squared()>.05)
	if broadcast and depot.gate.position.y<2.9 and code_entry==CODE:
		depot.gate.position.y=minf(2.9,depot.gate.position.y+dt*2.06)
	_set_hud()

func _free_step(point: Vector3) -> bool:
	var gate_z: float = depot.pos(Depot.EXIT).z
	return depot.walkable(point) and (depot.gate.position.y>2.35 or point.z>=gate_z+.25)

func _camera(dt: float) -> void:
	var eyes:=1.04 if crouch or hidden else 1.65
	var to:=player_pos+Vector3(0,eyes+sin(stride*2.0)*.026,0)
	if dt>=1: camera.position=to
	else: camera.position=camera.position.lerp(to,1.0-exp(-dt*15))
	camera.rotation=Vector3(pitch,yaw,0)
	torch.visible=light_on and not hidden and battery>0
	torch.light_energy=1.9 + minf(.28,battery*.007)+sin(clock*11.7)*.06
	vignette.set_shader_parameter("dread",chase if not hidden else .16)

func _find_target() -> void:
	target=""
	target_index=-1
	var best:=1.95
	if hidden:
		target="hide"
		return
	for i in Depot.TAPES.size():
		if not tapes[i]: best=_near("tape",i,depot.pos(Depot.TAPES[i]),best)
	for i in Depot.BATTERIES.size():
		if not batteries[i]:best=_near("battery",i,depot.pos(Depot.BATTERIES[i]),best)
	for i in Depot.HIDES.size():
		best=_near("hide",i,depot.pos(Depot.HIDES[i]),best)
	for i in Depot.EVIDENCE.size():
		if not evidence[i]: best=_near("document",i,depot.pos(Depot.EVIDENCE[i]),best)
	best=_near("radio",0,depot.pos(Depot.RADIO),best)
	best=_near("write",0,depot.pos(Depot.WRITING),best)
	if letter_found and not ticket_found: best=_near("ticket",0,depot.pos(Depot.RETURN_TICKET),best)
	if broadcast: best=_near("dispatch",0,depot.pos(Depot.DISPATCH),best)
	if archive_synced and not beacon_on and depot.gate.position.y>2.35:
		best=_near("beacon",0,depot.pos(Depot.BEACON),best)
	_near("gate",0,depot.pos(Depot.EXIT),best)

func _near(key: String,id: int,at: Vector3,best: float) -> float:
	var n:=player_pos.distance_to(at)
	if n<best and depot.visible_from(player_pos,at):
		target=key
		target_index=id
		return n
	return best

func _interact() -> void:
	if mode!=Mode.PLAY:return
	_find_target()
	match target:
		"write": _open_writing()
		"ticket":
			ticket_found=true
			depot.ticket_node.hide()
			_note("BLUE RETURN TICKET / Keep it for Mara when the return line answers.",8)
			_cue(.98,-15)
			_open_case(4,Mode.PLAY)
		"tape":
			tapes[target_index]=true
			depot.tapes[target_index].hide()
			_note(TAPE_NOTES[target_index],8)
			_cue(1.18,-16)
		"document":
			var id:=target_index
			evidence[id]=true
			depot.evidence_nodes[id].hide()
			_cue(1.02,-21)
			_open_case(id,Mode.PLAY)
			_note(CaseFile.DISCOVERY[id],5)
		"beacon":
			beacon_on=true
			depot.set_beacon(true)
			depot.set_dispatch(1 if dispatch_stage<2 else 2)
			_note("MARA / I see the light. The return-line handset is ringing on the left wall.",8)
			_cue(1.23,-11)
		"dispatch":
			if dispatch_stage==0:
				dispatch_stage=1
				depot.set_dispatch(1)
			elif beacon_on:
				dispatch_stage=2
				depot.set_dispatch(2)
			_cue(.78,-17)
			_open_case(3,Mode.PLAY)
		"battery":
			batteries[target_index]=true
			depot.battery_nodes[target_index].hide()
			battery=minf(100,battery+44)
			_note("Battery recovered. Use it when you need the light.",4)
			_cue(.92,-17)
		"hide":
			hidden=not hidden
			if hidden:
				hide_pos=player_pos
				light_on=false
				chase=0.0
				_note("Stay still. USE to step out.",4)
			else:
				grace=maxf(.75,grace)
		"radio":
			if not _all_tapes():
				_note("The radio needs all three logs to reconstruct the message.",5)
			else:
				broadcast=true
				depot.set_dispatch(2 if dispatch_stage==2 else 1)
				if evidence.count(true)==3 and not archive_synced:
					archive_synced=true
					_note("RADIO / The side circuit answers. At Pier 04, open the gate, then power the red switch on the right wall.",9)
				elif archive_synced:
					_note("RADIO / Follow the emergency order in your case file.",5)
				else:
					_note("RADIO / Read the log digits in order, A, B, C. Pier 04 will open. A second voice says: don't leave us in the fog.",9)
				_cue(.90,-12)
		"gate":
			if not broadcast:
				_note("The pier is sealed. Restore the radio message first.",5)
			elif code_entry==CODE:
				if depot.gate.position.y>2.35:
					outcome=(("paper_trail" if ticket_found else "return_line") if dispatch_stage==2 else "home") if beacon_on else "outbound"
					_mode(Mode.WIN)
					_cue(1.48,-12)
				else:
					_note("The gate is lifting. Wait for it to clear.",2.4)
			else:
				code_entry=""
				_mode(Mode.KEYPAD)
		_: _note("Get closer to an object to interact.",2)

func _all_tapes() -> bool:
	return tapes[0] and tapes[1] and tapes[2]

func _keypad_digit(d: String) -> void:
	if code_entry.length()<4:
		code_entry+=d
		keypad_read.text=code_entry+"·".repeat(4-code_entry.length())
		_cue(.85,-24)

func _keypad_clear() -> void:
	code_entry=""
	keypad_read.text="_ _ _ _"

func _keypad_submit() -> void:
	if code_entry==CODE and broadcast:
		depot.switch_light.light_color=Color("#92e6ab")
		_mode(Mode.PLAY)
		_note("Gate unlocked. USE at the gate to board.",4)
		_cue(1.45,-14)
	else:
		_keypad_clear()
		clue_read.text="INCORRECT  /  Check the A → B → C recording order."
		_cue(.61,-18)

func _stalker(dt: float,noisy: bool) -> void:
	if not tapes.has(true):return
	active_since+=dt
	if active_since<6.5:return
	if not depot.ghost.visible:
		depot.ghost.show()
		if depot.ghost_player: depot.ghost_player.active=true
		_note("Footsteps on the tiles. Switch off the light and crouch.",5)
	var e: Vector3=depot.ghost.position
	var distance:=e.distance_to(player_pos)
	var sight: bool=not hidden and grace<=0 and distance<(12.6 if light_on else (8.7 if noisy else (3.15 if crouch else 6.2))) and depot.visible_from(e,player_pos)
	chase=clampf(chase+dt*(1.05 if sight else -.58),0,1)
	enemy_refresh-=dt
	var want:Vector2i
	var points:=[Vector2i(9,5),Vector2i(13,5),Vector2i(12,10),Vector2i(9,11),Vector2i(6,10),Vector2i(6,5)]
	if sight or chase>.55:
		want=depot.cell(player_pos)
	else:
		want=points[patrol]
		if e.distance_to(depot.pos(want))<.32: patrol=(patrol+1)%points.size()
	if enemy_refresh<=0:
		enemy_refresh=.24
		enemy_path=depot.route(depot.cell(e),want)
	var dest:Vector3=depot.pos(enemy_path[0]) if not enemy_path.is_empty() else (player_pos if sight and depot.visible_from(e,player_pos) else e)
	var d:=dest-e
	if d.length()>0.04:
		depot.ghost.position=e.move_toward(dest,(2.78 if sight else 1.67)*dt)
		depot.ghost.rotation.y=lerp_angle(depot.ghost.rotation.y,atan2(-d.x,-d.z),minf(1,dt*8))
	if distance<.85 and sight and not hidden:
		_caught()

func _caught() -> void:
	catches+=1
	grace=7.0
	chase=0.0
	hidden=false
	player_pos=depot.pos(Depot.SPAWN)
	depot.ghost.position=depot.pos(Depot.GHOST)
	enemy_path.clear()
	yaw=0
	pitch=0
	light_on=false
	battery=maxf(battery,29)
	_camera(1.0)
	_note("03:17 again. Your recordings are still in your pocket.",7)
	_cue(.42,-9)

func _set_hud() -> void:
	text_timer=maxf(0,text_timer-get_physics_process_delta_time())
	subtitle_panel.visible=text_timer>0
	objective.text="COLLECT LOGS  /  %s of 3" % tapes.count(true) if not _all_tapes() else ("RECONSTRUCT THE RADIO MESSAGE" if not broadcast else ("BOARD AT PIER 04" if code_entry==CODE else "UNLOCK THE GATE AT PIER 04"))
	meters.text="FLASHLIGHT %02d%%   /   %s" % [roundi(battery),"HIDDEN" if hidden else ("CROUCH" if crouch else "STANDING")]
	if broadcast and archive_synced and not beacon_on and code_entry==CODE:
		objective.text="RELIGHT THE BEACON  /  OR BOARD AT PIER 04"
	if beacon_on and dispatch_stage<2:
		objective.text="ANSWER THE RETURN LINE  /  OR BOARD"
	danger_text.text="HEARD" if chase>.55 else ""
	_find_target()
	var labels:={"tape":"TAKE LOG","write":"SIT AND WRITE","ticket":"RECOVER RETURN TICKET","document":"READ DOCUMENT","beacon":"RESTORE BEACON","dispatch":("ANSWER RETURN CALL" if beacon_on else "LISTEN TO DISPATCH"),"battery":"TAKE BATTERY","hide":("STEP OUT" if hidden else "HIDE"),"radio":"USE RADIO","gate":("BOARD FERRY" if code_entry==CODE else "GATE PANEL")}
	prompt.text=("USE  /  " if touch_mode else "E  /  ")+labels[target] if labels.has(target) else ""
	_touch_feedback()

func _note(msg: String,duration:float) -> void:
	text_timer=duration
	log_line.text=msg
	subtitle_panel.show()

func _audio_setup() -> void:
	room_tone=AudioStreamPlayer.new()
	room_tone.stream=_wav(true)
	room_tone.volume_db=-29
	add_child(room_tone)
	room_tone.play()
	signal_fx=AudioStreamPlayer.new()
	signal_fx.stream=_wav(false)
	add_child(signal_fx)
	entry_radio=AudioStreamPlayer.new()
	entry_radio.stream=_radio_static()
	entry_radio.volume_db=-16
	add_child(entry_radio)

func _radio_static() -> AudioStreamWAV:
	var sample:=AudioStreamWAV.new()
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate=16000
	var rng:=RandomNumberGenerator.new()
	rng.seed=31074
	var count:=12000
	var bytes:=PackedByteArray()
	bytes.resize(count*2)
	var smooth_noise:=0.0
	var low_band:=0.0
	for i in count:
		var t:=i/16000.0
		smooth_noise=lerpf(smooth_noise,rng.randf_range(-1,1),.40)
		low_band=lerpf(low_band,smooth_noise,.11)
		var gate:=smoothstep(0.0,.05,t)*(1.0-smoothstep(.52,.74,t))
		var mod:=.63+sin(TAU*14.4*t)*.23+sin(TAU*3.1*t)*.12
		var click:=sin(TAU*572*t)*.09*exp(-t*23.0)
		var static_sample:=(smooth_noise-low_band)*mod*.81+click
		bytes.encode_s16(i*2,roundi(static_sample*gate*26500))
	sample.data=bytes
	return sample

func _cue(rate:float,volume:float) -> void:
	if not signal_fx or sound_off:return
	signal_fx.pitch_scale=rate
	signal_fx.volume_db=volume
	signal_fx.play()

func _wav(looped:bool) -> AudioStreamWAV:
	var sample:=AudioStreamWAV.new()
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate=16000
	var count:=32000 if looped else 5760
	var bytes:=PackedByteArray()
	bytes.resize(count*2)
	for i in count:
		var t:=float(i)/16000.0
		var a:=sin(TAU*42*t)*.31+sin(TAU*55.5*t)*.22 if looped else sin(TAU*(113-t*155)*t)*.62*exp(-t*13)
		bytes.encode_s16(i*2,int(a*29000))
	sample.data=bytes
	if looped:
		sample.loop_mode=AudioStreamWAV.LOOP_FORWARD
		sample.loop_end=count
	return sample

func _build_ui() -> void:
	var layer:=CanvasLayer.new()
	add_child(layer)
	screen=Control.new()
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var film:=ColorRect.new()
	screen.add_child(film)
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film.mouse_filter=Control.MOUSE_FILTER_IGNORE
	vignette=ShaderMaterial.new()
	vignette.shader=preload("res://ferry/frame.gdshader")
	film.material=vignette
	hud=Control.new()
	screen.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	objective=_line(hud,"",20,Color("#e8ede0"))
	_pin(objective,Control.PRESET_TOP_LEFT,Vector2(32,29))
	meters=_line(hud,"",15,Color("#e4c79e"))
	_pin(meters,Control.PRESET_BOTTOM_LEFT,Vector2(36,-20 if not touch_mode else -202))
	danger_text=_line(hud,"",22,Color("#f89a82"))
	danger_text.custom_minimum_size.x=170
	danger_text.size.x=170
	_pin(danger_text,Control.PRESET_CENTER_TOP,Vector2(0,27))
	prompt=_line(hud,"",18,Color("#dfeadd"))
	prompt.custom_minimum_size.x=420
	prompt.size.x=420
	_pin(prompt,Control.PRESET_CENTER_BOTTOM,Vector2(0,-106))
	subtitle_panel=PanelContainer.new()
	subtitle_panel.size=Vector2(620,53)
	subtitle_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var backing:=_style(Color(.026,.047,.051,.82),Color(.40,.51,.475,.45))
	backing.content_margin_left=16
	backing.content_margin_right=16
	backing.content_margin_top=9
	backing.content_margin_bottom=9
	subtitle_panel.add_theme_stylebox_override("panel",backing)
	hud.add_child(subtitle_panel)
	_pin(subtitle_panel,Control.PRESET_CENTER_BOTTOM,Vector2(0,-21))
	log_line=_line(subtitle_panel,"",20,Color("#f0e1c7"))
	log_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	subtitle_panel.hide()
	if touch_mode:
		joystick=TouchSurface.new()
		joystick.configure("MOVE",146)
		hud.add_child(joystick)
		_pin(joystick,Control.PRESET_BOTTOM_LEFT,Vector2(44,-40))
		for row in [["USE",102,Control.PRESET_BOTTOM_RIGHT,Vector2(-40,-44)],
				["LIGHT",77,Control.PRESET_BOTTOM_RIGHT,Vector2(-154,-115)],
				["CROUCH",77,Control.PRESET_BOTTOM_RIGHT,Vector2(-163,-27)],
				["PAUSE",54,Control.PRESET_TOP_RIGHT,Vector2(-43,28)]]:
			var button:=TouchSurface.new()
			button.configure(row[0],row[1])
			hud.add_child(button)
			_pin(button,row[2],row[3])
			action_buttons[row[0]]=button
	overlay=ColorRect.new()
	overlay.color=Color(.026,.057,.066,.87)
	screen.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal=VBoxContainer.new()
	modal.custom_minimum_size.x=635
	modal.add_theme_constant_override("separation",12)
	modal.alignment=BoxContainer.ALIGNMENT_CENTER
	center.add_child(modal)
	grade=ColorRect.new()
	overlay.add_child(grade)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shade := ShaderMaterial.new()
	shade.shader=preload("res://ferry/menu_grade.gdshader")
	grade.material=shade
	menu=Control.new()
	overlay.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_build_title()
	_build_opening_ui()
	_build_writing_ui()
	entry_fade=ColorRect.new()
	screen.add_child(entry_fade)
	entry_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entry_fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	entry_fade.hide()

func _build_writing_ui() -> void:
	writing_ui=Control.new()
	screen.add_child(writing_ui)
	writing_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	writing_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var panel:=PanelContainer.new()
	panel.size=Vector2(437,262)
	var style:=_style(Color(.035,.078,.080,.96),Color("#86948a"))
	style.content_margin_left=18
	style.content_margin_right=18
	style.content_margin_top=12
	style.content_margin_bottom=14
	panel.add_theme_stylebox_override("panel",style)
	writing_ui.add_child(panel)
	_pin(panel,Control.PRESET_TOP_RIGHT,Vector2(-28,34))
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",8)
	panel.add_child(col)
	_headline(col,"THE CORRECTION DESK",37,Color("#f4e5c6"))
	_prose(col,"Whose name is missing from line 42? Check the passenger manifest in the case file.",17,Color("#d8e1d5"),391)
	write_field=LineEdit.new()
	write_field.max_length=48
	write_field.custom_minimum_size=Vector2(391,52)
	write_field.placeholder_text="Write a name…"
	write_field.virtual_keyboard_enabled=true
	write_field.virtual_keyboard_show_on_focus=true
	write_field.add_theme_font_override("font",depot.writing.page.writing_font)
	write_field.add_theme_font_size_override("font_size",25)
	write_field.add_theme_stylebox_override("normal",_style(Color("#eee6d1"),Color("#a69777")))
	write_field.add_theme_color_override("font_color",Color("#263134"))
	write_field.add_theme_color_override("font_placeholder_color",Color("#686f69"))
	write_field.add_theme_color_override("caret_color",Color("#263134"))
	col.add_child(write_field)
	write_field.text_changed.connect(_write_content)
	write_field.text_submitted.connect(func(_value:String):_check_writing())
	write_status=_prose(col,"",17,Color("#e8c996"),391)
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",10)
	col.add_child(row)
	_button(row,"CHECK NAME",_check_writing,Vector2(181,45))
	_button(row,"STAND UP",_leave_writing,Vector2(181,45))
	_button(col,"LIFT SEALED LETTER",_lift_writing_letter,Vector2(365,45))
	letter_button=col.get_child(col.get_child_count()-1)
	letter_button.hide()
	depot.writing.drawer_opened.connect(_writing_drawer_open)
	depot.writing.letter_lifted.connect(_read_writing_letter)
	writing_ui.hide()

func _open_writing() -> void:
	_mode(Mode.WRITE)
	camera.fov=53
	camera.global_position=depot.writing.to_global(Vector3(.47,1.79,.97))
	camera.look_at(depot.writing.to_global(Vector3(.47,.92,.035)))
	torch.hide()
	write_field.text=written_text
	write_field.caret_column=written_text.length()
	letter_button.visible=depot.writing.has_letter
	write_status.text=("Check the drawer below." if not letter_found else "The letter has been filed in your case notes.") if writing_solved else "Your writing appears on the sheet as you type."
	if not touch_mode and DisplayServer.get_name()!="headless":
		write_field.grab_focus()

func _write_content(value: String) -> void:
	written_text=value.left(48)
	depot.writing.update_sheet(written_text,writing_solved,true)

func _check_writing() -> void:
	if mode!=Mode.WRITE: return
	write_field.apply_ime()
	_write_content(write_field.text)
	var key:=written_text.to_lower()
	for sep in [" ","　","	",".","．","·","・","-","–","—"]: key=key.replace(sep,"")
	if key in ["maravenn","mvenn","玛拉文","瑪拉文","马拉文","瑪拉溫","玛拉温"]:
		var fresh:=not writing_solved
		writing_solved=true
		depot.writing.update_sheet(written_text,true)
		write_status.text="The latch releases. Look inside the drawer."
		if fresh: _cue(1.13,-16)
	else:
		write_status.text="That name does not match the manifest. Your writing is still on the paper."
	write_field.release_focus()

func _writing_drawer_open() -> void:
	letter_button.visible=true
	if mode==Mode.WRITE:
		write_status.text="There is a sealed envelope inside."
		_cue(.71,-22)

func _lift_writing_letter() -> void:
	if mode!=Mode.WRITE or not depot.writing.lift_letter(): return
	letter_button.hide()
	write_status.text="The seal is still intact."
	_cue(1.18,-23)

func _read_writing_letter() -> void:
	letter_found=true
	depot.ticket_node.show()
	if mode==Mode.WRITE: _open_case(4,Mode.WRITE)

func _leave_writing() -> void:
	if mode!=Mode.WRITE: return
	write_field.apply_ime()
	_write_content(write_field.text)
	write_field.release_focus()
	camera.fov=71
	_camera(1.0)
	_mode(Mode.PLAY)
	if letter_found and not ticket_found: _note("UNSENT LETTER / Check the maintenance tray in the pump room.",6)

func _build_opening_ui() -> void:
	opening_ui=Control.new()
	screen.add_child(opening_ui)
	opening_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opening_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	opening_fade=ColorRect.new()
	opening_ui.add_child(opening_fade)
	opening_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opening_fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for down in [false,true]:
		var bar:=ColorRect.new()
		bar.color=Color("#080f12")
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		opening_ui.add_child(bar)
		bar.anchor_top=1.0 if down else 0.0
		bar.anchor_bottom=bar.anchor_top
		bar.anchor_right=1.0
		bar.offset_top=-68.0 if down else 0.0
		bar.offset_bottom=0.0 if down else 42.0
	opening_caption=_line(opening_ui,"",19,Color("#d3c6a9"))
	opening_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	opening_caption.size=Vector2(438,28)
	_pin(opening_caption,Control.PRESET_BOTTOM_LEFT,Vector2(42,-16))
	opening_meter=ProgressBar.new()
	opening_meter.show_percentage=false
	opening_meter.max_value=OpeningStage.DURATION
	opening_meter.step=0
	opening_meter.size=Vector2(148,3)
	opening_meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	opening_meter.add_theme_stylebox_override("background",_style(Color("#273633"),Color("#273633")))
	opening_meter.add_theme_stylebox_override("fill",_style(Color("#bc9365"),Color("#bc9365")))
	opening_ui.add_child(opening_meter)
	_pin(opening_meter,Control.PRESET_TOP_LEFT,Vector2(42,20))
	_button(opening_ui,"SKIP INTRO",_finish_opening,Vector2(154,44))
	opening_skip=opening_ui.get_child(opening_ui.get_child_count()-1)
	opening_skip.size=Vector2(154,44)
	_pin(opening_skip,Control.PRESET_BOTTOM_RIGHT,Vector2(-43,-12))
	opening_ui.hide()

func _build_title() -> void:
	var identity := _line(menu,"P O R T   A U T H O R I T Y     /     0 4",15,Color("#aec3ba"))
	_pin(identity,Control.PRESET_TOP_LEFT,Vector2(78,66))
	var keyline := ColorRect.new()
	keyline.color=Color("#bd9262")
	keyline.mouse_filter=Control.MOUSE_FILTER_IGNORE
	menu.add_child(keyline)
	keyline.size=Vector2(48,3)
	_pin(keyline,Control.PRESET_CENTER_LEFT,Vector2(79,-248))
	var last := _headline(menu,"LAST",104,Color("#ece5d4"))
	_pin(last,Control.PRESET_CENTER_LEFT,Vector2(77,-185))
	var ferry := _headline(menu,"FERRY",130,Color("#ece5d4"))
	_pin(ferry,Control.PRESET_CENTER_LEFT,Vector2(77,-78))
	var stamp := _headline(menu,"0 3 : 1 7",42,Color("#e9a46e"))
	_pin(stamp,Control.PRESET_CENTER_LEFT,Vector2(79,6))
	var intro := _line(menu,"The ferry left yesterday.\nThe radio says it is still waiting.",20,Color("#bacac3"))
	intro.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	_pin(intro,Control.PRESET_CENTER_LEFT,Vector2(80,63))
	var enter := VBoxContainer.new()
	menu.add_child(enter)
	_pin(enter,Control.PRESET_CENTER_LEFT,Vector2(80,155))
	_button(enter,"ENTER THE TERMINAL    ›",_begin_entry,Vector2(268,53))
	entry_button=enter.get_child(0)
	_build_control_guide()
	var edition:=_line(menu,"NIGHT SIGNAL   /   1.9.1",16,Color("#c6d6ca"))
	_pin(edition,Control.PRESET_BOTTOM_RIGHT,Vector2(-45,-34))

func _build_control_guide() -> void:
	control_guide=PanelContainer.new()
	control_guide.mouse_filter=Control.MOUSE_FILTER_IGNORE
	control_guide.size=Vector2(548,61)
	var back:=_style(Color("#102124"),Color("#647f78"))
	back.set_corner_radius_all(7)
	back.content_margin_left=17
	back.content_margin_right=17
	back.content_margin_top=10
	back.content_margin_bottom=10
	control_guide.add_theme_stylebox_override("panel",back)
	menu.add_child(control_guide)
	_pin(control_guide,Control.PRESET_BOTTOM_LEFT,Vector2(76,-25))
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",18)
	control_guide.add_child(row)
	var entries:= [["LEFT STICK","MOVE"],["RIGHT SWIPE","LOOK"]] if touch_mode else [["WASD","MOVE"],["MOUSE","LOOK"]]
	for i in entries.size():
		var group:=HBoxContainer.new()
		group.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		group.alignment=BoxContainer.ALIGNMENT_CENTER
		group.add_theme_constant_override("separation",10)
		row.add_child(group)
		var label:=_line(group,entries[i][0],25,Color("#f2eee1"))
		guide_titles.append(label)
		_line(group,"/",22,Color("#a6bfb1"))
		_line(group,entries[i][1],25,Color("#e9c696"))
		if i==0:
			var rule:=ColorRect.new()
			rule.color=Color("#5a716b")
			rule.custom_minimum_size=Vector2(1,27)
			rule.size_flags_vertical=Control.SIZE_SHRINK_CENTER
			rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
			row.add_child(rule)

func _pin(a:Control,b:int,c:Vector2) -> void:
	a.set_anchors_and_offsets_preset(b,Control.PRESET_MODE_KEEP_SIZE)
	a.position+=c

func _line(node: Control,value: String,font: int,col: Color) -> Label:
	var label:=Label.new()
	label.text=value
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font",TEXT_FACE)
	label.add_theme_font_size_override("font_size",font)
	label.add_theme_color_override("font_color",col)
	label.add_theme_color_override("font_shadow_color",Color("#172325"))
	label.add_theme_constant_override("shadow_offset_y",2)
	node.add_child(label)
	return label

func _headline(node: Control,value: String,font: int,col: Color) -> Label:
	var label:=_line(node,value,font,col)
	label.add_theme_font_override("font",TITLE_FACE)
	return label

func _prose(node: Control,value: String,font: int,col: Color,span: float) -> Label:
	var label:=_line(node,value,font,col)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	label.custom_minimum_size.x=span
	label.add_theme_constant_override("line_spacing",4)
	return label

func _style(col: Color,border: Color) -> StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=col
	box.border_color=border
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	return box

func _button(node: Control,title:String,action:Callable,extent:=Vector2(298,49)) -> void:
	var b:=Button.new()
	b.text=title
	b.custom_minimum_size=extent
	b.add_theme_font_override("font",TEXT_FACE)
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",_style(Color("#15282a"),Color("#81968a")))
	b.add_theme_stylebox_override("hover",_style(Color("#304845"),Color("#d0ddc4")))
	b.add_theme_stylebox_override("pressed",_style(Color("#52655d"),Color("#d9e8c8")))
	b.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	b.pressed.connect(action)
	node.add_child(b)
