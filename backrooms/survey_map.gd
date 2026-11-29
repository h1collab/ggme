extends Control

const BODY=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const HEAD=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const UNKNOWN:=Color("555a5b")
const OPEN:=Color("c8c4aa")
const WALL:=Color("343936")
const GREEN:=Color("ccc59f")
const WATER:=Color("8ca5a0")
const ROAD:=Color("aab3a0")
const PAPER:=Color("ede9d5")
const GOLD:=Color("e3bd75")

var world
var seen:Dictionary={}
var bounds:Rect2
var unit:=2.
var dimensions:=Vector2i.ZERO
var reverse:=false
var player:=Vector2.ZERO
var heading:=0.
var title:=""
var close_zone:Rect2:
	get:
		var card:=_card()
		return Rect2(card.end.x-163.,card.position.y+25.,128.,48.)

func configure(next) -> void:
	world=next
	unit=2.
	reverse=world.zone==1
	match int(world.zone):
		1:
			title="LEVEL !   /   WARD"
			bounds=Rect2(-3.,-6.,6.,134.)
			unit=1.
		94:
			title="LEVEL 94   /   MOTION"
			bounds=Rect2(-46.,-100.,92.,112.)
			unit=4.
		188:
			title="LEVEL 188   /   NIGHT OBSERVATION"
			bounds=Rect2(-7.,-18.,14.,32.)
		_:
			title={0:"LEVEL 0   /   THE YELLOW ROOMS",2:"LEVEL 1   /   THE SERVICE GARAGE",37:"LEVEL 37   /   SUBLIMITY"}.get(world.zone,"SERVICE LEVEL")
			bounds=Rect2(-3.,-3.,6.*world.map[0].length(),6.*world.map.size()) if not world.map.is_empty() else Rect2(-4.,-18.,8.,26.)
	dimensions=Vector2i(ceil(bounds.size.x/unit),ceil(bounds.size.y/unit))

func _tile(p:Vector2)->Vector2i:
	return Vector2i(((p-bounds.position)/unit).floor())

func _point(c:Vector2i)->Vector2:
	return bounds.position+(Vector2(c)+Vector2(.5,.5))*unit

func _valid(c:Vector2i)->bool:
	return c.x>=0 and c.x<dimensions.x and c.y>=0 and c.y<dimensions.y

func reveal(at:Vector2,discovered:Dictionary)->bool:
	if not is_instance_valid(world): return false
	var origin:=_tile(at)
	if not _valid(origin): return false
	var changed:=false
	var radius:=7.8 if int(world.zone)==94 else (3.6 if reverse else 4.7)
	var tiles:=ceili(radius/unit)
	for y in range(-tiles,tiles+1):
		for x in range(-tiles,tiles+1):
			var c:=origin+Vector2i(x,y)
			if not _valid(c): continue
			var index:=c.x+c.y*dimensions.x
			if discovered.has(index): continue
			var target:=_point(c)
			if c==origin or (target.distance_squared_to(at)<=radius*radius and world.clear_line(at,target)):
				discovered[index]=true
				changed=true
	return changed

func present(discovered:Dictionary,at:Vector2,yaw:float)->void:
	seen=discovered
	player=at
	heading=yaw
	show()
	queue_redraw()

func close_hit(point:Vector2)->bool:
	return close_zone.grow(10.).has_point(get_global_transform_with_canvas().affine_inverse()*point)

func release() -> void:
	world=null
	hide()

func _map_vector(v:Vector2)->Vector2:
	return Vector2(v.y,float(dimensions.x)-v.x) if reverse else v

func _layout(a:Rect2)->Rect2:
	var grid:=Vector2(dimensions.y,dimensions.x) if reverse else Vector2(dimensions)
	var cell:=minf(a.size.x/grid.x,a.size.y/grid.y)
	var extent:=grid*cell
	return Rect2(a.get_center()-extent*.5,extent)

func _card()->Rect2:
	var extent:=Vector2(minf(size.x-64.,1120.),minf(size.y-62.,666.))
	return Rect2((size-extent)*.5,extent)

func _draw()->void:
	if not is_instance_valid(world) or size.x<10. or size.y<10.: return
	var card:=_card()
	var card_width:=card.size.x
	var card_height:=card.size.y
	draw_rect(Rect2(Vector2.ZERO,size),Color(.039,.047,.042,.91))
	draw_rect(card,Color("171e1b"))
	draw_rect(card,Color("77715d"),false,1.)
	var header_height:=92.
	var left:=card.position.x+31.
	var top:=card.position.y
	draw_string(BODY,Vector2(left,top+28.),"FIELD ARCHIVE   /   SURVEY",HORIZONTAL_ALIGNMENT_LEFT,-1,19,GOLD)
	draw_string(HEAD,Vector2(left,top+66.),title,HORIZONTAL_ALIGNMENT_LEFT,-1,38,PAPER)
	draw_line(Vector2(left,top+header_height-11.),Vector2(card.end.x-30.,top+header_height-11.),Color("5c6153"))
	draw_rect(close_zone,Color("26302a"))
	draw_rect(close_zone,Color("978467"),false,1.)
	draw_string(BODY,close_zone.position+Vector2(13.,31.),"ESC   CLOSE",HORIZONTAL_ALIGNMENT_LEFT,-1,20,PAPER)
	var layout:=_layout(Rect2(left+14.,top+header_height+10.,card_width-90.,card_height-header_height-76.))
	var cell:=layout.size.x/float(dimensions.y if reverse else dimensions.x)
	draw_rect(layout.grow(3.),Color("849083"),false,1.)
	draw_rect(layout,UNKNOWN)
	for z in dimensions.y:
		for x in dimensions.x:
			var c:=Vector2i(x,z)
			var xy:=Vector2(c.y,dimensions.x-1-c.x) if reverse else Vector2(c)
			var tile:=Rect2(layout.position+xy*cell,Vector2.ONE*cell)
			var discovered:=seen.has(c.x+c.y*dimensions.x)
			var paint:=UNKNOWN
			if discovered:
				var p:=_point(c)
				paint=GREEN if world.zone==94 else OPEN
				if not world.walkable(p,.31): paint=WALL
				elif world.zone==37 and world.depths.wet(p): paint=WATER
				elif world.zone==94 and absf(p.x-world.field.road_center(p.y))<3.8: paint=ROAD
			draw_rect(tile,paint)
			if cell>4.: draw_rect(tile,Color(.14,.17,.16,.34),false,0.85)
			if cell>4. and discovered and paint!=WALL and world.zone!=94:
				for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
					if world.walkable(_point(c)+Vector2(dir)*(unit*.59),.23): continue
					var display_dir:=Vector2(dir.y,-dir.x) if reverse else Vector2(dir)
					var across:=Vector2(-display_dir.y,display_dir.x)*cell*.49
					var edge:=tile.get_center()+display_dir*cell*.47
					draw_line(edge-across,edge+across,Color("222823"),1.6)
	var loc:=layout.position+_map_vector((player-bounds.position)/unit)*cell
	var aim:=Vector2(-sin(heading),-cos(heading))
	if reverse: aim=Vector2(aim.y,-aim.x)
	var side:=Vector2(-aim.y,aim.x)
	draw_circle(loc,12.,Color("2f352f"))
	draw_circle(loc,9.,Color("f1d099"))
	draw_colored_polygon(PackedVector2Array([loc+aim*15.,loc-aim*4.+side*5.5,loc-aim*4.-side*5.5]),Color("f1d099"))
	var base:=card.end.y-27.
	draw_rect(Rect2(left,base-14.,17.,15.),OPEN)
	draw_string(BODY,Vector2(left+26.,base),"EXPLORED",HORIZONTAL_ALIGNMENT_LEFT,-1,18,PAPER)
	draw_rect(Rect2(left+152.,base-14.,17.,15.),UNKNOWN)
	draw_string(BODY,Vector2(left+178.,base),"UNEXPLORED",HORIZONTAL_ALIGNMENT_LEFT,-1,18,PAPER)
	draw_circle(Vector2(left+331.,base-6.),7.,GOLD)
	draw_string(BODY,Vector2(left+347.,base),"YOU",HORIZONTAL_ALIGNMENT_LEFT,-1,18,PAPER)
	var corner:=layout.position+Vector2(layout.size.x+8.,13.)
	draw_string(BODY,corner,"N" if not reverse else "W",HORIZONTAL_ALIGNMENT_LEFT,-1,15,GOLD)
