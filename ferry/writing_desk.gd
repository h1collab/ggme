extends Node3D

const WritingPaper = preload("res://ferry/writing_paper.gd")
var page: WritingPaper
var paper_view: SubViewport
var drawer: Node3D
var solved := false
const PAPER_AT := Vector3(.09,.921,.035)

func build(base: Dictionary) -> void:
	var materials:=base.duplicate()
	var wood:=StandardMaterial3D.new()
	wood.albedo_color=Color("#68513b")
	wood.roughness=.80
	materials["wood"]=wood
	_part(Vector3(0,.850,0),Vector3(1.48,.11,.83),materials.wood)
	for x in [-.61,.61]:
		for z in [-.31,.31]:
			_part(Vector3(x,.410,z),Vector3(.072,.82,.079),materials.pipe)
	_part(Vector3(0,.690,-.10),Vector3(1.31,.20,.56),materials.trim)
	drawer=Node3D.new()
	add_child(drawer)
	_part(Vector3(0,.675,.16),Vector3(.84,.101,.45),materials.wood,drawer)
	_part(Vector3(0,.672,.391),Vector3(.82,.137,.048),materials.pipe,drawer)
	_part(Vector3(0,.684,.429),Vector3(.20,.033,.030),materials.brass,drawer)
	_part(Vector3(-.13,.742,.27),Vector3(.28,.016,.15),materials.paper,drawer)
	_part(PAPER_AT+Vector3(0,-.012,0),Vector3(.712,.021,.49),materials.paper_dark)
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
	surface.emission_energy_multiplier=.12
	sheet.material_override=surface
	add_child(sheet)
	var pen:=_part(Vector3(.515,.930,-.173),Vector3(.016,.017,.23),materials.ink)
	pen.rotation.y=.17
	var lantern:=OmniLight3D.new()
	lantern.position=Vector3(.13,1.49,.40)
	lantern.light_color=Color("#ffd6a2")
	lantern.omni_range=2.75
	lantern.light_energy=.91
	add_child(lantern)
	update_sheet("",false)

func update_sheet(value:String,result:bool) -> void:
	page.update_sheet(value,result)
	paper_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	if solved!=result: drawer.position.z=.34 if result else 0.0
	solved=result

func _part(at:Vector3, extent:Vector3, mat:Material,parent:Node3D=null) -> MeshInstance3D:
	var shape:=BoxMesh.new()
	shape.size=extent
	var mesh:=MeshInstance3D.new()
	mesh.mesh=shape
	mesh.position=at
	mesh.material_override=mat
	(self if parent==null else parent).add_child(mesh)
	return mesh
