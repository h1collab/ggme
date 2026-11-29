extends Node3D
## Original non-gory, fully modeled Level ! pursuer. Forward is local -Z.
const SURFACE=preload("res://backrooms/skinstealer.gdshader")
const FACE=preload("res://backrooms/skinstealer_face.svg")
const Photo=preload("res://backrooms/photo94.gd")
var shoulders:Array[Node3D]=[]
var elbows:Array[Node3D]=[]
var hips:Array[Node3D]=[]
var knees:Array[Node3D]=[]
var head:Node3D
var chest:Node3D
var mesh_parts:=0

func _material(c:String,mode:int,img:Texture2D)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=SURFACE
	mat.set_shader_parameter("tint",Color(c))
	mat.set_shader_parameter("finish",mode)
	mat.set_shader_parameter("detail",img)
	return mat

func _joint(parent:Node3D,point:Vector3)->Node3D:
	var n:=Node3D.new();n.position=point;parent.add_child(n)
	return n

func _piece(parent:Node3D,spec:Array,mat:Material,count:int=14)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for k in range(spec.size()-1):
		for i in count:
			for edge in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var r:Vector4=spec[k+edge.y]
				var u:=float(i+edge.x)/count
				var a:=u*TAU
				var direction:=Vector2(cos(a),sin(a))
				var shape:=1.+.045*cos(a*5.+(k+edge.y)*.63)
				var position:=Vector3(direction.x*r.y*shape,r.x,direction.y*r.z*shape+r.w)
				st.set_normal(Vector3(direction.x/maxf(.024,r.y),0.,direction.y/maxf(.024,r.z)).normalized())
				st.set_uv(Vector2(u,float(k+edge.y)/(spec.size()-1)))
				st.add_vertex(position)
	st.index()
	var piece:=MeshInstance3D.new();piece.mesh=st.commit()
	piece.layers=2
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	mesh_parts+=1
	return piece

func _trim(parent:Node3D,p:Vector3,dimensions:Vector3,mat:Material)->MeshInstance3D:
	var part:=MeshInstance3D.new();var geom:=BoxMesh.new();geom.material=mat;geom.size=dimensions
	part.mesh=geom;part.position=p;parent.add_child(part)
	part.layers=2
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_parts+=1
	return part

func build()->void:
	var weave:Texture2D=Photo.get_map("lobby_cover.jpg") if ResourceLoader.exists(Photo.ROOT+"lobby_cover.jpg") else FACE
	var fabric:=_material("716759",0,weave)
	var strip:=_material("96917b",0,weave)
	var pants:=_material("4e4e4b",0,weave)
	var leather:=_material("37332b",2,weave)
	var skin:=_material("cbbea9",1,FACE)
	var fold:=_material("554b41",0,weave)
	chest=_joint(self,Vector3(0,1.12,.02))
	_piece(chest,[
		Vector4(-.04,.10,.08,0),Vector4(.01,.18,.116,.01),Vector4(.11,.181,.103,0),Vector4(.27,.169,.124,-.018),
		Vector4(.48,.223,.147,-.04),Vector4(.61,.256,.139,-.057),Vector4(.70,.197,.107,-.049),Vector4(.74,.089,.081,-.048)
	],fabric,22)
	_trim(chest,Vector3(-.074,.606,-.173),Vector3(.063,.15,.027),fold).rotation.z=-.52
	_trim(chest,Vector3(.057,.593,-.171),Vector3(.058,.144,.025),strip).rotation.z=.62
	_trim(chest,Vector3(-.024,.315,-.165),Vector3(.016,.54,.016),strip).rotation.z=.052
	_trim(chest,Vector3(-.104,.482,-.178),Vector3(.115,.044,.017),strip).rotation.z=-.12
	_trim(chest,Vector3(.114,.222,-.135),Vector3(.104,.029,.016),leather).rotation.z=.14
	_piece(chest,[Vector4(.697,.084,.075,-.043),Vector4(.794,.067,.069,-.073),Vector4(.86,.068,.063,-.093)],skin)
	head=_joint(chest,Vector3(.023,.79,-.095))
	_piece(head,[
		Vector4(.014,.026,.035,-.027),Vector4(.039,.065,.079,-.018),Vector4(.09,.084,.089,-.009),Vector4(.156,.099,.100,-.001),
		Vector4(.22,.097,.092,.009),Vector4(.273,.081,.076,.017),Vector4(.309,.043,.043,.017),Vector4(.322,.007,.012,.013)
	],skin,28)
	_piece(head,[Vector4(.12,.012,.014,-.093),Vector4(.139,.022,.031,-.105),Vector4(.16,.014,.025,-.102),Vector4(.199,.010,.010,-.081)],skin,12)
	for i in 2:
		var side:float=-1. if i==0 else 1.
		var shoulder:=_joint(chest,Vector3(side*.206,.611,-.049))
		shoulders.append(shoulder)
		_piece(shoulder,[Vector4(-.383,.063,.073,.011),Vector4(-.301,.083,.086,0),Vector4(-.15,.090,.094,0),Vector4(-.043,.113,.103,0),Vector4(.071,.077,.077,.01)],fabric)
		var elbow:=_joint(shoulder,Vector3(0,-.35,.011))
		elbows.append(elbow)
		_piece(elbow,[Vector4(-.345,.04,.042,0),Vector4(-.293,.047,.06,.006),Vector4(-.139,.064,.064,.01),Vector4(.028,.07,.071,0)],fabric)
		_piece(elbow,[Vector4(-.45,.024,.031,-.014),Vector4(-.405,.043,.035,-.006),Vector4(-.346,.043,.04,0),Vector4(-.325,.031,.034,0)],skin)
		for f in 4:
			var x:float=(f-1.5)*.021
			var length:float=.062+.020*(1.-absf(f-1.5)*.44)
			_piece(elbow,[Vector4(-.442-length,.006,.007,-.019),Vector4(-.474,.010,.011,-.015),Vector4(-.442,.011,.013,-.008)],skin,8).position.x=x
		var hip:=_joint(self,Vector3(side*.103,1.11,.021))
		hips.append(hip)
		_piece(hip,[Vector4(-.556,.065,.075,0),Vector4(-.418,.078,.086,-.003),Vector4(-.191,.096,.103,.014),Vector4(.052,.115,.115,.01)],pants)
		var knee:=_joint(hip,Vector3(0,-.53,-.014))
		knees.append(knee)
		_piece(knee,[Vector4(-.470,.049,.051,0),Vector4(-.30,.064,.069,.028),Vector4(-.133,.076,.082,.015),Vector4(.045,.069,.076,0)],pants)
		_piece(knee,[Vector4(-.584,.044,.125,-.047),Vector4(-.554,.054,.137,-.054),Vector4(-.501,.059,.112,-.041),Vector4(-.439,.052,.055,0)],leather)
	pose(0.,0.)

func pose(t:float,pace:float)->void:
	var phase:=t*10.7
	chest.position.y=1.115+absf(sin(phase))*.035*pace
	chest.rotation=Vector3(-.20-pace*.17,-.092+sin(phase)*.105*pace,-.107+cos(phase)*.085*pace)
	head.rotation=Vector3(.037+cos(t*1.73)*.087,.099+cos(t*1.33)*.13,.19+cos(phase)*.061*pace)
	for i in 2:
		var s:float=-1. if i==0 else 1.
		var w:=sin(phase+i*PI)
		shoulders[i].rotation=Vector3(-.18+s*.15-w*.53*pace,s*.12,s*(.19+.06*pace))
		elbows[i].rotation.x=-.19+s*.067-maxf(0.,w)*.61*pace
		hips[i].rotation=Vector3(s*.075+w*.56*pace,s*.055,s*.098)
		knees[i].rotation.x=clampf(-w+.15,0.,1.)*.67*pace
