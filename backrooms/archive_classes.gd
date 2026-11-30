extends RefCounted

const BODY=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const HEAD=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const DEADZONE:=6
const UNKNOWN:=7

# Text and icon/scale remain readable without relying on color.
# Chinese descriptors are preserved separately for localized menus.
const ENTRIES:=[
	{"tag":"CLASS 0", "detail":"SAFE", "zh":"安全", "ink":"80d9b2", "symbol":"shield"},
	{"tag":"CLASS 1", "detail":"LOW DANGER", "zh":"低危险", "ink":"92c8ef", "symbol":"ring"},
	{"tag":"CLASS 2", "detail":"DANGER PRESENT", "zh":"存在危险", "ink":"eddd89", "symbol":"diamond"},
	{"tag":"CLASS 3", "detail":"DANGEROUS", "zh":"危险", "ink":"ffb47c", "symbol":"triangle"},
	{"tag":"CLASS 4", "detail":"HIGH DANGER", "zh":"高度危险", "ink":"fb9692", "symbol":"double"},
	{"tag":"CLASS 5", "detail":"EXTREME DANGER", "zh":"极度危险", "ink":"f38fac", "symbol":"burst"},
	{"tag":"DEADZONE", "detail":"DEAD ZONE", "zh":"死区", "ink":"e5dfea", "symbol":"cross"},
	{"tag":"UNKNOWN", "detail":"UNCLASSIFIED", "zh":"未知", "ink":"c9b8e3", "symbol":"question"},
]

class Stamp extends Control:
	var classification:=7
	var location:=""
	func _ready()->void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
	func _draw()->void:
		var entry:Dictionary=ENTRIES[classification]
		var accent:=Color(entry.ink)
		var heading_end:=242. if location.is_empty() else 317.
		var caption:="FIELD RATING  /  "+location
		var field:=Rect2(Vector2(.5,.5),size-Vector2.ONE)
		var panel_color:=Color("15211f").lerp(accent,.07)
		draw_rect(field,panel_color)
		draw_rect(field,Color(accent,.44),false)
		draw_rect(Rect2(1.,1.,3.,maxf(size.y-2.,0.)),accent)
		for j in 4:
			var x:=size.x-13.+j*3
			draw_line(Vector2(x,size.y-5.),Vector2(x+4.,size.y-10.),Color(accent,.46),1.,true)

		var pos:=Vector2(28.,size.y*.5)
		draw_circle(pos,17.,Color(accent,.13),true,-1.,true)
		draw_circle(pos,16.3,Color(accent,.48),false,1.,true)
		_symbol(pos,entry.symbol,accent)
		var text_left:=55.
		draw_string(HEAD,Vector2(text_left,23.),entry.tag,HORIZONTAL_ALIGNMENT_LEFT,heading_end-text_left,24,accent)
		draw_string(BODY,Vector2(text_left,42.),entry.detail,HORIZONTAL_ALIGNMENT_LEFT,heading_end-text_left,15,Color("d4e4dc"))
		if not location.is_empty() and size.x>395.:
			draw_line(Vector2(size.x-198.,10.),Vector2(size.x-198.,size.y-10.),Color(accent,.24),1.,true)
			draw_string(BODY,Vector2(size.x-186.,22.),caption,HORIZONTAL_ALIGNMENT_LEFT,176.,13,Color("d3e1dc"))
		_bars(Vector2(size.x-80.,size.y-18.),accent)
	func _bars(origin:Vector2,accent:Color)->void:
		if classification<=5:
			for i in 6:
				var active:=i<=classification
				var h:=4.+float(i)*1.6
				var bar:=Rect2(origin.x+float(i)*10.,origin.y+7.-h,7.,h)
				draw_rect(bar,Color(accent,.18) if not active else accent)
		elif classification==DEADZONE:
			for i in 6:
				var q:=origin+Vector2(float(i)*10.,4.)
				draw_line(q-Vector2(1.,-3.),q+Vector2(5.,-4.),accent,1.3,true)
		else:
			for i in 6:
				var q:=origin+Vector2(float(i)*10.,1.)
				draw_circle(q,1.35,Color(accent,.80),true,-1.,true)
	func _symbol(p:Vector2,code:String,ink:Color)->void:
		match code:
			"shield":
				var path:=PackedVector2Array([p+Vector2(-7,-7),p+Vector2(7,-7),p+Vector2(7,2),p+Vector2(0,8),p+Vector2(-7,2),p+Vector2(-7,-7)])
				draw_polyline(path,ink,1.55,true)
				draw_polyline(PackedVector2Array([p+Vector2(-3,0),p+Vector2(-1,2),p+Vector2(4,-3)]),ink,1.4,true)
			"ring":
				draw_circle(p,7.,ink,false,1.6,true)
				draw_circle(p,2.,ink,true,-1.,true)
			"diamond":
				draw_polyline(PackedVector2Array([p+Vector2(0,-8),p+Vector2(8,0),p+Vector2(0,8),p+Vector2(-8,0),p+Vector2(0,-8)]),ink,1.6,true)
				draw_line(p-Vector2(0,3),p+Vector2(0,1),ink,1.5,true)
				draw_circle(p+Vector2(0,4),.9,ink,true,-1.,true)
			"triangle","double":
				draw_polyline(PackedVector2Array([p+Vector2(0,-8),p+Vector2(8,7),p+Vector2(-8,7),p+Vector2(0,-8)]),ink,1.5,true)
				draw_line(p+Vector2(0,-2),p+Vector2(0,2),ink,1.5,true)
				draw_circle(p+Vector2(0,4.6),.8,ink,true,-1.,true)
				if code=="double":
					draw_line(p+Vector2(10,-1),p+Vector2(10,6),ink,1.35,true)
					draw_line(p+Vector2(-10,-1),p+Vector2(-10,6),ink,1.35,true)
			"burst":
				var points:=PackedVector2Array()
				for i in 16:
					var f:=float(i)*TAU/16.-PI*.5
					points.append(p+Vector2(cos(f),sin(f))*(8.8 if i%2==0 else 6.0))
				points.append(points[0])
				draw_polyline(points,ink,1.45,true)
				draw_line(p+Vector2(0,-3),p+Vector2(0,2),ink,1.6,true)
				draw_circle(p+Vector2(0,4.4),.85,ink,true,-1.,true)
			"cross":
				draw_circle(p,8.5,ink,false,1.5,true)
				draw_line(p-Vector2(4,4),p+Vector2(4,4),ink,1.65,true)
				draw_line(p+Vector2(-4,4),p+Vector2(4,-4),ink,1.65,true)
			_:
				draw_string(HEAD,p+Vector2(-3.4,6.7),"?",HORIZONTAL_ALIGNMENT_LEFT,12.,20,ink)

static func badge(classification:int,location:String="")->Control:
	var stamp:=Stamp.new()
	stamp.classification=classification if classification>=0 and classification<ENTRIES.size() else UNKNOWN
	stamp.location=location
	stamp.custom_minimum_size=Vector2(526. if not location.is_empty() else 260.,52.)
	stamp.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	stamp.tooltip_text="%s · %s"%[ENTRIES[stamp.classification].tag,ENTRIES[stamp.classification].detail]
	return stamp

static func legend()->Control:
	var grid:=GridContainer.new()
	grid.columns=2
	grid.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",8)
	for i in ENTRIES.size(): grid.add_child(badge(i))
	return grid
