extends Control
## Keyboard prompts, not a toolbar. Nodes never intercept movement/look touches.
const FONT=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const TEXT:=Color("f4eddb")
const MUTED:=Color("c9c8b9")
var action: HBoxContainer
var action_caption: Label
var corner: HBoxContainer
var corner_caption: Label
var tutorial: Label
var map_key: HBoxContainer
var inset:=Vector2.ZERO
var mode:=0

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	action=_row(Vector2(.5,.5),Rect2(-310,47,620,54),HORIZONTAL_ALIGNMENT_CENTER)
	_keycap(action,"E",Vector2(37,38))
	action_caption=_text(action,"",25,TEXT)
	map_key=_row(Vector2(1,0),Rect2(-412,24,254,54),HORIZONTAL_ALIGNMENT_RIGHT)
	_keycap(map_key,"M",Vector2(41,37))
	_text(map_key,"MAP",20,TEXT)
	corner=_row(Vector2(1,0),Rect2(-292,24,266,54),HORIZONTAL_ALIGNMENT_RIGHT)
	_keycap(corner,"ESC",Vector2(53,37))
	corner_caption=_text(corner,"PAUSE",19,MUTED)
	tutorial=_text(self,"",18,MUTED)
	tutorial.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tutorial.anchor_left=.5;tutorial.anchor_right=.5
	tutorial.anchor_top=1.;tutorial.anchor_bottom=1.
	tutorial.offset_left=-520.;tutorial.offset_right=520.
	tutorial.offset_top=-112.;tutorial.offset_bottom=-82.
	resized.connect(_safe_layout)
	_safe_layout()
	apply_mode(0)

func _row(origin:Vector2,rect:Rect2,alignment:int)->HBoxContainer:
	var b:=HBoxContainer.new()
	b.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.alignment=alignment
	b.add_theme_constant_override("separation",11)
	add_child(b)
	b.anchor_left=origin.x;b.anchor_right=origin.x
	b.anchor_top=origin.y;b.anchor_bottom=origin.y
	b.offset_left=rect.position.x;b.offset_top=rect.position.y
	b.offset_right=rect.end.x;b.offset_bottom=rect.end.y
	return b

func _text(parent:Control,value:String,px:int,color:Color)->Label:
	var l:=Label.new()
	l.text=value;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font",FONT)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_outline_color",Color("101310"))
	l.add_theme_constant_override("outline_size",5)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

func _keycap(row:HBoxContainer,character:String,extent:Vector2)->void:
	var box:=PanelContainer.new()
	box.custom_minimum_size=extent
	box.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var plate:=StyleBoxFlat.new()
	plate.bg_color=Color(.073,.083,.073,.94)
	plate.border_color=Color("a49d87")
	plate.set_border_width_all(1);plate.border_width_bottom=3
	plate.set_corner_radius_all(4)
	box.add_theme_stylebox_override("panel",plate)
	row.add_child(box)
	var glyph:=_text(box,character,21,TEXT)
	glyph.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	glyph.add_theme_constant_override("outline_size",0)

func _safe_layout()->void:
	inset=Vector2.ZERO
	if OS.has_feature("mobile"):
		var screen:=DisplayServer.screen_get_size()
		var safe:=DisplayServer.get_display_safe_area()
		if screen.x>0 and screen.y>0 and safe.size.x>0 and (screen.x>screen.y)==(size.x>size.y):
			inset.x=clampf(float(screen.x-safe.end.x)/screen.x*size.x,0.,95.)
			inset.y=clampf(float(safe.position.y)/screen.y*size.y,0.,74.)
	map_key.offset_left=-412.-inset.x;map_key.offset_right=-158.-inset.x
	map_key.offset_top=24.+inset.y;map_key.offset_bottom=78.+inset.y
	corner.offset_left=-292.-inset.x;corner.offset_right=-26.-inset.x
	corner.offset_top=24.+inset.y;corner.offset_bottom=78.+inset.y

func apply_mode(next:int)->void:
	mode=next
	var y_anchor:=.76 if mode==3 else .5
	action.anchor_top=y_anchor;action.anchor_bottom=y_anchor
	action.offset_top=-12. if mode==3 else 47.
	action.offset_bottom=42. if mode==3 else 101.
	visible=mode!=0
	map_key.visible=mode in [1,2]
	corner.visible=mode in [2,3,4]
	if corner.visible:
		corner_caption.text="PAUSE" if mode==2 else ("SKIP" if mode==3 else "STOP PLAYBACK")
	action.hide()
	tutorial.hide()
	_safe_layout()

func set_action(message:String)->void:
	action.visible=mode in [1,2] and not message.is_empty()
	action_caption.text=message

func assist(t:float,enabled:bool)->void:
	tutorial.visible=mode==2 and t<9. and enabled
	tutorial.text="LEFT DRAG TO MOVE    •    RIGHT DRAG TO LOOK    •    TWO-FINGER TAP FOR LIGHT"
	tutorial.modulate.a=clampf((9.-t)*.55,0.,.87)

func corner_hit(point:Vector2)->bool:
	# Visible key and its small label only; the rest remains a look surface.
	if not corner.visible: return false
	var key:=corner.get_child(0) as Control
	var text:=corner.get_child(1) as Control
	return key.get_global_rect().merge(text.get_global_rect()).grow(15.).has_point(point)

func action_hit(point:Vector2)->bool:
	if not action.visible: return false
	var key:=action.get_child(0) as Control
	return key.get_global_rect().merge(action_caption.get_global_rect()).grow(14.).has_point(point)

func map_hit(point:Vector2)->bool:
	if not map_key.is_visible_in_tree(): return false
	var key:=map_key.get_child(0) as Control
	var text:=map_key.get_child(1) as Control
	return key.get_global_rect().merge(text.get_global_rect()).grow(13.).has_point(point)

func set_cinema_action(message:String)->void:
	action.visible=mode==3 and not message.is_empty()
	action_caption.text=message
