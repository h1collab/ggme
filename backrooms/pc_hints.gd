extends Control
## Keyboard prompts, not a toolbar. Nodes never intercept movement/look touches.
const SwitchProfile=preload("res://backrooms/switch_profile.gd")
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
const TAP_RING:=11.0

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	action=_row(Vector2(.5,.5),Rect2(-310,47,620,54),HORIZONTAL_ALIGNMENT_CENTER)
	_keycap(action,"A" if SwitchProfile.enabled() else "E",Vector2(42,42))
	action_caption=_text(action,"",25,TEXT)
	map_key=_row(Vector2(1,0),Rect2(-412,24,254,54),HORIZONTAL_ALIGNMENT_RIGHT)
	_keycap(map_key,"X" if SwitchProfile.enabled() else "M",Vector2(43,40))
	_text(map_key,"MAP",20,TEXT)
	corner=_row(Vector2(1,0),Rect2(-292,24,266,54),HORIZONTAL_ALIGNMENT_RIGHT)
	_keycap(corner,"+" if SwitchProfile.enabled() else "ESC",Vector2(54,40))
	corner_caption=_text(corner,"PAUSE",19,MUTED)
	tutorial=_text(self,"",18,MUTED)
	tutorial.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tutorial.anchor_left=.5;tutorial.anchor_right=.5
	tutorial.anchor_top=1.;tutorial.anchor_bottom=1.
	tutorial.offset_left=-520.;tutorial.offset_right=520.
	tutorial.offset_top=-112.;tutorial.offset_bottom=-82.
	for row in [action,map_key,corner]:
		row.draw.connect(func():_draw_target(row))
		row.sort_children.connect(row.queue_redraw)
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
	plate.bg_color=Color(.16,.18,.14,.96)
	plate.border_color=Color("b8a481")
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
	map_key.offset_left=-431.-inset.x;map_key.offset_right=-178.-inset.x
	map_key.offset_top=24.+inset.y;map_key.offset_bottom=78.+inset.y
	corner.offset_left=-292.-inset.x;corner.offset_right=-26.-inset.x
	corner.offset_top=24.+inset.y;corner.offset_bottom=78.+inset.y

func apply_mode(next:int)->void:
	mode=next
	visible=mode!=0
	map_key.visible=mode in [1,2,5]
	corner.visible=mode in [2,3,4,5]
	if corner.visible:
		corner_caption.text="PAUSE" if mode in [2,5] else ("SKIP" if mode==3 else "STOP PLAYBACK")
	action.hide()
	tutorial.hide()
	_safe_layout()

func set_action(message:String)->void:
	var show_action:=mode in [1,2,5] and not message.is_empty()
	if action.visible==show_action and action_caption.text==message: return
	action.visible=show_action
	action_caption.text=message
	action.queue_redraw()

func assist(t:float,enabled:bool)->void:
	tutorial.visible=mode in [2,5] and t<9. and enabled
	tutorial.text="LEFT STICK TO MOVE    •    RIGHT STICK TO LOOK    •    Y FOR LIGHT" if mode==5 else "LEFT DRAG TO MOVE    •    RIGHT DRAG TO LOOK    •    TWO-FINGER TAP FOR LIGHT"
	tutorial.modulate.a=clampf((9.-t)*.55,0.,.87)

func raise_tutorial(above_subtitle:bool)->void:
	tutorial.offset_top=-185. if above_subtitle else -112.
	tutorial.offset_bottom=-155. if above_subtitle else -82.

# Draw precisely around the real hit target; larger plates don't create extra controls.
func _target(row:HBoxContainer)->Rect2:
	if row.get_child_count()<2: return Rect2()
	var key:=row.get_child(0) as Control
	var label:=row.get_child(1) as Control
	return key.get_rect().merge(label.get_rect()).grow(TAP_RING)

func _draw_target(row:HBoxContainer)->void:
	if not row.visible: return
	var box:=_target(row)
	if box.size.x<=0.: return
	row.draw_rect(box,Color(.034,.045,.035,.87))
	row.draw_rect(box,Color(.63,.53,.35,.66),false,1.)
	row.draw_rect(Rect2(box.position,Vector2(2.,box.size.y)),Color("a78a58"))

func _hit(row:HBoxContainer,point:Vector2)->bool:
	if not row.is_visible_in_tree(): return false
	return _target(row).has_point(row.get_global_transform_with_canvas().affine_inverse()*point)

func corner_hit(point:Vector2)->bool:
	return _hit(corner,point)

func action_hit(point:Vector2)->bool:
	return _hit(action,point)

func map_hit(point:Vector2)->bool:
	return _hit(map_key,point)
