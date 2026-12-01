extends Node3D

const AchievementStore=preload("res://backrooms/achievements.gd")
const Studio=preload("res://backrooms/studio_ident.gd")
const Title=preload("res://backrooms/title_front.gd")
const Survey=preload("res://backrooms/survey_map.gd")
const Loading = preload("res://backrooms/loading_board.gd")
const Hints = preload("res://backrooms/pc_hints.gd")
const FocusName = preload("res://backrooms/focus_name.gd")
const Researcher = preload("res://backrooms/researcher_ppe.gd")
const LAB_LENS = preload("res://backrooms/lab_lens.gdshader")
const LAB_CONTACT = preload("res://backrooms/lab_contact.gdshader")
const Depths = preload("res://backrooms/liminal.gd")
const Future = preload("res://backrooms/future94.gd")
const VHS = preload("res://backrooms/vhs94.gdshader")
const Blackout = preload("res://backrooms/blackout0.gd")
const World = preload("res://backrooms/world.gd")
const Sound = preload("res://backrooms/sound.gd")
const HEAD = preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const BODY = preload("res://ferry/fonts/SourceSans3-Regular.otf")
const FIELD_ZONE := 94
const C324:=World.C324
const AfterRoute=World.AfterRoute
const ArchiveClasses=preload("res://backrooms/archive_classes.gd")
const RECORD_TOTAL:=Archive.RECORD_TOTAL
const ALL_RECORDS:=(1<<RECORD_TOTAL)-1
const LEGACY_RECORDS:=31
const C324_RIDE_LENGTH:=13.4
const C324_FINALE_LENGTH:=12.75
const C324_CUTS:=[3.05,5.55,8.50]
const C324_BEAT_TIMES:=[0.35,2.80,5.55,8.50,10.72]
const C324_SPEAKERS:=["NORA  /  LAST TRANSMISSION","MIRA  /  SERVICE MEMO","ELIAS  /  CAR MANIFEST","NORA  /  LAST TRANSMISSION","CAR 324  /  AUTOMATED ANNOUNCEMENT"]
const C324_LINES:=[
	"I can keep the signal open until the top. After that, keep looking forward.",
	"There’s a stripe at the real landing. I left it there so nobody would miss the door.",
	"I left the stop set for whoever came next. It wasn’t meant for me.",
	"That light is real. If the car goes quiet, don’t wait for us.",
	"Floor 1000. Brake latched. Landing unlocked."
]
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
const STARTUP_GUARD := "user://title-starting.flag"
const INTRO_DURATION := 6.41
enum State { TITLE, INTRO, PLAY, PAUSE, READING, TRANSIT, END, ARCHIVE, LIFT, FUTURE, LOADING, CHASE_INTRO, MAP, STUDIO, C324_RIDE, C324_FINALE, CLASS_GUIDE, ACHIEVEMENTS, SECRET_END, AFTER_END, AFTER_CREDITS }

var state:=State.STUDIO
var studio:Studio
var cautious_lobby:=false
var app_suspended:=false
var intro_transfer:=0
var intro_step_frame:=-1
var intro_skip:=false
var studio_armed:=false
var studio_skipped:=false
var mobile_title:=false
var startup_retry:=false
var startup_guard_active:=false
var startup_title_frames:=0
var startup_title_age:=0.
var force_still_ident:=false
var zone:=0
var survey:Survey
var survey_back_tick:=-1000
var layout_seed:=0
var explored:Dictionary={}
var survey_dirty:=false
var survey_frame:=0.
var survey_save_clock:=0.
var survey_last:=Vector2.INF
var campaign_done:=false
var read_mask:=0
var after_stage:=-1
var after_step:=0
var after_timer:=0.
var after_complete:=false
var c324_at_landing:=false
var c324_film:Control
var c324_speaker:Label
var c324_dialogue:Label
var c324_record_cache:=0
var c324_cleared_sill:=false
var c324_first_line:Label
var c324_second_line:Label
var depth_progress:=0
var arrival_fade:=0.
var loading: Loading
var load_job: Callable
var load_built:=false
var load_lobby:=false
var load_field:=false
var load_draw_after:=-1
const TRANSFER_GUARD:="user://level-transfer.cfg"
const TRANSFER_DESTINATIONS:=[-1,0,1,2,3,FIELD_ZONE,Depths.POOL,Depths.COURT,C324]
const TRANSFER_SETTLE_SECONDS:=1.15
const TRANSFER_SETTLE_FRAMES:=12
var recovery_mode:=false
var interrupted_destination:=-2
var guard_frames:=0
var guard_last_frame:=-1
var transfer_guard_active:=false
var guarded_for:=0.
var load_retired:=false
var loading_batch_frame:=-1
var stage_released_frame:=-1
var future: Future
var future_filter: ColorRect
var future_stamp: Label
var future_rec: Label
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
var field_secret_revealed:=false
var field_secret_open:=false
var field_secret_signal:=false
var back_echo:=false
var achievements_from:=State.TITLE
var achievement_store:AchievementStore
var play_games_status:Label
var achievement_panel:PanelContainer
var achievement_title:Label
var achievement_queue:Array[String]=[]
var achievement_age:=0.
var secret_end_heading:Label
var secret_end_copy:Label
var secret_end_back:Button
var secret_end_beat:=-1
var reduced:=false
var display_touch:=false
var movement_id:=-1
var look_id:=-1
var second_look_id:=-1
var look_origin:=Vector2.ZERO
var second_origin:=Vector2.ZERO
var right_since:=0
var second_since:=0
var right_dragged:=false
var right_blocked:=false
var second_dragged:=false
var sprint_intent:=0.
var prompt_ready:=false
var movement_origin:=Vector2.ZERO
var movement:=Vector2.ZERO
var transition_label:=""
const CHASE_INTRO_LENGTH:=4.25
var chase_cues:=0
var transfer_bands:Array[ColorRect]=[]
var next_stage:=0
var intro_arms: Array[Node3D]=[]
var intro_switched:=false
var intro_tone_played:=false
var subtitle_card: PanelContainer
var speaker_tag: Label
var subtitle_line: Label
var unlocked:=0
var stored_mask:=0
var archive_page:=0
var archive_from:=State.PAUSE
var dialogue_flag:=0
var selected_music:=true


var archive_ui: ArchiveUI
var title_front:Title
var objective_plate: Panel
var cue_label: Label
var chapter_plate: Label
var hints: Hints
var progress_label: Label

var ui: Control
var hud: Control
var shade: ColorRect
var modal: CenterContainer
var core: VBoxContainer
var objective: Label
var subtitle: Label
var marker: Label
var aimed_name: Label
var aim_clock:=0.0
var chapter: Label
var progress: ProgressBar
var energy: ProgressBar
var dim: ColorRect
var room_stamp: Label
var in_bedroom:=false
var room_time:=0.

func _ready() -> void:
	cautious_lobby=OS.has_feature("android") or "--lobby-compatible" in OS.get_cmdline_user_args()
	display_touch=OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
	mobile_title=OS.has_feature("android") or "--android-title" in OS.get_cmdline_user_args()
	if mobile_title:
		startup_retry=FileAccess.file_exists(STARTUP_GUARD)
		_arm_startup()
	var interrupted:=ConfigFile.new()
	if interrupted.load(TRANSFER_GUARD)==OK:
		var destination:Variant=interrupted.get_value("transition","destination",-2)
		if destination is int and destination in TRANSFER_DESTINATIONS+AfterRoute.IDS: interrupted_destination=destination
	recovery_mode=interrupted_destination!=-2
	if OS.has_feature("mobile"):
		get_viewport().size_changed.connect(_mobile_budget)
		_mobile_budget()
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
	achievement_store=get_node("/root/BackroomsAchievements") as AchievementStore
	achievement_store.unlocked.connect(_queue_achievement)
	torch.hide()
	_mode(State.STUDIO)
	force_still_ident=startup_retry
	studio.begin(reduced or force_still_ident)

func _studio_tick(t:float)->void:
	var use_still:=reduced or force_still_ident
	var handoff:=Studio.STILL_TRANSFER if use_still else Studio.TRANSFER_AT
	var done:=Studio.STILL_END if use_still else Studio.END_AT
	if not studio_armed and (t>=handoff or studio_skipped):
		studio_armed=true
		_prepare_title(false)
	if t>=done or studio_skipped:
		studio.dismiss()
		if not mobile_title: sound.ambient(1)
		_mode(State.TITLE)
	else:
		studio.frame(t,selected_music and not startup_retry)

func _arm_startup()->void:
	var file:=FileAccess.open(STARTUP_GUARD,FileAccess.WRITE)
	if file!=null:
		file.store_string("TITLE_NOT_READY")
		file.flush()
		startup_guard_active=true
	startup_title_frames=0
	startup_title_age=0.

func _settle_title(dt:float)->void:
	if not startup_guard_active: return
	if state!=State.TITLE or app_suspended or not title_front.visible:
		startup_title_frames=0
		startup_title_age=0.
		return
	startup_title_frames+=1
	startup_title_age+=clampf(dt,0.,.10)
	if startup_title_frames>=12 and startup_title_age>=1.20:
		_clear_startup()

func _clear_startup()->void:
	if startup_guard_active and DirAccess.remove_absolute(STARTUP_GUARD) in [OK,ERR_FILE_NOT_FOUND]:
		startup_guard_active=false

func _prepare_title(reset:bool)->void:
	if mobile_title:
		if is_instance_valid(world): _retire_world()
		sound.bed.stop()
		title_front.use_still(true)
	else:
		_build(0,reset,false,true)
	_title_camera()

func _skip_studio()->void:
	studio_skipped=true

func _mobile_budget() -> void:
	_apply_mobile_budget(zone)

func _apply_mobile_budget(target:int) -> void:
	var vp:=get_viewport()
	var pixels:=Vector2(get_window().size)
	# Level 0 retains exactly the original mobile resolution, even on retry.
	var light_field:=recovery_mode and target==FIELD_ZONE
	vp.scaling_3d_scale=minf(1.,sqrt((921600. if light_field else 2073600.)/maxf(1.,pixels.x*pixels.y)))
	Engine.max_fps=30 if light_field else 60
	vp.msaa_3d=Viewport.MSAA_DISABLED

func _arm_transfer(dest:int)->void:
	var record:=ConfigFile.new()
	record.set_value("transition","destination",dest)
	var next:=TRANSFER_GUARD+".next"
	if record.save(next)==OK and DirAccess.rename_absolute(next,TRANSFER_GUARD)==OK:
		transfer_guard_active=true
	guarded_for=0.
	guard_frames=0
	guard_last_frame=-1

func _check_transfer(dt:float)->void:
	if not transfer_guard_active: return
	# C-324 is a playable campaign destination entirely presented as a film.
	# Other cutscenes, pause, map and loading do not clear a transfer guard.
	var valid_scene:=is_instance_valid(world) or (state==State.TITLE and mobile_title and title_front.visible)
	var c324_destination:=zone==C324 and state in [State.C324_RIDE,State.C324_FINALE]
	if app_suspended or not valid_scene or (state not in [State.PLAY,State.TITLE] and not c324_destination):
		guarded_for=0.
		guard_frames=0
		guard_last_frame=-1
		return
	var tick:=Engine.get_process_frames()
	if tick==guard_last_frame: return
	guard_last_frame=tick
	guard_frames+=1
	guarded_for+=clampf(dt,0.,.10)
	if guard_frames>=TRANSFER_SETTLE_FRAMES and guarded_for>=TRANSFER_SETTLE_SECONDS:
		if DirAccess.remove_absolute(TRANSFER_GUARD) in [OK,ERR_FILE_NOT_FOUND]:
			transfer_guard_active=false

func _load_save() -> void:
	var c:=ConfigFile.new()
	if c.load(SAVE_PATH)==OK:
		layout_seed=clampi(int(c.get_value("survey","seed",0)),0,100000000)
		explored.clear()
		for stage in [0,1,2,FIELD_ZONE,Depths.POOL,Depths.COURT,C324]+AfterRoute.IDS:
			var raw:Variant=c.get_value("survey","visited_"+str(stage),PackedInt32Array())
			if raw is PackedInt32Array:
				var known:Dictionary={}
				for n in raw:
					if n>=0 and n<3000: known[n]=true
				explored[stage]=known
		survey_dirty=false
		var legacy:=int(c.get_value("game","stage",-1))
		chapter_one_done=bool(c.get_value("game","chapter_one_done",false)) or legacy==3
		field_done=bool(c.get_value("game","field_done",false))
		field_secret_revealed=bool(c.get_value("game","field_secret_revealed",false))
		field_secret_open=bool(c.get_value("game","field_secret_open",false)) and field_secret_revealed
		field_secret_signal=bool(c.get_value("game","field_secret_signal",false)) and field_secret_open
		zero_cleared=bool(c.get_value("game","zero_blackout_cleared",false))
		saved_stage=legacy if legacy in [-1,0,1,2,FIELD_ZONE,Depths.POOL,Depths.COURT,C324] else -1
		reduced=bool(c.get_value("options","reduced_motion",false))
		unlocked=int(c.get_value("game","archive_mask",0)) & ALL_RECORDS
		read_mask=int(c.get_value("game","archive_read_mask",0)) & unlocked
		c324_at_landing=bool(c.get_value("game","c324_at_landing",false)) and saved_stage==C324
		stored_mask=int(c.get_value("game","stage_mask",0)) & 7
		selected_music=bool(c.get_value("options","sound",true))
		var finished_earlier:=bool(c.get_value("game","campaign_done",false))
		campaign_done=finished_earlier and saved_stage==C324 and c324_at_landing
		after_stage=int(c.get_value("afterlight","stage",-1)) if campaign_done else -1
		var idx:=AfterRoute.index(after_stage)
		if idx<0: after_stage=-1
		after_step=AfterRoute.checkpoint(idx,int(c.get_value("afterlight","step",0))) if idx>=0 else 0
		after_timer=0.
		after_complete=idx==AfterRoute.IDS.size()-1 and after_step>=AfterRoute.READY[idx] and bool(c.get_value("afterlight","complete",false))
		if finished_earlier and saved_stage==Depths.COURT:
			# Old credits are a new-chapter checkpoint, not a finished Floor 1000 run.
			saved_stage=C324
			stored_mask=0

func _save() -> void:
	var c:=ConfigFile.new()
	c.set_value("game","stage",saved_stage)
	c.set_value("game","chapter_one_done",chapter_one_done)
	c.set_value("game","field_done",field_done)
	c.set_value("game","field_secret_revealed",field_secret_revealed)
	c.set_value("game","field_secret_open",field_secret_open)
	c.set_value("game","field_secret_signal",field_secret_signal)
	c.set_value("game","zero_blackout_cleared",zero_cleared)
	c.set_value("options","reduced_motion",reduced)
	c.set_value("options","sound",selected_music)
	c.set_value("game","archive_mask",unlocked)
	c.set_value("game","archive_read_mask",read_mask)
	c.set_value("game","c324_at_landing",c324_at_landing)
	c.set_value("game","stage_mask",stored_mask)
	c.set_value("game","campaign_done",campaign_done)
	c.set_value("afterlight","stage",after_stage)
	var after_index:=AfterRoute.index(after_stage)
	c.set_value("afterlight","step",AfterRoute.checkpoint(after_index,after_step) if after_index>=0 else 0)
	c.set_value("afterlight","complete",after_complete)
	c.set_value("survey","seed",layout_seed)
	for stage in explored:
		var known:Dictionary=explored[stage]
		c.set_value("survey","visited_"+str(stage),PackedInt32Array(known.keys()))
	# Keep the previous readable save until the replacement is fully written.
	var temp:=SAVE_PATH+".next"
	if c.save(temp)==OK and DirAccess.rename_absolute(temp,SAVE_PATH)==OK:
		survey_dirty=false

func _new_layout()->void:
	layout_seed=randi_range(1,900000) if layout_seed==0 else (layout_seed%100000000)+1
	explored.clear()
	survey_dirty=false
	survey_save_clock=0.

func _menu_new_recording()->void:
	# Preserve the story on every new recording, even after a previous interruption.
	_request_loading(-1,_begin)

func _reset_recording()->void:
	_new_layout()
	deaths=0
	field_done=false
	field_secret_revealed=false
	field_secret_open=false
	field_secret_signal=false
	campaign_done=false
	_reset_afterlight()
	read_mask=0
	c324_at_landing=false
	chapter_one_done=false
	zero_cleared=false

func _begin() -> void:
	_reset_recording()
	_build(-1,true)
	intro_switched=false;intro_tone_played=false
	intro_transfer=0;intro_step_frame=-1;intro_skip=false
	sound.ambient(0)
	_mode(State.INTRO)

func _retire_world()->void:
	var previous:=world
	world=null
	survey.release()
	if is_instance_valid(previous):
		remove_child(previous)
		previous.queue_free()
	torch.hide()
	stage_released_frame=Engine.get_process_frames()

func _build(level: int, reset: bool, reuse:bool=false, preview:bool=false) -> void:
	if not reuse or world==null:
		if world!=null: _retire_world()
		world=World.new(level,layout_seed if level>=0 and not preview else 0,preview,false,cautious_lobby,recovery_mode)
		add_child(world)
	zone=level
	if OS.has_feature("mobile"): _apply_mobile_budget(zone)
	arrival_fade=0.;cam.fov=73.
	cam.far=218. if zone==FIELD_ZONE else 165.
	depth_progress=0
	if zone==FIELD_ZONE:
		world.items=world.field.items
		if field_secret_revealed: _restore_field_secret()
	if zone==C324:
		world.items=world.c324.items.duplicate()
		for item in world.items:
			if item.kind=="c324_record" and (unlocked & (1<<int(item.i)))!=0:
				world.c324.set_record_collected(int(item.i))
	if is_instance_valid(world.afterlight):
		world.items=world.afterlight.items
		world.spawn=world.afterlight.spawn
	if is_instance_valid(world.depths):
		world.items=world.depths.items
		world.spawn=world.depths.spawn
		world.spawn_yaw=PI if zone==Depths.POOL else .49
		if zone==Depths.POOL: world.map=world.depths.plan
	survey.configure(world)
	survey_last=Vector2.INF
	survey_frame=0.
	survey_save_clock=0.
	position2=world.spawn
	yaw=world.spawn_yaw;pitch=.065 if zone==FIELD_ZONE else 0.0
	stride=0.0;pace=0.0;step_timer=0.0
	sprint_touch=zone==1
	in_bedroom=false;room_time=0.
	stamina=1.0
	if reset:
		collected=[false,false,false]
		torch_on=zone!=0
	if zone==0 and zero_cleared and is_instance_valid(world.zero_event):
		world.zero_event.complete_previously()
	enemy=Vector2(0,-5) if zone==1 else Vector2(60,42)
	enemy_tick=0.0; enemy_alarm=0.0; enemy_nodes.clear();patrol_at=0
	grace=2.40 if zone==1 else 1.8
	back_echo=false
	dialogue_flag=0
	if zone in [2,FIELD_ZONE]:
		for i in 3:
			if collected[i]: world.activate(i)
	if zone in [1,2]: world.pose_enemy(enemy,0,age,0)
	_camera(0.0)

func _enter(level: int, checkpoint: bool=true, reuse:bool=false) -> void:
	if AfterRoute.index(level)>=0:
		_enter_afterlight(level)
		return
	_build(level,true,reuse)
	if checkpoint:
		saved_stage=level
		stored_mask=0
		if level==C324: c324_at_landing=false
		_save()
	elif saved_stage==level:
		for i in 3:
			collected[i]=(stored_mask & (1<<i))!=0
			if collected[i] and level in [2,FIELD_ZONE]: world.activate(i)
	if is_instance_valid(world.depths):
		depth_progress=mini(stored_mask,3)
		world.depths.set_progress(depth_progress)
		if depth_progress==3: world.depths.tick(1.)
		if zone==Depths.POOL: world.depths.flow.use_audio(sound.get_loop(7))
	sound.ambient(9 if zone==1 else (5 if zone==FIELD_ZONE else (7 if zone==Depths.POOL else (8 if zone==Depths.COURT else (4 if zone==C324 else zone+1)))))
	stage_card=2.6
	if level==C324:
		_resume_c324_cinema()
		return
	_mode(State.PLAY)
	match level:
		0: _note("YOU  /  Dispatch? My radio isn't receiving anything.",4.5)
		1: _note("NORA'S TAPE  /  Don't answer. Run to the steel door.",4.2)
		2: _note("YOU  /  Amber pipes. This has to be the garage Nora meant.",5.)
		FIELD_ZONE: _note("NORA  /  Follow the paved road. Check the three relays by the numbered houses.",6.)
		Depths.POOL: _note("YOU  /  The station dropped me into a pool. The voice is coming from the pipes.",5.4)
		Depths.COURT: _note("NORA  /  You're inside the observation hall. Find the night-shift directory.",6.)

func _continue() -> void:
	if campaign_done: _mode(State.END)
	elif field_done and saved_stage==FIELD_ZONE: _enter(Depths.POOL)
	elif saved_stage>=0: _enter(saved_stage,false,_field_prepared())
	elif chapter_one_done: _start_lift()
	else: _begin()

func _menu_continue()->void:
	if campaign_done:
		_continue()
		return
	var target:=saved_stage
	if target==FIELD_ZONE and field_done: target=Depths.POOL
	if target<0 and chapter_one_done: target=3
	if target==0: _request_loading(0,func():_enter(0,false,true),true)
	else: _request_loading(target,_continue)

func _field_prepared()->bool:
	return is_instance_valid(world) and is_instance_valid(world.field) and world.field.phase>=9 and state==State.LOADING

func _queue_field_shortcut()->void:
	_new_layout()
	field_done=false
	field_secret_revealed=false
	field_secret_open=false
	field_secret_signal=false
	campaign_done=false
	c324_at_landing=false
	_request_loading(FIELD_ZONE,_field_shortcut)

func _field_shortcut() -> void:
	_enter(FIELD_ZONE,true,_field_prepared())

func _menu_exit()->void:
	if survey_dirty: _save()
	_request_loading(0,_title)

func _title() -> void:
	_prepare_title(true)
	if not mobile_title: sound.ambient(1)
	_mode(State.TITLE)

func _archive(open_from: int, page: int=0) -> void:
	archive_from=open_from
	archive_page=clampi(page,0,RECORD_TOTAL-1)
	_mode(State.ARCHIVE)

func _mode(m: int) -> void:
	state=m
	var updater:=get_node_or_null("/root/BackroomsAndroidUpdate")
	if updater!=null: updater.call("set_screen", state in [State.TITLE,State.PAUSE], state==State.PLAY)
	if state!=State.TITLE and state!=State.STUDIO and mobile_title:
		title_front.use_still(false)
	if zone==Depths.POOL and is_instance_valid(world) and is_instance_valid(world.depths):
		world.depths.flow.audible=selected_music
		world.depths.flow.update_sound()
	state_time=0.0
	note_timer=0.0
	_say("")
	_reset_touch()
	var playable:=state==State.PLAY
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if playable and not display_touch else Input.MOUSE_MODE_VISIBLE
	hud.visible=playable or state in [State.INTRO,State.TRANSIT,State.LIFT,State.CHASE_INTRO]
	hints.apply_mode(4 if state==State.FUTURE else (3 if state in [State.LIFT,State.INTRO,State.CHASE_INTRO] else ((2 if display_touch else 1) if playable else 0)))
	prompt_ready=false
	room_stamp.visible=playable and in_bedroom
	for element in [future_filter,future_stamp,future_rec,future_caption]:
		element.visible=state==State.FUTURE
	objective_plate.visible=playable
	progress.visible=playable and zone==1
	progress_label.visible=playable and zone==1
	energy.visible=playable and zone!=1 and stamina<.995
	marker.visible=playable
	aimed_name.hide()
	aim_clock=0.
	chapter_plate.visible=state in [State.INTRO,State.TRANSIT,State.LIFT,State.CHASE_INTRO]
	chapter_plate.text="03:17   /   TERMINAL" if state==State.INTRO else ("SECTOR TRANSFER" if state==State.TRANSIT else ("LEVEL !   /   SIGNAL LOST" if state==State.CHASE_INTRO else "LIFT 01   /   SPEAKER CIRCUIT"))
	for band in transfer_bands: band.hide()
	shade.visible=state not in [State.PLAY,State.FUTURE]
	shade.color=Color(.025,.031,.026,.80)
	modal.visible=state in [State.READING,State.PAUSE,State.END,State.ARCHIVE,State.CLASS_GUIDE,State.ACHIEVEMENTS,State.SECRET_END,State.AFTER_END,State.AFTER_CREDITS]
	c324_film.visible=state in [State.C324_RIDE,State.C324_FINALE]
	if c324_film.visible:
		c324_lens.set_shader_parameter("reduced_motion",reduced)
		for line in [c324_speaker,c324_dialogue,c324_first_line,c324_second_line]: line.modulate.a=0.
	if state!=State.TITLE: title_front.hide()
	archive_ui.mode(1 if state in [State.ARCHIVE,State.READING,State.CLASS_GUIDE] else (2 if state==State.END else -1))
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color=Color(0,0,0,0)
	play_games_status=null
	for c in core.get_children():
		core.remove_child(c); c.queue_free()
	match state:
		State.STUDIO:
			shade.color=Color(0,0,0,0)
		State.TITLE:
			if mobile_title: title_front.use_still(true)
			shade.color=Color(.063,.049,.031,.075)
			_title_camera()
			title_front.show_home(
				{"saved":saved_stage>=0 or chapter_one_done,"checkpoint":_checkpoint_name(),"records":_archive_count(),"record_total":RECORD_TOTAL,"audio":selected_music,"reduced":reduced},
				{"continue":_menu_continue,"archive":func():_archive(State.TITLE),"field":_queue_field_shortcut,"new":_menu_new_recording,"audio":_toggle_audio_option,"motion":_toggle_camera_option,"achievements":func():_show_achievements(State.TITLE)},
				display_touch)
		State.INTRO,State.TRANSIT,State.LIFT,State.CHASE_INTRO:
			shade.color=Color(0,0,0,0)
		State.PAUSE:
			_text("FIELD ARCHIVE   /   01",20,GOLD)
			_text("RECORDING PAUSED",64,PAPER,HEAD)
			if display_touch:
				_text("DRAG LEFT TO MOVE   /   SWIPE RIGHT TO LOOK",20,PAPER)
				_text("TAP THE E PROMPT TO USE   /   PUSH LEFT FARTHER TO SPRINT",19,PAPER)
				_text("TWO-FINGER TAP ON THE RIGHT: FLASHLIGHT",19,PAPER)
			else: _text("WASD  MOVE     SHIFT  SPRINT     E  USE     F  LIGHT     M  MAP     ESC  PAUSE",20,PAPER)
			_button("RESUME",func():_mode(State.PLAY),true)
			_button("FIELD ARCHIVE   /   %d OF %d"%[_archive_count(),RECORD_TOTAL],func():_archive(State.PAUSE))
			_button("ACHIEVEMENTS",func():_show_achievements(State.PAUSE))
			_button("AUDIO: "+("ON" if selected_music else "OFF"),func():selected_music=not selected_music;sound.mute(not selected_music);_save();_mode(State.PAUSE))
			_button("CAMERA MOTION: "+("REDUCED" if reduced else "FULL"),func():reduced=not reduced;_save();_mode(State.PAUSE))
			_button("MAIN MENU",_menu_exit)
		State.ARCHIVE: _archive_screen()
		State.ACHIEVEMENTS: _achievements_screen()
		State.SECRET_END: _secret_ending_screen()
		State.AFTER_END:
			_text("OUTBOUND COPY   /   RECEIVED  03:18",23,GOLD)
			_text("AFTERLIGHT",85,PAPER,HEAD)
			_text("DISPATCH  /  The recording made it through. All three names are here.",24,PAPER)
			_text("YOU  /  Good. Play it for the next person.",24,PAPER)
			_text("TRANSMISSION COMPLETE",20,GOLD)
			_text("LEVELS ADAPTED FROM THE BACKROOMS WIKI   /   CC BY-SA 3.0",17,GOLD)
			_button("WIKI LEVEL CREDITS",_afterlight_credits)
			_button("RETURN TO FLOOR 1000 ENDING",func():_mode(State.END),true)
			_button("MAIN MENU",_menu_exit)
		State.AFTER_CREDITS: _afterlight_credits_screen()
		State.CLASS_GUIDE:
			_text("FIELD ARCHIVE   /   SURVIVAL INDEX",25,GOLD)
			core.add_child(ArchiveClasses.legend())
			_button("BACK TO RECORDS",func():_mode(State.ARCHIVE),true)
		State.C324_RIDE,State.C324_FINALE:
			shade.color=Color("050709")
		State.END:
			shade.color=Color(.018,.026,.022,.93)
			_text("FIELD ARCHIVE   /   SIGNAL LOST",24,GOLD)
			_text("TO BE CONTINUED",91,PAPER,HEAD)
			_text("LEVEL C-324  /  FLOOR 1000",23,Color("c4d4bd"))
			_text("RESEARCH SUIT  /  SKP_GAMES  ·  CC BY 4.0",15,Color("a7a998"))
			_button("REVIEW FIELD ARCHIVE",func():_archive(State.END),true)
			if field_secret_signal:
				_button("REPLAY SECOND CALL" if achievement_store.has_unlocked("you_never_left") else "ANSWER THE SECOND CALL",_start_secret_ending)
			_button("AFTERLIGHT  /  "+("REPLAY CHAPTER" if after_complete else ("RESUME CHAPTER" if after_stage>=0 else "START CHAPTER")),_begin_afterlight,true)
			if after_complete: _text("OUTBOUND COPY RECEIVED   /   THANK YOU, MAINTENANCE",19,GOLD)
			_button("MAIN MENU",_menu_exit)
		_: pass
	if is_instance_valid(loading) and state!=State.LOADING: loading.dismiss()
	if state!=State.MAP: survey.hide()
	if state==State.PLAY: _refresh()

func _toggle_audio_option()->void:
	selected_music=not selected_music
	sound.mute(not selected_music)
	_save()

func _toggle_camera_option()->void:
	reduced=not reduced
	_save()

func _title_camera()->void:
	if mobile_title:
		title_front.still_motion(0. if reduced or startup_retry else age)
		return
	# Smooth lateral dolly and forward tracking give actual parallax between pillars.
	var t:=0. if reduced else age*.42
	var lateral:=0. if reduced else sin(t)*.57
	var push:=0. if reduced else (1.-cos(t))*.63
	cam.fov=72.
	cam.position=Vector3(10.55+lateral,1.58,26.55-push)
	cam.look_at(Vector3(11.36-lateral*.36,1.56,12.05),Vector3.UP)
	torch.hide()

func _survey_here()->Dictionary:
	if not explored.has(zone): explored[zone]={}
	return explored[zone]

func _track_survey(dt:float)->void:
	survey_frame-=dt
	survey_save_clock+=dt
	if survey_frame<=0. and (survey_last==Vector2.INF or survey_last.distance_squared_to(position2)>.77):
		survey_last=position2
		survey_frame=.30
		if survey.reveal(position2,_survey_here()): survey_dirty=true
	if survey_save_clock>=6.:
		survey_save_clock=0.
		if survey_dirty: _save()

func _open_survey()->void:
	if state!=State.PLAY: return
	var known:=_survey_here()
	if survey.reveal(position2,known): survey_dirty=true
	if survey_dirty: _save()
	_mode(State.MAP)
	survey.present(known,position2,yaw,reduced)

func _close_survey(back:bool=false)->void:
	if state==State.MAP:
		if back: survey_back_tick=Time.get_ticks_msec()
		_mode(State.PLAY)

func _echo_after_survey_back()->bool:
	# Android can deliver one Back as both Escape and a window notification.
	return state==State.PLAY and Time.get_ticks_msec()-survey_back_tick<340

func _checkpoint_name() -> String:
	if campaign_done: return ("AFTERLIGHT  /  "+AfterRoute.LABELS[AfterRoute.index(after_stage)]) if AfterRoute.index(after_stage)>=0 and not after_complete else "END OF RECORDING"
	if saved_stage==Depths.POOL or (saved_stage==FIELD_ZONE and field_done): return "LEVEL 37"
	if saved_stage==Depths.COURT: return "LEVEL 188"
	if saved_stage==C324: return "LEVEL C-324"
	if saved_stage==FIELD_ZONE: return "LEVEL 94"
	if saved_stage<0 and chapter_one_done: return "LIFT 01"
	return STAGES[clampi(saved_stage,0,2)].code

func _archive_count() -> int:
	var n:=0
	for i in RECORD_TOTAL:
		if (unlocked & (1<<i))!=0: n+=1
	return n

func _read_count()->int:
	var count:=0
	for i in RECORD_TOTAL:
		if (read_mask & (1<<i))!=0: count+=1
	return count

func _all_records_read()->bool:
	return (read_mask & ALL_RECORDS)==ALL_RECORDS

func _mark_record_read(index:int)->void:
	var bit:=1<<index
	if (unlocked & bit)!=0 and (read_mask & bit)==0:
		read_mask|=bit
		_save()

func _archive_screen() -> void:
	_text("FIELD ARCHIVE   /   %d OF %d READ   ·   %d FOUND"%[_read_count(),RECORD_TOTAL,_archive_count()],20,GOLD)
	var tabs:=HBoxContainer.new()
	tabs.alignment=BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation",7)
	core.add_child(tabs)
	for i in RECORD_TOTAL:
		var flag:=1<<i
		var b:=_btn(("%02d"%[i+1])+("  ✓" if (read_mask & flag)!=0 else ("  •" if (unlocked & flag)!=0 else "")),Vector2(75,44),i==archive_page)
		tabs.add_child(b)
		b.pressed.connect(func():_archive(archive_from,i))
	if (unlocked & (1<<archive_page))==0:
		_text("SIGNAL MISSING",47,PAPER,HEAD)
		var hint:=_text(Archive.HINTS[archive_page],24,Color("d1d7c6"))
		hint.custom_minimum_size.x=585
		hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	else:
		_record_lines(archive_page)
		if (read_mask & (1<<archive_page))==0:
			_button("MARK AS READ",func():_mark_record_read(archive_page);_mode(State.ARCHIVE),true)
	if _can_recover_c324_records():
		_button("RECOVER EARLIER RECORDINGS",_recover_c324_records)
	var controls:=HBoxContainer.new()
	controls.alignment=BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation",15)
	core.add_child(controls)
	var guide:=_btn("SURVIVAL DIFFICULTY",Vector2(229,52),false)
	controls.add_child(guide)
	guide.pressed.connect(func():_mode(State.CLASS_GUIDE))
	var back:=_btn("BACK",Vector2(146,52),false)
	controls.add_child(back)
	back.pressed.connect(_leave_archive)

func _leave_archive()->void:
	_mode(archive_from)

func _record_lines(i: int) -> void:
	var entry: Dictionary=Archive.RECORDS[i]
	_text(entry.title,47,PAPER,HEAD)
	_text(entry.source,17,GOLD)
	core.add_child(ArchiveClasses.badge(int(entry.get("class",ArchiveClasses.UNKNOWN)),str(entry.get("level","LOCATION UNVERIFIED"))))
	var words:=_text(entry.body,24,Color("e8ecdb"))
	words.custom_minimum_size.x=600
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
	var b:=_btn(s,Vector2(363,56),primary)
	b.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	core.add_child(b);b.pressed.connect(f)

func _btn(s: String,minsize: Vector2,primary: bool=false) -> Button:
	var b:=Button.new()
	b.text=s;b.custom_minimum_size=minsize;b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_override("font",HEAD)
	b.add_theme_font_size_override("font_size",25)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_color_override("font_color",INK if primary else PAPER)
	b.add_theme_color_override("font_hover_color",INK if primary else PAPER)
	b.add_theme_color_override("font_pressed_color",INK if primary else PAPER)
	for style in ["normal","hover","pressed"]:
		var box:=StyleBoxFlat.new()
		box.bg_color=(Color("c59250") if style=="pressed" else (Color("d9af6f") if style=="normal" else Color("f4d39a"))) if primary else (Color("383425") if style=="pressed" else (Color("1a231e") if style=="normal" else Color("4a4935")))
		box.border_color=Color("c6a36a") if primary else Color("927c54")
		box.set_border_width_all(1)
		box.border_width_left=3 if primary else 1
		box.border_width_bottom=3 if style!="pressed" else 1
		box.set_corner_radius_all(4)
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
	chapter_plate=_label_at(hud,Vector2(0,0),Rect2(30,26,312,49),25,GOLD)
	chapter_plate.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	chapter_plate.add_theme_font_override("font",HEAD)
	chapter_plate.add_theme_constant_override("outline_size",0)
	var slate:=_panel(Color(.038,.051,.039,.91),Color("87734c"),14)
	slate.border_width_left=3
	chapter_plate.add_theme_stylebox_override("normal",slate)
	# Keep the raw subtitle as a hidden source for debug and replay tests.
	subtitle=Label.new()
	hud.add_child(subtitle)
	subtitle.hide()
	subtitle_card=PanelContainer.new()
	subtitle_card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(subtitle_card)
	var card_style:=_panel(Color(.034,.044,.035,.93),Color("827251"),17)
	card_style.border_width_left=3
	card_style.content_margin_top=8.;card_style.content_margin_bottom=10.
	subtitle_card.add_theme_stylebox_override("panel",card_style)
	var words:=VBoxContainer.new()
	words.mouse_filter=Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation",1)
	subtitle_card.add_child(words)
	speaker_tag=_label_at(words,Vector2.ZERO,Rect2(),18,GOLD)
	speaker_tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	speaker_tag.add_theme_font_override("font",HEAD)
	speaker_tag.add_theme_constant_override("outline_size",0)
	subtitle_line=_label_at(words,Vector2.ZERO,Rect2(),26,PAPER)
	subtitle_line.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	subtitle_line.add_theme_constant_override("outline_size",0)
	subtitle_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	subtitle_card.hide()
	hud.resized.connect(_dialogue_layout)
	subtitle_card.minimum_size_changed.connect(_dialogue_layout)
	_dialogue_layout()
	marker=_label_at(hud,Vector2(.5,.5),Rect2(-10,-11,20,22),26,PAPER)
	marker.text="◦"
	aimed_name=_label_at(hud,Vector2(.5,.5),Rect2(-225,18,450,27),23,FocusName.WHITE)
	aimed_name.add_theme_constant_override("outline_size",7)
	aimed_name.hide()
	progress=_bar(hud,Vector2(.5,0),Rect2(-147,91,294,7),Color("f38e68"))
	progress_label=_label_at(hud,Vector2(.5,0),Rect2(-149,49,298,36),21,Color("fff0c4"))
	energy=_bar(hud,Vector2(.5,1),Rect2(-85,-22,170,6),Color("d6c089"))
	shade=ColorRect.new();_fill(shade,ui)
	archive_ui=ArchiveUI.new();_fill(archive_ui,ui)
	title_front=Title.new();_fill(title_front,ui)
	modal=CenterContainer.new();_fill(modal,ui)
	core=VBoxContainer.new();modal.add_child(core)
	core.add_theme_constant_override("separation",7)
	dim=ColorRect.new();_fill(dim,ui)
	for spec in [Vector2(.23,.245),Vector2(.54,.55),Vector2(.76,.785)]:
		var band:=ColorRect.new()
		_fill(band,ui)
		band.anchor_top=spec.x;band.anchor_bottom=spec.y
		band.color=Color(.21,.045,.036,.34)
		band.hide()
		transfer_bands.append(band)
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
	hints=Hints.new()
	_fill(hints,ui)

	ui.move_child(dim,-1)
	loading=Loading.new();_fill(loading,ui)
	survey=Survey.new();_fill(survey,ui);survey.hide()
	studio=Studio.new();_fill(studio,ui)
	_c324_film_interface(ui)
	_create_achievement_notice()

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

func _reset_touch() -> void:
	movement_id=-1;look_id=-1;second_look_id=-1
	movement=Vector2.ZERO;sprint_intent=0.
	right_dragged=false;right_blocked=false;second_dragged=false

func _pace_touch(dt:float)->void:
	if zone==1:
		sprint_touch=true
		return
	if not display_touch or movement_id<0 or movement.length()<.79:
		sprint_intent=0.;sprint_touch=false
	elif movement.length()>.94:
		sprint_intent+=dt
		if sprint_intent>=.17: sprint_touch=true

func _light_available()->bool:
	return zone in [0,2,Depths.POOL,Depths.COURT]+AfterRoute.IDS

func _film_action()->void:
	match state:
		State.INTRO: _skip_intro()
		State.LIFT: _request_loading(FIELD_ZONE,_finish_chapter)
		State.FUTURE: _stop_future()
		State.CHASE_INTRO: _finish_chase_intro()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_reset_touch()
		if is_instance_valid(survey): survey.cancel_gesture()
		if what==NOTIFICATION_APPLICATION_PAUSED:
			app_suspended=true
			if survey_dirty and state in [State.PLAY,State.MAP,State.PAUSE]: _save()
			if state in [State.PLAY,State.MAP]: _mode(State.PAUSE)
	if what==NOTIFICATION_APPLICATION_RESUMED:
		app_suspended=false
		# Do not allow the next delayed frame to finish an interrupted guard.
		guarded_for=0.
		guard_frames=0
		guard_last_frame=-1
		startup_title_frames=0
		startup_title_age=0.
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if _echo_after_survey_back(): return
		match state:
			State.STUDIO: _skip_studio()
			State.TITLE: title_front.go_back()
			State.MAP: _close_survey(true)
			State.PLAY: _mode(State.PAUSE)
			State.PAUSE,State.READING: _mode(State.PLAY)
			State.ARCHIVE: _leave_archive()
			State.CLASS_GUIDE: _mode(State.ARCHIVE)
			State.ACHIEVEMENTS: _mode(achievements_from)
			State.SECRET_END,State.AFTER_END: _mode(State.END)
			State.AFTER_CREDITS: _mode(State.AFTER_END)
			State.INTRO,State.LIFT,State.FUTURE,State.CHASE_INTRO: _film_action()


static func _pointer_press(event:InputEvent)->bool:
	return (event is InputEventScreenTouch and event.pressed and not event.canceled) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT)

func _input(event: InputEvent) -> void:
	if state==State.STUDIO:
		if (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE]) or (_pointer_press(event) and studio.skip_hit(event.position)):
			_skip_studio()
		get_viewport().set_input_as_handled()
		return
	if state==State.MAP:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_M,KEY_ESCAPE]:
			_close_survey(event.physical_keycode==KEY_ESCAPE and OS.has_feature("mobile"))
		elif _pointer_press(event) and (not event is InputEventMouseButton or event.device!=InputEvent.DEVICE_ID_EMULATION) and survey.close_hit(event.position):
			_close_survey()
		else: survey.handle_gesture(event)
		get_viewport().set_input_as_handled()
		return
	if state==State.PLAY and _pointer_press(event) and (not event is InputEventMouseButton or event.device!=InputEvent.DEVICE_ID_EMULATION) and hints.map_hit(event.position):
		_open_survey()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_ESCAPE:
			if _echo_after_survey_back(): return
			match state:
				State.TITLE: title_front.go_back()
				State.PLAY: _mode(State.PAUSE)
				State.PAUSE,State.READING: _mode(State.PLAY)
				State.ARCHIVE: _leave_archive()
				State.CLASS_GUIDE: _mode(State.ARCHIVE)
				State.ACHIEVEMENTS: _mode(achievements_from)
				State.SECRET_END,State.AFTER_END: _mode(State.END)
				State.AFTER_CREDITS: _mode(State.AFTER_END)
				State.LIFT: _request_loading(FIELD_ZONE,_finish_chapter)
				State.INTRO: _skip_intro()
				State.FUTURE: _stop_future()
				State.CHASE_INTRO: _finish_chase_intro()
			return
		if state==State.PLAY:
			if event.physical_keycode==KEY_M: _open_survey();return
			if event.physical_keycode==KEY_E and prompt_ready: _interact()
			if event.physical_keycode==KEY_F and _light_available(): _toggle_light()
	if state in [State.INTRO,State.LIFT,State.FUTURE,State.CHASE_INTRO]:
		if ((event is InputEventScreenTouch and event.pressed and not event.canceled) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT)) and hints.corner_hit(event.position):
			_film_action()
			get_viewport().set_input_as_handled()
		return
	if state!=State.PLAY: return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		_look(event.relative,.00235)
	if not display_touch: return
	if event is InputEventScreenTouch:
		_touch_event(event)
		get_viewport().set_input_as_handled()
	if event is InputEventScreenDrag:
		_touch_drag(event)
		get_viewport().set_input_as_handled()

func _touch_event(event:InputEventScreenTouch)->void:
	var now:=Time.get_ticks_msec()
	if event.pressed and not event.canceled:
		if hints.corner_hit(event.position):
			_mode(State.PAUSE)
			return
		var width:=get_viewport().get_visible_rect().size.x
		if event.position.x<width*.47 and not hints.action_hit(event.position):
			if movement_id<0:
				movement_id=event.index
				movement_origin=event.position
			return
		if look_id<0 and second_look_id<0:
			look_id=event.index;look_origin=event.position;right_since=now
			right_dragged=false;right_blocked=false;second_dragged=false
		elif look_id>=0 and second_look_id<0 and event.index!=look_id:
			second_look_id=event.index;second_origin=event.position;second_since=now
			right_blocked=true;second_dragged=false
		return
	if event.index==movement_id:
		movement_id=-1;movement=Vector2.ZERO;sprint_intent=0.
		if zone!=1: sprint_touch=false
		return
	if event.index!=look_id and event.index!=second_look_id: return
	var both:=look_id>=0 and second_look_id>=0
	var release_diff:=event.position.distance_to(look_origin if event.index==look_id else second_origin)
	if both and not event.canceled and not right_dragged and not second_dragged and release_diff<24. and now-right_since<320 and now-second_since<255 and _light_available():
		_toggle_light()
	elif not both and not event.canceled and event.index==look_id and not right_blocked and not right_dragged and release_diff<22. and now-right_since<275 and prompt_ready:
		_interact()
	if event.index==look_id: look_id=-1
	if event.index==second_look_id: second_look_id=-1

func _touch_drag(event:InputEventScreenDrag)->void:
	if event.index==movement_id:
		var raw:Vector2=(event.position-movement_origin)/67.
		var distance:=raw.length()
		var blend:=clampf((distance-.115)/.885,0.,1.)
		movement=raw.normalized()*(blend*.67+blend*blend*.33)
	elif event.index==second_look_id:
		if event.position.distance_to(second_origin)>17.: second_dragged=true
	elif event.index==look_id:
		if event.position.distance_to(look_origin)>13.: right_dragged=true
		if right_dragged and second_look_id<0:
			_look(event.relative.limit_length(215.),.0041)

func _look(d: Vector2,f: float) -> void:
	yaw=wrapf(yaw-d.x*f,-PI,PI)
	pitch=clampf(pitch-d.y*f,-1.32,1.27)

func _toggle_light() -> void:
	torch_on=not torch_on
	sound.cue(3)
	if state==State.PLAY:
		_camera(.55)
		_refresh()

func _process(dt: float) -> void:
	if app_suspended: return
	if state==State.PLAY:
		aim_clock-=dt
		if aim_clock<=0.:
			aim_clock=.045
			_update_aimed_name()
	age+=dt;state_time+=dt
	_tick_achievement_notice(dt)
	if state==State.ACHIEVEMENTS and is_instance_valid(play_games_status):
		_refresh_play_games_status()
	_check_transfer(dt)
	if zone==1 and state in [State.PLAY,State.CHASE_INTRO,State.TRANSIT]:
		world.pulse_hall(age,reduced)
	match state:
		State.STUDIO: _studio_tick(state_time)
		State.TITLE: _title_camera();_settle_title(dt)
		State.INTRO: _intro(state_time)
		State.CHASE_INTRO: _chase_intro_tick(state_time)
		State.TRANSIT: _transit(state_time)
		State.LOADING: _loading_tick(state_time)
		State.LIFT: _lift_tick(state_time)
		State.FUTURE: _future_tick(state_time)
		State.C324_RIDE: _c324_ride(state_time)
		State.C324_FINALE: _c324_finale(state_time)
		State.SECRET_END: _tick_secret_ending(state_time)
		State.PLAY:
			hints.assist(state_time,zone==0 and not world.zero_event.triggered)
			if arrival_fade>0.:
				arrival_fade=maxf(0.,arrival_fade-dt)
				dim.color=Color(.02,.05,.06,arrival_fade)
			note_timer=maxf(0,note_timer-dt)
			if note_timer<=0: _say("")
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

func _physics_process(dt: float) -> void:
	if app_suspended or state!=State.PLAY: return
	grace=maxf(0,grace-dt)
	_pace_touch(dt)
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
	var wading:=zone==Depths.POOL and world.depths.wet(position2)
	if wading: speed*=.71
	var before:=position2
	if requested.length_squared()>0.: position2=world.slide(position2,requested*speed*dt)
	var moved:=position2.distance_to(before)
	_track_survey(dt)
	if zone==Depths.POOL: world.depths.update_water(dt,before,position2,running)
	pace=lerpf(pace,clampf(moved/maxf(dt,.001)/speed,0.,1.),minf(1.,dt*11.))
	stride+=moved*(2.65 if running else 3.35)
	step_timer+=moved
	if step_timer>(1.36 if running else 1.12):
		step_timer=0.;sound.step(zone==0,running,zone==FIELD_ZONE,wading or (zone==Depths.POOL and world.depths.wet(position2)))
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
	if zone==FIELD_ZONE and field_secret_open and world.field.bedroom.inside_secret(position2):
		achievement_store.unlock("that_door_wasnt_there")
	if is_instance_valid(world.depths): world.depths.tick(dt)
	if is_instance_valid(world.afterlight): _tick_afterlight(dt)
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
	if delta.length_squared()<256. and (torch_on or (event.running_time>=Blackout.SHOW_AFTER and not achievement_store.has_unlocked("it_saw_you"))):
		facing=world.clear_line(position2,Vector2(Blackout.MARK.x,Blackout.MARK.z))
	event.advance(dt,Vector3(position2.x,1.62,position2.y),forward,torch_on,facing)
	if event.intensity>.24 and facing and forward.dot(Vector3(delta.x,Blackout.MARK.y-1.62,delta.y).normalized())>.72:
		achievement_store.unlock("it_saw_you")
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
	var phase:=stride
	var sway:=0.0 if reduced else (.009*cos(phase*.5)+.0026*cos(phase*1.5))*pace*(.64 if zone==Depths.POOL else 1.)
	var lateral:=0. if reduced else .022*sin(phase*.5)*pace
	var side:=Vector2(cos(yaw),-sin(yaw))*lateral
	cam.fov=lerpf(cam.fov,73. if reduced else 73.+pace*maxf(0.,(run-.55)/.45)*3.2,.085)
	cam.position=Vector3(position2.x+side.x,world.ground(position2)+1.66+bob,position2.y+side.y)
	cam.rotation=Vector3(pitch,yaw,sway)
	torch.visible=torch_on and _light_available() and state not in [State.INTRO,State.TITLE,State.END,State.AFTER_END]
	torch.shadow_enabled=torch.visible and zone==0 and not cautious_lobby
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
	_try_back_echo()
	if grace<=0 and enemy.distance_to(position2)<.98:
		_retry("The hall dragged the recording back. Run, then switch sides around the carts.")

func _patrol(dt: float,loud: bool) -> void:
	var seen:=enemy.distance_to(position2)<(9.8 if torch_on else 5.4) and world.clear_line(enemy,position2)
	if seen or (loud and enemy.distance_to(position2)<8.4): enemy_alarm=2.8
	if seen: achievement_store.unlock("it_saw_you")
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
	_build(zone,false,true)
	sound.cue(2)
	stage_card=1.8
	_note(msg,4.1)

func _update_aimed_name() -> void:
	var value:=FocusName.pick(cam,world,position2,unlocked) if is_instance_valid(world) and zone!=1 else ""
	if aimed_name.text!=value: aimed_name.text=value
	var changed:=not value.is_empty()
	aimed_name.visible=changed
	marker.modulate=Color.WHITE if changed else Color(.94,.94,.92,.78)

func _near() -> Dictionary:
	var best:=2.62
	var found: Dictionary={}
	var facing:=Vector2(-sin(yaw),-cos(yaw))
	for item in world.items:
		var delta: Vector2=item.at-position2
		var size:=delta.length()
		if item.kind=="field_house" and world.field.bedroom.opened: continue
		if item.kind=="c324_record" and (unlocked & (1<<int(item.i)))!=0: continue
		if size<best and (size<.66 or facing.dot(delta.normalized())>.2):
			var approach: Vector2=item.at-delta.normalized()*minf(.55,size)
			if world.clear_line(position2,approach):
				found=item;best=size
	return found

func _interact() -> void:
	if state!=State.PLAY or zone==1: return
	var item:=_near()
	if item.is_empty(): return
	if item.has("recorder"): item.recorder.play_mechanism()
	if is_instance_valid(world.afterlight):
		_afterlight_action(item)
	elif zone==C324:
		_c324_action(item)
	elif is_instance_valid(world.depths):
		_depth_action(item)
	elif item.kind=="field_future":
		_start_future()
	elif item.kind=="field_secret_door":
		field_secret_open=true
		world.field.bedroom.open_secret()
		_sync_field_secret_items()
		_save()
		sound.cue(12)
		_note("YOU  /  There was a wall here before.",4.8)
	elif item.kind=="field_secret_receiver":
		if not world.field.bedroom.inside_secret(position2): return
		field_secret_signal=true
		_save()
		sound.cue(7)
		_note("RECEIVER  /  Second call queued for Floor 1000.",5.2)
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
			if collected.count(true)==3: achievement_store.unlock("on_the_air")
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
			world.activate(i,true)
			if collected.count(true)==3: achievement_store.unlock("power_restored")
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
	_button("MARK AS READ  /  CONTINUE",func():_mark_record_read(i);_mode(State.PLAY),true)

func _refresh() -> void:
	if is_instance_valid(world) and is_instance_valid(world.afterlight):
		_refresh_afterlight()
		return
	if objective_plate.offset_right!=385.:
		_objective_width(false)
	if zone==C324:
		_refresh_c324()
		return
	if is_instance_valid(world.depths):
		_refresh_depths()
		return
	var count:=collected.count(true)
	if zone==1:
		objective.text="KEEP RUNNING  /  EXIT AHEAD"
	elif zone==FIELD_ZONE:
		objective.text=("TUNE RELAYS  /  %d OF 3"%count) if count<3 else "REACH BROADCAST STATION"
	elif zone==0:
		objective.text=("AIM THE FLASHLIGHT" if torch_on else ("TWO-FINGER TAP FOR LIGHT" if display_touch else "F  /  TURN ON FLASHLIGHT")) if world.zero_event.triggered and not world.zero_event.dismissed else (("FIND RECORDERS  /  %d OF 3"%count) if count<3 else "FIND THE GREEN EXIT SIGN")
	else:
		objective.text=("POWER BREAKERS  /  %d OF 3"%count) if count<3 else "TAKE LIFT 01"
	chapter.text="LEVEL 94   /   MOTION" if zone==FIELD_ZONE else STAGES[zone].code+"   /   "+STAGES[zone].name
	progress_label.text="%03d M   /   STEEL DOOR"%maxi(0,ceili(124.55-position2.y))
	progress.value=clampf(position2.y/124.55,0,1)
	energy.value=stamina
	energy.visible=zone!=1 and stamina<.995
	var item:=_near() if zone!=1 else {}
	var prompt:=""
	if not item.is_empty():
		if item.kind=="exit": prompt="OPEN EXIT" if zone==0 else "CALL LIFT"
		elif item.kind=="field_exit": prompt="OPEN STATION 94"
		elif item.kind=="field_house": prompt="OPEN HOUSE 01"
		elif item.kind=="field_bedside": prompt="PLAY BEDSIDE TAPE"
		elif item.kind=="field_future": prompt="PLAY FUTURE TAPE"
		elif item.kind=="field_secret_door": prompt="OPEN UNMARKED DOOR"
		elif item.kind=="field_secret_receiver" and world.field.bedroom.inside_secret(position2): prompt="TUNE SECOND CALL" if not field_secret_signal else "CHECK RECEIVER"
		elif item.kind=="field_task" and not collected[item.i]: prompt="TUNE RELAY %02d"%(item.i+1)
		elif item.kind=="report": prompt="READ LIFT LOG"
		elif zone==0: prompt=("REPLAY 0%d" if collected[item.i] else "PLAY TAPE 0%d")%(item.i+1)
		elif item.kind=="task" and not collected[item.i]: prompt="RESET BREAKER"
	_set_prompt(prompt if zone!=1 else "")

func _set_prompt(value:String)->void:
	prompt_ready=not value.is_empty()
	hints.set_action(value)

func _dialogue_layout()->void:
	if not is_instance_valid(subtitle_card): return
	var width:=clampf(hud.size.x*.62,390.,740.)
	subtitle_card.size.x=width
	var height:=maxf(46.,subtitle_card.get_combined_minimum_size().y)
	subtitle_card.size.y=height
	subtitle_card.position=Vector2((hud.size.x-width)*.5,hud.size.y-51.-height)

func _say(raw:String)->void:
	if subtitle.text==raw: return
	subtitle.text=raw
	if raw.is_empty():
		subtitle_card.hide()
		if is_instance_valid(hints): hints.raise_tutorial(false)
		return
	var parts:=raw.split("  /  ",true,1)
	var tag:=parts[0] if parts.size()>1 else ""
	speaker_tag.visible=not tag.is_empty()
	speaker_tag.text=tag
	subtitle_line.text=parts[1] if parts.size()>1 else raw
	subtitle_card.show()
	_dialogue_layout()
	if is_instance_valid(hints): hints.raise_tutorial(true)

func _note(msg: String,t: float) -> void:
	_say(msg);note_timer=t

func _make_arms() -> void:
	_clear_arms()
	var coat:=StandardMaterial3D.new()
	coat.albedo_color=Color("65736a");coat.roughness=.92
	var cloth_path:=World.Photo.ROOT+"lobby_cover_n.jpg"
	if ResourceLoader.exists(cloth_path):
		coat.normal_enabled=true
		coat.normal_texture=World.Photo.get_map("lobby_cover_n.jpg")
		coat.normal_scale=.24
		coat.uv1_scale=Vector3(2.,3.,1.)
	var cuff:=StandardMaterial3D.new()
	cuff.albedo_color=Color("394443");cuff.roughness=.85
	var skin:=StandardMaterial3D.new()
	skin.albedo_color=Color("c48b6d");skin.roughness=.70
	for side in [-1,1]:
		var rig:=Node3D.new();cam.add_child(rig)
		rig.position=Vector3(side*.32,-.36,-.49)
		intro_arms.append(rig)
		_capsule(rig,Vector3(0,-.071,.086),.075,.42,coat).rotation.x=-1.0
		_capsule(rig,Vector3(0,.012,-.045),.062,.128,cuff).rotation.x=-1.10
		_capsule(rig,Vector3(-side*.007,.045,-.116),.058,.209,skin).rotation.x=-1.34
		_capsule(rig,Vector3(-side*.051,.07,-.125),.026,.114,skin).rotation=Vector3(-1.28,0,side*.48)
		for f in 4:
			_capsule(rig,Vector3((f-1.5)*.024,.067,-.18+absf(f-1.7)*.005),.013,.108-absf(f-1.5)*.013,skin).rotation.x=-1.51

func _capsule(parent: Node3D,p: Vector3,r: float,h: float,m: Material) -> MeshInstance3D:
	var capsule:=CapsuleMesh.new();capsule.radius=r;capsule.height=h
	capsule.radial_segments=12;capsule.rings=5;capsule.material=m
	var mesh:=MeshInstance3D.new();mesh.mesh=capsule;mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(mesh);mesh.position=p
	return mesh

func _clear_arms() -> void:
	for rig in intro_arms:
		cam.remove_child(rig);rig.queue_free()
	intro_arms.clear()

func _intro(t: float) -> void:
	torch.hide()
	if t>=INTRO_DURATION and intro_switched:
		_finish_intro()
		return
	if intro_transfer==0 and not intro_skip and t<4.06:
		var approach:=1. if reduced else smoothstep(.13,2.29,t)
		var level_feed:=smoothstep(2.4,3.79,t)
		var push:=0. if reduced else smoothstep(2.81,4.03,t)
		cam.fov=lerpf(66.,54.,push)
		cam.position=Vector3(lerpf(.96,-.025,approach)*(1.-push),lerpf(1.75,1.67,approach),lerpf(lerpf(3.45,.87,approach),-1.47,push))
		cam.look_at(World.Terminal.TARGET,Vector3.UP)
		world.terminal.present(t,level_feed,reduced)
		if t>=2.4 and not intro_tone_played:
			intro_tone_played=true
			sound.cue(3)
		chapter_plate.text="03:17   /   TERMINAL"
		_say("NORA'S RECORDING  /  The signal is coming through on its own." if t>.75 and t<2.73 else "")
		var cover:=smoothstep(3.71,4.06,t)
		dim.color=Color(.018,.02,.033,maxf(cover,1.-smoothstep(0.,.47,t)))
		return
	if not intro_switched:
		_intro_handoff()
		return
	var arrival:=smoothstep(4.68,5.85,t)
	cam.fov=lerpf(66.,73.,arrival)
	cam.position=Vector3(position2.x,1.54+arrival*.12,position2.y)
	cam.rotation=Vector3(-.065*(1.-arrival),yaw,0.)
	dim.color=Color(.018,.02,.016,1.-smoothstep(4.65,5.45,t))
	chapter_plate.text="LEVEL 0   /   SIGNAL LOST"
	_say("YOU  /  I'm on the other side of the screen." if t>5.48 else "")

func _intro_handoff()->void:
	dim.color=Color(.018,.02,.016,1.)
	_say("")
	var tick:=Engine.get_process_frames()
	if app_suspended or tick==intro_step_frame: return
	intro_step_frame=tick
	if intro_transfer==0:
		# Store the Level 0 checkpoint before touching the rendering context.
		# A device-level exit can resume here without replaying the terminal.
		saved_stage=0
		stored_mask=0
		_save()
		_arm_transfer(0)
		_clear_arms()
		_retire_world()
		intro_transfer=1
		return
	if intro_transfer==1:
		if tick<=stage_released_frame+2: return
		world=World.new(0,layout_seed,false,true,cautious_lobby,recovery_mode)
		world.hide()
		add_child(world)
		intro_transfer=2
		return
	if intro_transfer==2:
		if not world.build_lobby_batch(2): return
		_build(0,true,true)
		# Do the first map visibility probes under the transition, not on the first input frame.
		_track_survey(0.)
		sound.warm_lobby_step()
		cam.position=Vector3(position2.x,1.54,position2.y)
		cam.rotation=Vector3(-.065,yaw,0.)
		world.show()
		stage_released_frame=tick
		intro_transfer=3
		return
	if tick<=stage_released_frame+2: return
	intro_switched=true
	state_time=4.59
	sound.ambient(1)
	if intro_skip: _finish_intro()
	else: sound.cue(4)

func _skip_intro()->void:
	if intro_switched and is_instance_valid(world): _finish_intro()
	else: intro_skip=true

func _finish_intro() -> void:
	if state!=State.INTRO or not intro_switched or not is_instance_valid(world) or zone!=0: return
	# The handoff has already initialized spawn, physics queries, events and camera.
	# Only switch input/HUD here; in particular don't call _build() a second time.
	_clear_arms()
	cam.fov=73.
	_camera(0.)
	stage_card=2.6
	_mode(State.PLAY)
	_note("YOU  /  Dispatch? My radio isn't receiving anything.",4.5)

func _start_transit(level: int,label: String) -> void:
	if zone==0 and level==1: achievement_store.unlock("first_exit")
	if zone==1 and level==2: achievement_store.unlock("steel_door")
	next_stage=level;transition_label=label
	_mode(State.TRANSIT)
	sound.cue(5 if level==3 else 4)

func _transit(t: float) -> void:
	var factor:=smoothstep(0.,.69,t)
	if is_instance_valid(world.door):
		for i in 4:
			var child: Node3D=world.door.get_child(i)
			child.position.x=[-.43,-.14,.43,.14][i]+(-1. if i<2 else 1.)*factor*.83
	_say(transition_label if t>.42 else "")
	if zone==0 and next_stage==1:
		var shift:=smoothstep(.58,1.27,t)
		cam.position.y=1.66-shift*.67
		cam.rotation=Vector3(-shift*(.13 if reduced else .38),yaw,0. if reduced else shift*.16)
		dim.color=Color(.009,.012,.011,smoothstep(.80,1.32,t))
		for i in transfer_bands.size():
			var start:=.71+float(i)*.115
			transfer_bands[i].visible=not reduced and t>=start and t<start+.10
		if t>=1.41: _request_loading(1,_start_chase_intro)
		return
	dim.color=Color(.015,.018,.015,factor*.78)
	if t>=1.41:
		var dest:=next_stage
		_request_loading(dest,_start_lift if dest==3 else func():_enter(dest))

func _start_chase_intro()->void:
	_build(1,true)
	if not reduced: _make_arms()
	chase_cues=0
	sound.ambient(2)
	_mode(State.CHASE_INTRO)
	_chase_intro_tick(0.)

func _chase_intro_tick(t:float)->void:
	if t>=CHASE_INTRO_LENGTH:
		_finish_chase_intro()
		return
	var impact:=smoothstep(.13,.91,t)
	var rise:=smoothstep(1.04,2.16,t)
	var yaw_back:=smoothstep(1.41,2.32,t)-smoothstep(3.10,4.12,t)
	if reduced: yaw_back=1. if t>=2.18 and t<3.62 else 0.
	var shake:=0. if reduced else sin(t*31.)*(1.-smoothstep(.89,1.16,t))*.045*impact
	var y:=1.68 if reduced else 2.73-2.22*impact+1.15*rise+shake
	var roll:=0. if reduced else -.23*impact*(1.-rise)
	var drop_pitch:=0. if reduced else -.38*(1.-rise)-.22*impact*(1.-rise)
	cam.position=Vector3(position2.x,y,position2.y+(.11 if reduced else .29*(1.-impact)))
	cam.rotation=Vector3(drop_pitch,PI+PI*yaw_back,roll)
	for i in intro_arms.size():
		var side:float=-1. if i==0 else 1.
		var brace:=smoothstep(.16,.65,t)
		var leave:=smoothstep(.94,1.52,t)
		intro_arms[i].visible=not reduced and t<1.53
		intro_arms[i].position=Vector3(side*(.37-.07*brace),-.55+.25*brace-.45*leave,-.39-.29*brace)
		intro_arms[i].rotation=Vector3(-.32+.53*brace,side*.12,side*.15)
	torch.hide()
	var approach:=smoothstep(2.17,3.16,t)
	var creep:=smoothstep(2.2,2.47,t)*(1.-smoothstep(3.02,3.19,t))*.46
	world.pose_enemy(Vector2(-.14,lerpf(-4.75,-3.91,approach)),PI,t,0. if reduced else creep)
	var fade:=1.-smoothstep(.02,.33,t)
	if reduced:
		fade=maxf(fade,.92*(1.-smoothstep(.03,.17,abs(t-2.18))))
		fade=maxf(fade,.92*(1.-smoothstep(.03,.17,abs(t-3.62))))
	dim.color=Color(.008,.008,.008,fade)
	if t>=.86 and (chase_cues&1)==0:
		chase_cues|=1
		sound.cue(2)
	if t>=2.26 and (chase_cues&2)==0:
		chase_cues|=2
		achievement_store.unlock("it_saw_you")
		sound.ambient(9)
		sound.cue(14)
	if t>=2.63 and (chase_cues&4)==0:
		chase_cues|=4
		sound.cue(3)
	_say("YOU  /  Nora? Did you hear that?" if t>=1.12 and t<2.22 else ("NORA  /  Run! Don't look back. Steel door, straight ahead!" if t>=2.63 else ""))

func _finish_chase_intro()->void:
	if state!=State.CHASE_INTRO: return
	_clear_arms()
	saved_stage=1
	stored_mask=0
	_save()
	grace=2.40
	yaw=PI;pitch=0.
	world.pose_enemy(enemy,PI,age,0.)
	sound.ambient(9)
	stage_card=2.6
	_mode(State.PLAY)
	_camera(0.)
	_refresh()
	_note("NORA  /  Run! Don't look back. Steel door, straight ahead!",4.2)


func _request_loading(dest:int,job:Callable,prepare_lobby:bool=false)->void:
	if state==State.LOADING: return
	# A real menu action proves that startup is ready even if it came immediately.
	if state==State.TITLE: _clear_startup()
	var names: Dictionary={
		-1:["PROLOGUE","THE TERMINAL","An incoming recording on an old computer."],
		0:["LEVEL 0","THE LOBBY","The fluorescent hum never stops."],
		1:["LEVEL !","RUN FOR YOUR LIFE","Keep moving. The steel door is real."],
		2:["LEVEL 1","THE GARAGE","Look for the amber pipes."],
		3:["ACCESS TRANSFER","LIFT 01","Listen before pressing the next button."],
		FIELD_ZONE:["LEVEL 94","MOTION","A town caught between daylight and dusk."],
		Depths.POOL:["LEVEL 37","SUBLIMITY","Every sound comes back through the water."],
		Depths.COURT:["LEVEL 188","NIGHT OBSERVATION","Some of the windows answer back."],
		C324:["LEVEL C-324","THE ELEVATOR","One passenger. One last stop."]
	}
	var ai:=AfterRoute.index(dest)
	var entry:Array=["LEVEL "+AfterRoute.LABELS[ai],AfterRoute.TITLES[ai],"AFTERLIGHT   /   OUTBOUND COPY"] if ai>=0 else names.get(dest,["UNKNOWN LEVEL","NO SIGNAL","Searching for a destination."])
	load_job=job
	load_built=false
	load_lobby=prepare_lobby
	load_field=dest==FIELD_ZONE
	load_draw_after=-1
	load_retired=false
	_arm_transfer(dest)
	loading_batch_frame=-1
	_mode(State.LOADING)
	loading.prepare(entry[0],entry[1],"LIGHTWEIGHT RECOVERY ACTIVE" if recovery_mode else entry[2],reduced)

func _loading_tick(t:float)->void:
	if app_suspended or load_built or not load_job.is_valid(): return
	loading.tick(t)
	# Present the loading board, then release the outgoing scene on a separate frame.
	# In particular, avoid holding the old Level 94 textures while uploading the next room.
	if t>=.36 and not load_retired:
		_retire_world()
		load_retired=true
	var tick:=Engine.get_process_frames()
	if t<.63 or tick<=stage_released_frame+1: return
	if load_lobby:
		if tick==loading_batch_frame: return
		loading_batch_frame=tick
		if world==null:
			world=World.new(0,layout_seed,false,true,cautious_lobby,recovery_mode)
			world.hide()
			add_child(world)
			return
		if load_draw_after<0:
			if not world.build_lobby_batch(2): return
			cam.position=Vector3(world.spawn.x,1.55,world.spawn.y)
			cam.rotation=Vector3(0.,world.spawn_yaw,0.)
			world.show()
			load_draw_after=tick+2
			return
		if tick<load_draw_after: return
	if load_field:
		if tick==loading_batch_frame: return
		loading_batch_frame=tick
		if world==null:
			world=World.new(FIELD_ZONE,layout_seed,false,true,cautious_lobby,recovery_mode)
			world.hide()
			add_child(world)
			return
		if not world.field.prepare_batch(): return
		if load_draw_after<0:
			if OS.has_feature("mobile"): _apply_mobile_budget(FIELD_ZONE)
			cam.position=Vector3(world.spawn.x,world.ground(world.spawn)+1.66,world.spawn.y)
			cam.rotation=Vector3(.065,0.,0.)
			world.show()
			load_draw_after=tick+2
			return
		if tick<load_draw_after: return
	load_built=true
	var job:=load_job
	load_job=Callable()
	job.call()
	if state==State.PLAY:
		arrival_fade=.42
		dim.color=Color(.02,.05,.06,.42)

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
	_say(Archive.LIFT_LINES[stop] if stop<3 else ("LIFT 01  /  Incoming call: GROUND." if stop==3 else "NORA  /  If the doors open on grass, follow the road."))
	dim.color=Color(.012,.018,.013,maxf(1.-smoothstep(0.,.67,t),smoothstep(10.30,11.15,t)))
	if t>=11.24: _request_loading(FIELD_ZONE,_finish_chapter)

func _finish_chapter() -> void:
	chapter_one_done=true
	field_done=false
	_enter(FIELD_ZONE,true,_field_prepared())

func _end_field() -> void:
	field_done=true
	_save()
	_start_transit(Depths.POOL,"STATION 94  /  The wind stops. Water takes its place.")

func _depth_action(item: Dictionary) -> void:
	match item.kind:
		"pool_log":
			sound.cue(4)
			_note("NORA  /  You were right about the tape. Check both pumps, then look for the windows.",5.6)
		"valve":
			var flag:=1<<int(item.i)
			if (depth_progress & flag)==0:
				_set_depth_progress(depth_progress|flag)
				if depth_progress==3: achievement_store.unlock("below_the_surface")
				sound.cue(7)
				_note("PUMP ONLINE  /  Observation exit is open." if depth_progress==3 else "PUMP ONLINE  /  One more line has to be primed.",4.)
			else: _note("PUMP PANEL  /  Line is already live.",2.5)
		"pool_exit":
			if depth_progress<3: _note("EXIT LOCKED  /  Activate the intake and return pumps.",3.8)
			elif world.depths.gate_fraction>=.70: _start_transit(Depths.COURT,"YOU  /  That window is looking back at a courtyard.")
		"court_log":
			sound.cue(3)
			_note("NIGHT SHIFT DIRECTORY  /  Answer window 03, then 01, then 02.",6.)
		"window":
			if depth_progress==3: return
			if item.i==Depths.WINDOW_ORDER[depth_progress]:
				_set_depth_progress(depth_progress+1)
				sound.cue(7)
				_note("NORA  /  That's my window. Come through the service door." if depth_progress==3 else "WINDOW %02d  /  A light comes on."%(item.i+1),3.7)
			else:
				_set_depth_progress(1 if item.i==Depths.WINDOW_ORDER[0] else 0)
				sound.cue(1)
				_note("The sequence changed. Check the night-shift directory.",3.6)
		"court_exit":
			if depth_progress<3:
				_note("SERVICE DOOR  /  The three call lights must be answered in order.",3.8)
			elif world.depths.gate_fraction>=.70:
				_start_transit(C324,"LIFT ANNOUNCEMENT  /  Car 324. One passenger remaining.")
	if state==State.PLAY: _refresh()

func _set_depth_progress(value:int)->void:
	depth_progress=value
	stored_mask=value
	world.depths.set_progress(value)
	_save()

func _refresh_depths()->void:
	chapter.text="LEVEL 37   /   SUBLIMITY" if zone==Depths.POOL else "LEVEL 188   /   COURTYARD"
	if zone==Depths.POOL:
		var count:=int((depth_progress&1)!=0)+int((depth_progress&2)!=0)
		objective.text="PRIME THE PUMPS   /   %d OF 2"%count if count<2 else "FIND THE OBSERVATION EXIT"
	else:
		objective.text="ANSWER WINDOWS   /   %d OF 3"%depth_progress if depth_progress<3 else "REACH THE SERVICE DOOR"
	energy.value=stamina
	energy.visible=zone!=1 and stamina<.995
	var item:=_near()
	var prompt:=""
	if not item.is_empty():
		match item.kind:
			"valve": prompt="PRIME PUMP" if (depth_progress & (1<<int(item.i)))==0 else "CHECK PUMP"
			"pool_log": prompt="PLAY NORA'S RECORDING"
			"pool_exit": prompt="CHECK EXIT" if depth_progress<3 else "GO THROUGH"
			"court_log": prompt="READ DIRECTORY"
			"window": prompt="CALL WINDOW %02d"%(item.i+1) if depth_progress<3 else ""
			"court_exit": prompt="CHECK SERVICE DOOR" if depth_progress<3 else "ENTER SERVICE DOOR"
	_set_prompt(prompt)

func _start_future() -> void:
	if state!=State.PLAY or zone!=FIELD_ZONE: return
	future=Future.new()
	world.add_child(future)
	future.setup(world.field)
	future_chapter=-1
	sound.ambient(6)
	_mode(State.FUTURE)
	_future_tick(0.)

func _stop_future(complete:bool=false) -> void:
	if state!=State.FUTURE: return
	world.remove_child(future)
	future.queue_free()
	future=null
	sound.ambient(5)
	sound.indoor_mix(in_bedroom)
	_mode(State.PLAY)
	cam.fov=73.
	_camera(0.)
	if complete and not field_secret_revealed:
		field_secret_revealed=true
		_restore_field_secret()
		_save()
		sound.cue(11)
		_note("YOU  /  The date is tomorrow. Was that door here before?",5.8)
	else:
		_note("YOU  /  That was my suit. The tape is dated tomorrow.",4.8)

func _future_tick(t: float) -> void:
	if t>=Future.LENGTH:
		_stop_future(true)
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

func _can_recover_c324_records()->bool:
	return (unlocked & LEGACY_RECORDS)!=LEGACY_RECORDS and (archive_from==State.END or (archive_from==State.TITLE and saved_stage==C324))

func _recover_c324_records()->void:
	if state!=State.ARCHIVE or not _can_recover_c324_records(): return
	unlocked|=LEGACY_RECORDS
	_save()
	sound.cue(4)
	_archive(archive_from,archive_page)

func _c324_action(item:Dictionary)->void:
	# Keeps a normal archive interaction usable in a developer free-roam
	# preview. The campaign never enters PLAY or waits on an interaction here.
	if item.kind=="c324_record":
		_unlock_record(int(item.i))
		world.c324.set_record_collected(int(item.i))
		_recording(int(item.i))

func _refresh_c324()->void:
	energy.visible=false
	chapter.text="LEVEL C-324   /   THE ELEVATOR"
	objective.text="FLOOR 1000" if c324_at_landing else "CAR 324"
	var item:=_near()
	_set_prompt("READ RECORD %02d"%(int(item.i)+1) if item.get("kind","")=="c324_record" else "")

var c324_researcher:Researcher
var c324_key:OmniLight3D
var c324_lens:ShaderMaterial

func _c324_film_interface(parent:Control)->void:
	c324_film=Control.new()
	c324_film.name="C324CinematicCaptions"
	_fill(c324_film,parent)
	var lens:=ColorRect.new()
	lens.name="CinematicLens"
	_fill(lens,c324_film)
	c324_lens=ShaderMaterial.new()
	c324_lens.shader=LAB_LENS
	lens.material=c324_lens
	for i in 2:
		var black:=ColorRect.new()
		black.name="LowerLetterbox" if i==1 else "UpperLetterbox"
		_fill(black,c324_film)
		black.color=Color("07090b")
		if i==0:
			black.anchor_bottom=0.
			black.offset_bottom=44.
		else:
			black.anchor_top=1.
			black.offset_top=-122.
	c324_speaker=_c324_caption("Speaker", "",-111.,-82.,19,Color("e3c991"))
	c324_dialogue=_c324_caption("Dialogue","",-80.,-23.,29,PAPER)
	c324_first_line=_c324_caption("FirstEndingLine","They never made it out.",-108.,-68.,34,PAPER)
	c324_second_line=_c324_caption("SecondEndingLine","But because of them, you did.",-65.,-25.,34,PAPER)
	c324_film.hide()

func _c324_caption(node_name:String,text:String,top:float,bottom:float,pixels:int,tone:Color)->Label:
	var label:=Label.new()
	label.name=node_name
	_fill(label,c324_film)
	label.anchor_left=.105;label.anchor_right=.895
	label.anchor_top=1.;label.anchor_bottom=1.
	label.offset_top=top;label.offset_bottom=bottom
	label.text=text
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font",BODY)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",tone)
	return label

func _resume_c324_cinema()->void:
	# Stage is already saved by entry. A kill during the ride replays the
	# ride; a kill after the doors open replays the walkout and its captions.
	position2=World.Elevator324.SPAWN
	yaw=0.;pitch=0.
	if c324_at_landing:
		world.c324.set_floor(1000)
		world.c324.set_door(1.)
		_start_c324_walkout()
	else:
		_start_c324_ride()

func _start_c324_ride()->void:
	if zone!=C324 or c324_at_landing: return
	world.c324.set_floor(997)
	world.c324.set_door(0.)
	torch.hide()
	sound.cue(6)
	_prepare_c324_researcher()
	c324_record_cache=0
	dialogue_flag=-2
	_mode(State.C324_RIDE)
	_c324_ride(0.)

func _prepare_c324_researcher()->void:
	if is_instance_valid(c324_researcher) and c324_researcher.get_parent()==world.c324: return
	c324_researcher=Researcher.new()
	world.c324.add_child(c324_researcher)
	c324_researcher.position=Vector3(-2.87,.008,6.92)
	c324_researcher.rotation.y=-2.24
	c324_researcher.static_shadows(false)
	c324_key=OmniLight3D.new()
	c324_key.position=Vector3(.68,2.38,-1.31)
	c324_key.light_color=Color("f6d5aa")
	c324_key.light_energy=1.38
	c324_key.omni_range=3.35
	c324_key.omni_attenuation=1.23
	c324_researcher.add_child(c324_key)
	var foot_shadow:=MeshInstance3D.new()
	var shape:=PlaneMesh.new()
	shape.size=Vector2(1.38,.94)
	foot_shadow.mesh=shape
	var tint:=ShaderMaterial.new()
	tint.shader=LAB_CONTACT
	foot_shadow.material_override=tint
	foot_shadow.position.y=.008
	foot_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c324_researcher.add_child(foot_shadow)
	c324_researcher.hide()

func _discover_c324_passenger_notes(t:float)->void:
	# A cinematic glimpse discovers a record but never checks or marks it read.
	# Updating all earlier beats also preserves dossiers on low frame rates.
	var visible_mask:=0
	if t>=2.8: visible_mask|=1<<Archive.C324_BLUE
	if t>=5.55: visible_mask|=1<<Archive.C324_TALLY
	if t>=8.5: visible_mask|=1<<Archive.C324_LAST
	if visible_mask==c324_record_cache: return
	c324_record_cache=visible_mask
	if (unlocked & visible_mask)!=visible_mask:
		unlocked|=visible_mask
		_save()

func _c324_ride_view(t:float,vibration:float)->void:
	var eye:Vector3
	var look:Vector3
	var fov:float
	if t<C324_CUTS[0]:
		var move:=smoothstep(0.,3.05,t)
		eye=Vector3(.32,1.56,2.49).lerp(Vector3(-.18,1.67,1.82),move)
		look=Vector3(-.48,1.18,-1.85).lerp(Vector3(-.77,2.09,-1.85),move)
		fov=65.
	elif t<C324_CUTS[1]:
		var move:=smoothstep(3.05,5.55,t)
		eye=Vector3(-2.41,1.55,.61).lerp(Vector3(-2.60,1.51,.39),move)
		look=Vector3(-3.17,.54,-1.49).lerp(Vector3(-2.75,1.81,-1.63),move)
		fov=59.
	elif t<C324_CUTS[2]:
		var move:=smoothstep(5.55,8.5,t)
		eye=Vector3(-.73,1.59,4.87).lerp(Vector3(-1.07,1.51,5.38),move)
		look=Vector3(-1.72,1.28,7.56)
		fov=63.
	else:
		var move:=smoothstep(8.5,C324_RIDE_LENGTH,t)
		eye=Vector3(.33,1.66,1.79).lerp(Vector3(0,1.66,World.Elevator324.SPAWN.y),move)
		look=Vector3(.04,1.85,-5.5).lerp(Vector3(0,1.66,-10.),move)
		fov=lerpf(62.,64.,move)
	if not reduced: eye.y+=cos(t*20.)*.008*vibration
	_c324_camera(eye,look,fov)

func _c324_camera(eye:Vector3,look:Vector3,fov:float)->void:
	cam.fov=fov
	cam.position=eye
	cam.look_at(look,Vector3.UP)
	torch.hide()

func _c324_ride(t:float)->void:
	if is_instance_valid(c324_researcher):
		c324_researcher.visible=t>=5.55 and t<8.5
		if c324_researcher.visible: c324_researcher.pose(t-5.55,0.,true)
	var stop:=0 if t<2.8 else (1 if t<5.55 else (2 if t<8.5 else (3 if t<10.72 else 4)))
	var fraction:=smoothstep(10.85,13.15,t)
	_discover_c324_passenger_notes(t)
	if stop!=dialogue_flag:
		dialogue_flag=stop
		world.c324.set_floor([997,998,999,1000,1000][stop])
		sound.cue([4,7,9,6,12][stop])
		c324_speaker.text=C324_SPEAKERS[stop]
		c324_dialogue.text=C324_LINES[stop]
	var from:float=C324_BEAT_TIMES[stop]
	var to:float=C324_BEAT_TIMES[stop+1] if stop<C324_BEAT_TIMES.size()-1 else C324_RIDE_LENGTH
	var alpha:=smoothstep(from,from+.28,t)*(1.-smoothstep(to-.29,to,t))
	c324_speaker.modulate.a=alpha
	c324_dialogue.modulate.a=alpha
	var vibration:=smoothstep(1.05,2.1,t)*(1.-smoothstep(8.25,9.95,t))
	world.c324.set_ride_intensity(vibration if not reduced else 0.)
	world.c324.set_door(fraction)
	_c324_ride_view(t,vibration)
	var darkness:=1.-smoothstep(.06,.68,t)
	for cut in C324_CUTS:
		darkness=maxf(darkness,.96*(1.-smoothstep(.0,.21,absf(t-cut))))
	shade.color=Color(.010,.014,.017,darkness)
	if t<C324_RIDE_LENGTH: return
	world.c324.set_floor(1000)
	world.c324.set_door(1.)
	world.c324.set_ride_intensity(0.)
	c324_at_landing=true
	_save()
	_start_c324_walkout()

func _start_c324_walkout()->void:
	if zone!=C324 or not c324_at_landing: return
	position2=World.Elevator324.SPAWN
	c324_cleared_sill=false
	_mode(State.C324_FINALE)
	_c324_finale(0.)

func _c324_finale(t:float)->void:
	var step:=smoothstep(.16,4.62,t)
	var settle:=smoothstep(4.62,8.3,t)
	var z:=lerpf(World.Elevator324.SPAWN.y,-4.95,step)-settle*.9
	position2=Vector2(0.,z)
	var stride_curve:=step*PI*9.5
	var walk_bob:=sin(stride_curve)*.034*sin(step*PI) if not reduced else 0.
	var walk_sway:=sin(stride_curve*.5)*.021*sin(step*PI) if not reduced else 0.
	_c324_camera(Vector3(walk_sway,1.66+walk_bob,z),Vector3(0,1.66,-12.),lerpf(64.,67.,step))
	if not c324_cleared_sill and world.c324.crossed_threshold(position2):
		c324_cleared_sill=true
		sound.cue(5)
	var v:=smoothstep(7.5,12.15,t)
	shade.color=Color(.010,.013,.014,v)
	c324_first_line.modulate.a=smoothstep(3.52,5.15,t)*(1.-smoothstep(11.25,12.65,t)) if c324_cleared_sill else 0.
	c324_second_line.modulate.a=smoothstep(5.7,7.33,t)*(1.-smoothstep(11.25,12.65,t)) if c324_cleared_sill else 0.
	if t>=C324_FINALE_LENGTH and c324_cleared_sill:
		campaign_done=true
		achievement_store.unlock("floor_1000")
		_save()
		_mode(State.END)

func _show_achievements(origin:int)->void:
	achievements_from=origin
	_mode(State.ACHIEVEMENTS)

func _achievements_screen()->void:
	var rows:=AchievementStore.DEFINITIONS
	var earned:=achievement_store.unlocked_ids()
	var xp:=0
	for id in earned: xp+=int(achievement_store.definition(id).xp)
	_text("PLAYER RECORD  /  %02d OF %02d  ·  %d XP"%[earned.size(),rows.size(),xp],22,GOLD)
	_text("ACHIEVEMENTS",59,PAPER,HEAD)
	var grid:=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",7)
	core.add_child(grid)
	for data in rows:
		var has:bool=achievement_store.has_unlocked(data.id)
		var hidden:bool=data.hidden and not has
		var headline:="Hidden Achievement" if hidden else str(data.title)
		var body:="Keep exploring." if hidden else str(data.description)
		var plaque:=PanelContainer.new()
		plaque.custom_minimum_size=Vector2(465,62)
		plaque.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var style:=_panel(Color("233128") if has else Color("171e19"),Color("856445") if has else Color("48433a"),14)
		style.content_margin_top=3;style.content_margin_bottom=4
		plaque.add_theme_stylebox_override("panel",style)
		var stack:=VBoxContainer.new()
		stack.add_theme_constant_override("separation",0)
		plaque.add_child(stack)
		var heading:=Label.new()
		heading.text=headline if hidden else "%s   ·   %s"%["UNLOCKED" if has else "LOCKED",headline]
		heading.add_theme_font_override("font",HEAD)
		heading.add_theme_font_size_override("font_size",25)
		heading.add_theme_color_override("font_color",GOLD if has else PAPER)
		stack.add_child(heading)
		var detail:=Label.new()
		detail.text=body if hidden else "%s  /  %d XP"%[body,data.xp]
		detail.add_theme_font_override("font",BODY)
		detail.add_theme_font_size_override("font_size",19)
		detail.add_theme_color_override("font_color",Color("bdc4b8"))
		stack.add_child(detail)
		grid.add_child(plaque)
	var play_games:=get_node_or_null("/root/BackroomsPlayGames")
	if OS.has_feature("android"):
		play_games_status=_text("",19,Color("bdc4b8"))
		_refresh_play_games_status()
	if play_games!=null and play_games.call("is_configured"):
		_button("GOOGLE PLAY ACHIEVEMENTS",func():play_games.call("open_achievements"))
	_button("BACK",func():_mode(achievements_from),true)

func _refresh_play_games_status()->void:
	var bridge:=get_node_or_null("/root/BackroomsPlayGames")
	if bridge==null: return
	var status:="GOOGLE PLAY  /  %s"%str(bridge.call("status_text"))
	if play_games_status.text!=status:
		play_games_status.text=status

func _create_achievement_notice()->void:
	achievement_panel=PanelContainer.new()
	achievement_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(achievement_panel)
	achievement_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	achievement_panel.offset_left=-362;achievement_panel.offset_right=-24
	achievement_panel.offset_top=100
	var style:=_panel(Color(.055,.080,.062,.97),Color("b68956"),15)
	style.set_border_width_all(1);style.border_width_left=3
	style.content_margin_top=6;style.content_margin_bottom=8
	achievement_panel.add_theme_stylebox_override("panel",style)
	var stack:=VBoxContainer.new()
	stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation",0)
	achievement_panel.add_child(stack)
	var label:=Label.new()
	label.text="ACHIEVEMENT UNLOCKED"
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font",HEAD)
	label.add_theme_font_size_override("font_size",18)
	label.add_theme_color_override("font_color",GOLD)
	stack.add_child(label)
	achievement_title=Label.new()
	achievement_title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	achievement_title.add_theme_font_override("font",BODY)
	achievement_title.add_theme_font_size_override("font_size",23)
	achievement_title.add_theme_color_override("font_color",PAPER)
	stack.add_child(achievement_title)
	achievement_panel.hide()

func _queue_achievement(id:String)->void:
	achievement_queue.append(id)

func _tick_achievement_notice(dt:float)->void:
	if state not in [State.PLAY,State.END,State.PAUSE,State.SECRET_END]:
		achievement_panel.hide()
		return
	if achievement_age<=0.:
		if achievement_queue.is_empty():
			achievement_panel.hide()
			return
		var data:=achievement_store.definition(achievement_queue.pop_front())
		achievement_title.text="%s  ·  %d XP"%[data.title,data.xp]
		achievement_age=3.45
	achievement_age=maxf(0.,achievement_age-dt)
	achievement_panel.modulate.a=smoothstep(.03,.25,achievement_age)
	achievement_panel.show()

func _try_back_echo()->void:
	if back_echo or state!=State.PLAY or zone!=1: return
	var delta:=enemy-position2
	var facing:=Vector2(-sin(yaw),-cos(yaw))
	# Turning is voluntary and must line up with the live entity, not a cutscene.
	if delta.y>-.65 or delta.length_squared()>169. or facing.dot(delta.normalized())<.78:
		return
	if not world.clear_line(position2,enemy): return
	back_echo=true
	sound.cue(14)
	_note("BEHIND YOU  /  The scream has your voice.",4.1)
	achievement_store.unlock("dont_look_back")
	achievement_store.unlock("it_saw_you")

func _restore_field_secret()->void:
	var house:=world.field.bedroom
	if not is_instance_valid(house): return
	house.reveal_secret()
	if field_secret_open: house.open_secret(true)
	_sync_field_secret_items()

func _sync_field_secret_items()->void:
	var house:=world.field.bedroom
	for i in range(world.items.size()-1,-1,-1):
		if world.items[i].kind in ["field_secret_door","field_secret_receiver"]: world.items.remove_at(i)
	var anchor:=Vector2(house.position.x,house.position.z)
	if not field_secret_open:
		world.items.append({"kind":"field_secret_door","i":0,"at":anchor+house.SECRET_DOOR,"focus_name":"Unmarked Door"})
	else:
		world.items.append({"kind":"field_secret_receiver","i":0,"at":anchor+house.SECRET_RECEIVER,"focus_name":"Second Call Receiver"})

func _start_secret_ending()->void:
	if state!=State.END or not campaign_done or not field_secret_signal: return
	secret_end_beat=-1
	_mode(State.SECRET_END)
	_tick_secret_ending(0.)

func _secret_ending_screen()->void:
	shade.color=Color("120d0e")
	var dark_plate:=PanelContainer.new()
	dark_plate.custom_minimum_size=Vector2(600,294)
	var rim:=_panel(Color("130f10"),Color("72463c"),26)
	rim.content_margin_top=27;rim.content_margin_bottom=30
	dark_plate.add_theme_stylebox_override("panel",rim)
	var words:=VBoxContainer.new()
	words.add_theme_constant_override("separation",9)
	dark_plate.add_child(words)
	core.add_child(dark_plate)
	var channel:=Label.new()
	channel.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	channel.text="SECOND CALL   /   23:47"
	channel.add_theme_font_override("font",BODY)
	channel.add_theme_font_size_override("font_size",23)
	channel.add_theme_color_override("font_color",Color("d6a082"))
	words.add_child(channel)
	secret_end_heading=Label.new()
	secret_end_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	secret_end_heading.add_theme_font_override("font",HEAD)
	secret_end_heading.add_theme_font_size_override("font_size",66)
	secret_end_heading.add_theme_color_override("font_color",Color("eac9af"))
	words.add_child(secret_end_heading)
	secret_end_copy=Label.new()
	secret_end_copy.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	secret_end_copy.add_theme_font_override("font",BODY)
	secret_end_copy.add_theme_font_size_override("font_size",27)
	secret_end_copy.add_theme_color_override("font_color",Color("d8b8b0"))
	words.add_child(secret_end_copy)
	var btn:=_btn("RETURN TO ENDING",Vector2(295,48),true)
	btn.pressed.connect(func():_mode(State.END))
	core.add_child(btn)
	secret_end_back=btn
	secret_end_back.hide()

func _tick_secret_ending(t:float)->void:
	var beat:=0 if t<2.65 else (1 if t<5.4 else (2 if t<8.75 else 3))
	if beat!=secret_end_beat:
		secret_end_beat=beat
		secret_end_heading.text=["FLOOR 1000","PASSENGER FOUND","LEVEL 0","YOU NEVER LEFT"][beat]
		secret_end_copy.text=[
			"The handset rings on the other side of the door.",
			"DISPATCH  /  You're late for the night shift.",
			"Under the carpet, the lift is still moving.",
			"Dispatch? My radio isn't receiving anything.",
		][beat]
		sound.cue([6,9,10,11][beat])
		if beat==3:
			achievement_store.unlock("you_never_left")
			secret_end_back.show()
	if not reduced:
		var edge:float=[0.,2.65,5.4,8.75][beat]
		var alpha:=smoothstep(edge-.025,edge+.28,t)
		secret_end_heading.modulate.a=alpha
		secret_end_copy.modulate.a=alpha

# Afterlight is optional and its checkpoints do not replace the original ending.
func _reset_afterlight()->void:
	after_stage=-1;after_step=0;after_timer=0.;after_complete=false
	for id in AfterRoute.IDS: explored.erase(id)


func _begin_afterlight()->void:
	if not campaign_done: return
	if after_complete: _reset_afterlight()
	var dest:int=AfterRoute.IDS[0] if after_stage<0 else after_stage
	_request_loading(dest,func():_enter_afterlight(dest))


func _enter_afterlight(level:int)->void:
	var ai:=AfterRoute.index(level)
	if ai<0 or not campaign_done: return
	if after_stage!=level: after_step=0
	after_stage=level
	after_timer=0.
	after_step=AfterRoute.checkpoint(ai,after_step)
	_build(level,false)
	world.afterlight.update_progress(after_step,false)
	var loops:=[4,8,2,1,5]
	sound.ambient(loops[ai])
	_mode(State.PLAY)
	_camera(0.)
	_note(AfterRoute.ARRIVALS[ai],6.2)
	_save()


func _tick_afterlight(dt:float)->void:
	if after_timer<=0.: return
	after_timer=maxf(0.,after_timer-dt)
	if after_timer>0.: return
	after_step=0
	world.afterlight.update_progress(after_step,false)
	_note("PRESSURE LOST / The amber intake can be restarted.",4.7)
	sound.cue(1)


func _afterlight_action(item:Dictionary)->void:
	var ai:=world.afterlight.index
	match str(item.kind):
		"after_log":
			_note(AfterRoute.CLUES[ai],10.0)
			sound.cue(4)
		"after_panel":
			var result:=AfterRoute.activate(ai,int(item.i),after_step,after_timer,torch_on)
			var before:=after_step
			after_step=int(result.step);after_timer=float(result.timer)
			world.afterlight.update_progress(after_step,after_timer>0.)
			_note(str(result.message),5.5)
			sound.cue(AfterRoute.CUES[ai] if result.ok else 1)
			if before!=after_step: _save()
		"after_exit":
			if after_step<AfterRoute.READY[ai]:
				_note("LOCKED / Read the local card and finish the panel controls.",4.5)
				sound.cue(1)
			elif ai==AfterRoute.IDS.size()-1:
				after_complete=true
				_save()
				sound.cue(5)
				_mode(State.AFTER_END)
			else:
				var dest:int=AfterRoute.IDS[ai+1]
				_start_transit(dest,AfterRoute.OUTBOUND[ai])
				return
	if state==State.PLAY: _refresh_afterlight()


func _objective_width(chapter_mode:bool)->void:
	objective_plate.offset_right=440. if chapter_mode else 385.
	var label_width:=385. if chapter_mode else 330.
	chapter.offset_right=14.+label_width
	objective.offset_right=14.+label_width


func _refresh_afterlight()->void:
	if objective_plate.offset_right!=440.: _objective_width(true)
	var ai:=world.afterlight.index
	chapter.text=AfterRoute.header(ai)
	objective.text=AfterRoute.objective(ai,after_step,after_timer)
	energy.value=stamina
	energy.visible=stamina<.995
	var item:=_near()
	var action:=""
	if not item.is_empty():
		match str(item.kind):
			"after_log": action="READ LOCAL CARD"
			"after_exit": action="EXIT LEVEL" if after_step>=AfterRoute.READY[ai] else "CHECK EXIT"
			"after_panel": action=AfterRoute.PROMPTS[ai][int(item.i)]
	_set_prompt(action)

func _afterlight_credits()->void:
	_mode(State.AFTER_CREDITS)


func _afterlight_credits_screen()->void:
	_text("BACKROOMS WIKI   /   CC BY-SA 3.0",22,GOLD)
	_text("LEVEL CREDITS",55,PAPER,HEAD)
	var authors:=["Endrew1","Greggita Mahayfaio","u/M654zy","Discord13, Stretchsterz, ratscrapz","Greggita Mahayfaio; original: nerdykiddo4884"]
	for i in AfterRoute.IDS.size():
		var url:String="https://backrooms-wiki.wikidot.com/level-"+AfterRoute.LABELS[i]
		var link:=_btn("LEVEL %s   /   %s"%[AfterRoute.LABELS[i],authors[i]],Vector2(490,36),false)
		link.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
		link.pressed.connect(func():OS.shell_open(url))
		core.add_child(link)
	_button("BACK",func():_mode(State.AFTER_END),true)
