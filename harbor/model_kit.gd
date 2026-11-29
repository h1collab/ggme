extends RefCounted
## Imported models are packed locally by Godot; the game never contacts Sketchfab.
const ROOT := "res://harbor/imported/"
const SLOTS := ["coupe", "lamp", "container", "signal", "spruce", "broadleaf", "walker", "sedan", "compact"]
var models: Dictionary = {}

func load_models() -> void:
	for slot in SLOTS:
		for ext in [".glb",".gltf"]:
			var path: String = ROOT + str(slot) + "/scene" + str(ext)
			if ResourceLoader.exists(path,"PackedScene"):
				var scene := load(path) as PackedScene
				if scene != null:
					models[slot] = scene
					break

func place(slot: String, dimensions: Vector3) -> Node3D:
	if not models.has(slot):
		return null
	var scene := models[slot] as PackedScene
	var raw := scene.instantiate() as Node3D
	if raw == null:
		return null
	var wrapper := Node3D.new()
	var pivot := Node3D.new()
	wrapper.add_child(pivot)
	pivot.add_child(raw)
	var bounds: AABB = _measure(raw,Transform3D.IDENTITY)
	if not bounds.has_volume():
		wrapper.free()
		return null
	var yaw := 0.0
	if slot == "coupe":
		# This Sketchfab coupe faces +Z, while the driving rig faces -Z.
		yaw = PI + (PI*0.5 if bounds.size.x > bounds.size.z else 0.0)
	if slot in ["sedan","compact"]:
		yaw = PI*0.5 if bounds.size.x > bounds.size.z else 0.0
		var light_hint: Variant = _front_marker(raw,Transform3D.IDENTITY)
		var marker: Vector3 = light_hint if light_hint is Vector3 else bounds.get_center()+Vector3.BACK
		if (Basis(Vector3.UP,yaw)*(marker-bounds.get_center())).z > 0:
			yaw += PI
	if slot == "walker":
		yaw = PI
	if slot == "container" and bounds.size.x < bounds.size.z:
		yaw = PI*0.5
	pivot.rotation.y = yaw
	var rotated := Transform3D(Basis(Vector3.UP,yaw),Vector3.ZERO) * bounds
	var center := rotated.get_center()
	if slot == "container":
		pivot.scale = dimensions / rotated.size
	else:
		var target := dimensions.z / rotated.size.z if slot in ["coupe","sedan","compact"] else dimensions.y / rotated.size.y
		pivot.scale = Vector3.ONE * target
	# Align the asset footprint to the same collision origin as the old prop.
	pivot.position = -Vector3(center.x,rotated.position.y,center.z) * pivot.scale
	if slot == "walker":
		# The pinned FBX rig binds its vertical axis through the skeleton.
		# The static AABB is in mesh bind space, not standing world space.
		# 10.309 bind units × 0.167286 authored armature scale = 1.7246 m.
		pivot.scale = Vector3.ONE * (dimensions.y/1.7246)
		pivot.position = Vector3.ZERO
	wrapper.set_meta("sketchfab_slot",slot)
	return wrapper

func _measure(node: Node, ancestor: Transform3D) -> AABB:
	var transform := ancestor
	if node is Node3D:
		transform = ancestor * node.transform
	var bbox := AABB()
	if node is MeshInstance3D and node.mesh != null:
		bbox = transform * node.get_aabb()
	for child in node.get_children():
		var portion := _measure(child,transform)
		if portion.has_volume():
			bbox = bbox.merge(portion) if bbox.has_volume() else portion
	return bbox


func _front_marker(node: Node, ancestor: Transform3D) -> Variant:
	var transform := ancestor
	if node is Node3D:
		transform *= node.transform
		var key := str(node.name).to_lower().replace("_","").replace("-","")
		if (key.contains("headlight") or key.contains("frontlight")) and node is MeshInstance3D:
			return transform * node.get_aabb().get_center()
	for child in node.get_children():
		var point: Variant = _front_marker(child,transform)
		if point is Vector3: return point
	return null
