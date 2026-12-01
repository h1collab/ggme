extends Node3D
## An original campaign interpretation of the oversized car in Uluolos's
## Level C-324 (CC BY-SA 3.0): https://backrooms-wiki-cn.wikidot.com/level-c-324
## No prose or art from the wiki is incorporated into this scene.

const BODY=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const HEAD=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const SPAWN:=Vector2(0.,1.25)
const SPAWN_YAW:=0.
const MAP_BOUNDS:=Rect2(-5.,-13.,10.,21.2)
const SILL:=-1.85
const WALK_OUT:=-2.85
const PORTAL_HALF:=1.28
const PITCH:=.043
const PANEL_X:=-2.76
const PANEL_Y:=1.53
const PANEL_Z:=-1.705
const ROWS:=25
const COLS:=40
const PLASTER:="res://backrooms/field94_art/hall_plaster.jpg"
const TERRAZZO:="res://backrooms/field94_art/hall_terrazzo.jpg"
const DIGITS:=[0x3f,0x06,0x5b,0x4f,0x66,0x6d,0x7d,0x07,0x7f,0x6f]
const BUTTON_GAP:=.004
const INK:=Color("2d3539")

var items: Array[Dictionary]=[
	{"at":Vector2(-3.25,-1.08),"kind":"c324_record","i":5},
	{"at":Vector2(3.12,-1.08),"kind":"c324_record","i":6},
	{"at":Vector2(-1.72,6.83),"kind":"c324_record","i":7},
	{"at":Vector2(1.72,-1.11),"kind":"c324_console","i":0}
]
var floor_number:=1
var door_fraction:=0.
var ride_intensity:=0.
var _ready_scene:=false
var _moving_panels:Array[Node3D]=[]
var _floor_readouts:Array[Label3D]=[]
var _status:Label3D
var _lamp:OmniLight3D
var _light_tiles:StandardMaterial3D
var _button_1000:StandardMaterial3D
var _rear_log:Node3D
var _m:Dictionary={}
var _batches:Dictionary={}
var _colliders:Array[Rect2]=[]
var _records:Dictionary={}
var _disabled_records:=0
var _lobby_light:OmniLight3D

func _ready()->void:
	_environment()
	_materials()
	_build_car()
	_build_door()
	_build_panel()
	_build_dispatch()
	_build_walkout()
	_flush()
	_ready_scene=true
	set_floor(floor_number)
	set_door(door_fraction)
	set_ride_intensity(ride_intensity)
	for i in [5,6,7]:
		if (_disabled_records & (1<<i))!=0: set_record_collected(i)

func walkable(p:Vector2,r:float=.27)->bool:
	if p.y<MAP_BOUNDS.position.y+r or p.y>MAP_BOUNDS.end.y-r: return false
	var wall_x:=5. if p.y>=SILL else 2.24
	if absf(p.x)>wall_x-r: return false
	if absf(p.y-SILL)<.28+r:
		if absf(p.x)>PORTAL_HALF-r: return false
		if absf(p.x)>PORTAL_HALF*door_fraction-r: return false
	for spec in _colliders:
		if spec.grow(r).has_point(p): return false
	return true

func slide(p:Vector2,d:Vector2,r:float=.27)->Vector2:
	# Bounded substeps avoid tunneling across the door on a delayed frame.
	var steps:=maxi(1,ceili(d.length()/.16))
	var step:=d/float(steps)
	for j in steps:
		var nx:=Vector2(p.x+step.x,p.y)
		if walkable(nx,r): p.x=nx.x
		var nz:=Vector2(p.x,p.y+step.y)
		if walkable(nz,r): p.y=nz.y
	return p

func clear_line(a:Vector2,b:Vector2)->bool:
	var count:=maxi(1,ceili(a.distance_to(b)/.29))
	for i in range(1,count+1):
		if not walkable(a.lerp(b,float(i)/float(count)),.04): return false
	return true

func crossed_threshold(p:Vector2)->bool:
	return floor_number==1000 and door_fraction>=.95 and p.y<WALK_OUT and walkable(p)

func set_floor(floor_no:int)->void:
	var next:=clampi(floor_no,1,1000)
	if next==floor_number and _ready_scene and not _floor_readouts.is_empty() and not _floor_readouts[0].text.is_empty(): return
	floor_number=next
	if not _ready_scene: return
	for screen in _floor_readouts: screen.text="%04d"%floor_number
	_status.text="TERMINAL LANDING" if floor_number==1000 else "SERVICE SHAFT   /   C-324"
	_button_1000.emission_energy_multiplier=1.08 if floor_number==1000 else .13

func set_door(openness:float)->void:
	door_fraction=clampf(openness,0.,1.)
	if not _ready_scene: return
	for i in _moving_panels.size():
		var side:=float(i*2-1)
		_moving_panels[i].position.x=side*(PORTAL_HALF*.50+door_fraction*(PORTAL_HALF+.028))
	_lobby_light.light_energy=lerpf(.18,1.58,door_fraction)

func set_ride_intensity(amount:float)->void:
	ride_intensity=clampf(amount,0.,1.)
	if not _ready_scene: return
	# Mild brightness drift only; no pulse or flashing.
	_lamp.light_energy=1.38-.36*ride_intensity
	_light_tiles.emission_energy_multiplier=1.22-.26*ride_intensity

func set_record_collected(id:int)->void:
	_disabled_records|=(1<<id)
	if _records.has(id):
		var object:Node3D=_records[id]
		object.hide()

func _environment()->void:
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("302f34")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("d9e3eb")
	e.ambient_light_energy=.42
	var n:=WorldEnvironment.new()
	n.environment=e
	add_child(n)

func _materials()->void:
	var brush:=_brushed_texture()
	_m["steel"]=_finish("8e9599",.50,.34,brush,Vector3(.51,.57,.53))
	_m["steel_dark"]=_finish("58666b",.45,.42,brush,Vector3(.42,.54,.42))
	_m["track"]=_finish("454c4e",.36,.42,brush,Vector3(1.2,.95,1.1))
	_m["edge"]=_finish("a0aaad",.42,.27,brush,Vector3(.94,.94,.94))
	_m["trim"]=_finish("262d33",.63,.18)
	_m["seam"]=_finish("151e25",.80)
	_m["tile"]=_finish("939088",.82,.0,_image(TERRAZZO),Vector3(.65,.65,.65))
	_m["car_ceiling"]=_finish("696d69",.68,.22)
	_m["reflector"]=_finish("b1b5b0",.39,.24)
	_m["light"]=_emit("e0eddf",1.10)
	_m["light"].emission_texture=_diffuser_mask()
	_light_tiles=_m["light"]
	_m["logo"]=_finish("262722",.82)
	_m["yellow"]=_finish("a99264",.78)
	_m["coral"]=_finish("883e31",.80)
	_m["key"]=_finish("8c938f",.59,.12)
	_m["key_live"]=_emit("ffbc61",.69)
	_m["key_terminal"]=_emit("a2d8d1",.13)
	_button_1000=_m["key_terminal"]
	_m["lcd"]=_finish("101f20",.44)
	_m["paper"]=_finish("b3a480",.88)
	_m["paper_bright"]=_finish("dad4be",.77)
	_m["wall"]=_finish("9e9689",.92,.0,_image(PLASTER),Vector3(.39,.39,.39))
	_m["wall_lower"]=_finish("5b5e5e",.81,.0,_image(PLASTER),Vector3(.53,.53,.53))
	_m["outer_floor"]=_finish("918e86",.91,.0,_image(TERRAZZO),Vector3(.60,.60,.60))
	_m["dawn"]=_make_dawn()
	_m["sun_edge"]=_emit("e0c3a0",.53)
	_m["skyline"]=_finish("565860",.9)
	_m["exit_green"]=_emit("8cbaa4",.64)
	_m["warm"]=_emit("e7cbaa",.85)

func _build_car()->void:
	var middle:=(MAP_BOUNDS.end.y+SILL)*.5
	var length:=MAP_BOUNDS.end.y-SILL
	_box(Vector3(0,-.088,middle),Vector3(10.08,.16,length),"tile")
	_box(Vector3(0,3.027,middle),Vector3(10.08,.11,length),"car_ceiling")
	_box(Vector3(0,1.5,MAP_BOUNDS.end.y+.045),Vector3(10.1,3.03,.14),"steel")
	for side:float in [-1.,1.]:
		_box(Vector3(side*5.045,1.54,middle),Vector3(.14,3.1,length),"steel")
		_box(Vector3(side*4.953,.41,middle),Vector3(.052,.78,length-.06),"steel_dark")
		_box(Vector3(side*4.900,.89,middle),Vector3(.065,.057,length-.26),"edge")
		_box(Vector3(side*4.826,1.035,middle),Vector3(.085,.066,length-.73),"track")
		for n in 5:
			var at:=SILL+.39+n*2.08
			_box(Vector3(side*4.843,1.035,at),Vector3(.20,.15,.063),"steel_dark")
			_box(Vector3(side*4.981,1.82,at-.40),Vector3(.012,2.13,.013),"seam")
			_box(Vector3(side*4.981,2.86,at+.39),Vector3(.027,.043,.15),"trim")
		_box(Vector3(side*4.964,2.78,middle),Vector3(.05,.022,length-.3),"trim")
	# Replace the perfectly blank kick plates with countersunk fastener rows and a recessed lower gasket.
	for side:float in [-1.,1.]:
		_box(Vector3(side*4.927,.054,middle),Vector3(.035,.045,length-.09),"seam")
		for z in [-.84,1.18,3.20,5.22,7.24]:
			for y in [.23,.70]:
				_box(Vector3(side*4.919,y,z),Vector3(.013,.026,.026),"edge")
				_box(Vector3(side*4.911,y,z),Vector3(.008,.003,.017),"track")
	for strip in 8:
		_box(Vector3(-3.75+strip*1.07,2.973,middle),Vector3(.016,.023,length),"trim")
	for row in 4:
		for col in 4:
			var x:=-3.43+col*2.28
			var z:=-.72+row*2.18
			_box(Vector3(x,2.963,z),Vector3(.98,.068,.95),"trim")
			_box(Vector3(x,2.914,z),Vector3(.82,.028,.79),"reflector")
			_box(Vector3(x,2.894,z),Vector3(.743,.011,.722),"light")
	for s in 6:
		_box(Vector3(-3.75+s*1.44,.001,middle),Vector3(.006,.009,length-.03),"track")
	for s in 6:
		_box(Vector3(0,.001,-1.20+s*1.52),Vector3(9.95,.009,.006),"track")
	_lamp=_omni(Vector3(0,2.65,.42),"e1eee5",1.35,8.7)
	_omni(Vector3(.5,2.73,6.25),"b1c9d0",1.26,6.2)
	# Vent baffles, stamped rating plate and marks at the rear.
	_box(Vector3(2.69,2.36,8.14),Vector3(2.16,.52,.06),"trim")
	for l in 7:
		_box(Vector3(2.69,2.17 + l*.062,8.088),Vector3(2.04,.024,.021),"edge")
	var r:=_sign(self,Vector3(2.90,1.46,8.115),"FREIGHT CAR  /  C-324",.0022,Color("d1b993"),HEAD)
	r.rotation.y=PI
	var c:=_sign(self,Vector3(2.90,1.28,8.113),"MAXIMUM OCCUPANCY  ·  01",.00128,Color("9ba6a4"))
	c.rotation.y=PI
	_inscription(Vector3(-4.966,1.63,3.22),PI*.5,0)
	_inscription(Vector3(.92,1.82,8.124),PI,1)

func _build_door()->void:
	# Frame covers the whole facade but has a real opening and floor seam.
	for side:float in [-1.,1.]:
		var inner_pos:=side*(PORTAL_HALF+5.)*.5
		_box(Vector3(inner_pos,1.52,SILL-.08),Vector3(5.-PORTAL_HALF,3.06,.27),"steel")
		_box(Vector3(side*(PORTAL_HALF+.047),1.25,SILL+.025),Vector3(.101,2.5,.25),"track")
		_box(Vector3(side*(PORTAL_HALF+.127),1.24,SILL+.133),Vector3(.072,2.48,.085),"edge")
		_box(Vector3(side*(PORTAL_HALF+.213),1.1,SILL+.153),Vector3(.039,2.01,.021),"yellow")
	_box(Vector3(0,2.732,SILL-.07),Vector3(2.61,.62,.27),"steel_dark")
	_box(Vector3(0,2.444,SILL+.065),Vector3(2.62,.092,.23),"track")
	_box(Vector3(0,2.526,SILL+.111),Vector3(2.76,.062,.105),"edge")
	_box(Vector3(0,.002,SILL+.107),Vector3(2.63,.018,.37),"edge")
	for i in 6: _box(Vector3(0,.012,SILL-.04+i*.054),Vector3(2.58,.006,.009),"seam")
	for i in 2:
		var panel:=Node3D.new()
		panel.position=Vector3(float(i*2-1)*PORTAL_HALF*.5,0,SILL-.033)
		add_child(panel);_moving_panels.append(panel)
		_part(panel,Vector3(0,1.239,0),Vector3(PORTAL_HALF,2.46,.092),"steel_dark")
		_part(panel,Vector3(0,1.17,.052),Vector3(PORTAL_HALF-.075,2.265,.028),"steel")
		for w in [-.54,.54]:
			_part(panel,Vector3(w,1.221,.067),Vector3(.014,2.379,.017),"edge")
		_part(panel,Vector3(0,1.0,.068),Vector3(PORTAL_HALF-.087,.024,.014),"track")
		for chip in 7:
			var shift:=sin(float(chip)*5.17+float(i))* .39
			_part(panel,Vector3(shift,.18+chip*.085,.070),Vector3(.06+float(chip%3)*.035,.004,.006),"steel_dark")
	_box(Vector3(0,2.722,SILL+.133),Vector3(.91,.303,.045),"trim")
	_box(Vector3(0,2.721,SILL+.164),Vector3(.83,.237,.026),"lcd")
	var count:=_sign(self,Vector3(0,2.754,SILL+.185),"",.00398,Color("ffd582"),HEAD)
	_floor_readouts.append(count)
	_status=_sign(self,Vector3(0,2.635,SILL+.184),"",.00110,Color("d5bd85"))

func _build_panel()->void:
	var panel_size:=Vector2(float(COLS),float(ROWS))*PITCH
	_box(Vector3(PANEL_X,PANEL_Y,PANEL_Z-.033),Vector3(panel_size.x+.14,panel_size.y+.14,.105),"trim")
	_box(Vector3(PANEL_X,PANEL_Y,PANEL_Z-.011),Vector3(panel_size.x+.07,panel_size.y+.07,.076),"steel_dark")
	_box(Vector3(PANEL_X,PANEL_Y,PANEL_Z+.004),Vector3(panel_size.x+.03,panel_size.y+.03,.062),"seam")
	_box(Vector3(PANEL_X,2.324,PANEL_Z),Vector3(1.75,.356,.105),"trim")
	_box(Vector3(PANEL_X,2.337,PANEL_Z+.052),Vector3(1.64,.261,.022),"lcd")
	var left:=_sign(self,Vector3(PANEL_X-.46,2.361,PANEL_Z+.067),"FREIGHT",.00221,Color("84a997"),HEAD)
	left.outline_size=0
	_sign(self,Vector3(PANEL_X-.46,2.267,PANEL_Z+.067),"LANDING INDEX",.00089,Color("abc6b0"))
	_floor_readouts.append(_sign(self,Vector3(PANEL_X+.42,2.338,PANEL_Z+.067),"",.00436,Color("a7dac1"),HEAD))
	_sign(self,Vector3(PANEL_X,.909,PANEL_Z+.048),"1–1000  /  SERVICE SELECTOR",.00123,Color("c5cecb"))
	var stamps:=Image.create(COLS*23,ROWS*15,false,Image.FORMAT_RGBA8)
	stamps.fill(Color(0,0,0,0))
	for row in ROWS:
		for col in COLS:
			var index:=row*COLS+col+1
			var x:=PANEL_X-panel_size.x*.5+(float(col)+.5)*PITCH
			var y:=PANEL_Y+panel_size.y*.5-(float(row)+.5)*PITCH
			var kind:="key_live" if index==1 else ("key_terminal" if index==1000 else "key")
			_box(Vector3(x,y,PANEL_Z+.049),Vector3(PITCH-BUTTON_GAP,PITCH-BUTTON_GAP,.031),kind)
			_stamp(stamps,index,Vector2i(col*23+11,row*15+7))
	var label_surface:=StandardMaterial3D.new()
	label_surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	label_surface.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	label_surface.alpha_scissor_threshold=.4
	label_surface.albedo_texture=ImageTexture.create_from_image(stamps)
	label_surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var plane:=QuadMesh.new()
	plane.size=panel_size;plane.material=label_surface
	var plate:=MeshInstance3D.new()
	plate.name="NumberedSelectorLegend"
	plate.mesh=plane;plate.position=Vector3(PANEL_X,PANEL_Y,PANEL_Z+.067)
	plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)
	# Exposed relay bay below the selector.
	_box(Vector3(-3.21,.474,SILL+.11),Vector3(.86,.64,.19),"trim")
	_box(Vector3(-3.20,.46,SILL+.218),Vector3(.72,.52,.046),"steel_dark")
	for wire in 8:
		_box(Vector3(-3.44+wire*.064,.469,SILL+.248),Vector3(.015,.39,.029),"yellow" if wire%3==1 else ("coral" if wire%3==0 else "track"))
	var plate_hinge:=_part(self,Vector3(-3.81,.48,SILL+.304),Vector3(.37,.608,.047),"steel")
	plate_hinge.rotation.y=.57
	_box(Vector3(-3.25,.25,SILL+.287),Vector3(.91,.044,.31),"edge")
	_record(5,Vector3(-3.25,.295,SILL+.316),-.11)

func _build_dispatch()->void:
	_box(Vector3(1.72,1.262,SILL+.138),Vector3(.43,.64,.087),"trim")
	_box(Vector3(1.72,1.353,SILL+.182),Vector3(.356,.382,.036),"steel_dark")
	_box(Vector3(1.72,1.369,SILL+.209),Vector3(.193,.125,.032),"lcd")
	_sign(self,Vector3(1.72,1.379,SILL+.231),"1000",.00192,Color("afe0ca"),HEAD)
	_sign(self,Vector3(1.72,1.016,SILL+.190),"OVERRIDE",.00122,Color("baad93"))
	_box(Vector3(1.72,1.191,SILL+.216),Vector3(.134,.059,.030),"exit_green")
	for yy in [1.50,1.14]:
		for xx in [1.57,1.87]:
			_box(Vector3(xx,yy,SILL+.207),Vector3(.017,.017,.017),"edge")
	_box(Vector3(3.12,1.20,SILL+.154),Vector3(.81,.125,.51),"steel_dark")
	_box(Vector3(3.12,1.276,SILL+.175),Vector3(.83,.033,.44),"edge")
	_record(6,Vector3(3.12,1.312,SILL+.175),.16)
	_box(Vector3(-1.72,.88,7.66),Vector3(1.92,.099,.89),"track")
	for x in [-2.51,-.93]:
		_box(Vector3(x,.445,7.96),Vector3(.084,.872,.11),"steel_dark")
	_colliders.append(Rect2(-2.70,7.21,1.96,.97))
	_box(Vector3(-1.70,.942,7.60),Vector3(.72,.029,.49),"seam")
	_record(7,Vector3(-1.72,.984,7.48),-.08)
	var rear:=_sign(self,Vector3(-1.72,1.48,8.106),"DISPATCH SHELF",.0021,Color("c7cdbc"),HEAD)
	rear.rotation.y=PI
	var instructions:=_sign(self,Vector3(-1.72,1.301,8.105),"DO NOT CLEAR THE RECORDS",.00116,Color("b1b1a2"))
	instructions.rotation.y=PI

func _build_walkout()->void:
	# Above the concrete shaft, a very ordinary landing beyond the car.
	_box(Vector3(0,-.075,-7.55),Vector3(4.62,.15,11.44),"outer_floor")
	_box(Vector3(0,2.986,-7.55),Vector3(4.64,.10,11.50),"wall")
	for side:float in [-1.,1.]:
		for n in 6:
			var z:=-2.73-float(n)*1.84
			_box(Vector3(side*2.285,1.526,z),Vector3(.10,3.05,1.837),"wall")
			_box(Vector3(side*2.204,.415,z),Vector3(.13,.825,1.835),"wall_lower")
			_box(Vector3(side*2.172,.846,z),Vector3(.067,.038,1.834),"edge")
			_box(Vector3(side*2.208,1.61,z+.906),Vector3(.055,2.39,.010),"trim")
			_box(Vector3(side*2.137,.10,z),Vector3(.065,.18,1.83),"track")
			if n%2==0:
				_box(Vector3(side*2.168,2.56,z-.10),Vector3(.15,.16,.68),"trim")
				_box(Vector3(side*2.077,2.56,z-.10),Vector3(.03,.065,.51),"warm")
	for n in 6:
		_box(Vector3(0,.004,-3.1-float(n)*1.53),Vector3(4.41,.006,.014),"track")
	_box(Vector3(0,1.42,-12.94),Vector3(4.56,2.89,.16),"wall_lower")
	_box(Vector3(0,1.78,-12.832),Vector3(3.96,2.20,.062),"track")
	_box(Vector3(0,1.78,-12.791),Vector3(3.78,2.06,.021),"dawn")
	_box(Vector3(0,1.663,-12.772),Vector3(3.77,.059,.019),"edge")
	for x:float in [-1.22,0.,1.22]:
		_box(Vector3(x,1.78,-12.768),Vector3(.032,2.08,.034),"steel_dark")
	_box(Vector3(0,.700,-12.714),Vector3(3.98,.079,.28),"track")
	for i in 29:
		var x:=-1.81+float(i)*.127
		var h:=.035+.18*pow(.5+.5*sin(float(i)*2.87)+.04*sin(float(i)*9.18),1.73)
		_box(Vector3(x,.742+h*.5,-12.780),Vector3(.105,h,.009),"skyline")
	_box(Vector3(0,2.463,-9.41),Vector3(.67,.183,.059),"track")
	_box(Vector3(0,2.462,-9.377),Vector3(.6,.129,.025),"exit_green")
	_sign(self,Vector3(0,2.47,-9.360),"EXIT",.00202,Color("152d29"),HEAD)
	# Exterior face signage, visible when turning around after the exit.
	for x in [-1.77,1.77]:
		_box(Vector3(x,1.56,SILL-.335),Vector3(.791,2.98,.28),"wall_lower")
	_box(Vector3(0,2.725,SILL-.347),Vector3(2.64,.534,.28),"wall")
	var sign:=_sign(self,Vector3(0,2.701,SILL-.499),"1000   /   TERMINAL",.00248,Color("e7dac0"),HEAD)
	sign.rotation.y=PI
	_lobby_light=_omni(Vector3(0,2.55,-4.43),"e6d3ad",.18,7.5)
	_omni(Vector3(0,2.22,-11.35),"fed9ae",1.48,7.4)

func _record(id:int,p:Vector3,angle:float)->void:
	var n:=Node3D.new()
	n.position=p;n.rotation.y=angle
	add_child(n);_records[id]=n
	_part(n,Vector3(0.,-.013,0.),Vector3(.37,.024,.241),"steel_dark")
	_part(n,Vector3(-.011,0.,-.006),Vector3(.320,.006,.217),"paper")
	_part(n,Vector3(.009,.005,-.004),Vector3(.293,.010,.192),"paper_bright")
	_part(n,Vector3(0,.013,-.106),Vector3(.087,.014,.026),"track")
	for r in 5:
		var q:=.207-.019*float(r%3)
		_part(n,Vector3(-.107+q*.5,.014,-.056+float(r)*.025),Vector3(q,.0016,.0032),"track")
	_part(n,Vector3(.124,.026,.072),Vector3(.044,.018,.017),"exit_green")

func _inscription(p:Vector3,face:float,pattern:int)->void:
	var board:=Node3D.new();board.position=p;board.rotation.y=face
	add_child(board)
	for i in 12:
		var v:=float(i)
		var x:=sin(v*3.13)*.52
		var y:=.31-v*.049
		var strip:=_part(board,Vector3(x,y,.002),Vector3(.10+.26*absf(sin(v*2.8+float(pattern))),.0065,.003),"steel_dark")
		strip.rotation.z=sin(v*1.83)*.068
	for i in 5:
		var mark:=_part(board,Vector3(-.7+float(i)*.034,-.30,.004),Vector3(.006,.14,.006),"track")
		mark.rotation.z= -.14 if i!=4 else .83

func _omni(at:Vector3,tint:String,energy:float,distance:float)->OmniLight3D:
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color(tint);lamp.light_energy=energy
	lamp.omni_range=distance;lamp.omni_attenuation=1.
	lamp.shadow_enabled=false;lamp.position=at;add_child(lamp)
	return lamp

func _box(center:Vector3,size:Vector3,key:String)->void:
	if not _batches.has(key): _batches[key]=[]
	_batches[key].append(Transform3D(Basis.from_scale(size),center))

func _part(parent:Node3D,center:Vector3,size:Vector3,key:String)->MeshInstance3D:
	var box:=BoxMesh.new();box.size=size;box.material=_m[key]
	var n:=MeshInstance3D.new();n.mesh=box;n.position=center
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func _flush()->void:
	for key in _batches:
		var transforms:Array=_batches[key]
		var mesh:=BoxMesh.new();mesh.material=_m[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh
		mm.instance_count=transforms.size()
		for i in transforms.size(): mm.set_instance_transform(i,transforms[i])
		var node:=MultiMeshInstance3D.new()
		node.name="Batched_"+key
		node.multimesh=mm;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_batches.clear()

func _sign(parent:Node3D,pos:Vector3,words:String,px:float,tone:Color,typeface:Font=BODY)->Label3D:
	var n:=Label3D.new()
	n.font=typeface;n.font_size=42;n.pixel_size=px
	n.text=words;n.modulate=tone;n.outline_size=0
	n.position=pos;parent.add_child(n)
	return n

func _finish(hex:String,roughness:float,m:float=0.,photo:Texture2D=null,scale_uv:Vector3=Vector3.ONE)->StandardMaterial3D:
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(hex);material.roughness=roughness
	material.metallic=m;material.metallic_specular=.42
	if photo!=null:
		material.albedo_texture=photo
		material.uv1_triplanar=true
		material.uv1_world_triplanar=true
		material.uv1_scale=scale_uv
	return material

func _emit(hex:String,strength:float)->StandardMaterial3D:
	var mat:=_finish(hex,.52)
	mat.emission_enabled=true;mat.emission=Color(hex)
	mat.emission_energy_multiplier=strength
	return mat

func _image(path:String)->Texture2D:
	if ResourceLoader.exists(path,"Texture2D"):
		return ResourceLoader.load(path,"Texture2D") as Texture2D
	return null

func _brushed_texture()->ImageTexture:
	var image:=Image.create(64,128,false,Image.FORMAT_RGBA8)
	var rng:=RandomNumberGenerator.new();rng.seed=4013024
	var strokes:=PackedFloat32Array();strokes.resize(128)
	for y in 128: strokes[y]=rng.randf_range(-.105,.075)
	for y in 128:
		for x in 64:
			var v:=.76+strokes[y]*.69+.041*sin(float(x)*.098+float(y%17)*.12)
			v+=.032*sin(float(y)*.49+float(x)*.145)+rng.randf_range(-.024,.024)
			# Long tool marks and broad hand-burnished lanes, without a repeated bright stripe.
			var wiped:=smoothstep(.55,.92,.5+.50*sin(float(y)*.093+sin(float(x)*.102)*.53))
			var scratch:=.066 if y%31==9 and x in range(7,46) else 0.
			v+=.052*wiped-scratch
			image.set_pixel(x,y,Color(v,v*.988,v*.977))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _diffuser_mask()->Texture2D:
	var im:=Image.create(48,48,false,Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var u:float=(float(x)+.5)/48.
			var v:float=(float(y)+.5)/48.
			var edge:=minf(minf(u,1.-u),minf(v,1.-v))
			var tube:=.5+.5*cos((u-.5)*TAU*2.)
			var translucency:=lerpf(.62,.95,smoothstep(.015,.16,edge))+.033*tube
			im.set_pixel(x,y,Color(translucency,translucency,translucency))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _make_dawn()->StandardMaterial3D:
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.42,.72,1.])
	gradient.colors=PackedColorArray([Color("848f9f"),Color("bbb2ac"),Color("ecceaa"),Color("f7e6bf")])
	var sky:=GradientTexture2D.new();sky.gradient=gradient
	sky.fill_from=Vector2(.5,0.);sky.fill_to=Vector2(.5,1.);sky.width=16;sky.height=128
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_texture=sky
	return mat

func _stamp(image:Image,index:int,at:Vector2i)->void:
	var chars:=str(index)
	for i in chars.length():
		var mask:int=DIGITS[int(chars[i])]
		var x:=at.x-2+5*i-floori(float(chars.length()-1)*2.5)
		var y:=at.y-3
		var segments:=[Rect2i(x+1,y,2,1),Rect2i(x+3,y+1,1,2),Rect2i(x+3,y+4,1,2),Rect2i(x+1,y+6,2,1),Rect2i(x,y+4,1,2),Rect2i(x,y+1,1,2),Rect2i(x+1,y+3,2,1)]
		for k in segments.size():
			if (mask&(1<<k))!=0: image.fill_rect(segments[k],INK)
