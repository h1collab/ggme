extends Control

var time:=0.0
var design:=0
const COLOR=Color("d4ad64")

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	time+=dt
	queue_redraw()

func _draw() -> void:
	var w:=size.x
	var h:=size.y
	if w<1. or h<1.: return
	if design==0:
		for i in range(38):
			var blend:=float(i)/38.
			draw_rect(Rect2(blend*w*.70,0,w*.70/38.+1.,h),Color(.055,.044,.028,.96*pow(1.-blend,.81)))
		draw_rect(Rect2(24,21,w-48,h-42),Color(.89,.77,.51,.32),false,1.)
		draw_rect(Rect2(25,22,51,2),COLOR)
		draw_line(Vector2(w-61,h-35),Vector2(w-40,h-35),COLOR,2.)
		draw_line(Vector2(w-40,h-35),Vector2(w-40,h-56),COLOR,2.)
		var box:=Rect2(w-243,49,182,50)
		draw_rect(box,Color(.068,.060,.035,.86))
		draw_rect(box,Color(.84,.70,.42,.36),false,1.)
		draw_circle(box.position+Vector2(19,25),4,Color(.94,.63,.34,.66+.28*cos(time*2.1)))
	elif design==1:
		var guide:=Rect2(w/2.-330,h*.5-200,660,400)
		draw_rect(guide,Color(.075,.089,.063,.93))
		draw_rect(guide,Color(.91,.73,.42,.40),false,1.)
		draw_line(guide.position+Vector2(0,0),guide.position+Vector2(100,0),COLOR,3.)
	elif design==2:
		draw_rect(Rect2(28,25,w-56,h-50),Color(.70,.77,.62,.35),false,1.)
		draw_line(Vector2(w/2.-146,h*.48),Vector2(w/2.+146,h*.48),Color(.8,.71,.45,.65),2.)

func mode(id: int) -> void:
	design=id
	visible=id>=0
	queue_redraw()
