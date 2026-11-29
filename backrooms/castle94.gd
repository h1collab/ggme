extends "res://backrooms/facade94.gd"
## A non-interactive horizon landmark. Geometry stays off the playable map.
var lamp_materials:Array[StandardMaterial3D]=[]
var tower_count:=0

func _lit_window(at:Vector3,size:Vector3,shade:String)->void:
	var amber:=StandardMaterial3D.new()
	amber.albedo_color=Color("262320")
	amber.roughness=.79
	amber.emission_enabled=true
	amber.emission=Color(shade)
	amber.emission_energy_multiplier=0.
	lamp_materials.append(amber)
	_part(amber,at,size)

func update_dusk(value:float)->void:
	var glow:=smoothstep(.21,.66,value)
	for mat in lamp_materials: mat.emission_energy_multiplier=glow*1.3

func _arch(stone:Material,shade:Material,at:Vector3,width:float,spring:float,depth:float)->void:
	var radius:=width*.5
	var pillar:=.25+width*.09
	for s in [-1.,1.]:
		_part(stone,at+Vector3(s*(radius+pillar*.5),spring*.5,0),Vector3(pillar,spring,depth))
	_part(shade,at+Vector3(0,spring*.5,-depth*.41),Vector3(width,spring,.10))
	var st:SurfaceTool
	if not batches.has(stone):
		st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(stone)
		batches[stone]=st
	else: st=batches[stone]
	var inner:=radius
	var outer:=radius+pillar
	for i in 12:
		var a:=PI*float(i)/12.
		var b:=PI*float(i+1)/12.
		var left:=Vector2(cos(a),sin(a))
		var right:=Vector2(cos(b),sin(b))
		var points:=PackedVector2Array([left*outer,right*outer,right*inner,left*inner])
		for k in [0,2,1,0,3,2]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(at+Vector3(points[k].x,spring+points[k].y,depth*.5))
	_part(shade,at+Vector3(0,spring+radius*.22,-depth*.43),Vector3(width*.94,radius*.45,.11))

func _battlements(at:Vector3,width:float,depth:float,lip:Material,crown:Material)->void:
	_part(lip,at+Vector3(0,-.12,0),Vector3(width+.31,.28,depth+.31))
	for face in [-1.,1.]:
		_part(lip,at+Vector3(0,.036,face*depth*.5),Vector3(width,.63,.40))
		_part(lip,at+Vector3(face*width*.5,.036,0),Vector3(.40,.63,depth))
		var n:=maxi(2,roundi(width/1.37))
		for i in n:
			_part(crown,at+Vector3((float(i)+.5)*width/n-width*.5,.66,face*depth*.5),Vector3(.68,.74,.54))
		n=maxi(2,roundi(depth/1.37))
		for i in n:
			_part(crown,at+Vector3(face*width*.5,.66,(float(i)+.5)*depth/n-depth*.5),Vector3(.54,.74,.68))

func _tower(at:Vector3,w:float,h:float,m:Dictionary,with_roof:bool=false)->void:
	tower_count+=1
	_part(m.wall,at+Vector3(0,h*.5,0),Vector3(w,h,w))
	_part(m.cap,at+Vector3(0,h-.45,0),Vector3(w+.19,.23,w+.19))
	for s in [-1.,1.]:
		for n in int(h/1.15):
			var y:=float(n)*1.15+.46
			_part(m.cap,at+Vector3(s*(w*.5-.2),y,w*.5),Vector3(.47 if n%2==0 else .35,.49,.19))
		for y in [h*.43,h*.72]:
			_part(m.slit,at+Vector3(0,y,s*(w*.5+.012)),Vector3(.39,1.53,.038))
			_part(m.slit,at+Vector3(s*(w*.5+.012),y,0),Vector3(.038,1.53,.39))
	_battlements(at+Vector3(0,h,0),w,w,m.cap,m.wall)
	if with_roof:
		var cone:=CylinderMesh.new()
		cone.top_radius=.065;cone.bottom_radius=w*.73;cone.height=w*1.03
		cone.radial_segments=8;cone.rings=0;cone.material=m.roof
		var top:=MeshInstance3D.new();top.mesh=cone;top.position=at+Vector3(0,h+.6+cone.height*.5,0)
		top.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(top)
		_part(m.cap,at+Vector3(0,h+cone.height+.88,0),Vector3(.12,.66,.12))
	else:
		_part(m.slit,at+Vector3(0,h-.84,w*.5+.025),Vector3(.51,.78,.043))

func _weathered(tint:String)->ShaderMaterial:
	var result:=material(tint,1).duplicate() as ShaderMaterial
	result.set_shader_parameter("scale",.34)
	return result

func assemble(roof:Material)->void:
	var stone:=_weathered("595a54")
	var cap:=_weathered("777366")
	var old_stone:=_weathered("444941")
	var slate:=_weathered("211e1b")
	var stone_shadow:=_weathered("202720")
	var m:Dictionary={"wall":stone,"cap":cap,"slit":stone_shadow,"roof":roof}
	# Terraced foundation sinks into the hill; a raised rear keep breaks the skyline.
	_part(old_stone,Vector3(0,-3.34,0),Vector3(25.,7.5,12.2))
	_part(stone,Vector3(-.4,3.21,1.47),Vector3(21.3,6.3,5.85))
	_part(cap,Vector3(-.4,2.65,4.43),Vector3(21.5,.18,.28))
	_battlements(Vector3(-.4,6.39,1.47),21.1,5.6,stone,cap)
	_part(old_stone,Vector3(1.8,6.1,-2.7),Vector3(9.3,12.2,6.02))
	_battlements(Vector3(1.8,12.16,-2.7),9.3,6.02,stone,cap)
	_tower(Vector3(-10.1,0.,2.35),3.6,8.9,m,false)
	_tower(Vector3(10.0,0.,2.35),4.15,9.95,m,false)
	_tower(Vector3(-6.2,0.,-3.45),3.7,11.4,m,true)
	_tower(Vector3(5.9,0.,-4.25),4.3,13.85,m,true)
	_part(slate,Vector3(-.65,1.49,4.41),Vector3(2.50,2.98,.16))
	_part(slate,Vector3(-.65,3.08,4.42),Vector3(1.98,.41,.15))
	_arch(cap,slate,Vector3(-.65,.14,4.54),2.55,2.38,.53)
	for i in 7:
		var x:=float(i-3)*2.19
		if i!=3: _part(stone_shadow,Vector3(x,4.68,4.41),Vector3(.46,1.41,.07))
	_lit_window(Vector3(.25,10.21,.345),Vector3(.38,1.19,.055),"eeb971")
	_lit_window(Vector3(2.96,10.21,.345),Vector3(.38,1.19,.055),"f5c48a")
	_lit_window(Vector3(10.0,7.165,4.482),Vector3(.25,1.19,.062),"d49a5d")
	# Thin horizontal courses, staggered broad vertical seams and gate approach.
	for i in 7:
		var y:=.63+float(i)*.735
		for side in [-1.,1.]:
			_part(old_stone,Vector3(side*5.65-.39,y,4.41),Vector3(6.9,.055,.075))
			for k in 4:
				var x:float=side*(2.78+k*1.78+(i%2)*.47)-.38
				_part(old_stone,Vector3(x,y+.33,4.405),Vector3(.051,.65,.066))
	for j in 5:
		_part(old_stone,Vector3(-.65,.17-float(j)*.12,4.8+float(j)*.472),Vector3(3.25,.51,.68))
	var assembled:=ArrayMesh.new()
	for layer in batches.values(): layer.commit(assembled)
	mesh=assembled
	batches.clear()
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
