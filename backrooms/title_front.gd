extends Control

const HEAD=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const BODY=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const GOLD:=Color("e1ba7a")
const WHITE:=Color("f1ecdc")
const MUTED:=Color("c6bcaa")
const INK:=Color("1b1b15")
const BUILD:="1.9.0"
const NORMAL=0
const OPTIONS=1
const CONFIRM=2

var page:=NORMAL
var data:Dictionary
var callbacks:Dictionary
var column:VBoxContainer
var cluster:Control
var gradient:TextureRect
var primary:Button
var actions:Dictionary={}
var current_dim:=1.
var is_touch:=false

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	gradient=TextureRect.new()
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.31,.62,.88,1.])
	ramp.colors=PackedColorArray([Color(.045,.05,.038,.995),Color(.045,.05,.038,.97),Color(.045,.05,.038,.79),Color(.045,.05,.038,.20),Color(.045,.05,.038,0.)])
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
	column.add_theme_constant_override("separation",10)
	cluster.add_child(column)
	resized.connect(_layout)
	hide()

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
				_caption(column,"PROLOGUE  /  THE SERVICE FLOOR",MUTED,18)
			_action(column,"new","NEW RECORDING" if archived else "PLAY LEVEL 94","02",false,func():_set_page(CONFIRM) if archived else callbacks["field"].call())
			if int(data["records"])>0:
				_action(column,"archive","FIELD ARCHIVE","%02d / 05"%data["records"],false,callbacks["archive"])
			_action(column,"settings","SETTINGS","",false,func():_set_page(OPTIONS))
		OPTIONS:
			primary=_action(column,"audio","AUDIO  /  "+("ON" if data["audio"] else "OFF"),"01",false,_toggle_audio)
			_action(column,"camera","CAMERA MOTION  /  "+("REDUCED" if data["reduced"] else "FULL"),"02",false,_toggle_motion)
			_caption(column,"LEFT DRAG  MOVE   /   RIGHT SWIPE  LOOK" if is_touch else "WASD  MOVE   /   MOUSE  LOOK   /   M  MAP",MUTED,18)
			_action(column,"back","BACK TO TITLE","",true,func():_set_page(NORMAL))
		CONFIRM:
			_caption(column,"A new recording replaces this campaign’s checkpoint and map progress.",MUTED,21,true)
			primary=_action(column,"back","KEEP CURRENT RECORDING","",true,func():_set_page(NORMAL))
			_action(column,"replace","START NEW RECORDING","",false,callbacks["new"])
	_layout()
	column.queue_sort()
	if not is_touch: primary.grab_focus()
	queue_redraw()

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
	b.custom_minimum_size.y=62. if accent else 55.
	b.focus_mode=Control.FOCUS_NONE if is_touch else Control.FOCUS_ALL
	b.add_theme_font_override("font",BODY)
	b.add_theme_font_size_override("font_size",24 if accent else 22)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(key,INK if accent else WHITE)
	for key in ["normal","hover","pressed","focus"]:
		var box:=StyleBoxFlat.new()
		if key=="focus":
			box.draw_center=false
			box.set_border_width_all(2)
			box.border_color=WHITE
		else:
			box.bg_color=(GOLD if key=="normal" else Color("f0d19b")) if accent else (Color(.073,.084,.066,.83) if key=="normal" else Color("38372a"))
			box.border_color=Color("b7985e") if accent else Color("4e5143")
			box.set_border_width_all(2)
			if accent: box.border_width_left=4
		box.content_margin_left=18.;box.content_margin_right=12.
		b.add_theme_stylebox_override(key,box)
	if not index.is_empty():
		var hint:=Label.new()
		hint.text=index
		hint.add_theme_font_override("font",BODY)
		hint.add_theme_font_size_override("font_size",17)
		hint.add_theme_color_override("font_color",Color("564627") if accent else GOLD)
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
	return clampf(size.x*.065,46.,114.)

func _unit()->float:
	return clampf(size.y/720.,.72,1.12)

func _top()->float:
	return (size.y-minf(size.y,720.*_unit()))*.5

func _layout()->void:
	if cluster==null: return
	var s:=_unit()
	gradient.size=Vector2(minf(size.x,maxf(750.*s,size.x*.77)),size.y)
	cluster.position=Vector2(_left(),_top()+(345. if page==NORMAL else 282.)*s)
	cluster.scale=Vector2.ONE*s
	column.size=Vector2(clampf((size.x*.55-_left())/s,345.,438.),1.)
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
	# Restrained optical-frame marks, not another fully opaque panel.
	draw_rect(Rect2(22.,21.,w-44.,h-42.),Color(.71,.65,.48,.29),false,1.)
	draw_rect(Rect2(22.,21.,32.,3.),GOLD)
	draw_rect(Rect2(w-54.,h-24.,32.,3.),GOLD)
	draw_rect(Rect2(0.,h-56.*s,w,56.*s),Color(.035,.039,.031,.85))
	_soft_rule(Vector2(22.,h-56.*s),Vector2(w-22.,h-56.*s),Color(.71,.65,.48,.47))
	var small:=int(18.*s)
	draw_string(BODY,Vector2(l,top+75.*s),"ZORIX     /     FIELD ARCHIVE",HORIZONTAL_ALIGNMENT_LEFT,-1,small,GOLD)
	_soft_rule(Vector2(l,top+89.*s),Vector2(l+245.*s,top+89.*s),Color(.68,.54,.34,.56))
	if page==NORMAL:
		draw_string(HEAD,Vector2(l-3.*s,top+198.*s),"BACKROOMS",HORIZONTAL_ALIGNMENT_LEFT,-1,int(119.*s),WHITE)
		draw_string(HEAD,Vector2(l,top+255.*s),"BELOW ZERO",HORIZONTAL_ALIGNMENT_LEFT,-1,int(62.*s),GOLD)
		draw_string(BODY,Vector2(l,top+298.*s),"The signal ends where the walls begin.",HORIZONTAL_ALIGNMENT_LEFT,-1,int(23.*s),MUTED)
	elif page==OPTIONS:
		draw_string(HEAD,Vector2(l,top+181.*s),"SETTINGS",HORIZONTAL_ALIGNMENT_LEFT,-1,int(90.*s),WHITE)
		draw_string(BODY,Vector2(l,top+229.*s),"Adjust the recording before you enter.",HORIZONTAL_ALIGNMENT_LEFT,-1,int(22.*s),MUTED)
	else:
		draw_string(HEAD,Vector2(l,top+181.*s),"NEW RECORDING",HORIZONTAL_ALIGNMENT_LEFT,-1,int(81.*s),WHITE)
		draw_string(BODY,Vector2(l,top+228.*s),"Previous checkpoint: "+str(data["checkpoint"]),HORIZONTAL_ALIGNMENT_LEFT,-1,int(22.*s),MUTED)
	var source:=Vector2(w-255.*s,top+49.*s)
	draw_rect(Rect2(source,Vector2(198.,34.)*s),Color(.044,.052,.041,.79))
	draw_circle(source+Vector2(15.,17.)*s,3.5*s,Color("d9875f"))
	draw_string(BODY,source+Vector2(28.,23.)*s,"ARCHIVE FEED  /  00",HORIZONTAL_ALIGNMENT_LEFT,-1,int(16.*s),WHITE)
	var reel:=Vector2(w-234.*s,h-108.*s)
	draw_rect(Rect2(reel-Vector2(15.,28.)*s,Vector2(191.,67.)*s),Color(.04,.047,.036,.77))
	draw_string(BODY,reel,"SECTOR 00   /   LIVE FEED",HORIZONTAL_ALIGNMENT_LEFT,-1,int(16.*s),GOLD)
	draw_string(BODY,reel+Vector2(0.,26.)*s,"THE YELLOW ROOMS",HORIZONTAL_ALIGNMENT_LEFT,-1,int(17.*s),WHITE)
	var footer:="LEFT DRAG  MOVE    /    RIGHT SWIPE  LOOK    /    MAP TO SURVEY" if is_touch else "WASD  MOVE    /    MOUSE  LOOK    /    M  MAP"
	draw_string(BODY,Vector2(l,h-22.*s),footer,HORIZONTAL_ALIGNMENT_LEFT,-1,small,MUTED)
	draw_string(BODY,Vector2(w-126.*s,h-22.*s),"BUILD "+BUILD,HORIZONTAL_ALIGNMENT_LEFT,-1,int(16.*s),GOLD)
