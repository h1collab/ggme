extends Node3D
## CC BY imported, skinned mesh. Only the wrapper controls chase position.
const FILE:="res://backrooms/field94_art/skinstealer_office.glb"
var actor:Node3D
var animation:AnimationPlayer
var skeleton:Skeleton3D
var active_clip:=""
var mesh_parts:=0
var textured_surfaces:=0

static func available()->bool:
	return ResourceLoader.exists(FILE,"PackedScene")

func build()->void:
	var asset:=ResourceLoader.load(FILE,"PackedScene") as PackedScene
	if asset==null: return
	actor=asset.instantiate() as Node3D
	actor.name="ImportedSkinstealer"
	actor.rotation.y=PI # Original asset faces +Z, Backrooms actors face -Z.
	actor.scale=Vector3.ONE*1.165
	add_child(actor)
	_gather(actor)
	if animation==null: return
	for clip in ["Idle","Walk","Run"]:
		if animation.has_animation(clip):
			animation.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	pose(0.,0.)
	animation.advance(0.)

func _gather(node:Node)->void:
	if node is AnimationPlayer: animation=node
	if node is Skeleton3D: skeleton=node
	if node is MeshInstance3D:
		mesh_parts+=1
		node.layers=2
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in node.mesh.get_surface_count():
			var original:=node.mesh.surface_get_material(i) as StandardMaterial3D
			if original==null: continue
			if original.albedo_texture!=null: textured_surfaces+=1
			var mat:=original.duplicate() as StandardMaterial3D
			var key:=original.resource_name.to_lower()
			if "skin" in key:
				mat.vertex_color_use_as_albedo=false
				mat.albedo_color=Color("cbd2ba")
				mat.roughness=.74
			elif "eye" in key:
				mat.albedo_texture=null
				mat.albedo_color=Color("23231d")
				mat.roughness=.43
			elif "shirt" in key:
				mat.vertex_color_use_as_albedo=false
				mat.albedo_color=Color("b5b19b")
			elif "suit" in key or "lapel" in key:
				mat.vertex_color_use_as_albedo=false
				mat.albedo_color=Color("79786e") if "suit" in key else Color("636259")
			node.set_surface_override_material(i,mat)
	for child in node.get_children(): _gather(child)

func pose(_t:float,pace:float)->void:
	if animation==null: return
	var clip:="Run" if pace>.70 else ("Walk" if pace>.10 else "Idle")
	if not animation.has_animation(clip): return
	var speed:=1.29 if clip=="Run" else (1.04 if clip=="Walk" else .85)
	if active_clip!=clip:
		active_clip=clip
		animation.play(clip,.17,speed)
