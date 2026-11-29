extends Control

const BODY=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const DARK:=Color("101815")
const TRACK:=Color("26332c")
const GOLD:=Color("dfbc7f")
const WHITE:=Color("f2ead6")
const ART_DIR:="res://backrooms/loading_art/"
const IMAGES:Array[String]=["prologue","lobby","red_hall","garage","lift","motion","poolrooms","courtyard"]

var serial:=""
var sector:=""
var detail:=""
var clock:=0.
var reduced:=false
var image: Texture2D
var image_id:=""
var _deck:Array[String]=[]
var _last_image:=""

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	hide()

func prepare(index:String,title:String,copy:String,still:bool)->void:
	serial=index;sector=title;detail=copy
	clock=0.;reduced=still
	image_id=_next_still()
	image=ResourceLoader.load(ART_DIR+image_id+".webp","Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	show()
	queue_redraw()

func _next_still()->String:
	if _deck.is_empty():
		_deck=IMAGES.duplicate()
		_deck.shuffle()
		var last:=_deck.size()-1
		if _deck[last]==_last_image and last>0:
			var swap:=randi_range(0,last-1)
			_deck[last]=_deck[swap]
			_deck[swap]=_last_image
	_last_image=_deck.pop_back()
	return _last_image

func dismiss()->void:
	hide()
	image=null
	image_id=""

func tick(elapsed:float)->void:
	clock=elapsed
	queue_redraw()

func _draw()->void:
	var viewport:=get_rect().size
	if viewport.x<1 or viewport.y<1: return
	draw_rect(Rect2(Vector2.ZERO,viewport),DARK)
	var scale:=clampf(viewport.y/720.,.65,1.6)
	var footer:=clampf(viewport.y*.11,68.*scale,108.*scale)
	var bar_height:=6.*scale
	var photo_height:=viewport.y-footer-bar_height
	if photo_height<1.: return
	var photo:=Rect2(0.,0.,viewport.x,photo_height)
	if image!=null:
		_draw_photo(photo)
	else:
		draw_rect(photo,Color("202820"))
	var track:=Rect2(0.,photo_height,viewport.x,bar_height)
	draw_rect(track,TRACK)
	# A time-based sweep during the pre-load beat, not a byte/percentage indicator.
	var fraction:=.46 if reduced else lerpf(.06,.88,1.-pow(1.-clampf(clock/.63,0.,1.),2.))
	var edge:=track.size.x*fraction
	draw_rect(Rect2(0.,track.position.y,edge,bar_height),GOLD)
	draw_circle(Vector2(edge,track.get_center().y),bar_height*.86,GOLD,true,-1.,true)
	_draw_footer(Vector2(viewport.x,footer),track.end.y,scale)

func _draw_photo(rect:Rect2)->void:
	var source:=image.get_size()
	var ratio:=rect.size.aspect()
	var region:=source
	if source.aspect()>ratio: region.x=source.y*ratio
	else: region.y=source.x/ratio
	draw_texture_rect_region(image,rect,Rect2((source-region)*.5,region))

func _draw_footer(area:Vector2,top:float,scale:float)->void:
	var caption:="NEXT  /  "+serial+"  ·  "+sector
	var info:=detail
	var headline_size:=int(21.*scale)
	var tip_size:=int(24.*scale)
	var width:=area.x*.89
	# Centered captions are well inside landscape notches and Android edge gestures.
	while headline_size>11 and BODY.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,headline_size).x>width:
		headline_size-=1
	while tip_size>12 and BODY.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,tip_size).x>width:
		tip_size-=1
	var upper:=top+area.y*.39
	var lower:=top+area.y*.77
	draw_string(BODY,Vector2((area.x-width)*.5,upper),caption,HORIZONTAL_ALIGNMENT_CENTER,width,headline_size,GOLD)
	draw_string(BODY,Vector2((area.x-width)*.5,lower),info,HORIZONTAL_ALIGNMENT_CENTER,width,tip_size,WHITE)
