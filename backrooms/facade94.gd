extends MeshInstance3D

const FINISH=preload("res://backrooms/facade94.gdshader")
static var unit:=BoxMesh.new()
static var finishes:Dictionary={}
var batches:Dictionary={}
var count:=0
var window_count:=0

static func material(tint:String,mode:int)->ShaderMaterial:
	var key:=tint+str(mode)
	if not finishes.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=FINISH
		mat.set_shader_parameter("tint",Color(tint))
		mat.set_shader_parameter("finish",mode)
		finishes[key]=mat
	return finishes[key]

func _part(mat:Material,at:Vector3,size:Vector3,rot:Basis=Basis.IDENTITY)->void:
	if not batches.has(mat):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		batches[mat]=st
	var st:SurfaceTool=batches[mat]
	st.append_from(unit,0,Transform3D(rot*Basis.from_scale(size),at))
	count+=1

func _segment(mat:Material,a:Vector3,b:Vector3,width:float,depth:float)->void:
	var up:=(b-a).normalized()
	var forward:=Vector3.FORWARD if absf(up.dot(Vector3.FORWARD))<.9 else Vector3.UP
	var side:=up.cross(forward).normalized()
	var back:=side.cross(up)
	_part(mat,a.lerp(b,.5),Vector3(width,a.distance_to(b),depth),Basis(side,up,back))

func _window(at:Vector3,angle:float,mat:Dictionary,variant:int)->void:
	window_count+=1
	var rot:=Basis(Vector3.UP,angle)
	var a:Array[Array]=[
		[mat.gasket,Vector3(0,0,.005),Vector3(1.30,1.19,.069)],
		[mat.glass_alt if variant%3==1 else mat.glass,Vector3(0,0,.045),Vector3(1.07,.93,.035)],
		[mat.trim,Vector3(-.59,0,.069),Vector3(.11,1.11,.106)],
		[mat.trim,Vector3(.59,0,.069),Vector3(.11,1.11,.106)],
		[mat.trim,Vector3(0,.54,.072),Vector3(1.28,.105,.110)],
		[mat.trim,Vector3(0,-.53,.121),Vector3(1.32,.075,.233)],
		[mat.sill,Vector3(0,-.592,.067),Vector3(1.19,.061,.122)],
		[mat.trim,Vector3(0,.565,.124),Vector3(1.37,.045,.075)],
		[mat.trim,Vector3(0,-.018,.080),Vector3(1.10,.064,.043)],
		[mat.trim,Vector3(0,0,.080),Vector3(.044,1.052,.043)],
		[mat.gasket,Vector3(0,-.027,.104),Vector3(.078,.019,.011)]
	]
	for part in a: _part(part[0],at+rot*part[1],part[2],rot)

func build(style:int,bedroom:bool)->void:
	var trim:=material(["d3ceb4","c9c9b7","d7c7a9"][style],0)
	var dark_trim:=material(["958876","89948a","a29681"][style],0)
	var sill:=material("a39783",1)
	var stone:=material(["756d5f","777565","74665a"][style],1)
	var cement:=material("aaa392",1)
	var flashing:=material("55534e",4)
	var metal:=material(["756b59","626a64","776d5e"][style],4)
	var brick_a:=material(["895543","7d6051","884e40"][style],2)
	var brick_b:=material(["a26950","92715e","a16652"][style],2)
	var brick_c:=material(["765042","695646","75493d"][style],2)
	var bricks: Array[Material]=[brick_a,brick_b,brick_c]
	var m:Dictionary={"trim":trim,"sill":sill,"gasket":dark_trim,"glass":material("243537",3),"glass_alt":material("434134",3)}
	# Real projecting sill, jambs and shadow beads, with a separate dusty pane per unit.
	for side in [-1,1]:
		for i in 2:
			_window(Vector3(side*1.87,1.83+i*2.08,2.613),0.,m,i+side+style+1)
		for z in [-1.28,1.15]:
			_window(Vector3(side*3.12,3.91,z),side*PI*.5,m,style+side+1)
			if not bedroom: _window(Vector3(side*3.12,1.83,z),side*PI*.5,m,style+2)
		if not bedroom:
			_window(Vector3(side*1.60,1.83,-2.575),PI,m,style)
		if style==1:
			var shutter:=material("68715f",0)
			for leaf in [-1,1]:
				var x:float=side*1.87+leaf*.81
				_part(shutter,Vector3(x,1.83,2.641),Vector3(.26,1.06,.053))
				for y in [.341,-.352]:
					_part(metal,Vector3(x+leaf*.043,1.83+y,2.674),Vector3(.14,.034,.023))
				for blade in 7:
					_part(shutter,Vector3(x,1.48+blade*.114,2.673),Vector3(.205,.047,.021),Basis(Vector3.RIGHT,-.21))
		# Continuous projecting metal gutter over the wide wooden fascia. One downpipe per gable corner.
		_part(dark_trim,Vector3(side*3.277,5.105,0),Vector3(.131,.203,5.71))
		_part(metal,Vector3(side*3.387,5.143,0),Vector3(.167,.090,5.77))
		_part(metal,Vector3(side*3.448,5.187,0),Vector3(.043,.078,5.77))
		_part(flashing,Vector3(side*3.355,5.181,0),Vector3(.083,.031,5.55))
		var pipe_x:float=side*3.229
		var pipe_z:=2.47 if side==1 else -2.47
		_segment(metal,Vector3(side*3.372,5.155,pipe_z),Vector3(pipe_x,4.83,pipe_z),.093,.093)
		_segment(metal,Vector3(pipe_x,4.83,pipe_z),Vector3(pipe_x,.48,pipe_z),.088,.088)
		_segment(metal,Vector3(pipe_x,.49,pipe_z),Vector3(side*3.46,.30,pipe_z),.093,.093)
		for y in [1.48,3.29,4.47]:
			_part(flashing,Vector3(pipe_x,y,pipe_z),Vector3(.114,.033,.117))
		for joist in 9:
			_part(dark_trim,Vector3(side*3.181,5.045,-2.52+joist*.63),Vector3(.23,.072,.061))
		for z in [-2.679,2.679]:
			_part(trim,Vector3(side*3.087,2.66,z),Vector3(.146,4.84,.087))
			_segment(trim,Vector3(side*3.37,5.07,z*1.049),Vector3(0,6.781,z*1.049),.168,.103)
			_segment(dark_trim,Vector3(side*3.33,5.01,z*1.03),Vector3(0,6.69,z*1.03),.073,.057)
	if style==2:
		_part(dark_trim,Vector3(0,5.563,2.567),Vector3(.52,.238,.043))
		for louver in 4:
			_part(trim,Vector3(0,5.478+louver*.054,2.604),Vector3(.46,.032,.051),Basis(Vector3.RIGHT,-.32))
	# Siding starts above a real concrete plinth. Leave the old collision/height intact.
	_part(stone,Vector3(0,.154,0),Vector3(6.51,.445,5.43))
	_part(cement,Vector3(0,.385,0),Vector3(6.39,.073,5.32))
	_part(stone,Vector3(0,.145,3.04),Vector3(2.33,.28,.851))
	_part(cement,Vector3(0,.298,3.04),Vector3(2.37,.047,.868))
	_part(stone,Vector3(0,.059,3.56),Vector3(2.21,.115,.341))
	_part(cement,Vector3(0,.122,3.56),Vector3(2.25,.039,.365))
	# Alternating physical brick courses with visible set-back mortar and an iron flue.
	_part(sill,Vector3(2.02,6.435,-.48),Vector3(.455,1.62,.48))
	for row in 17:
		var y:=5.65+.097*row
		for j in 2:
			var width:=.231 if row%2==0 else (.278 if j==0 else .180)
			for side in [-1,1]:
				var bx:=1.767+.01+(width*.5 if j==0 else .48-width*.5)
				_part(bricks[(row*5+j*2+side+4+style)%3],Vector3(bx,y,-.48+side*.25),Vector3(width,.081,.034))
				var bz:=-.733+.01+(width*.5 if j==0 else .48-width*.5)
				_part(bricks[(row*7+j+side+4+style)%3],Vector3(2.02+side*.24,y,bz),Vector3(.035,.081,width))
	_part(flashing,Vector3(2.02,5.79,-.48),Vector3(.65,.032,.68),Basis(Vector3.FORWARD,-.46))
	_part(cement,Vector3(2.02,7.293,-.48),Vector3(.619,.110,.637))
	_part(flashing,Vector3(2.02,7.380,-.48),Vector3(.282,.115,.31))
	_part(stone,Vector3(2.02,7.445,-.48),Vector3(.231,.021,.255))
	_part(dark_trim,Vector3(0,6.765,0),Vector3(.185,.107,5.67))
	var assembled:=ArrayMesh.new()
	for layer in batches.values(): layer.commit(assembled)
	mesh=assembled
	batches.clear()
