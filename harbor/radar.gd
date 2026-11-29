extends Control

const MID := Vector2(94,94)
const RADIUS := 83.0
const SCALE := 1.17
const ROAD := [-120,-60,0,60,120]
const AQUA := Color("#83f8c8")

var car := Vector3.ZERO
var yaw := 0.0
var target := Vector3.ZERO
var route: Array = []
var next := 0
var active := false

func project(point: Vector3) -> Vector2:
	var relative := Vector2(point.x-car.x,point.z-car.z)
	return relative.rotated(yaw)*SCALE

func clipped_line(a: Vector2,b: Vector2,color: Color,width: float) -> void:
	var d := b-a
	var qa := d.length_squared()
	if qa <= 0.001: return
	var qb := 2.0*a.dot(d)
	var pad := RADIUS-width*0.48
	var qc := a.length_squared()-pad*pad
	var delta := qb*qb-4.0*qa*qc
	if delta < 0.0: return
	var root := sqrt(delta)
	var lo := maxf(0.0,(-qb-root)/(2.0*qa))
	var hi := minf(1.0,(-qb+root)/(2.0*qa))
	if hi>lo:
		draw_line(MID+a+d*lo,MID+a+d*hi,color,width,true)

func _draw() -> void:
	draw_circle(MID+Vector2(0,3),89,Color(0.02,0.025,0.032,0.60),true,-1,true)
	draw_circle(MID,87,Color("#242c32"),true,-1,true)
	for a in ROAD:
		var p := project(Vector3(a,0,-137))
		var q := project(Vector3(a,0,137))
		var r := project(Vector3(-137,0,a))
		var s := project(Vector3(137,0,a))
		clipped_line(p,q,Color("#141b21"),16)
		clipped_line(r,s,Color("#141b21"),16)
		clipped_line(p,q,Color("#858b8a"),9)
		clipped_line(r,s,Color("#858b8a"),9)
	clipped_line(project(Vector3(136,0,-139)),project(Vector3(136,0,139)),Color("#54838b"),4)
	if active:
		var first: Vector3 = route[next+1] if route.size()>next+1 else target
		clipped_line(Vector2.ZERO,project(first),AQUA,3.0)
		for i in range(next,route.size()-1):
			clipped_line(project(route[i]),project(route[i+1]),Color("#52a685"),3.0)
		var goal := project(target).limit_length(RADIUS-5.5)
		draw_circle(MID+goal,5.0,AQUA,true,-1,true)
		draw_circle(MID+goal,2.0,Color("#18372d"),true,-1,true)
	draw_arc(MID,RADIUS+1.0,0,TAU,100,Color("#c6cbd0"),1.3,true)
	var north := MID + Vector2.UP.rotated(yaw)*(RADIUS-10.0)
	draw_circle(north,9,Color("#1c262d"),true,-1,true)
	draw_string(ThemeDB.fallback_font,north+Vector2(-4,4),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
	var shape := PackedVector2Array([MID+Vector2(0,-10),MID+Vector2(-7,6),MID+Vector2(0,2),MID+Vector2(7,6)])
	draw_colored_polygon(shape,Color("#fff7e7"))
