extends Node3D
## Recessed industrial isolator, same cabinet dimensions as the original collision.
const Kit=preload("res://backrooms/recorder_prop.gd")
static var shell_mesh:ArrayMesh
static var handle_mesh:ArrayMesh
var handle:Node3D
var lamp:StandardMaterial3D
var spill:ShaderMaterial
var engaged:=false

func arrange(index:int)->void:
	if shell_mesh==null: shell_mesh=_shell()
	if handle_mesh==null: handle_mesh=_lever()
	Kit._mount(self,shell_mesh,true)
	_front_label(Vector3(0,1.451,.266),"SERVICE DISCONNECT   /   0%d"%(index+1),.00153,"ddd3ac")
	_front_label(Vector3(-.066,1.116,.275),"I  /  ON",.00112,"c4d8af")
	_front_label(Vector3(-.060,.811,.275),"O  /  TRIP",.00109,"e8a682")
	_front_label(Vector3(.229,1.10,.277),"LINE",.00086,"d6ceb0")
	_front_label(Vector3(0,.404,.225),"240 V    /    ISOLATE BEFORE SERVICE",.00092,"231810")
	# The independent switch handle is hinged to the cabinet, rather than rotating its panel.
	handle=Node3D.new()
	handle.position=Vector3(-.055,.980,.278)
	handle.rotation.x=.81
	add_child(handle)
	Kit._mount(handle,handle_mesh,true)
	var jewel:=SphereMesh.new()
	jewel.radius=.024
	jewel.height=.048
	jewel.radial_segments=16
	jewel.rings=8
	var lens:=Kit._mount(self,jewel,false)
	lens.position=Vector3(.236,1.044,.283)
	lens.scale=Vector3(1.,1.,.34)
	lamp=StandardMaterial3D.new()
	lamp.albedo_color=Color("63321f")
	lamp.roughness=.25
	lamp.emission_enabled=true
	lamp.emission=Color("ec7549")
	lamp.emission_energy_multiplier=.29
	lens.material_override=lamp
	var face:=QuadMesh.new()
	face.size=Vector2(.37,.35)
	var glow:=Kit._mount(self,face,false)
	glow.position=Vector3(.164,1.025,.293)
	spill=ShaderMaterial.new()
	spill.shader=Kit.SPILL
	spill.set_shader_parameter("spread",.2)
	glow.material_override=spill

func switch_on(animate:bool)->void:
	if engaged: return
	engaged=true
	if not animate or not is_inside_tree():
		handle.rotation.x=-.76
		_light_set(1.)
		return
	var operation:=create_tween().set_parallel(true)
	operation.tween_property(handle,"rotation:x",-.76,.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	operation.tween_method(_light_set,0.,1.,.44).set_delay(.13)

func _light_set(p:float)->void:
	lamp.albedo_color=Color("63321f").lerp(Color("386c43"),p)
	lamp.emission=Color("ec7549").lerp(Color("a8efb4"),p)
	lamp.emission_energy_multiplier=.29+p*.78
	spill.set_shader_parameter("spread",.12+.46*p)
	spill.set_shader_parameter("status_hue",Vector3(1.,.26,.08).lerp(Vector3(.40,1.,.54),p))

func _front_label(at:Vector3,txt:String,px:float,hue:String)->void:
	var mark:=Label3D.new()
	mark.font=Kit.TYPE
	mark.text=txt
	mark.font_size=40
	mark.pixel_size=px
	mark.modulate=Color(hue)
	mark.outline_size=0
	mark.shaded=true
	mark.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	mark.position=at
	add_child(mark)

static func _shell()->ArrayMesh:
	var bits:Dictionary={}
	Kit._bevel(bits,0,Vector3(0,.86,0),Vector3(.995,1.70,.355),.023)
	Kit._bevel(bits,1,Vector3(0,.861,.181),Vector3(.964,1.658,.054),.016)
	Kit._bevel(bits,8,Vector3(0,.872,.206),Vector3(.886,1.56,.031),.011)
	Kit._bevel(bits,7,Vector3(0,1.454,.231),Vector3(.795,.159,.045),.010)
	Kit._bevel(bits,0,Vector3(-.065,.984,.229),Vector3(.531,.539,.049),.015)
	Kit._bevel(bits,2,Vector3(-.065,.980,.258),Vector3(.193,.349,.018),.008)
	Kit._bevel(bits,1,Vector3(-.065,.977,.268),Vector3(.138,.091,.045),.007)
	Kit._bevel(bits,0,Vector3(.232,1.056,.230),Vector3(.139,.191,.055),.017)
	Kit._bevel(bits,7,Vector3(.232,1.044,.262),Vector3(.059,.066,.03),.006)
	Kit._bevel(bits,3,Vector3(0,.404,.211),Vector3(.647,.081,.023),.004)
	for x in [-.430,.430]:
		for y in [.123,.561,1.185,1.563]:
			# Front-face slotted screw heads, not painted circles.
			Kit._bevel(bits,1,Vector3(x,y,.233),Vector3(.033,.035,.016),.006)
			Kit._bevel(bits,2,Vector3(x,y,.241),Vector3(.020,.004,.0035),.001)
	for y in [.218,.251,.284]:
		for x in range(12):
			Kit._bevel(bits,2,Vector3(-.292+x*.053,y,.223),Vector3(.038,.012,.005),.002)
	for y in [.384,1.307]:
		Kit._bevel(bits,1,Vector3(-.478,y,.158),Vector3(.042,.125,.079),.009)
		Kit._bevel(bits,2,Vector3(.467,y,.160),Vector3(.048,.069,.066),.009)
	return Kit._finish("breaker-shell",bits)

static func _lever()->ArrayMesh:
	var bits:Dictionary={}
	Kit._bevel(bits,1,Vector3(0,0,.059),Vector3(.111,.071,.162),.009)
	Kit._bevel(bits,1,Vector3(0,-.022,.140),Vector3(.095,.088,.088),.011)
	Kit._bevel(bits,0,Vector3(0,-.039,.168),Vector3(.114,.090,.106),.013)
	for y in 4:
		Kit._bevel(bits,8,Vector3(0,-.066+y*.019,.219),Vector3(.092,.006,.005),.001)
	return Kit._finish("breaker-lever",bits)
