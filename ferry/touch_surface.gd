extends Control

var kind := "MOVE"
var axis := Vector2.ZERO
var held := false
var lit := false
var enabled := true

func configure(tag: String, extent: float) -> void:
	kind=tag
	size=Vector2.ONE*extent
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func center_in_view() -> Vector2:
	return get_global_transform_with_canvas()*(size*.5)

func local_offset(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse()*p-size*.5

func contains(p: Vector2) -> bool:
	return local_offset(p).length()<=size.x*.5

func state(a: Vector2, down: bool, active: bool=false, allowed: bool=true) -> void:
	if a==axis and held==down and active==lit and allowed==enabled: return
	axis=a
	held=down
	lit=active
	enabled=allowed
	queue_redraw()

func _draw() -> void:
	var c := size*.5
	if kind=="MOVE":
		draw_circle(c,67,Color(.022,.050,.055,.56),true,-1,true)
		draw_arc(c,66,0,TAU,96,Color(.70,.79,.73,.58),1.5,true)
		draw_arc(c,46,0,TAU,64,Color(.62,.73,.67,.25),1.0,true)
		for a in range(4):
			var v := Vector2.from_angle(a*PI*.5)
			draw_line(c+v*52,c+v*60,Color(.80,.86,.78,.57),1.7,true)
		var q := c+axis*43.0
		draw_circle(q,25,Color(.10,.21,.23,.87) if held else Color(.13,.22,.24,.83),true,-1,true)
		draw_arc(q,24,0,TAU,48,Color("#ead2a1") if held else Color(.74,.83,.77,.72),1.5,true)
		draw_circle(q,3,Color(.89,.91,.80,.75),true,-1,true)
		return
	var r := size.x*.5-3
	var line := Color("#efc793") if held or lit else Color(.79,.85,.80,.90 if enabled else .43)
	draw_circle(c,r,Color(.14,.15,.115,.89) if held or lit else Color(.035,.078,.086,.71 if enabled else .49),true,-1,true)
	draw_arc(c,r,0,TAU,72,line,1.7 if held or lit else 1.15,true)
	var icon := c if kind=="PAUSE" else c+Vector2.UP*7
	_icon(icon,line)
	if kind=="PAUSE": return
	var font := preload("res://ferry/fonts/SourceSans3-Regular.otf")
	var tag := "STAND" if kind=="CROUCH" and lit else kind
	var width := font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
	draw_string(font,c+Vector2(-width*.5,22 if kind=="USE" else 20),tag,HORIZONTAL_ALIGNMENT_LEFT,-1,11,line)

func _icon(c: Vector2,tone:Color) -> void:
	match kind:
		"PAUSE":
			for x in [-4.0,4.0]:
				draw_rect(Rect2(c+Vector2(x-1.2,-7),Vector2(2.4,14)),tone)
		"LIGHT":
			draw_polyline(PackedVector2Array([c+Vector2(-7,-9),c+Vector2(7,-9),c+Vector2(4,-2),c+Vector2(4,10),c+Vector2(-4,10),c+Vector2(-4,-2),c+Vector2(-7,-9)]),tone,1.8,true)
			draw_line(c+Vector2(-4,-3),c+Vector2(4,-3),tone,1.5,true)
		"CROUCH":
			draw_circle(c+Vector2(1,-8),3.1,tone,true,-1,true)
			draw_polyline(PackedVector2Array([c+Vector2(0,-3),c+Vector2(-5,2),c+Vector2(2,4),c+Vector2(7,11)]),tone,2.0,true)
			draw_polyline(PackedVector2Array([c+Vector2(-5,2),c+Vector2(-8,10),c+Vector2(-3,10)]),tone,2.0,true)
			draw_line(c+Vector2(0,-2),c+Vector2(9,1),tone,1.7,true)
		"USE":
			draw_arc(c,11,-.90,TAU-.90,48,tone,1.45,true)
			draw_line(c+Vector2(-5,0),c+Vector2(5,0),tone,1.8,true)
			draw_line(c+Vector2(0,-5),c+Vector2(0,5),tone,1.8,true)
