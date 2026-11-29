extends Node3D

const SKY=preload("res://backrooms/terminal_sky.gdshader")
const CRT=preload("res://backrooms/terminal_crt.gdshader")
const TYPE=preload("res://ferry/fonts/SourceSans3-Regular.otf")
const HEAD=preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const TARGET:=Vector3(0.,1.615,-1.80)
var windows:Array[Node3D]=[]
var origins:Array[Vector3]=[]
var monitor:ShaderMaterial
var text:Label3D

func assemble(w)->void:
	var mural:=ShaderMaterial.new();mural.shader=SKY
	w.materials[30]=mural
	for d in [[31,"c3b9a4"],[32,"817e73"],[33,"4d5153"],[34,"dce8ec"],[35,"286ade"],[36,"313834"],[37,"87888e"],[38,"c5a47b"],[39,"53616c"],[40,"253cda"]]:
		w.materials[d[0]]=w._flat(Color(d[1]),d[0] in [35,40])
	w.materials[41]=w._flat(Color("86e8bc"),true)
	w._box(Vector3(0,-.127,-1.8),Vector3(12.4,.24,13.8),30)
	w._box(Vector3(0,4.08,-1.8),Vector3(12.4,.2,13.8),30)
	for x in [-6.17,6.17]:
		w._box(Vector3(x,2.02,-1.8),Vector3(.22,4.06,13.8),30)
	w._box(Vector3(0,2.02,-8.6),Vector3(12.4,4.06,.23),30)
	# Sturdy workstation, molded monitor bezel, separate drive tower, desk and keyboard.
	w._box(Vector3(0,.846,-2.27),Vector3(3.28,.12,1.82),38)
	w._box(Vector3(0,.766,-2.27),Vector3(3.12,.08,1.62),36)
	for x in [-1.45,1.45]:
		for z in [-2.96,-1.55]:
			w._box(Vector3(x,.393,z),Vector3(.095,.78,.104),36)
	w._box(Vector3(0,.989,-2.09),Vector3(1.79,.184,.91),32)
	w._box(Vector3(0,1.108,-2.11),Vector3(1.36,.062,.76),37)
	w._box(Vector3(0,1.605,-2.31),Vector3(1.96,1.20,1.02),32)
	w._box(Vector3(0.,1.601,-1.81),Vector3(2.06,1.26,.195),31)
	w._box(Vector3(0.,1.663,-1.705),Vector3(1.83,1.065,.035),33)
	var plane:=QuadMesh.new();plane.size=Vector2(1.746,.995)
	var screen:=MeshInstance3D.new();screen.mesh=plane;screen.position=Vector3(0,1.663,-1.677);add_child(screen)
	monitor=ShaderMaterial.new();monitor.shader=CRT
	monitor.set_shader_parameter("lobby_still",load("res://backrooms/loading_art/lobby.webp"))
	screen.material_override=monitor
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 12:
		w._box(Vector3(-.57+i*.106,2.211,-2.23),Vector3(.035,.009,.32),33)
	w._box(Vector3(.76,1.105,-1.696),Vector3(.051,.022,.015),41)
	w._box(Vector3(-.47,1.104,-1.694),Vector3(.89,.046,.022),32)
	for i in 3:
		w._box(Vector3(-.79+i*.207,.985,-1.624),Vector3(.126,.064,.025),33)
	w._box(Vector3(.41,.983,-1.622),Vector3(.38,.054,.024),33)
	w._box(Vector3(.42,.983,-1.606),Vector3(.35,.012,.012),37)
	w._box(Vector3(-1.15,1.132,-2.38),Vector3(.39,.47,.72),31)
	for i in 3: w._box(Vector3(-1.15,1.01+i*.082,-2.011),Vector3(.25,.032,.034),33)
	w._box(Vector3(-.18,.923,-1.470),Vector3(1.59,.069,.33),32)
	for row in 4:
		for col in 16:
			w._box(Vector3(-.886+col*.092,.969,-1.589+row*.062),Vector3(.076,.025,.044),31 if col%5 else 37)
	w._box(Vector3(.98,.935,-1.575),Vector3(.21,.085,.32),31)
	w._box(Vector3(.98,.979,-1.538),Vector3(.013,.013,.12),33)
	# Paper note taped on frame, separate from emissive screen.
	w._box(Vector3(.71,2.174,-1.669),Vector3(.22,.19,.009),38)
	_label(self,Vector3(.71,2.178,-1.658),"03:17",.0013,Color("493e36"))
	w._light(Vector3(0,2.8,-.59),Color("d0ddff"),1.03,7.8)
	w._light(Vector3(-1.72,1.77,-2.62),Color("79a9ff"),.75,4.6)
	w._light(Vector3(1.6,2.43,-2.32),Color("bdd4ff"),.57,4.7)
	text=_label(self,Vector3(0,1.639,-1.668),"",.00295,Color("c5ffe7"))
	text.width=540
	_window(w,Vector3(-2.55,1.49,-2.45),.20,"ARCHIVE CACHE","nora_0317.rec","LOCAL COPY")
	_window(w,Vector3(-1.96,2.22,-3.9),.077,"FIELD ALERT","MISSING SIGNAL","03:17")
	_window(w,Vector3(2.41,1.82,-2.75),-.18,"NETWORK","REMOTE SECTOR","READY")
	_window(w,Vector3(3.07,1.17,-3.10),-.24,"DISPLAY","INPUT MONITOR","SYSTEM 00")

func _label(parent:Node3D,p:Vector3,s:String,pixel:float,col:Color)->Label3D:
	var t:=Label3D.new()
	t.font=TYPE;t.font_size=39;t.text=s;t.pixel_size=pixel
	t.modulate=col;t.outline_size=0;t.shaded=false;t.position=p
	parent.add_child(t)
	return t

func _window(w,p:Vector3,angle:float,title:String,main:String,foot:String)->void:
	var node:=Node3D.new()
	add_child(node)
	node.position=p;node.rotation.y=angle
	windows.append(node);origins.append(p)
	w.prop(node,Vector3(0,0,0),Vector3(1.48,.78,.029),34)
	w.prop(node,Vector3(0,.323,.023),Vector3(1.457,.109,.024),35)
	for i in 3:
		w.prop(node,Vector3(.438+i*.098,.323,.042),Vector3(.066,.057,.016),34)
	_label(node,Vector3(-.19,.326,.042),title,.00174,Color("eef4ff"))
	_label(node,Vector3(0,.026,.022),main,.00215,Color("223049"))
	_label(node,Vector3(0,-.241,.024),foot,.0016,Color("516785"))

func present(t:float,link:float,still:bool)->void:
	monitor.set_shader_parameter("clock",t)
	monitor.set_shader_parameter("steady",still)
	monitor.set_shader_parameter("progress",link)
	var next:="FIELD ARCHIVE\nLEVEL 0  /  READY" if link<=0. else "LINK ESTABLISHED"
	if link>.46: next=""
	if next!=text.text: text.text=next
	for i in windows.size():
		windows[i].position=origins[i]+Vector3(0,0. if still else .047*sin(t*.92+i*1.58),0)
