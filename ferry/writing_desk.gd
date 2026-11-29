extends Node3D

const WritingPaper = preload("res://ferry/writing_paper.gd")
const DESK_ASSET := "res://ferry/desk_asset/desk.gltf"
const PAPER_AT := Vector3(-.12,.921,.008)
const PEN_REST := Vector3(.345,.940,-.12)
var page: WritingPaper
var paper_view: SubViewport
var drawer: Node3D
var pen: Node3D
var envelope: Node3D
var flap: MeshInstance3D
var real_desk := false
var solved := false
var has_letter := false
var drawer_motion: Tween
var pen_motion: Tween
var letter_motion: Tween
var envelope_origin := Vector3.ZERO
var took_letter := false
signal drawer_opened
signal letter_lifted

func build(base: Dictionary) -> void:
	var materials:=base.duplicate()
	var wood:=StandardMaterial3D.new()
	wood.albedo_color=Color("#68513b")
	wood.roughness=.80
	materials["wood"]=wood
	drawer=Node3D.new()
	add_child(drawer)
	real_desk=_furniture()
	if not real_desk:
		_part(Vector3(0,.850,0),Vector3(1.48,.11,.83),materials.wood)
		for x in [-.61,.61]:
			for z in [-.31,.31]:
				_part(Vector3(x,.410,z),Vector3(.072,.82,.079),materials.pipe)
		_part(Vector3(0,.690,-.10),Vector3(1.31,.20,.56),materials.trim)
		_part(Vector3(.43,.675,.16),Vector3(.40,.101,.45),materials.wood,drawer)
		_part(Vector3(.43,.672,.391),Vector3(.40,.137,.048),materials.pipe,drawer)
		_part(Vector3(.43,.685,.429),Vector3(.18,.034,.031),materials.brass,drawer)
	_create_sheet(materials)
	_create_pen(materials)
	_create_envelope(materials)
	var lantern:=OmniLight3D.new()
	lantern.position=Vector3(-.23,1.46,.40)
	lantern.light_color=Color("#ffd6a2")
	lantern.omni_range=2.75
	lantern.light_energy=.81
	add_child(lantern)
	reset_desk()

func _furniture() -> bool:
	if not ResourceLoader.exists(DESK_ASSET,"PackedScene"): return false
	var src:=load(DESK_ASSET) as PackedScene
	if src==null: return false
	var model:=src.instantiate() as Node3D
	if model==null: return false
	var imported_drawer:=model.find_child("*drawer_01",true,false) as Node3D
	if not is_instance_valid(imported_drawer):
		model.free()
		return false
	model.scale=Vector3(.82,1.145,.89)
	add_child(model)
	imported_drawer.reparent(drawer,true)
	return true

func _create_sheet(m:Dictionary) -> void:
	_part(PAPER_AT+Vector3(0,-.017,0),Vector3(.738,.018,.493),m.paper_dark)
	paper_view=SubViewport.new()
	paper_view.size=Vector2i(900,570)
	paper_view.disable_3d=true
	add_child(paper_view)
	page=WritingPaper.new()
	page.size=Vector2(paper_view.size)
	paper_view.add_child(page)
	var paper_mesh:=QuadMesh.new()
	paper_mesh.size=Vector2(.687,.435)
	var sheet:=MeshInstance3D.new()
	sheet.mesh=paper_mesh
	sheet.position=PAPER_AT
	sheet.rotation.x=-PI*.5
	var surface:=StandardMaterial3D.new()
	surface.albedo_texture=paper_view.get_texture()
	surface.roughness=.88
	surface.emission_enabled=true
	surface.emission=Color("#817354")
	surface.emission_energy_multiplier=.08
	sheet.material_override=surface
	add_child(sheet)

func _create_pen(m:Dictionary) -> void:
	pen=Node3D.new()
	add_child(pen)
	_pen_segment(.071,.083,.009,.010,m.ink)
	_pen_segment(.126,.031,.011,.010,m.pipe)
	_pen_segment(.108,.007,.011,.011,m.brass)
	_pen_segment(.020,.031,.008,.002,m.brass)
	_part(Vector3(.010,0,.112),Vector3(.003,.005,.042),m.brass,pen)

func _pen_segment(z:float,length_:float,radius:float,tip:float,mat:Material) -> void:
	var bore:=CylinderMesh.new()
	bore.height=length_
	bore.top_radius=radius
	bore.bottom_radius=tip
	bore.radial_segments=14
	var node:=MeshInstance3D.new()
	node.mesh=bore
	node.rotation.x=PI*.5
	node.position.z=z
	node.material_override=mat
	pen.add_child(node)

func _create_envelope(m:Dictionary) -> void:
	envelope_origin=Vector3(.54,.688,.268)
	envelope=Node3D.new()
	add_child(envelope)
	_part(Vector3.ZERO,Vector3(.263,.012,.164),m.paper,envelope)
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex in [Vector3(-.128,.007,-.080),Vector3(0,.008,.041),Vector3(.128,.007,-.080)]:
		surface.set_normal(Vector3.UP)
		surface.add_vertex(vertex)
	flap=MeshInstance3D.new()
	flap.mesh=surface.commit()
	var paper:=StandardMaterial3D.new()
	paper.cull_mode=BaseMaterial3D.CULL_DISABLED
	paper.albedo_color=Color("#a78c5f")
	paper.roughness=.92
	flap.material_override=paper
	envelope.add_child(flap)
	var seal:=CylinderMesh.new()
	seal.top_radius=.025
	seal.bottom_radius=.024
	seal.height=.008
	seal.radial_segments=16
	var stamp:=MeshInstance3D.new()
	stamp.mesh=seal
	stamp.position=Vector3(0,.015,.021)
	stamp.material_override=m.band
	envelope.add_child(stamp)

func reset_desk() -> void:
	for anim in [drawer_motion,pen_motion,letter_motion]:
		if anim and anim.is_valid(): anim.kill()
	solved=false
	took_letter=false
	has_letter=false
	drawer.position.z=0
	envelope.position=envelope_origin
	envelope.rotation=Vector3.ZERO
	envelope.hide()
	pen.position=PEN_REST
	pen.rotation=Vector3.ZERO
	page.update_sheet("",false)
	paper_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func update_sheet(value:String,result:bool,write_animated:=false) -> void:
	var length_before:=page.entered.length()
	page.update_sheet(value,result)
	paper_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	if write_animated and value.length()>length_before: _stroke(value.length())
	if result and not solved:
		solved=true
		envelope.show()
		_drawer_slide()

func _drawer_slide() -> void:
	drawer_motion=create_tween()
	var roll:=drawer_motion.tween_method(_set_drawer_travel,0.0,.36,.79)
	roll.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	drawer_motion.tween_callback(_arrive_drawer)

func _set_drawer_travel(amount:float) -> void:
	drawer.position.z=amount
	if not took_letter: envelope.position=envelope_origin+Vector3(0,0,amount)

func _arrive_drawer() -> void:
	has_letter=true
	drawer_opened.emit()

func finish_drawer_motion() -> void:
	if drawer_motion and drawer_motion.is_valid(): drawer_motion.custom_step(1.0)

func _stroke(count:int) -> void:
	if pen_motion and pen_motion.is_valid(): pen_motion.kill()
	var point:=PAPER_AT+Vector3(-.274+float((count-1)%13)*.044,.024,.006+float((count-1)/13)*.057)
	pen.rotation.x=-.44
	pen_motion=create_tween()
	pen_motion.tween_property(pen,"position",point,.115).set_trans(Tween.TRANS_SINE)
	pen_motion.tween_property(pen,"position",point+Vector3(.025,.003,-.013),.175).set_trans(Tween.TRANS_SINE)
	pen_motion.tween_interval(.20)
	pen_motion.tween_property(pen,"position",PEN_REST,.24).set_trans(Tween.TRANS_CUBIC)
	pen_motion.parallel().tween_property(pen,"rotation",Vector3.ZERO,.24)

func lift_letter() -> bool:
	if not has_letter or took_letter: return false
	took_letter=true
	has_letter=false
	letter_motion=create_tween()
	var raised:=Vector3(.030,1.19,.43)
	letter_motion.tween_property(envelope,"position",raised,.61).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	letter_motion.parallel().tween_property(envelope,"rotation",Vector3(.73,0,-.12),.58).set_trans(Tween.TRANS_SINE)
	letter_motion.tween_interval(.37)
	letter_motion.tween_callback(func(): envelope.hide(); letter_lifted.emit())
	return true

func finish_letter_motion() -> void:
	if letter_motion and letter_motion.is_valid(): letter_motion.custom_step(2.0)

func _part(at:Vector3, extent:Vector3, mat:Material,parent:Node3D=null) -> MeshInstance3D:
	var shape:=BoxMesh.new()
	shape.size=extent
	var mesh:=MeshInstance3D.new()
	mesh.mesh=shape
	mesh.position=at
	mesh.material_override=mat
	(self if parent==null else parent).add_child(mesh)
	return mesh
