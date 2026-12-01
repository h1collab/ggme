extends Node3D
## Built from batched static meshes. No per-prop shadow or physics nodes.
const Route=preload("res://backrooms/afterlight/route.gd")
const Surface=preload("res://backrooms/afterlight/surface.gdshader")
const Face=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const GRID:=6.
var index:int
var plan:Array
var spawn:=Vector2.ZERO
var items:Array[Dictionary]=[]
var blocks:Array[Rect2]=[]
var collision_bins:Dictionary={}
var materials:Dictionary={}
var batches:Dictionary={}
var indicators:Dictionary={}
var status_sign:Label3D
var exit_light:MeshInstance3D
var gate:Node3D
var gate_rect:=Rect2()
var open:=false
var last_step:=-1
var last_armed:=false
var shutters:Array[MeshInstance3D]=[]

func _init(level:int)->void:
	index=Route.index(level)
	plan=Route.PLANS[index]

func _ready()->void:
	_environment()
	_palette()
	for row in plan.size():
		for col in plan[row].length():
			var tag:String=plan[row][col]
			if tag=="#": continue
			var c:=Vector2i(col,row)
			var p:=Vector3(col*GRID,0.,row*GRID)
			_cell(c,p,tag)
			match tag:
				"S": spawn=Vector2(p.x,p.z)
				"D": _desk(p)
				"E": _exit(p)
				"a","b","c": _station(p,"abc".find(tag))
	_landmarks()
	_flush()
	_index_collision()
	update_progress(0,false)

func _palette()->void:
	var color:Array=Route.PALETTES[index]
	for j in 3:
		var m:=ShaderMaterial.new()
		m.shader=Surface
		m.set_shader_parameter("tint",Color(color[j]))
		m.set_shader_parameter("finish",index if j<2 else 4)
		materials[["floor","wall","metal"][j]]=m
	var wet:=StandardMaterial3D.new()
	wet.albedo_color=Color.from_string("26434b",Color.GRAY)
	wet.roughness=.17
	wet.metallic=.63
	materials.wet=wet
	materials.trim=_paint(Color(color[2]).darkened(.39))
	materials.rubber=_paint(Color("20201f"))
	materials.strip=_paint(Color(color[4]),.36)
	materials.soft=_paint(Color(color[3]),.60)
	materials.pale=_paint(Color("93c8bd"),.50)
	materials.live=_paint(Color("9bffd7"),1.)
	materials.idle=_paint(Color("c88c59"),.28)
	materials.dark=_paint(Color("502823"),.10)
	materials.brass=_paint(Color("a98752"))
	materials.painted=_paint(Color("3a7276"))
	materials.signal_amber=_paint(Color("ffb55e"),.78)
	materials.porcelain=_paint(Color("d4d7cb"))
	materials.window=_paint(Color("bdc9db"),.43)
	materials.buildings=_paint(Color("536173"))
	materials.lit_window=_paint(Color("ffe2a8"),.46)
	materials.road=_paint(Color("333b44"))

func _paint(color:Color,glow:float=0.)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=.67
	m.emission_enabled=glow>0.
	m.emission=color
	m.emission_energy_multiplier=glow
	return m

func _environment()->void:
	var room:=WorldEnvironment.new()
	var env:=Environment.new()
	var color:Array=Route.PALETTES[index]
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("85899d") if index==4 else Color("101922")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(color[3]).lightened(.42)
	env.ambient_light_energy=.68 if index==4 else .66
	env.fog_enabled=true
	env.fog_light_color=Color("85899d") if index==4 else Color(color[0]).darkened(.3)
	env.fog_density=.008 if index==4 else .010
	if index==4:
		var sky:=Sky.new()
		var sky_mat:=ProceduralSkyMaterial.new()
		sky_mat.sky_top_color=Color("283551")
		sky_mat.sky_horizon_color=Color("b79298")
		sky_mat.ground_horizon_color=Color("b79298")
		sky_mat.ground_bottom_color=Color("45394b")
		sky.sky_material=sky_mat
		env.sky=sky
		env.background_mode=Environment.BG_SKY
	room.environment=env
	add_child(room)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-37.,-31.,0.)
	key.light_color=Color("ffd3ad") if index==4 else Color(color[3]).lightened(.50)
	key.light_energy=.94 if index==4 else .30
	add_child(key)

func _cell(c:Vector2i,p:Vector3,tag:String)->void:
	var roof:float=[5.55,3.8,3.32,4.0,3.4][index]
	_box(p+Vector3.DOWN*.11,Vector3(6.,.22,6.),"road" if index==4 else "floor")
	if tag=="~":
		_box(p+Vector3.UP*.012,Vector3(5.85,.024,5.85),"wet")
		for lane in [-2.46,2.46]: _box(p+Vector3(lane,.032,0),Vector3(.14,.02,5.65),"trim")
		if index==1: _box(p+Vector3(0,.067,0),Vector3(1.2,.10,5.98),"metal")
	if index<4:
		_box(p+Vector3.UP*roof,Vector3(6.,.18,6.),"metal")
		if (c.x+c.y)%2==0:
			_box(p+Vector3.UP*(roof-.19),Vector3(2.14,.20,.53),"trim")
			_box(p+Vector3.UP*(roof-.30),Vector3(1.96,.041,.37),"soft")
			if (c.x+2*c.y)%3==0:
				_practical(p+Vector3(0.,roof-1.13,0.),Color(Route.PALETTES[index][3]),.80 if index==3 else .66,7.3)
			if index==3: _chandelier(p+Vector3(0.,roof-.28,0.))
		for x in [-2.64,2.64]:
			if index in [1,2]: _box(p+Vector3(x,roof-.55,0.),Vector3(.13,.14,6.),"metal")
	for d:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if _grid_open(c+d): continue
		var wall:=p+Vector3(d.x*3.,0,d.y*3.)
		var h:=.98 if index==4 else roof
		var dimensions:=Vector3(.22,h,6.20) if d.x else Vector3(6.20,h,.22)
		_box(wall+Vector3.UP*(h*.5),dimensions,"wall",true)
		var inset:=Vector3(d.x*.13,0,d.y*.13)
		var plinth:=Vector3(.12,.23,6.) if d.x else Vector3(6.,.23,.12)
		_box(wall-inset+Vector3.UP*.15,plinth,"trim")
		var rail:=Vector3(.06,.064,6.) if d.x else Vector3(6.,.064,.06)
		_box(wall-inset+Vector3.UP*(h-.19 if index==4 else 1.03),rail,"strip" if index==4 else "trim")
		if index==0 and (c.y==1 or (c.x in [1,9] and c.y>3)):
			_window_wall(wall-inset*1.7,d,2.77,3.13,1.66,false)
		if index==2 and (c.x+c.y)%2==0:
			_window_wall(wall-inset*1.8,d,1.98,2.72,1.48,true)
		if index==3 and (c.x+c.y)%2==0:
			var inset_b:=Vector3(d.x*.19,0,d.y*.19)
			_box(wall-inset_b+Vector3.UP*2.08,Vector3(.07,.96,2.25) if d.x else Vector3(2.25,.96,.07),"metal")
			_box(wall-inset_b*1.35+Vector3.UP*2.08,Vector3(.05,.81,2.06) if d.x else Vector3(2.06,.81,.05),"rubber")
			_box(wall-inset_b*1.56+Vector3.UP*1.13,Vector3(.07,.08,4.44) if d.x else Vector3(4.44,.08,.07),"brass")
	if tag in [".","~"]: _details(c,p,tag)
	if index==0 and c.x==5:
		_box(p+Vector3(.9,.017,0.),Vector3(.115,.023,6.),"painted")
	if index==3:
		_box(p+Vector3(0,.016,0.),Vector3(2.24,.024,6.),"rubber")
		for x in [-1.04,1.04]: _box(p+Vector3(x,.036,0.),Vector3(.031,.01,6.),"brass")
	if index==4 and c.x==5:
		_box(p+Vector3(.27,.015,0.),Vector3(.10,.024,2.76),"strip")
		for x in [-1.63,1.63]: _box(p+Vector3(x,.05,0.),Vector3(.18,.10,6.),"wall")
	if index==1 and c.y==6 and c.x>1:
		_box(p+Vector3(0,.018,.90),Vector3(6.,.024,.15),"strip")
	if index==2 and c.y in [5,6]:
		_box(p+Vector3(0,.017,.95),Vector3(6.,.020,.037),"strip")

func _details(c:Vector2i,p:Vector3,tag:String)->void:
	match index:
		0:
			if c.y in [3,5] and c.x in [2,8]:
				_seats(p+Vector3(1.3,0.,.61))
			if c.y==1 or (c.x+c.y)%4==1:
				_box(p+Vector3(1.55,.47,-.60),Vector3(1.18,.94,2.38),"metal",true)
				_box(p+Vector3(1.55,.98,-.60),Vector3(1.04,.10,2.21),"rubber")
				for k in 6: _box(p+Vector3(1.55,1.039,-1.47+k*.35),Vector3(1.06,.022,.028),"trim")
				_case(p+Vector3(1.55,1.05,-.8),"painted" if c.x%2 else "strip")
		1:
			if tag=="." and c.x%2==0:
				_box(p+Vector3(-1.90,1.70,-.47),Vector3(.12,2.52,.12),"trim")
				for j in 3:
					var height:=2.03+float(j)*.42
					_pipe(p+Vector3(-2.01,height,-2.99),p+Vector3(-2.01,height,2.99),.29 if j!=1 else .21,"metal" if j!=1 else "brass")
					for offset in [-1.7,1.7]: _pipe(p+Vector3(-2.01,height,offset-.08),p+Vector3(-2.01,height,offset+.08),.36,"trim")
				_box(p+Vector3(-1.94,.37,-.50),Vector3(.54,.74,1.01),"metal",true)
		2:
			if tag=="." and (c.x+2*c.y)%3==0:
				_box(p+Vector3(1.64,.42,-.8),Vector3(.86,.84,.88),"wall",true)
				for k in 3:
					var y:=.23+k*.25
					_box(p+Vector3(1.64,y,-.34),Vector3(.75,.197,.038),"porcelain")
					_box(p+Vector3(1.64,y+.053,-.309),Vector3(.15,.040,.034),"trim")
		3:
			if c.x%3==1:
				_box(p+Vector3(1.48,.46,-.72),Vector3(1.29,.92,1.35),"metal",true)
				_box(p+Vector3(1.48,.99,-.72),Vector3(1.37,.19,1.40),"rubber")
				_gramophone(p+Vector3(1.48,1.09,-.72))
		4:
			if c.y%2==1 and not c.x in [4,5,6]:
				var pos:=p+Vector3(1.65,0.,-.84)
				_box(pos+Vector3.UP*.20,Vector3(.49,.40,.49),"metal",true)
				_pipe(pos+Vector3.UP*.4,pos+Vector3.UP*3.47,.085,"trim")
				_beam(pos+Vector3.UP*3.43,pos+Vector3(-.85,3.47,0),.075,"metal")
				_box(pos+Vector3(-.86,3.46,0),Vector3(.35,.15,.23),"soft")

func _desk(p:Vector3)->void:
	var at:=p+Vector3(0.,0.,-.55)
	_box(at+Vector3(0,1.01,-.44),Vector3(2.46,.13,.92),"metal",true)
	for x in [-1.02,1.02]:
		_box(at+Vector3(x,.49,-.47),Vector3(.12,.96,.71),"trim")
	_box(at+Vector3(0.,1.34,-.67),Vector3(1.64,.52,.11),"trim")
	_sign(at+Vector3(0.,1.35,-.602),["TRANSFER MANIFEST","SERVICE INSTRUCTIONS","SUPPLY NOTE","GUEST LEDGER","CALL ROUTING"][index],.006,Color("f1e2bd"))
	items.append({"kind":"after_log","at":Vector2(at.x,at.z),"focus_name":"Dispatch card"})

func _station(p:Vector3,panel:int)->void:
	var at:=p+Vector3(0.,0.,-.49)
	var back:=at+Vector3(0.,0.,-.45)
	_box(back+Vector3.UP*.50,Vector3(1.30,1.,.80),"metal",true)
	_box(back+Vector3.UP*1.21,Vector3(1.31,.43,.70),"trim")
	_box(back+Vector3(0.,1.22,.362),Vector3(1.10,.30,.028),"rubber")
	_sign(back+Vector3(0.,1.25,.389),Route.TAGS[index][panel],.0058,Color("fff0cc"))
	var bulb:=_piece(back+Vector3(.48,1.54,.29),Vector3(.12,.064,.11),"idle")
	indicators[panel]=bulb
	if index==0:
		_case(back+Vector3(-.08,1.45,-.08),"painted" if panel==1 else "strip")
		_box(back+Vector3(0,.57,.417),Vector3(.84,.24,.036),"wall")
		_box(back+Vector3(0,.57,.444),Vector3(.25,.056,.03),"soft")
	elif index==1:
		for x in [-.66,.66]:
			_pipe(back+Vector3(x,.16,0),back+Vector3(x,2.53,0),.21,"pale" if panel==1 else "brass")
		_pipe(back+Vector3(0,1.06,.37),back+Vector3(0,1.06,.45),.23,"brass")
	elif index==2 and panel==1:
		_pipe(back+Vector3(0,1.43,-.02),back+Vector3(0,1.85,-.02),.38,"painted")
		_box(back+Vector3(0,1.08,.40),Vector3(.42,.27,.12),"porcelain")
	elif index==3:
		_gramophone(back+Vector3(0,1.43,0.))
	elif index==4:
		for x in [-.42,.42]:
			_box(back+Vector3(x,1.58,-.09),Vector3(.085,1.25,.12),"metal")
		_box(back+Vector3(0,2.23,-.09),Vector3(.96,.18,.49),"painted")
		_pipe(back+Vector3(.32,1.41,.4),back+Vector3(.32,.65,.4),.065,"brass")
	items.append({"kind":"after_panel","i":panel,"at":Vector2(at.x,at.z),"focus_name":Route.TAGS[index][panel].capitalize()})

func _exit(p:Vector3)->void:
	var at:=p+Vector3(0.,0.,-.85)
	gate=Node3D.new();gate.position=at+Vector3(0,0,-.52);add_child(gate)
	var wall:=gate.position
	gate_rect=Rect2(Vector2(wall.x-.94,wall.z-.13),Vector2(1.88,.26))
	_piece(Vector3(0.,1.14,0.),Vector3(1.83,2.28,.21),"metal",gate)
	_piece(Vector3(0.,1.17,.12),Vector3(1.71,.045,.02),"strip",gate)
	for x in [-1.02,1.02]:
		_box(wall+Vector3(x,1.21,0.),Vector3(.16,2.41,.33),"trim",true)
	_box(wall+Vector3(0,2.38,0),Vector3(2.2,.17,.33),"trim")
	exit_light=_piece(wall+Vector3(0,2.65,.17),Vector3(1.28,.32,.11),"dark")
	status_sign=_sign(wall+Vector3(0,2.65,.235),"LOCKED",.0065,Color("fff8e3"))
	if index==4: _box(wall+Vector3(0,2.59,-.37),Vector3(2.29,.17,1.10),"metal")
	if index==0: _sign(wall+Vector3(0,3.13,.14),"02 / DEPARTURES",.0070,Color("cdeafa"))
	items.append({"kind":"after_exit","at":Vector2(at.x,at.z),"focus_name":"Chapter exit"})

func update_progress(step:int,armed:bool)->void:
	if last_step==step and last_armed==armed: return
	last_step=step
	last_armed=armed
	open=step>=Route.READY[index]
	gate.position.y=2.43 if open else 0.
	exit_light.material_override=materials.live if open else materials.dark
	status_sign.text="EXIT" if open else "LOCKED"
	status_sign.modulate=Color("173533") if open else Color("fff3dc")
	for shutter in shutters: shutter.visible=step>0
	for panel: int in indicators:
		var lit:=open
		if not open and index==1: lit=panel==0 and armed
		if not open and index==2: lit=panel==0 and step>0
		if not open and index==3: lit=Route.ORDER.find(panel)<step
		indicators[panel].material_override=materials.live if lit else materials.idle

func blocked(p:Vector2,radius:float)->bool:
	var cell:=Vector2i((p/GRID).round())
	if not _grid_open(cell): return true
	if not open and gate_rect.grow(radius).has_point(p): return true
	if radius<=.65 and radius>=0.:
		if not collision_bins.has(cell): return false
		for bounds:Rect2 in collision_bins[cell]:
			if bounds.grow(radius).has_point(p): return true
	else:
		for bounds in blocks:
			if bounds.grow(radius).has_point(p): return true
	return false

func _index_collision()->void:
	for rect:Rect2 in blocks:
		var padded:=rect.grow(.65)
		var lower:=Vector2i((padded.position/GRID).round())
		var upper:=Vector2i((padded.end/GRID).round())
		for j in range(lower.y,upper.y+1):
			for i in range(lower.x,upper.x+1):
				var bin:=Vector2i(i,j)
				if not collision_bins.has(bin): collision_bins[bin]=[]
				collision_bins[bin].append(rect)


func _grid_open(c:Vector2i)->bool:
	return c.y>=0 and c.y<plan.size() and c.x>=0 and c.x<plan[c.y].length() and plan[c.y][c.x]!="#"

func _sign(p:Vector3,words:String,pixel:float,tone:Color)->Label3D:
	var label:=Label3D.new()
	label.position=p;label.text=words;label.font=Face;label.font_size=42
	label.pixel_size=pixel;label.modulate=tone;label.outline_size=0
	add_child(label)
	return label

func _piece(p:Vector3,s:Vector3,k:String,parent:Node3D=self)->MeshInstance3D:
	var obj:=MeshInstance3D.new()
	var mesh:=BoxMesh.new();mesh.size=s;mesh.material=materials[k]
	obj.mesh=mesh;obj.position=p
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	return obj

func _box(p:Vector3,s:Vector3,k:String,solid:bool=false)->void:
	_push(k,Transform3D(Basis.from_scale(s),p))
	if solid: blocks.append(Rect2(Vector2(p.x-s.x*.5,p.z-s.z*.5),Vector2(s.x,s.z)))

func _beam(from:Vector3,to:Vector3,thickness:float,k:String)->void:
	var delta:=to-from
	var axis:=delta.normalized()
	var across:=Vector3.FORWARD.cross(axis).normalized() if absf(axis.z)<.9 else Vector3.UP.cross(axis).normalized()
	var along:=across.cross(axis).normalized()
	var basis:=Basis(across*thickness,axis*delta.length(),along*thickness)
	_push(k,Transform3D(basis,(from+to)*.5))

func _push(k:String,pose:Transform3D,round_mesh:bool=false)->void:
	var key:=k+"#round" if round_mesh else k
	if not batches.has(key): batches[key]=[]
	batches[key].append(pose)

func _flush()->void:
	for k in batches:
		var shape:PrimitiveMesh
		if str(k).ends_with("#round"):
			var cylinder:=CylinderMesh.new()
			cylinder.height=1.;cylinder.top_radius=.5;cylinder.bottom_radius=.5;cylinder.radial_segments=12;cylinder.rings=1
			shape=cylinder
		else: shape=BoxMesh.new()
		shape.material=materials[str(k).get_slice("#",0)]
		var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=shape
		mm.instance_count=batches[k].size()
		for i in mm.instance_count: mm.set_instance_transform(i,batches[k][i])
		var obj:=MultiMeshInstance3D.new();obj.multimesh=mm
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(obj)
	batches.clear()


func _pipe(from:Vector3,to:Vector3,r:float,k:String)->void:
	var delta:=to-from
	var axis:=delta.normalized()
	var across:=Vector3.FORWARD.cross(axis).normalized() if absf(axis.z)<.9 else Vector3.UP.cross(axis).normalized()
	var along:=across.cross(axis).normalized()
	_push(k,Transform3D(Basis(across*r,axis*delta.length(),along*r),(from+to)*.5),true)


func _practical(p:Vector3,c:Color,energy:float,r:float)->void:
	var lamp:=OmniLight3D.new()
	lamp.position=p;lamp.light_color=c;lamp.light_energy=energy;lamp.omni_range=r
	lamp.omni_attenuation=1.55
	lamp.shadow_enabled=false
	add_child(lamp)


func _case(p:Vector3,k:String)->void:
	_box(p+Vector3.UP*.24,Vector3(.71,.48,.30),k)
	for x in [-.23,.23]:
		_box(p+Vector3(x,.24,.155),Vector3(.048,.48,.029),"rubber")
	_box(p+Vector3(0,.52,0),Vector3(.26,.066,.059),"trim")


func _seats(p:Vector3)->void:
	_box(p+Vector3(0,.39,0),Vector3(1.99,.11,.13),"trim")
	for x in [-.61,0.,.61]:
		_box(p+Vector3(x,.48,0),Vector3(.57,.11,.48),"painted")
		_box(p+Vector3(x,.78,-.19),Vector3(.57,.52,.11),"painted")
	for x in [-.8,.8]: _box(p+Vector3(x,.20,0),Vector3(.095,.41,.42),"trim")


func _window_wall(wall:Vector3,d:Vector2i,height:float,w:float,h:float,blackout:bool)->void:
	var plane:=Vector3(d.y,0,-d.x)
	var mid:=wall+Vector3.UP*height
	var dim:=Vector3(.045,h,w) if d.x else Vector3(w,h,.045)
	_box(mid,dim,"rubber")
	var inset:=Vector3(-d.x*.047,0,-d.y*.047)
	var pane:=Vector3(.034,h-.14,w-.16) if d.x else Vector3(w-.16,h-.14,.034)
	_box(mid+inset,pane,"window" if not blackout else "pale")
	for j in [-1,0,1]:
		var rail:=Vector3(.060,h,.053) if d.x else Vector3(.053,h,.060)
		_box(mid+inset*1.65+plane*float(j)*(w*.31),rail,"trim")
	if blackout:
		var cover:=_piece(mid+inset*2.4,pane,"rubber")
		shutters.append(cover)


func _gramophone(p:Vector3)->void:
	_box(p+Vector3.UP*.08,Vector3(.56,.16,.51),"brass")
	_pipe(p+Vector3.UP*.16,p+Vector3.UP*.20,.40,"rubber")
	_pipe(p+Vector3(.21,.17,-.14),p+Vector3(.31,.44,-.15),.066,"brass")
	var flare:=CylinderMesh.new()
	flare.top_radius=.173;flare.bottom_radius=.036;flare.height=.35;flare.radial_segments=14
	flare.rings=1;flare.material=materials.brass
	var horn:=MeshInstance3D.new()
	horn.mesh=flare;horn.position=p+Vector3(.30,.48,-.044);horn.rotation.x=1.15
	horn.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(horn)


func _chandelier(p:Vector3)->void:
	_pipe(p,p+Vector3.DOWN*.49,.073,"brass")
	_pipe(p+Vector3.DOWN*.48,p+Vector3.DOWN*.54,.76,"brass")
	for j in 5:
		var angle:=j*TAU/5.
		var tip:=p+Vector3(cos(angle)*.49,-.50,sin(angle)*.49)
		_beam(p+Vector3.DOWN*.52,tip,.072,"brass")
		_pipe(tip,tip+Vector3.UP*.20,.118,"soft")


func _landmarks()->void:
	if index==0:
		for gate_index in [1,2,3]:
			var p:=Vector3(6.+float(gate_index)*12.,3.12,26.8)
			_box(p,Vector3(3.75,.72,.16),"trim")
			_sign(p+Vector3(0,0,.09),["BAGGAGE CLAIM","TRANSFER DESK","DEPARTURES"][gate_index-1],.008,Color("d4eef8"))
	elif index==1:
		for j in 8:
			var start:=Vector3(6.+float(j)*6.,2.46,33.85)
			for k in 3: _pipe(start+Vector3(0,k*.34,0),start+Vector3(6,k*.34,0),.24,"brass" if k==1 else "metal")
		_sign(Vector3(49.5,2.8,32.94),"INTAKE  ←",.009,Color("fff0ca"))
	elif index==4:
		# Street façades and second skyline row. Window repeats are batched.
		var rng:=RandomNumberGenerator.new()
		rng.seed=16052
		for row in 2:
			for n in 14:
				var x:=-18.+float(n)*7.0
				var z:=(-6.-16.*row) if n%2==0 else (-15.-16.*row)
				var h:=rng.randf_range(8.5,25.) if row==0 else rng.randf_range(14.,35.)
				var w:=rng.randf_range(4.8,6.6)
				_box(Vector3(x,h*.5-2.,z),Vector3(w,h,5.75),"buildings" if n%3 else "metal")
				if row==0:
					_box(Vector3(x,.07,z+3.1),Vector3(w+.24,.2,1.2),"wall")
					for floor_index in int(h/2.5):
						for j in [-1,0,1]:
							var q:=Vector3(x+j*w*.27,floor_index*2.5+.22,z+2.89)
							_box(q,Vector3(.91,.97,.073),"lit_window" if rng.randf()<.26 else "rubber")
		for side in [-1,1]:
			for n in 6:
				var height:=10.+2.*float((n*3+side+6)%7)
				var x:=30.+float(side)*(34.+(n%2)*7.)
				_box(Vector3(x,height*.5-2.,-3.+7.*n),Vector3(5.5,height,6.45),"buildings")
