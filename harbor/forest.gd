extends RefCounted
## Trees share mesh and material data. Chunked instancing lets Mobile cull groups.
var placements: Dictionary = {}
var actual_counts := {"spruce":0,"broadleaf":0}
var draw_batches := 0

func queue_tree(slot: String, at: Vector3, height: float, yaw: float) -> void:
	var key := Vector2i(floori(at.x/52.0),floori(at.z/52.0))
	if not placements.has(slot):
		placements[slot] = {}
	if not placements[slot].has(key):
		placements[slot][key] = []
	placements[slot][key].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*height),at))

func build(city: Node3D, kit: RefCounted) -> void:
	for slot in placements:
		var source: Node3D = kit.place(slot,Vector3.ONE)
		if source == null:
			_fallback(city, slot)
			continue
		var parts: Array[Dictionary] = []
		_collect(source,Transform3D.IDENTITY,parts)
		if parts.is_empty():
			source.free()
			continue
		for key in placements[slot]:
			var chunk: Array = placements[slot][key]
			actual_counts[slot] += chunk.size()
			var shadow := false # Leaf cards remain visible without shadow-map overdraw.
			for p in parts:
				var item := MultiMesh.new()
				item.transform_format = MultiMesh.TRANSFORM_3D
				item.mesh = p["mesh"]
				item.instance_count = chunk.size()
				for j in chunk.size():
					item.set_instance_transform(j,chunk[j]*p["transform"])
				var model := MultiMeshInstance3D.new()
				model.name = "Woodland_"+str(slot)
				model.multimesh = item
				model.material_override = p["material"]
				model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				city.add_child(model)
				draw_batches += 1
		source.free()

func _collect(node: Node, ancestor: Transform3D, out: Array[Dictionary]) -> void:
	var transform := ancestor
	if node is Node3D:
		transform *= node.transform
	if node is MeshInstance3D and node.mesh:
		var copy_mesh := node.mesh.duplicate() as Mesh
		for surface in copy_mesh.get_surface_count():
			var source := node.get_active_material(surface) as BaseMaterial3D
			if source == null:
				continue
			var mat := source.duplicate() as BaseMaterial3D
			if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.45
			copy_mesh.surface_set_material(surface,mat)
		out.append({"mesh":copy_mesh,"transform":transform,"material":null})
	for child in node.get_children():
		_collect(child,transform,out)

# Editor-only preview if downloaded assets aren't present. CI requires both real models.
func _fallback(city: Node3D, slot: String) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.019
	trunk.bottom_radius = 0.035
	trunk.height = 0.73
	trunk.radial_segments = 6
	trunk.material = city.materials["wood"]
	var crowns: PrimitiveMesh = CylinderMesh.new() if slot == "spruce" else SphereMesh.new()
	if crowns is CylinderMesh:
		crowns.top_radius = 0.034
		crowns.bottom_radius = 0.23
		crowns.height = 0.68
		crowns.radial_segments = 9
	else:
		crowns.radius = 0.28
		crowns.height = 0.67
		crowns.radial_segments = 10
		crowns.rings = 5
	crowns.material = city.materials["leaf"]
	for key in placements[slot]:
		var chunk: Array = placements[slot][key]
		for i in range(2):
			var item := MultiMesh.new()
			item.transform_format = MultiMesh.TRANSFORM_3D
			item.mesh = trunk if i==0 else crowns
			item.instance_count = chunk.size()
			var lift := Transform3D(Basis.IDENTITY,Vector3.UP*(0.365 if i==0 else 0.66))
			for j in chunk.size():
				item.set_instance_transform(j,chunk[j]*lift)
			var model := MultiMeshInstance3D.new()
			model.multimesh = item
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			city.add_child(model)
