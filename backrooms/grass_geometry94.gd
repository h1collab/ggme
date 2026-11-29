extends Node3D
## Roots, taper, keel and thickness are geometry. The shader contains no image sampler.

const SHADER=preload("res://backrooms/grass94.gdshader")
const STEP:=9
const NEAR:=16.0
const FAR:=42.0

var material: ShaderMaterial
var detail_meshes: Array[ArrayMesh]=[]
var coarse_meshes: Array[ArrayMesh]=[]
var cells: Array[Dictionary]=[]
var last_cell:=Vector2(-999,-999)
var rng:=RandomNumberGenerator.new()
var build_z:=-110
var light_profile:=false

func generate(height: Callable, road: Callable, clearings: Array, station: Vector2) -> void:
	while not generate_batch(height,road,clearings,station,20): pass

func _initialize_meshes() -> void:
	rng.seed=9414167
	material=ShaderMaterial.new()
	material.shader=SHADER
	for v in 3:
		detail_meshes.append(_tuft(9,4,911+v*32))
		coarse_meshes.append(_tuft(6,2,911+v*32))
func generate_batch(height:Callable,road:Callable,clearings:Array,station:Vector2,rows:int)->bool:
	if material==null: _initialize_meshes()
	if build_z>=15: return true
	for z in range(build_z,mini(15,build_z+rows*STEP),STEP):
		for x in range(-54,55,STEP):
			var samples: Array[Transform3D]=[]
			var palette: Array[Color]=[]
			# Stratified seeds keep holdings independent without rows or a card silhouette.
			var density:=12 if light_profile else 18
			for sample in density*density:
				var cell:=Vector2(sample%density,floori(float(sample)/density))
				var p: Vector2=Vector2(x,z)+(cell+Vector2(rng.randf(),rng.randf()))*(float(STEP)/density)
				var road_dist: float=absf(p.x-road.call(p.y))
				if road_dist<2.78 or p.distance_to(station)<4.3: continue
				var inside:=false
				for c in clearings:
					if absf(p.x-c.x)<3.67 and absf(p.y-c.y)<3.14:
						inside=true
						break
				if inside: continue
				var band:=sin(p.x*.55+p.y*.23)*cos(p.y*.41-p.x*.25)
				if rng.randf()<(0.04+smoothstep(.20,.83,band)*.40): continue
				var tall:=smoothstep(.16,.80,sin(p.x*.26-p.y*.32)*.5+.5)
				var h:=rng.randf_range(.62,1.38)*lerpf(.73,1.20,tall)
				if road_dist<3.5: h*=lerpf(.60,.87,smoothstep(2.78,3.5,road_dist))
				var breadth:=rng.randf_range(.72,1.35)
				var basis:=Basis.from_scale(Vector3(breadth,h,breadth)).rotated(Vector3.UP,rng.randf()*TAU)
				samples.append(Transform3D(basis,Vector3(p.x,float(height.call(p))-.032,p.y)))
				palette.append(Color(rng.randf(),.22+tall*.58,rng.randf(),1))
			if samples.is_empty(): continue
			var variant:=posmod(x+2*z+int(z/STEP),3)
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_custom_data=true
			mm.mesh=coarse_meshes[variant]
			mm.instance_count=samples.size()
			for k in samples.size():
				mm.set_instance_transform(k,samples[k])
				mm.set_instance_custom_data(k,palette[k])
			var batch:=MultiMeshInstance3D.new()
			batch.multimesh=mm
			batch.material_override=material
			batch.extra_cull_margin=1.25
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			batch.visible=false
			add_child(batch)
			cells.append({"batch":batch,"center":Vector2(x,z)+Vector2.ONE*STEP*.5,"mode":-1,"variant":variant})
	build_z+=rows*STEP
	if build_z>=15:
		update_for(Vector2.ZERO,0.,0.)
		return true
	return false

func update_for(p: Vector2,dusk: float,clock: float) -> void:
	material.set_shader_parameter("walker",p)
	material.set_shader_parameter("dusk",dusk)
	material.set_shader_parameter("wind_clock",clock)
	if p.distance_squared_to(last_cell)<4.: return
	last_cell=p
	for cell in cells:
		var distance:=p.distance_to(cell.center)
		var mode: int=cell.mode
		var hi:=(12. if light_profile else NEAR) + (2.0 if mode==2 else 0.)
		var lo:=(32. if light_profile else FAR) + (2.0 if mode>0 else 0.)
		var target:=2 if distance<hi else (1 if distance<lo else 0)
		if target==mode: continue
		var batch: MultiMeshInstance3D=cell.batch
		var mm:=batch.multimesh
		batch.visible=target!=0
		if target>0:
			mm.mesh=detail_meshes[cell.variant] if target==2 else coarse_meshes[cell.variant]
			mm.visible_instance_count=-1 if target==2 else int(mm.instance_count*.74)
		cell.mode=target

func _tuft(count: int, segments: int, seed_value: int) -> ArrayMesh:
	var src:=RandomNumberGenerator.new()
	src.seed=seed_value
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in count:
		var a:=float(b)*2.39996+src.randf_range(-.29,.31)
		var out:=Vector3(cos(a),0,sin(a))
		var edge:=Vector3(-out.z,0,out.x)
		var k:=Vector3.UP
		var height:=src.randf_range(.092,.259) if b%3!=2 else src.randf_range(.20,.36)
		var width:=src.randf_range(.0059,.0135)
		var lean:=src.randf_range(.042,.215)
		var clump:=src.randf_range(.044,.20)
		var base:=out*clump + edge*src.randf_range(-.065,.055)
		var tint:=Color(src.randf_range(.27,.86),src.randf_range(.35,.90),src.randf_range(.27,.80),1)
		var last: Array[Vector3]=[]
		var centers:=Vector3.ZERO
		for i in segments:
			var t:=float(i)/float(segments)
			var center:=base+(k*height*t)+(out*lean*t*t)
			var midrib:=maxf(.0025,width*.34*(1.-t*.75))
			var wide:=width*(.75+.46*sin(t*PI))*pow(1.-t,.63)
			var normal:=(-out+k*(2.*lean*t/height)).normalized()
			var ring: Array[Vector3]=[center+edge*wide,center+normal*midrib,center-edge*wide,center-normal*midrib*.66]
			if i>0:
				for j in 4:
					var j2:=(j+1)%4
					var n: Vector3=((ring[j]+ring[j2])*.5-center).normalized()
					_face(st,last[j],last[j2],ring[j2],float(i-1)/segments,float(i-1)/segments,t,n,tint)
					_face(st,last[j],ring[j2],ring[j],float(i-1)/segments,t,t,n,tint)
			last=ring
			centers=center
		var tip:=base+k*height+out*lean
		for j in 4:
			var j2:=(j+1)%4
			var n:=((last[j]+last[j2])*.5-centers).normalized()
			var h:=float(segments-1)/segments
			_face(st,last[j],last[j2],tip,h,h,1.,n,tint)
	st.index()
	return st.commit()

func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,ha: float,hb: float,hc: float,n: Vector3,tint: Color) -> void:
	var v: Array[Vector3]=[a,b,c]
	var h: Array[float]=[ha,hb,hc]
	if (b-a).cross(c-a).dot(n)>0.0:
		v=[a,c,b]
		h=[ha,hc,hb]
	for i in 3:
		st.set_color(tint)
		st.set_normal(n)
		st.set_uv(Vector2(0.,h[i]))
		st.add_vertex(v[i])
