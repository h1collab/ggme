extends Control

const HEAD=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const BODY=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const DARK:=Color("0d1514")
const GRID:=Color("23302b")
const GOLD:=Color("dfbc7f")
const WHITE:=Color("f2ead6")
var serial:=""
var sector:=""
var detail:=""
var clock:=0.
var reduced:=false

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	hide()

func prepare(index:String,title:String,copy:String,still:bool)->void:
	serial=index;sector=title;detail=copy
	clock=0.;reduced=still
	show()
	queue_redraw()

func tick(elapsed:float)->void:
	clock=elapsed
	queue_redraw()

func _draw()->void:
	var viewport:=get_rect().size
	if viewport.x<1 or viewport.y<1: return
	draw_rect(Rect2(Vector2.ZERO,viewport),DARK)
	var pad:=minf(viewport.x*.10,180.)
	var wide:=viewport.x-pad*2.
	var top:=viewport.y*.21
	var height:=viewport.y*.58
	var frame:=Rect2(pad,top,wide,height)
	draw_rect(frame,Color("101a17"))
	draw_rect(frame,Color("435347"),false,1.)
	for i in 7:
		var py:=frame.position.y+float(i+1)*height/8.
		draw_line(Vector2(pad,py),Vector2(pad+wide,py),Color(.20,.27,.22,.28),1.)
	var left:=pad+47.
	draw_string(BODY,Vector2(left,top+61.),"BACKROOMS  /  BELOW ZERO   /   FIELD ARCHIVE",HORIZONTAL_ALIGNMENT_LEFT,-1,23,GOLD)
	draw_string(BODY,Vector2(left,top+103.),serial,HORIZONTAL_ALIGNMENT_LEFT,-1,25,GOLD)
	# Fit wide level names on both classic and ultrawide landscape layouts.
	var head_size:=mini(118, int(maxf(53.,(wide-100.)/maxf(1.,HEAD.get_string_size(sector,HORIZONTAL_ALIGNMENT_LEFT,-1,100).x/100.))))
	draw_string(HEAD,Vector2(left,top+128.+head_size*.68),sector,HORIZONTAL_ALIGNMENT_LEFT,-1,head_size,WHITE)
	var subline:=minf(top+height-116.,top+179.+head_size*.68)
	draw_string(BODY,Vector2(left,subline),detail,HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("a9b3a4"))
	var track:=Rect2(left,top+height-74.,maxf(8.,wide-94.),5.)
	draw_rect(track,GRID)
	var tracer:=track.size.x*.18
	var motion:=.5 if reduced else .5+.5*sin(clock*4.3-.5)
	var x:=track.position.x+(track.size.x-tracer)*motion
	draw_rect(Rect2(x,track.position.y,tracer,track.size.y),GOLD)
	draw_string(BODY,Vector2(left,top+height-26.),"PREPARING SCENE",HORIZONTAL_ALIGNMENT_LEFT,-1,20,WHITE)
	draw_string(BODY,Vector2(left,top+height+49.),"23:47   /   SIGNAL TRANSFER",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("9aab97"))
