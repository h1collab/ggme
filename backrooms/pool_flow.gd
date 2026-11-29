extends Node3D

const WATER:=preload("res://backrooms/pool_water.gdshader")
const STREAM:=preload("res://backrooms/pool_stream.gdshader")
const N:=8
const HEIGHT:=-.104
const BASINS := [
	{"area":Rect2(15,9,12,12),"tap":Vector2(25.72,9.28),"dir":Vector2(0,1),"drain":Vector2(16.78,19.23),"pump":0},
	{"area":Rect2(3,33,12,12),"tap":Vector2(3.32,41.18),"dir":Vector2(1,0),"drain":Vector2(13.67,34.48),"pump":0},
	{"area":Rect2(33,33,12,12),"tap":Vector2(40.76,44.73),"dir":Vector2(0,-1),"drain":Vector2(43.04,34.12),"pump":1}
]
var water_materials: Array[ShaderMaterial]=[]
var stream_materials: Array[ShaderMaterial]=[]
var stream_nodes: Array[Node3D]=[]
var splash_motes: Array[MultiMeshInstance3D]=[]
var ring:=PackedVector4Array()
var ring_index:=0
var impulses:=0
var clock:=0.
var pumps:=0
var currents:=PackedFloat32Array([.36,.36,.36])
var advection:=PackedFloat32Array([0.,0.,0.])
var last_wake:=Vector2.INF
var motes_material: StandardMaterial3D
var steel: StandardMaterial3D
var rubber: StandardMaterial3D
var rim: StandardMaterial3D
var sources: Array[AudioStreamPlayer3D]=[]
var audible:=true

func _ready()->void:
	motes_material=_material("cadfda",.26)
	motes_material.emission_enabled=true;motes_material.emission=Color("599298");motes_material.emission_energy_multiplier=.24
	steel=_material("5f7476",.33,.64)
	rubber=_material("233437",.85)
	rim=_material("a5b2ae",.31,.47)
	for i in N: ring.append(Vector4(0,0,-100,0))
	for spec in BASINS: _basin(spec)
	_tick_uniforms()

func _material(hex:String,rough:float,metal:float=0.)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(hex);mat.roughness=rough;mat.metallic=metal
	return mat

func _basin(spec:Dictionary)->void:
	var area: Rect2=spec.area
	var tap: Vector2=spec.tap
	var dir: Vector2=spec.dir
	var drain: Vector2=spec.drain
	var source:=tap+dir*.59
	var plane:=PlaneMesh.new()
	plane.size=area.size-Vector2.ONE*.018
	plane.subdivide_width=35;plane.subdivide_depth=35
	var water:=MeshInstance3D.new();water.mesh=plane
	water.position=Vector3(area.get_center().x,HEIGHT,area.get_center().y)
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.extra_cull_margin=.1
	var mat:=ShaderMaterial.new();mat.shader=WATER
	mat.set_shader_parameter("head",source);mat.set_shader_parameter("mouth",drain)
	mat.set_shader_parameter("bounds",Vector4(area.position.x,area.position.y,area.end.x,area.end.y))
	mat.set_shader_parameter("flow_dir",(drain-source).normalized())
	water.material_override=mat;water_materials.append(mat);add_child(water)
	var outlet:=Node3D.new();outlet.position=Vector3(tap.x,0,tap.y)
	outlet.rotation.y=atan2(dir.x,dir.y);add_child(outlet)
	_box(outlet,Vector3(0,.25,-.21),Vector3(.85,.56,.42),steel)
	_box(outlet,Vector3(0,.535,-.19),Vector3(.90,.10,.46),rim)
	_box(outlet,Vector3(0,.335,.015),Vector3(.64,.25,.035),rubber)
	_box(outlet,Vector3(0,.435,.11),Vector3(.71,.075,.25),rim)
	_box(outlet,Vector3(0,.243,.065),Vector3(.73,.047,.164),steel)
	for x in [-.30,-.14,.14,.30]:
		_round(outlet,Vector3(x,.334,.032),.019,.016,rim,true)
	_box(outlet,Vector3(0,.331,.045),Vector3(.525,.086,.014),rubber)
	_spout(outlet)
	var strm:=ShaderMaterial.new();strm.shader=STREAM
	var edge:=outlet.get_child(outlet.get_child_count()-1) as MeshInstance3D
	edge.material_override=strm;edge.extra_cull_margin=.4;edge.sorting_offset=.05
	stream_materials.append(strm);stream_nodes.append(outlet)
	var dr:=Node3D.new()
	dr.position=Vector3(drain.x,-.385,drain.y);add_child(dr)
	_box(dr,Vector3.ZERO,Vector3(.69,.035,.59),rim)
	_box(dr,Vector3(0,.022,0),Vector3(.59,.020,.48),rubber)
	for j in 8: _box(dr,Vector3(-.257+j*.073,.037,0),Vector3(.032,.016,.475),steel)
	for x in [-1,1]:
		for z in [-1,1]: _round(dr,Vector3(x*.309,.02,z*.257),.023,.02,rim,false)
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
	var particle:=SphereMesh.new();particle.radius=.020;particle.height=.040;particle.radial_segments=5;particle.rings=3;particle.material=motes_material
	mm.mesh=particle;mm.instance_count=16
	var dots:=MultiMeshInstance3D.new();dots.multimesh=mm;dots.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dots);splash_motes.append(dots)
	dots.position=Vector3(source.x,HEIGHT,source.y)

func _box(parent:Node3D,p:Vector3,dim:Vector3,mat:Material)->void:
	var b:=BoxMesh.new();b.size=dim;b.material=mat
	var mesh:=MeshInstance3D.new();mesh.mesh=b;mesh.position=p;parent.add_child(mesh)

func _round(parent:Node3D,p:Vector3,r:float,h:float,mat:Material,front:bool)->void:
	var cy:=CylinderMesh.new();cy.height=h;cy.top_radius=r*.89;cy.bottom_radius=r;cy.radial_segments=8;cy.material=mat
	var node:=MeshInstance3D.new();node.mesh=cy;node.position=p
	if front: node.rotation.x=PI*.5
	parent.add_child(node)

func _spout(parent:Node3D)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 12:
		for i in 8:
			for d in [Vector2i.ZERO,Vector2i.DOWN,Vector2i.ONE,Vector2i.ZERO,Vector2i.ONE,Vector2i.RIGHT]:
				var u:=float(i+d.x)/8.;var v:=float(j+d.y)/12.
				var x: float=(u-.5)*(.52-.19*v)
				var pos:=Vector3(x,.335-.438*v*v,.060+.53*v)
				pos.y+=sin(u*PI)*.034
				st.set_uv(Vector2(u,v));st.add_vertex(pos)
	st.generate_normals()
	var mesh:=MeshInstance3D.new();mesh.mesh=st.commit()
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)

func _inside(p:Vector2)->int:
	for i in BASINS.size():
		if BASINS[i].area.has_point(p): return i
	return -1

func footfall(at:Vector2,power:float)->void:
	if _inside(at)<0: return
	ring[ring_index]=Vector4(at.x,at.y,clock,power)
	ring_index=(ring_index+1)%N
	impulses+=1

func update_water(dt:float,before:Vector2,after:Vector2,pressed:bool)->void:
	clock+=dt
	if _inside(after)>=0:
		if _inside(before)<0 or not last_wake.is_finite() or last_wake.distance_to(after)>(.62 if pressed else .72):
			var motion:=after-before
			var side:=motion.normalized().orthogonal()*(-.093 if impulses%2==0 else .093)
			var proposed:=after+side
			footfall(proposed if _inside(proposed)>=0 else after,.83 if pressed else .59)
			last_wake=after
	else: last_wake=Vector2.INF
	_tick_uniforms(dt)

func _tick_uniforms(dt:float=0.)->void:
	for i in water_materials.size():
		var spec: Dictionary=BASINS[i]
		var on:bool=(pumps & (1<<int(spec.pump)))!=0
		var target:=.94 if on else .36
		currents[i]=move_toward(currents[i],target,dt*.83)
		var strength:=currents[i]
		advection[i]+=dt*strength*.49
		var surf:=water_materials[i]
		surf.set_shader_parameter("clock",clock)
		surf.set_shader_parameter("impact",ring)
		surf.set_shader_parameter("pump",strength)
		surf.set_shader_parameter("advection",advection[i])
		stream_materials[i].set_shader_parameter("clock",clock)
		stream_materials[i].set_shader_parameter("force",strength)
		var mm:=splash_motes[i].multimesh
		for j in mm.instance_count:
			var t:=fposmod(clock*(1.9+.14*(j%3))+j*.147,1.)
			var angle:=j*2.39996
			var u:=Vector2(cos(angle),sin(angle))*(.07+.47*t)
			var y:=sin(t*PI)*(.123+.144*(j%4)/3.)*strength
			var k:=sin(t*PI)*(.34+.70*strength) if j<(15 if on else 8) else 0.
			mm.set_instance_transform(j,Transform3D(Basis.from_scale(Vector3.ONE*k),Vector3(u.x,y,u.y)))

func use_audio(sample:AudioStream)->void:
	for i in stream_nodes.size():
		var source:=AudioStreamPlayer3D.new()
		source.stream=sample;source.unit_size=2.1;source.max_distance=13.
		source.pitch_scale=.88+i*.07;source.max_db=-13.
		source.volume_db=-80
		stream_nodes[i].add_child(source);source.position=Vector3(0,.2,.32)
		source.play(float(i)*.51)
		sources.append(source)
	update_sound()

func update_sound()->void:
	for i in sources.size():
		var on:bool=(pumps & (1<<int(BASINS[i].pump)))!=0
		sources[i].volume_db=(-23. if on else -32.) if audible else -80.
