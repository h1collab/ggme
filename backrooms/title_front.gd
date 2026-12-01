extends Control

const STRIP=preload("res://backrooms/title_paper.gdshader")
const HEAD=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const BODY=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const GOLD:=Color("e1ba7a")
const WHITE:=Color("f1ecdc")
const MUTED:=Color("c6bcaa")
const INK:=Color("1b1b15")
const PRIVACY_URL:="https://zorix.it/privacy-policy"
var build_label:=str(ProjectSettings.get_setting("application/config/version","1.10.4"))
const STILL_PATH:="res://backrooms/loading_art/lobby.webp"
const NORMAL=0
const OPTIONS=1
const CONFIRM=2

var page:=NORMAL
var data:Dictionary
var callbacks:Dictionary
var column:VBoxContainer
var cluster:Control
var gradient:TextureRect
var still:TextureRect
var flat_title:=false
var phase:=0.
var primary:Button
var actions:Dictionary={}
var current_dim:=1.
var is_touch:=false

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	still=TextureRect.new();still.show_behind_parent=true
	still.mouse_filter=Control.MOUSE_FILTER_IGNORE
	still.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	still.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	still.modulate=Color("afa58b")
	add_child(still)
	still.hide()
	gradient=TextureRect.new()
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.27,.48,.73,1.])
	ramp.colors=PackedColorArray([Color(.04,.033,.022,.83),Color(.04,.033,.022,.74),Color(.04,.033,.022,.56),Color(.04,.033,.022,.18),Color(.04,.033,.022,0.)])
	var surface:=GradientTexture2D.new()
	surface.gradient=ramp;surface.width=512;surface.height=8
	gradient.texture=surface
	gradient.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	gradient.mouse_filter=Control.MOUSE_FILTER_IGNORE
	gradient.show_behind_parent=true
	add_child(gradient)
	cluster=Control.new();cluster.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(cluster)
	column=VBoxContainer.new();column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation",7)
	cluster.add_child(column)
	resized.connect(_layout)
	hide()

# Android's front page uses a single owned scene still, not the 3D preview shader.
# The menu stays fully interactive; only the decorative background is different.
func use_still(enable:bool)->void:
	if flat_title==enable: return
	flat_title=enable
	if enable:
		still.texture=load(STILL_PATH) if ResourceLoader.exists(STILL_PATH) else null
	else:
		still.texture=null
	still.visible=enable and still.texture!=null
	_layout()

func still_motion(age:float)->void:
	if not flat_title: return
	phase=age
	var shift:=Vector2(sin(age*.37)*12.,(1.-cos(age*.23))*4.)
	still.position=Vector2(-27.,-14.)+shift

func show_home(record:Dictionary,links:Dictionary,touch:bool)->void:
	data=record
	callbacks=links
	is_touch=touch
	show()
	_set_page(NORMAL)

func go_back()->bool:
	if not visible or page==NORMAL: return false
	_set_page(NORMAL)
	return true

func _set_page(value:int)->void:
	page=value
	for node in column.get_children():
		column.remove_child(node)
		node.queue_free()
	actions.clear()
	var archived:=bool(data.get("saved",false))
	match page:
		NORMAL:
			var action_text:="CONTINUE" if archived else "START RECORDING"
			primary=_action(column,"play",action_text,"01",true,callbacks["continue"])
			if archived:
				_caption(column,"CHECKPOINT  /  "+str(data["checkpoint"]),MUTED,18)
			else:
				_caption(column,"PROLOGUE  /  THE TERMINAL",MUTED,18)
			_action(column,"new","NEW RECORDING" if archived else "PLAY LEVEL 94","02",false,func():_set_page(CONFIRM) if archived else callbacks["field"].call())
			if int(data["records"])>0:
				_action(column,"archive","FIELD ARCHIVE","%02d / %02d"%[data["records"],int(data.get("record_total",5))],false,callbacks["archive"])
			_action(column,"achievements","ACHIEVEMENTS","",false,callbacks["achievements"])
			_action(column,"settings","SETTINGS","",false,func():_set_page(OPTIONS))
		OPTIONS:
			primary=_action(column,"audio","AUDIO  /  "+("ON" if data["audio"] else "OFF"),"01",false,_toggle_audio)
			_action(column,"camera","CAMERA MOTION  /  "+("REDUCED" if data["reduced"] else "FULL"),"02",false,_toggle_motion)
			_caption(column,"LEFT DRAG  MOVE   /   RIGHT SWIPE  LOOK" if is_touch else "WASD  MOVE   /   MOUSE  LOOK   /   M  MAP",MUTED,18)
			_action(column,"privacy","PRIVACY POLICY","",false,_open_privacy_policy)
			_action(column,"back","BACK TO TITLE","",true,func():_set_page(NORMAL))
		CONFIRM:
			_caption(column,"A new recording replaces this campaign’s checkpoint and map progress.",MUTED,21,true)
			primary=_action(column,"back","KEEP CURRENT RECORDING","",true,func():_set_page(NORMAL))
			_action(column,"replace","START NEW RECORDING","",false,callbacks["new"])
	_layout()
	column.queue_sort()
	if not is_touch: primary.grab_focus()
	queue_redraw()

func _open_privacy_policy()->void:
	if OS.shell_open(PRIVACY_URL)!=OK and actions.has("privacy"):
		(actions["privacy"] as Button).text=PRIVACY_URL

func _toggle_audio()->void:
	data["audio"]=not data["audio"]
	callbacks["audio"].call()
	_set_page(OPTIONS)
	if not is_touch: actions["audio"].grab_focus()

func _toggle_motion()->void:
	data["reduced"]=not data["reduced"]
	callbacks["motion"].call()
	_set_page(OPTIONS)
	if not is_touch: actions["camera"].grab_focus()

func _caption(parent:Control,message:String,color:Color,px:int,wrap:bool=false)->void:
	var l:=Label.new()
	l.text=message
	l.add_theme_font_override("font",BODY)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if wrap: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)

func _action(parent:Control,id:String,label:String,index:String,accent:bool,job:Callable)->Button:
	var b:=Button.new()
	b.text=label
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y=65. if accent else 56.
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.focus_mode=Control.FOCUS_NONE if is_touch else Control.FOCUS_ALL
	b.add_theme_font_override("font",HEAD)
	b.add_theme_font_size_override("font_size",28 if accent else 25)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(key,INK)
	for key in ["normal","hover","pressed","focus"]:
		var box:=StyleBoxFlat.new()
		box.draw_center=false
		if key!="normal":
			box.set_border_width_all(2)
			box.border_color=Color("423224") if key=="pressed" else Color("ffedbe")
		box.content_margin_left=17.;box.content_margin_right=12.
		b.add_theme_stylebox_override(key,box)
	var tape:=ColorRect.new()
	tape.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tape.show_behind_parent=true
	var strip_mat:=ShaderMaterial.new()
	strip_mat.shader=STRIP
	strip_mat.set_shader_parameter("marked",1. if accent else 0.)
	tape.material=strip_mat
	b.add_child(tape)
	tape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.mouse_entered.connect(func(): strip_mat.set_shader_parameter("marked",1.))
	b.mouse_exited.connect(func(): strip_mat.set_shader_parameter("marked",1. if accent else 0.))
	b.button_down.connect(func(): tape.modulate=Color(.78,.73,.63))
	b.button_up.connect(func(): tape.modulate=Color.WHITE)
	if not index.is_empty():
		var hint:=Label.new()
		hint.text=index
		hint.add_theme_font_override("font",BODY)
		hint.add_theme_font_size_override("font_size",17)
		hint.add_theme_color_override("font_color",Color("4e4230"))
		hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(hint)
		hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		hint.offset_left=-90.;hint.offset_right=-18.
	parent.add_child(b)
	b.pressed.connect(job)
	actions[id]=b
	return b

func _left()->float:
	return clampf(size.x*.055,46.,103.)

func _unit()->float:
	return clampf(size.y/720.,.72,1.12)

func _top()->float:
	return (size.y-minf(size.y,720.*_unit()))*.5

func _layout()->void:
	if cluster==null: return
	var s:=_unit()
	still.size=size+Vector2(54.,28.)
	still_motion(phase)
	gradient.size=Vector2(minf(size.x,maxf(670.*s,size.x*.52)),size.y)
	cluster.position=Vector2(_left(),_top()+(334. if page==NORMAL else 282.)*s)
	cluster.scale=Vector2.ONE*s
	column.size=Vector2(clampf((size.x*.55-_left())/s,295.,363.),1.)
	queue_redraw()

func _soft_rule(a:Vector2,b:Vector2,c:Color)->void:
	draw_line(a,b,c,1.)

func _draw()->void:
	if not visible or cluster==null or size.x<1.: return
	var w:=size.x
	var h:=size.y
	var s:=_unit()
	var top:=_top()
	var l:=_left()
	if flat_title and not still.visible:
		draw_rect(Rect2(Vector2.ZERO,size),Color("171d17"))
	draw_string(BODY,Vector2(l,top+82.*s),"ZORIX    /    FIELD ARCHIVE",HORIZONTAL_ALIGNMENT_LEFT,-1,int(16.*s),Color("d3c1a3"))
	if page==NORMAL:
		draw_string(HEAD,Vector2(l-2.*s,top+184.*s),"BACKROOMS",HORIZONTAL_ALIGNMENT_LEFT,-1,int(119.*s),WHITE)
		draw_string(HEAD,Vector2(l,top+249.*s),"EXIT PROTOCOL",HORIZONTAL_ALIGNMENT_LEFT,-1,int(77.*s),WHITE)
		draw_string(BODY,Vector2(l,top+289.*s),"The signal ends where the walls begin.",HORIZONTAL_ALIGNMENT_LEFT,-1,int(19.*s),Color("d1c8b2"))
	elif page==OPTIONS:
		draw_string(HEAD,Vector2(l,top+181.*s),"SETTINGS",HORIZONTAL_ALIGNMENT_LEFT,-1,int(90.*s),WHITE)
		draw_string(BODY,Vector2(l,top+229.*s),"Adjust the recording before you enter.",HORIZONTAL_ALIGNMENT_LEFT,-1,int(22.*s),MUTED)
	else:
		draw_string(HEAD,Vector2(l,top+181.*s),"NEW RECORDING",HORIZONTAL_ALIGNMENT_LEFT,-1,int(81.*s),WHITE)
		draw_string(BODY,Vector2(l,top+228.*s),"Previous checkpoint: "+str(data["checkpoint"]),HORIZONTAL_ALIGNMENT_LEFT,-1,int(22.*s),MUTED)
	var feed:=Vector2(w-188.*s,h-35.*s)
	draw_circle(feed+Vector2(-12.,-5.)*s,2.5*s,Color("d59767"))
	draw_string(BODY,feed,"ARCHIVE    /    LEVEL 0" if flat_title else "LIVE    /    LEVEL 0",HORIZONTAL_ALIGNMENT_LEFT,-1,int(16.*s),Color("eee2c8"))
	draw_string(BODY,Vector2(l,h-29.*s),"BUILD "+build_label,HORIZONTAL_ALIGNMENT_LEFT,-1,int(15.*s),Color("c2b59a"))
