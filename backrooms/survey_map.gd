extends Control
const SwitchProfile=preload("res://backrooms/switch_profile.gd")

const BODY=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const HEAD=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const GRID=preload("res://backrooms/survey_grid.gdshader")
const PAPER:=Color("d7e5e9")
const MUTED:=Color("8da5b3")
const CYAN:=Color("86c9ce")
const GOLD:=Color("ffc864")
const UNKNOWN:=Color("202b34")
const OPEN:=Color("51292d")
const WALL:=Color("29323b")
const GREEN:=Color("314d42")
const WATER:=Color("1b404e")
const ROAD:=Color("414a4b")
const MIN_ZOOM:=.42
const MAX_ZOOM:=2.8
const CELL:=44.
const DIRS:=[Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]

# The floor plan uses retained canvas commands. Gestures change its transform,
# never the discovery snapshot or the collision queries used to make it.
class FloorPlan extends Node2D:
	var survey
	func _draw()->void:
		survey._draw_plan(self)

var world
var seen:Dictionary={}
var bounds:Rect2
var unit:=2.
var dimensions:=Vector2i.ZERO
var reverse:=false
var player:=Vector2.ZERO
var heading:=0.
var title:=""
var level_code:=""
var reduced_motion:=false
var _tiles:Dictionary={}
var _cached_count:=-1
var _sheet:FloorPlan
var _touches:Dictionary={}
var _mouse_drag:=false
var _slider_id:=-2
var _goal_pan:=Vector2.ZERO
var _pan:=Vector2.ZERO
var _goal_zoom:=1.
var _zoom:=1.
var _velocity:=Vector2.ZERO
var _last_move:=0
var _opened:=0.
var _controls_scale:float:
	get: return clampf(minf(size.x/1060.,size.y/590.),.76,1.08)
var close_zone:Rect2:
	get:
		var s:=_controls_scale
		return Rect2(size.x-104.*s,20.*s,58.*s,58.*s)
var center_zone:Rect2:
	get:
		var s:=_controls_scale
		# Keep controls above Android’s Home and Recents touch region.
		return Rect2(size.x-114.*s,size.y-144.*s,64.*s,64.*s)

func _ready()->void:
	if SwitchProfile.enabled():
		var controls:=Label.new()
		controls.text="LEFT STICK  PAN    /    L · R  ZOOM    /    R STICK CLICK  RECENTER    /    B  CLOSE"
		controls.mouse_filter=Control.MOUSE_FILTER_IGNORE
		controls.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		controls.add_theme_font_size_override("font_size",19)
		controls.add_theme_color_override("font_shadow_color",Color.BLACK)
		controls.add_theme_constant_override("shadow_offset_y",2)
		add_child(controls)
		controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		controls.offset_left=-470.;controls.offset_right=470.
		controls.offset_top=-46.;controls.offset_bottom=-17.

	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var bg:=ColorRect.new()
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var material_bg:=ShaderMaterial.new()
	material_bg.shader=GRID
	bg.material=material_bg
	bg.z_index=-2
	# Keep the opaque sheet above other UI siblings even with a negative z.
	z_index=5
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet=FloorPlan.new()
	_sheet.survey=self
	_sheet.z_index=-1
	add_child(_sheet)
	resized.connect(_resize_survey)
	visibility_changed.connect(_visibility_changed)
	set_process(false)

func _visibility_changed()->void:
	if visible: return
	cancel_gesture()
	set_process(false)

func _resize_survey()->void:
	if visible and is_instance_valid(_sheet):
		_apply_view()

func configure(next) -> void:
	world=next
	seen={}
	_tiles.clear()
	_cached_count=-1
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
		324:
			title="LEVEL C-324   /   THE ELEVATOR"
			bounds=world.c324.MAP_BOUNDS
			unit=1.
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

func _map_vector(v:Vector2)->Vector2:
	return Vector2(v.y,float(dimensions.x)-v.x) if reverse else v

func _tile_xy(c:Vector2i)->Vector2:
	return Vector2(c.y,dimensions.x-1-c.x) if reverse else Vector2(c)

func _rebuild_plan()->void:
	_tiles.clear()
	for raw in seen:
		var index:=int(raw)
		if index<0 or index>=dimensions.x*dimensions.y: continue
		var c:=Vector2i(index%dimensions.x,floori(float(index)/dimensions.x))
		var p:=_point(c)
		var paint:=GREEN if world.zone==94 else OPEN
		if not world.walkable(p,.31): paint=WALL
		elif world.zone==37 and world.depths.wet(p): paint=WATER
		elif world.zone==94 and absf(p.x-world.field.road_center(p.y))<3.8: paint=ROAD
		var edges:=0
		if paint!=WALL and world.zone!=94:
			for i in DIRS.size():
				if not world.walkable(p+Vector2(DIRS[i])*(unit*.59),.23): edges|=(1<<i)
		_tiles[index]={"xy":_tile_xy(c),"paint":paint,"edges":edges}
	_cached_count=seen.size()
	_sheet.queue_redraw()

func present(discovered:Dictionary,at:Vector2,yaw:float,low_motion:bool=false)->void:
	var different:=not is_same(seen,discovered)
	seen=discovered
	player=at
	heading=yaw
	reduced_motion=low_motion
	level_code=title.get_slice("   /",0)
	if different or _cached_count!=seen.size(): _rebuild_plan()
	cancel_gesture()
	_pan=Vector2.ZERO
	_goal_pan=_pan
	_zoom=1.
	_goal_zoom=_zoom
	_opened=1. if reduced_motion else 0.
	modulate.a=1. if reduced_motion else .16
	_apply_view()
	show()
	set_process(not reduced_motion)

func close_hit(point:Vector2)->bool:
	return close_zone.grow(6.).has_point(_local(point))

func cancel_gesture()->void:
	_touches.clear()
	_mouse_drag=false
	_slider_id=-2
	_velocity=Vector2.ZERO
	_last_move=0

func release()->void:
	world=null
	seen={}
	_tiles.clear()
	_cached_count=-1
	hide()

func _local(point:Vector2)->Vector2:
	return get_global_transform_with_canvas().affine_inverse()*point

func _focus()->Vector2:
	return size*Vector2(.5,.53)

func _player_plane()->Vector2:
	return _map_vector((player-bounds.position)/unit)*CELL

func _apply_view()->void:
	_sheet.position=_focus()+_pan-_player_plane()*_zoom
	_sheet.scale=Vector2.ONE*_zoom
	queue_redraw()

func _refresh_view()->void:
	if reduced_motion:
		_zoom=_goal_zoom
		_pan=_goal_pan
		_apply_view()
	else:
		set_process(true)

func _constrain_pan()->void:
	var extent:=Vector2(dimensions.y,dimensions.x) if reverse else Vector2(dimensions)
	var p:=_player_plane()
	var margin:=size*Vector2(.28,.29)
	_goal_pan=_goal_pan.clamp((p-extent*CELL)*_goal_zoom-margin,p*_goal_zoom+margin)

func _move(delta:Vector2,fling:bool)->void:
	_goal_pan+=delta
	_constrain_pan()
	if fling and not reduced_motion:
		var now:=Time.get_ticks_msec()
		var dt:=clampf(float(now-_last_move)*.001,.008,.072)
		_velocity=_velocity.lerp((delta/dt).limit_length(1550.),.62)
		_last_move=now
	_refresh_view()

func _zoom_at(next:float,at:Vector2)->void:
	var ratio:=clampf(next,MIN_ZOOM,MAX_ZOOM)/_goal_zoom
	_goal_pan=at-_focus()-((at-_focus())-_goal_pan)*ratio
	_goal_zoom*=ratio
	_constrain_pan()
	_refresh_view()

func recenter()->void:
	cancel_gesture()
	_goal_pan=Vector2.ZERO
	_goal_zoom=1.
	_refresh_view()

func _zoom_bar()->Rect2:
	var s:=_controls_scale
	var w:=minf(size.x*.46,370.*s)
	return Rect2((size.x-w)*.5,size.y-140.*s,w,56.*s)

func _rail_bounds()->Vector2:
	var bar:=_zoom_bar()
	return Vector2(bar.position.x+66.*_controls_scale,bar.end.x-66.*_controls_scale)

func _zoom_slider(x:float)->void:
	var rail:=_rail_bounds()
	var u:=clampf(inverse_lerp(rail.x,rail.y,x),0.,1.)
	_zoom_at(exp(lerpf(log(MIN_ZOOM),log(MAX_ZOOM),u)),_focus())

func _control_at(p:Vector2,id:int)->bool:
	if center_zone.has_point(p):
		recenter()
		return true
	var bar:=_zoom_bar()
	if not bar.has_point(p): return false
	var s:=_controls_scale
	if p.x<bar.position.x+54.*s: _zoom_at(_goal_zoom/1.26,_focus())
	elif p.x>bar.end.x-54.*s: _zoom_at(_goal_zoom*1.26,_focus())
	else:
		_slider_id=id
		_zoom_slider(p.x)
	return true

func handle_gesture(event:InputEvent)->void:
	if event is InputEventKey:
		if not event.pressed or event.echo: return
		match event.physical_keycode:
			KEY_EQUAL,KEY_KP_ADD: _zoom_at(_goal_zoom*1.26,_focus())
			KEY_MINUS,KEY_KP_SUBTRACT: _zoom_at(_goal_zoom/1.26,_focus())
			KEY_HOME: recenter()
		return
	if event is InputEventScreenTouch:
		var id:int=event.index
		var p:=_local(event.position)
		if event.pressed and not event.canceled:
			_velocity=Vector2.ZERO
			if _slider_id!=-2 or (_touches.is_empty() and _control_at(p,id)): return
			if _touches.size()<2:
				_touches[id]=p
				_last_move=Time.get_ticks_msec()
		else:
			if id==_slider_id: _slider_id=-2
			var have:=_touches.erase(id)
			if have and (event.canceled or not _touches.is_empty() or Time.get_ticks_msec()-_last_move>95):
				_velocity=Vector2.ZERO
		return
	if event is InputEventScreenDrag:
		var id:int=event.index
		var p:=_local(event.position)
		if id==_slider_id:
			_zoom_slider(p.x)
			return
		if not _touches.has(id): return
		var old:Vector2=_touches[id]
		_touches[id]=p
		if _touches.size()==2:
			var keys:=_touches.keys()
			var other:Vector2=_touches[keys[1] if keys[0]==id else keys[0]]
			var prev_mid:=(old+other)*.5
			var mid:=(p+other)*.5
			_zoom_at(_goal_zoom*p.distance_to(other)/maxf(12.,old.distance_to(other)),prev_mid)
			_move(mid-prev_mid,false)
		else: _move(p-old,true)
		return
	if event is InputEventMouseButton:
		if event.device==InputEvent.DEVICE_ID_EMULATION: return
		var p:=_local(event.position)
		if event.pressed:
			_velocity=Vector2.ZERO
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP: _zoom_at(_goal_zoom*1.16,p)
				MOUSE_BUTTON_WHEEL_DOWN: _zoom_at(_goal_zoom/1.16,p)
				MOUSE_BUTTON_LEFT:
					_mouse_drag=not _control_at(p,-1)
					_last_move=Time.get_ticks_msec()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			_mouse_drag=false
			if _slider_id==-1: _slider_id=-2
			if Time.get_ticks_msec()-_last_move>95: _velocity=Vector2.ZERO
	elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if _slider_id==-1: _zoom_slider(_local(event.position).x)
		elif _mouse_drag: _move(_local(event.position)-_local(event.position-event.relative),true)

func _process(dt:float)->void:
	if not visible: return
	if _touches.is_empty() and not _mouse_drag and _slider_id==-2 and _velocity.length_squared()>12.:
		var drag:=exp(-13.*dt)
		_goal_pan+=_velocity*((1.-drag)/13.)
		_velocity*=drag
		_constrain_pan()
	else:
		if _touches.is_empty() and not _mouse_drag: _velocity=Vector2.ZERO
	var weight:=1.-exp(-22.*dt)
	_pan=_pan.lerp(_goal_pan,weight)
	_zoom=lerpf(_zoom,_goal_zoom,weight)
	_opened=minf(1.,_opened+dt*7.7)
	modulate.a=lerpf(.16,1.,smoothstep(0.,1.,_opened))
	if _pan.distance_squared_to(_goal_pan)<.04 and absf(_zoom-_goal_zoom)<.0008 and _velocity==Vector2.ZERO and _opened>=1.:
		_pan=_goal_pan
		_zoom=_goal_zoom
		set_process(false)
	_apply_view()

func _known(c:Vector2i)->bool:
	return _valid(c) and _tiles.has(c.x+c.y*dimensions.x)

func _draw_plan(ink:Node2D)->void:
	if not is_instance_valid(world): return
	var span:=Vector2(dimensions.y,dimensions.x) if reverse else Vector2(dimensions)
	var area:=Rect2(Vector2.ZERO,span*CELL)
	ink.draw_rect(area,Color(.23,.27,.30,.30))
	for x in range(0,int(span.x)+1,3):
		ink.draw_line(Vector2(x*CELL,0.),Vector2(x*CELL,area.size.y),Color(.37,.45,.50,.19),1.)
	for y in range(0,int(span.y)+1,3):
		ink.draw_line(Vector2(0.,y*CELL),Vector2(area.size.x,y*CELL),Color(.37,.45,.50,.19),1.)
	for key in _tiles:
		var entry:Dictionary=_tiles[key]
		var xy:Vector2=entry.xy
		var paint:Color=entry.paint
		var tile:=Rect2(xy*CELL,Vector2.ONE*CELL)
		ink.draw_rect(tile,paint)
		if paint==WALL:
			ink.draw_rect(tile.grow(-5.),Color("3b454d"))
		else:
			ink.draw_rect(tile.grow(-.6),Color(1.,.90,.82,.022))
	# Second pass: uninterrupted aqua boundary, restricted to visited cells.
	for key in _tiles:
		var entry:Dictionary=_tiles[key]
		if entry.paint==WALL: continue
		var c:=Vector2i(int(key)%dimensions.x,floori(float(key)/dimensions.x))
		var middle:Vector2=(entry.xy+Vector2(.5,.5))*CELL
		for i in DIRS.size():
			var d:Vector2i=DIRS[i]
			var other:=c+d
			var n:=other.x+other.y*dimensions.x
			var explored_neighbor:=_known(other)
			var solid:=(int(entry.edges)&(1<<i))!=0
			solid=solid or (explored_neighbor and _tiles[n].paint==WALL)
			if not solid and explored_neighbor: continue
			var dir:=Vector2(d.y,-d.x) if reverse else Vector2(d)
			var along:=Vector2(-dir.y,dir.x)*CELL*.5
			var edge:=middle+dir*CELL*.5
			if solid:
				ink.draw_line(edge-along,edge+along,Color(.31,.77,.79,.15),8.,true)
				ink.draw_line(edge-along,edge+along,Color("79bbbd"),2.8,true)
			else:
				ink.draw_line(edge-along,edge+along,Color("55666b"),1.1,true)
	# Points of interest never appear through fog.
	for item in world.items:
		if item.kind not in ["exit","task","report","tape","breaker","switch","c324_record","c324_console"]: continue
		var at:Vector2=item.at
		if not _known(_tile(at)): continue
		var pt:=_map_vector((at-bounds.position)/unit)*CELL
		ink.draw_circle(pt,10.,Color("19363f"),true,-1.,true)
		if item.kind=="exit":
			ink.draw_polyline(PackedVector2Array([pt+Vector2(-5,5),pt+Vector2(-5,-5),pt+Vector2(3,-5),pt+Vector2(3,5)]),PAPER,1.5,true)
			ink.draw_line(pt+Vector2(-1,1),pt+Vector2(7,1),PAPER,1.5,true)
			ink.draw_line(pt+Vector2(5,-1),pt+Vector2(7,1),PAPER,1.5,true)
		else:
			ink.draw_rect(Rect2(pt-Vector2(5,3),Vector2(10,6)),PAPER,false,1.5)

func _line(a:Vector2,b:Vector2,color:Color=CYAN,width:float=2.)->void:
	draw_line(a,b,color,width*_controls_scale,true)

func _centered_word(message:String,p:Vector2,pixels:int,color:Color)->void:
	var w:=BODY.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	draw_string(BODY,p-Vector2(w*.5,0),message,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)

func _round_button(p:Vector2,r:float)->void:
	draw_circle(p,r+5.*_controls_scale,Color(.23,.71,.76,.10),true,-1.,true)
	draw_circle(p,r,Color("183541"),true,-1.,true)
	draw_circle(p,r,Color("446c78"),false,1.2,true)

func _draw()->void:
	if not is_instance_valid(world) or size.x<10. or size.y<10.: return
	var s:=_controls_scale
	var loc:=_focus()+_pan
	var aim:=Vector2(-sin(heading),-cos(heading))
	if reverse: aim=Vector2(aim.y,-aim.x)
	var side:=Vector2(-aim.y,aim.x)
	# Player marker is the same readable size at every zoom.
	if Rect2(Vector2.ZERO,size).has_point(loc):
		draw_circle(loc,24.*s,Color(.98,.67,.24,.14),true,-1.,true)
		draw_circle(loc,15.*s,Color("292620"),true,-1.,true)
		draw_circle(loc,14.*s,GOLD,false,2.1,true)
		draw_colored_polygon(PackedVector2Array([loc+aim*26.*s,loc+aim*15.*s+side*6.*s,loc+aim*15.*s-side*6.*s]),GOLD)
		_centered_word("1",loc+Vector2(0.,5.4*s),int(17.*s),GOLD)
	var left:=34.*s
	draw_rect(Rect2(18.*s,18.*s,354.*s,102.*s),Color(.038,.076,.108,.91))
	draw_rect(Rect2(18.*s,18.*s,3.*s,102.*s),CYAN)
	draw_string(BODY,Vector2(left,48.*s),"FIELD ARCHIVE   /   LIVE SURVEY",HORIZONTAL_ALIGNMENT_LEFT,-1,int(19.*s),CYAN)
	draw_string(HEAD,Vector2(left,91.*s),title,HORIZONTAL_ALIGNMENT_LEFT,-1,int(32.*s),PAPER)
	var anchor:=Vector2(left+10.*s,size.y*.63)
	draw_rect(Rect2(anchor-Vector2(16.,21.)*s,Vector2(121.,42.)*s),Color(.045,.078,.115,.9))
	draw_circle(anchor,12.*s,Color("b27634"),true,-1.,true)
	_centered_word("1",anchor+Vector2(0.,5.*s),int(17.*s),PAPER)
	draw_string(BODY,anchor+Vector2(22.,6.)*s,"YOU",HORIZONTAL_ALIGNMENT_LEFT,-1,int(20.*s),GOLD)
	var corner:=close_zone.get_center()
	_round_button(corner,23.*s)
	_line(corner-Vector2(8.,8.)*s,corner+Vector2(8.,8.)*s,PAPER,2.7)
	_line(corner+Vector2(-8.,8.)*s,corner+Vector2(8.,-8.)*s,PAPER,2.7)
	var tab:=Vector2(size.x-52.*s,size.y*.57)
	draw_rect(Rect2(tab-Vector2(171.,27.)*s,Vector2(201.,54.)*s),Color(.071,.207,.262,.92))
	draw_string(BODY,tab-Vector2(157.,-6.)*s,level_code,HORIZONTAL_ALIGNMENT_LEFT,-1,int(22.*s),PAPER)
	var diamond:=PackedVector2Array([tab+Vector2(-24.,0.)*s,tab+Vector2(0.,-16.)*s,tab+Vector2(24.,0.)*s,tab+Vector2(0.,16.)*s])
	draw_colored_polygon(diamond,Color("234952"))
	diamond.append(diamond[0])
	draw_polyline(diamond,CYAN,2.*s,true)
	draw_circle(tab,4.*s,GOLD,true,-1.,true)
	var home:=center_zone.get_center()
	_round_button(home,24.*s)
	draw_circle(home,10.*s,PAPER,false,2.*s,true)
	for d in DIRS:
		_line(home+Vector2(d)*9.*s,home+Vector2(d)*15.*s,PAPER)
	var zbar:=_zoom_bar()
	var rail:=_rail_bounds()
	var cy:=zbar.get_center().y
	draw_rect(zbar,Color(.036,.073,.102,.94))
	_line(Vector2(rail.x,cy),Vector2(rail.y,cy),Color("2c4a58"),6.5)
	var u:=inverse_lerp(log(MIN_ZOOM),log(MAX_ZOOM),log(_zoom))
	var thumb:=Vector2(lerpf(rail.x,rail.y,u),cy)
	_line(Vector2(rail.x,cy),thumb,CYAN,4.5)
	draw_circle(thumb,9.*s,CYAN,true,-1.,true)
	for pair in [Vector2(zbar.position.x+29.*s,-1),Vector2(zbar.end.x-29.*s,1)]:
		var pos:=Vector2(pair.x,cy)
		_round_button(pos,17.*s)
		_line(pos-Vector2(6.*s,0.),pos+Vector2(6.*s,0.),PAPER)
		if pair.y>0.: _line(pos-Vector2(0.,6.*s),pos+Vector2(0.,6.*s),PAPER)
	draw_rect(Rect2(left,size.y-44.*s,12.*s,12.*s),UNKNOWN)
	draw_string(BODY,Vector2(left+20.*s,size.y-32.*s),"UNEXPLORED",HORIZONTAL_ALIGNMENT_LEFT,-1,int(16.*s),MUTED)

func controller_pan(direction:Vector2,dt:float)->void:
	if direction.is_zero_approx(): return
	_velocity=Vector2.ZERO
	_move(-direction * 570.0 * dt,false)

func controller_zoom(direction:int)->void:
	_zoom_at(_goal_zoom * pow(1.20,float(direction)),_focus())
