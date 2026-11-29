extends RefCounted

const ROOT := "res://backrooms/field94_art/"
const FILES := ["meadow.jpg","meadow_n.jpg","track.jpg","track_n.jpg","siding.jpg","siding_n.jpg","roof.jpg","roof_n.jpg","blades.png","day.jpg","dusk.jpg"]

static func present() -> bool:
	for key in FILES:
		if not ResourceLoader.exists(ROOT+key): return false
	return true

static func get_map(key: String) -> Texture2D:
	return ResourceLoader.load(ROOT+key,"Texture2D") as Texture2D

static func sky_material(s: Shader, enabled: bool) -> ShaderMaterial:
	var mat:=ShaderMaterial.new();mat.shader=s
	if enabled:
		mat.set_shader_parameter("day_photo",get_map("day.jpg"))
		mat.set_shader_parameter("dusk_photo",get_map("dusk.jpg"))
		mat.set_shader_parameter("use_photo",true)
	return mat
