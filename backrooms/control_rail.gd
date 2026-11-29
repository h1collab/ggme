extends Control

const FONT=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const INTERACT=preload("res://backrooms/dock_art/use.svg")
const RUN=preload("res://backrooms/dock_art/run.svg")
const LIGHT=preload("res://backrooms/dock_art/light.svg")
const PAUSE=preload("res://backrooms/dock_art/pause.svg")
const SKIP=preload("res://backrooms/dock_art/skip.svg")
const STOP=preload("res://backrooms/dock_art/stop.svg")
const STICK=preload("res://backrooms/dock_art/stick.svg")
const THUMB=preload("res://backrooms/dock_art/thumb.svg")
const HEIGHT := 118.
const FILM_HEIGHT := 91.
const GOLD := Color("e3be83")
const BONE := Color("ddd8c5")
var play_panel: Panel
var film_panel: Panel
var stick: TextureRect
var thumb: TextureRect
var use_key: Button
var run_key: Button
var light_key: Button
var pause_key: Button
var film_key: Button
var context: Label
var mode_label: Label
var stamina: ProgressBar
var film_label: Label
var glyphs: Dictionary={}
var leds: Dictionary={}
var title_tags: Dictionary={}
var feedback: Dictionary={}
var mode:=0
var inset:=Vector3.ZERO
var move:=Vector2.ZERO

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	play_panel=Panel.new();add_child(play_panel);_flat_panel(play_panel)
	stick=_image(play_panel,STICK)
	thumb=_image(play_panel,THUMB)
	use_key=_key(play_panel,INTERACT,"INTERACT")
	run_key=_key(play_panel,RUN,"RUN")
	light_key=_key(play_panel,LIGHT,"LIGHT")
	pause_key=_key(play_panel,PAUSE,"PAUSE")
	for b in [use_key,run_key,light_key,pause_key]: b.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mode_label=_line(play_panel,17,GOLD)
	context=_line(play_panel,24,BONE)
	stamina=ProgressBar.new()
	stamina.max_value=1.;stamina.show_percentage=false;stamina.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stamina.add_theme_stylebox_override("background",_style(Color("27332d"),Color("27332d")))
	stamina.add_theme_stylebox_override("fill",_style(Color("af9668"),Color("af9668")))
	play_panel.add_child(stamina)
	film_panel=Panel.new();add_child(film_panel);_flat_panel(film_panel)
	film_label=_line(film_panel,20,BONE)
	film_key=_key(film_panel,SKIP,"SKIP")
	resized.connect(_layout)
	_layout()
	apply_mode(0)

func _flat_panel(p:Panel)->void:
	p.add_theme_stylebox_override("panel",_style(Color("101716"),Color("414b3e"),1))
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _style(bg:Color,edge:Color,top:int=0)->StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=bg;box.border_color=edge
	box.border_width_top=top
	box.border_width_left=1
	box.border_width_right=1
	return box

func _image(parent:Control,texture:Texture2D)->TextureRect:
	var item:=TextureRect.new()
	item.texture=texture;item.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	item.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func _line(parent:Control,px:int,color:Color)->Label:
	var l:=Label.new();l.add_theme_font_override("font",FONT)
	l.add_theme_font_size_override("font_size",px);l.add_theme_color_override("font_color",color)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(l)
	return l

func _key(parent:Control,icon:Texture2D,tag:String)->Button:
	var b:=Button.new()
	b.tooltip_text=tag;b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",_style(Color("18211e"),Color("344139")))
	b.add_theme_stylebox_override("hover",_style(Color("29332a"),Color("957c50"),2))
	b.add_theme_stylebox_override("pressed",_style(Color("384435"),Color("e1b879"),2))
	b.add_theme_stylebox_override("disabled",_style(Color("131b19"),Color("29372f")))
	parent.add_child(b)
	glyphs[b]=_image(b,icon)
	var led:=ColorRect.new();led.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.add_child(led);led.color=Color("39453c");leds[b]=led
	var tag_label:=_line(b,15,Color("9ca497"));tag_label.text=tag
	tag_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title_tags[b]=tag_label
	return b

func _layout_key(b:Button,rect:Rect2)->void:
	b.position=rect.position;b.size=rect.size
	var w:=rect.size.x;var h:=rect.size.y
	var scale_px:=minf(h*.68,62.)
	var art:TextureRect=glyphs[b];art.position=Vector2((w-scale_px)*.5,(h-scale_px)*.29);art.size=Vector2.ONE*scale_px
	var led:ColorRect=leds[b];led.position=Vector2(w*.5-10.,h-6.);led.size=Vector2(20.,2.5)
	var tag_label:Label=title_tags[b];tag_label.position=Vector2(4,h-29);tag_label.size=Vector2(w-8.,20.)

func _layout()->void:
	if not is_instance_valid(play_panel): return
	inset=_safe_inset()
	var full_h:=HEIGHT+inset.z
	var film_h:=FILM_HEIGHT+inset.z
	play_panel.position=Vector2(0,size.y-full_h);play_panel.size=Vector2(size.x,full_h)
	film_panel.position=Vector2(0,size.y-film_h);film_panel.size=Vector2(size.x,film_h)
	stick.position=Vector2(27.+inset.x,5);stick.size=Vector2(104,104)
	thumb.size=Vector2(46,46)
	draw_thumb(move)
	var right:=size.x-inset.y-22.
	var tile:=maxf(90.,minf(116.,size.x*.095))
	var left:=right-tile*4.
	for i in 4:
		_layout_key([use_key,run_key,light_key,pause_key][i],Rect2(left+i*tile,8,tile,101))
	_layout_key(film_key,Rect2(right-128,0,128,FILM_HEIGHT))
	var base:=155.+inset.x
	var mid:=maxf(143.,left-base-20.)
	mode_label.position=Vector2(base,14);mode_label.size=Vector2(mid,23)
	context.position=Vector2(base,42);context.size=Vector2(mid,37)
	stamina.position=Vector2(base,95);stamina.size=Vector2(minf(mid,185.),4.)
	film_label.position=Vector2(35.+inset.x,0);film_label.size=Vector2(maxf(180.,right-175.),FILM_HEIGHT)

func _safe_inset()->Vector3:
	if not OS.has_feature("mobile"): return Vector3.ZERO
	var safe:=DisplayServer.get_display_safe_area()
	var screen:=DisplayServer.screen_get_size()
	if safe.size.x<=0 or safe.size.y<=0 or screen.x<=0 or screen.y<=0: return Vector3.ZERO
	if (screen.x>screen.y)!=(size.x>size.y): return Vector3.ZERO
	return Vector3(clampf(float(safe.position.x)/screen.x*size.x,0.,95.),
		clampf(float(screen.x-safe.end.x)/screen.x*size.x,0.,95.),
		clampf(float(screen.y-safe.end.y)/screen.y*size.y,0.,74.))

func apply_mode(next:int)->void:
	mode=next
	play_panel.visible=mode==1
	film_panel.visible=mode>=2
	visible=mode!=0
	if mode>=2:
		var film:=mode==3
		glyphs[film_key].texture=STOP if film else SKIP
		title_tags[film_key].text="STOP" if film else "SKIP"
		film_key.tooltip_text="Stop tape" if film else "Skip scene"
		film_label.text="RECORDER  /  PLAYBACK" if film else "RECORDER  /  STORY SEQUENCE"
	reset()
	_layout()

func update_keys(prompt:String,running:bool,flashlight:bool,light_available:bool,energy:float,show_energy:bool)->void:
	use_key.disabled=prompt.is_empty()
	light_key.disabled=not light_available
	context.text=prompt if not prompt.is_empty() else "SLIDE LEFT TO MOVE   /   SWIPE RIGHT TO LOOK"
	context.add_theme_color_override("font_color",GOLD if not prompt.is_empty() else Color("a7ad9d"))
	mode_label.text="FIELD CONTROLS   /   ACTION AVAILABLE" if not prompt.is_empty() else "FIELD CONTROLS"
	stamina.value=energy;stamina.visible=show_energy
	_status(use_key,not prompt.is_empty())
	_status(run_key,running)
	_status(light_key,flashlight and light_available)
	_status(pause_key,false)

func _status(button:Button,active:bool)->void:
	var color:=Color("afbaaa") if not active else GOLD
	if button.disabled: color=Color(.75,.78,.72,.31)
	glyphs[button].modulate=color
	leds[button].color=Color("e7c27e") if active else Color("38483f")
	title_tags[button].modulate=Color(1,1,1,.64 if button.disabled else 1.)

func hit_key(p:Vector2)->Button:
	for b in [use_key,run_key,light_key,pause_key]:
		if b.get_global_rect().has_point(p): return b
	return null

func play_area_contains(p:Vector2)->bool:
	return play_panel.get_global_rect().has_point(p)

func draw_thumb(vector:Vector2)->void:
	move=vector
	thumb.position=stick.position+(stick.size-thumb.size)*.5+vector*29.

func reset()->void:
	move=Vector2.ZERO
	if is_instance_valid(stick): draw_thumb(move)


func tap_feedback(b:Button)->void:
	var old:Tween=feedback.get(b)
	if old!=null and old.is_running(): old.kill()
	var pulse:=_style(Color("324035"),Color("dcbd85"),2)
	b.add_theme_stylebox_override("normal",pulse)
	var timer:=create_tween()
	feedback[b]=timer
	timer.tween_interval(.135)
	timer.tween_callback(func():b.add_theme_stylebox_override("normal",_style(Color("18211e"),Color("344139"))))
