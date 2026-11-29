extends Control

var car := Vector3.ZERO
var yaw := 0.0
var target := Vector3.ZERO
var route: Array = []
var next := 0
var active := false

func map(point: Vector3) -> Vector2:
	return Vector2(98.0,89.0)+Vector2(point.x,point.z)*0.53

func _draw() -> void:
	draw_style_box(_panel(),Rect2(Vector2.ZERO,Vector2(196,191)))
	draw_rect(Rect2(164,14,21,146),Color("#16384f"))
	for a in [-120,-60,0,60,120]:
		draw_line(map(Vector3(a,0,-137)),map(Vector3(a,0,137)),Color("#40516b"),3.5,true)
		draw_line(map(Vector3(-137,0,a)),map(Vector3(137,0,a)),Color("#40516b"),3.5,true)
	if active:
		for i in range(next,route.size()-1):
			draw_line(map(route[i]),map(route[i+1]),Color("#34786f"),2.4,true)
		draw_arc(map(target),7,0,TAU,22,Color("#66efda"),2.0,true)
		draw_circle(map(target),3.2,Color("#bdfff0"))
	var mark := map(car)
	var dir := Vector2(-sin(yaw),-cos(yaw))
	var side := Vector2(-dir.y,dir.x)
	draw_colored_polygon(PackedVector2Array([mark+dir*8,mark-dir*5+side*4.3,mark-dir*2,mark-dir*5-side*4.3]),Color("#fff1c2"))
	draw_string(ThemeDB.fallback_font,Vector2(13,178),"N ↑    PORTO DISTRICT",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#a4b8d4"))

func _panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04,0.075,0.13,0.9)
	style.border_color = Color("#395674")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	return style
