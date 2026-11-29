extends Control

const HEAD=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const BODY=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const DARK:=Color("0d1514")
const GRID:=Color("23302b")
const GOLD:=Color("dfbc7f")
const WHITE:=Color("f2ead6")
const ART_DIR:="res://backrooms/loading_art/"
const IMAGES:={-1:"prologue",0:"lobby",1:"red_hall",2:"garage",3:"lift",94:"motion",37:"poolrooms",188:"courtyard"}
var serial:=""
var sector:=""
var detail:=""
var clock:=0.
var reduced:=false
var image: Texture2D
var image_id:=""

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	hide()

func prepare(index:String,title:String,copy:String,still:bool,dest:int)->void:
	serial=index;sector=title;detail=copy
	clock=0.;reduced=still
	image_id=IMAGES.get(dest,"")
	image=null
	if not image_id.is_empty():
		image=ResourceLoader.load(ART_DIR+image_id+".webp","Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	show()
	queue_redraw()

func dismiss()->void:
	hide()
	image=null

func tick(elapsed:float)->void:
	clock=elapsed
	queue_redraw()

func _draw()->void:
	var viewport:=get_rect().size
	if viewport.x<1 or viewport.y<1: return
	draw_rect(Rect2(Vector2.ZERO,viewport),DARK)
	var pad:=minf(viewport.x*.078,126.)
	var wide:=viewport.x-pad*2.
	var top:=viewport.y*.185
	var height:=viewport.y*.63
	var frame:=Rect2(pad,top,wide,height)
	draw_rect(frame,Color("111b18"))
	draw_rect(frame,Color("536355"),false,1.)
	var left:=pad+43.
	var text_width:=wide-104.
	if image!=null:
		var photo_w:=wide*.51
		var photo:=Rect2(frame.end.x-31.-photo_w,top+38.,photo_w,height-89.)
		_draw_photo(photo)
		text_width=photo.position.x-left-33.
	for i in 7:
		var py:=top+float(i+1)*height/8.
		draw_line(Vector2(pad+1.,py),Vector2(left+text_width+15.,py),Color(.20,.27,.22,.23),1.)
	draw_string(BODY,Vector2(left,top+62.),"BACKROOMS  /  FIELD ARCHIVE",HORIZONTAL_ALIGNMENT_LEFT,-1,22,GOLD)
	draw_string(BODY,Vector2(left,top+121.),serial,HORIZONTAL_ALIGNMENT_LEFT,-1,26,GOLD)
	var unit:=HEAD.get_string_size(sector,HORIZONTAL_ALIGNMENT_LEFT,-1,100).x/100.
	var head_size:=mini(102,int(maxf(31.,text_width/maxf(.1,unit))))
	draw_string(HEAD,Vector2(left,top+153.+head_size*.68),sector,HORIZONTAL_ALIGNMENT_LEFT,-1,head_size,WHITE)
	_copy_lines(detail,Vector2(left,top+208.+head_size*.68),text_width)
	var track:=Rect2(left,top+height-82.,text_width,5.)
	draw_rect(track,GRID)
	var tracer:=track.size.x*.19
	var motion:=.5 if reduced else .5+.5*sin(clock*3.9-.45)
	var x:=track.position.x+(track.size.x-tracer)*motion
	draw_rect(Rect2(x,track.position.y,tracer,track.size.y),GOLD)
	draw_string(BODY,Vector2(left,top+height-36.),"PREPARING SCENE",HORIZONTAL_ALIGNMENT_LEFT,-1,20,WHITE)
	draw_string(BODY,Vector2(left,top+height+46.),"23:47   /   SIGNAL TRANSFER",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("9aab97"))

func _draw_photo(rect:Rect2)->void:
	var source:=image.get_size()
	var ratio:=rect.size.aspect()
	var region:=source
	if source.aspect()>ratio: region.x=source.y*ratio
	else: region.y=source.x/ratio
	draw_texture_rect_region(image,rect,Rect2((source-region)*.5,region))
	draw_rect(rect,Color(.025,.056,.043,.11))
	draw_rect(rect.grow(1.),Color("778478"),false,1.)
	for corner in [rect.position,Vector2(rect.end.x,rect.position.y),Vector2(rect.position.x,rect.end.y),rect.end]:
		var d:Vector2=(rect.get_center()-corner).sign()
		draw_line(corner,corner+Vector2(d.x*15.,0),GOLD,2.)
		draw_line(corner,corner+Vector2(0,d.y*15.),GOLD,2.)
	draw_string(BODY,Vector2(rect.position.x,rect.end.y+28.),"FIELD CAPTURE   /   "+serial,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("a6ad9c"))

func _copy_lines(copy:String,at:Vector2,width:float)->void:
	var current:=""
	for word in copy.split(" ",false):
		var combined:=word if current.is_empty() else current+" "+word
		if BODY.get_string_size(combined,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x>width and not current.is_empty():
			draw_string(BODY,at,current,HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("b4bfb0"))
			at.y+=29.
			current=word
		else: current=combined
	if not current.is_empty(): draw_string(BODY,at,current,HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("b4bfb0"))
