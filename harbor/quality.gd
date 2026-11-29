extends RefCounted

const MODES := ["PERFORMANCE","NATIVE","ULTRA 4K"]
const UHD := Vector2i(3840,2160)
const CONFIG := "user://graphics.cfg"
var index := 1

func load_choice(on_phone: bool) -> void:
	var settings := ConfigFile.new()
	var preferred := 0 if on_phone else 1
	if settings.load(CONFIG)==OK:
		preferred = int(settings.get_value("graphics","profile",preferred))
	index = clampi(preferred,0,2)

func save_choice() -> void:
	var settings := ConfigFile.new()
	settings.set_value("graphics","profile",index)
	settings.save(CONFIG)

func apply(scene: Node3D, request_window: bool = true) -> String:
	var win: Window = scene.get_window()
	var view := scene.get_viewport()
	var perf := index==0
	var compat := RenderingServer.get_current_rendering_method()=="gl_compatibility"
	view.scaling_3d_scale = 1.0
	view.use_taa = false
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	view.msaa_3d = Viewport.MSAA_DISABLED if perf else (Viewport.MSAA_4X if index==2 and not compat else Viewport.MSAA_2X)
	view.texture_mipmap_bias = 0.0 if perf else -0.25
	view.positional_shadow_atlas_size = 0 if perf else 1024
	scene.city.apply_graphics_budget(index)
	scene.cam.far = 485.0 if perf else 990.0
	Engine.max_fps = 60
	if index==2 and request_window and DisplayServer.get_name()!="headless" and not OS.has_feature("mobile"):
		var screen_size := DisplayServer.screen_get_size(win.current_screen)
		if screen_size.x>=UHD.x and screen_size.y>=UHD.y:
			win.mode = Window.MODE_FULLSCREEN
	if index == 2 and (win.size.x<UHD.x or win.size.y<UHD.y):
		return "ULTRA  ·  Native display resolution (below 4K)"
	return MODES[index]+"  ·  Native rendering"
