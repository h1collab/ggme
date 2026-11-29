extends Control
signal waypoint_selected(world_position: Vector3)

const ROAD := [-120,-60,0,60,120]
const MIN := -143.0
const MAX := 143.0
const SPAN := 286.0
const CITY_MARKS := [
	["CENTRO",Vector3(-24,0,25)],
	["CITTÀ VECCHIA",Vector3(-61,0,-102)],
	["PORTO",Vector3(105,0,-18)],
	["GIARDINI",Vector3(-89,0,92)],
]
const ROUTE := Color("#8de7bd")
var obstacles: Array = []
var actor := Vector3.ZERO
var actor_heading := 0.0
var point: Variant
var path: Array = []
var chart := Rect2()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

func _layout_chart() -> Rect2:
	var area := size-Vector2(67.0,44.0)
	var extent := minf(area.x,area.y)
	return Rect2(Vector2((size.x-extent)*0.5-13.0,(size.y-extent)*0.5),Vector2.ONE*extent)

func _project(world: Vector3) -> Vector2:
	return chart.position+Vector2((world.x-MIN)/SPAN,(world.z-MIN)/SPAN)*chart.size

func _draw() -> void:
	chart = _layout_chart()
	if chart.size.x<=8.0: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#101e26"))
	for x in range(16):
		var c := Color("#16272e") if x%4==0 else Color("#13232a")
		draw_line(Vector2(float(x)*size.x/16,0),Vector2(float(x)*size.x/16,size.y),c)
	for z in range(12):
		var c := Color("#16272e") if z%4==0 else Color("#13232a")
		draw_line(Vector2(0,float(z)*size.y/12),Vector2(size.x,float(z)*size.y/12),c)
	draw_rect(chart.grow(12),Color("#172f3b"))
	draw_rect(chart,Color("#3d4c4b"))
	var park := Rect2(_project(Vector3(-111,0,69)),Vector2.ONE*42.0*chart.size.x/SPAN)
	draw_rect(park,Color("#3a6656"))
	var garden := Rect2(_project(Vector3(-51,0,-51)),Vector2.ONE*42.0*chart.size.x/SPAN)
	draw_rect(garden,Color("#3a6656"))
	for x in ROAD:
		_road(Vector3(x,0,-137),Vector3(x,0,137))
		_road(Vector3(-137,0,x),Vector3(137,0,x))
	for block: Rect2 in obstacles:
		var top_left := _project(Vector3(block.position.x,0,block.position.y))
		var bottom_right := _project(Vector3(block.end.x,0,block.end.y))
		draw_rect(Rect2(top_left,bottom_right-top_left),Color("#24373b"))
	draw_line(_project(Vector3(138,0,-138)),_project(Vector3(138,0,138)),Color("#a1bcc3"),2.1,true)
	for site in CITY_MARKS:
		var label: String = site[0]
		var place := _project(site[1])
		var text_width := ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		var box := Rect2(place+Vector2(-text_width/2-4,-11),Vector2(text_width+8,16))
		draw_rect(box,Color(0.06,0.13,0.17,0.84))
		draw_string(ThemeDB.fallback_font,place+Vector2(-text_width/2,1),label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#d7e8dc"))
	if path.size()>1:
		var line := PackedVector2Array()
		for p in path: line.append(_project(p))
		draw_polyline(line,Color("#1a2d2b"),9,true)
		draw_polyline(line,ROUTE,4,true)
	if point is Vector3:
		_pin(_project(point),ROUTE)
	var player := _project(actor)
	var heading := Vector2(-sin(actor_heading),-cos(actor_heading))
	var right := Vector2(-heading.y,heading.x)
	draw_circle(player,13,Color("#15232e"),true,-1,true)
	draw_colored_polygon(PackedVector2Array([
		player+heading*10,player-heading*6+right*6,player-heading*2,player-heading*6-right*6
	]),Color("#fff0cb"))
	draw_rect(chart,Color("#637f7c"),false,1.6)
	draw_string(ThemeDB.fallback_font,Vector2(size.x-40,34),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#d7e8dc"))
	draw_line(Vector2(size.x-35,43),Vector2(size.x-35,67),Color("#92b0ad"),1.4,true)
	draw_string(ThemeDB.fallback_font,Vector2(size.x-47,size.y-23),"100 m",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#a5bdba"))

func _road(a: Vector3,b: Vector3) -> void:
	var width := maxf(3.0,14.0*chart.size.x/SPAN)
	draw_line(_project(a),_project(b),Color("#273638"),width+2,true)
	draw_line(_project(a),_project(b),Color("#71817b"),width,true)
	draw_line(_project(a),_project(b),Color("#86938b"),1.0,true)

func _pin(c: Vector2,shade: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,-10),c+Vector2(9,0),c+Vector2(0,10),c+Vector2(-9,0)]),Color("#15232e"))
	draw_arc(c,7,0,TAU,24,shade,2.2,true)
	draw_circle(c,3.0,shade,true,-1,true)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		_select(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_select(event.position)

func _select(at: Vector2) -> void:
	chart = _layout_chart()
	if chart.has_point(at):
		var p := (at-chart.position)/chart.size*SPAN+Vector2.ONE*MIN
		waypoint_selected.emit(Vector3(p.x,0,p.y))
		accept_event()
