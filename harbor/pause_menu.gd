extends Control

const Metro = preload("res://harbor/metro_map.gd")
const ICE := Color("#a6dacf")
const WHITE := Color("#eaf1ea")
const SOFT := Color("#a2b9b6")
var game: Node3D
var metro: Control
var map_view: HBoxContainer
var jobs_view: VBoxContainer
var options_view: VBoxContainer
var tabs: Array[Button] = []
var district: Label
var objective: Label
var instructions: Label
var route_status: Label
var counters: Label
var abandon: Button
var clear_button: Button
var jobs: Array[Label] = []
var gfx: Button
var audio: Button
var split := 0
var alert: Label

func construct(scene: Node3D) -> void:
	game = scene
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var stage := ColorRect.new()
	stage.color = Color(0.027,0.055,0.071,0.965)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",42)
	margin.add_theme_constant_override("margin_right",42)
	margin.add_theme_constant_override("margin_top",30)
	margin.add_theme_constant_override("margin_bottom",24)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",15)
	margin.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",21)
	box.add_child(top)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_constant_override("separation",2)
	top.add_child(heading)
	_text(heading,"N E O N   H A R B O R",13,ICE)
	_text(heading,"CITY ATLAS",39,WHITE)
	var action := _button(top,"RETURN TO STREETS",game._toggle_pause,Vector2(214,44))
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation",9)
	box.add_child(strip)
	for i in range(3):
		var name: String = ["01   MAP","02   CONTRACTS","03   SETTINGS"][i]
		var tab := _button(strip,name,func() -> void: show_tab(i),Vector2(163,38))
		tab.toggle_mode = true
		tabs.append(tab)
	var line := HSeparator.new()
	box.add_child(line)
	var stack := Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(stack)

	map_view = HBoxContainer.new()
	map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_view.add_theme_constant_override("separation",21)
	stack.add_child(map_view)
	var area := PanelContainer.new()
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.add_theme_stylebox_override("panel",_panel_box(Color("#101e26"),Color("#375459"),6))
	map_view.add_child(area)
	metro = Metro.new()
	metro.custom_minimum_size = Vector2(325,290)
	metro.obstacles = game.city.obstacles
	metro.waypoint_selected.connect(game._set_waypoint)
	area.add_child(metro)
	var info := _card(map_view,Vector2(340,0))
	_text(info,"LOCATION",13,ICE)
	district = _text(info,"",27,WHITE)
	_text(info,"CURRENT CONTRACT",12,ICE)
	objective = _text(info,"",21,WHITE)
	instructions = _text(info,"",15,SOFT)
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instructions.custom_minimum_size.y = 46
	route_status = _text(info,"",14,ICE)
	route_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	route_status.custom_minimum_size.y = 42
	clear_button = _button(info,"CLEAR WAYPOINT",game._clear_waypoint,Vector2(0,38))
	abandon = _button(info,"ABANDON CONTRACT",game._abandon_from_map,Vector2(0,38))

	jobs_view = VBoxContainer.new()
	jobs_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	jobs_view.add_theme_constant_override("separation",13)
	stack.add_child(jobs_view)
	for i in range(3):
		var section := _card(jobs_view,Vector2(0,97))
		var title: String = game.TITLE[i]
		_text(section,title,23,WHITE)
		var detail := _text(section,"",15,SOFT)
		jobs.append(detail)

	options_view = VBoxContainer.new()
	options_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_child(options_view)
	var fields := _card(options_view,Vector2(0,300))
	_text(fields,"SETTINGS",27,WHITE)
	_text(fields,"Graphics keep native resolution. Performance reduces distant traffic and shadows.",15,SOFT)
	gfx = _button(fields,"GRAPHICS",_graphics,Vector2(310,43))
	audio = _button(fields,"AUDIO",_audio,Vector2(310,43))
	_button(fields,"SWITCH CAMERA",_camera,Vector2(310,43))
	_button(fields,"MODEL & MATERIAL CREDITS",_credits,Vector2(310,43))

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation",16)
	box.add_child(footer)
	counters = _text(footer,"",13,SOFT)
	counters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alert = _text(footer,"TAB / ESC  RETURN",13,ICE)
	show_tab(0)
	hide()

func show_tab(index: int) -> void:
	split = index
	map_view.visible = index==0
	jobs_view.visible = index==1
	options_view.visible = index==2
	for i in range(tabs.size()):
		tabs[i].set_pressed_no_signal(i==index)
	refresh()

func refresh() -> void:
	if game == null or metro == null:
		return
	metro.actor = game.car.position if game.driving else game.person.position
	metro.actor_heading = game.car_yaw if game.driving else game.facing
	metro.point = game._navigation_target()
	metro.path = game._navigation_path()
	metro.queue_redraw()
	district.text = game._district(metro.actor)
	objective.text = game.TITLE[game.contract].get_slice(" / ",1) if game.active else "Free roam"
	instructions.text = "Checkpoint %d of %d  /  %ds left" % [game.checkpoint_ix+1,game.route.size(),ceili(game.timer)] if game.active else "Primary routes and checkpoints are under Contracts."
	route_status.text = "Waypoint saved for after the contract." if game.active and game.waypoint is Vector3 else (
		"Waypoint  /  %d m away" % roundi(metro.actor.distance_to(game.waypoint)) if game.waypoint is Vector3 else "Tap or click the map to set a GPS waypoint.")
	clear_button.disabled = not game.waypoint is Vector3
	abandon.visible = game.active
	for i in range(jobs.size()):
		var tag := "  /  ACTIVE" if i==game.contract and game.active else ("  /  NEXT UP" if i==game.contract else "")
		var best := "  /  PB %.1fs"%game.records[i] if game.records[i]>0.0 else ""
		jobs[i].text = "%d checkpoints  /  %ds limit%s%s" % [game.ROUTES[i].size(),int(game.TIMES[i]),tag,best]
	counters.text = "PAUSED     /     %s     /     %d CR" % ["DRIVING" if game.driving else "ON FOOT",game.gold]
	alert.text = "TAP RETURN TO RESUME" if game.touch_enabled else "TAB / ESC  RETURN"
	gfx.text = "GRAPHICS  /  "+game.quality.MODES[game.quality.index]
	audio.text = "AUDIO  /  "+("MUTED" if game.pause_audio_muted else "ON")

func _graphics() -> void:
	game._toggle_quality()
	refresh()
func _audio() -> void:
	game.pause_audio_muted = not game.pause_audio_muted
	game.beep.volume_db = -80 if game.pause_audio_muted else -16
	refresh()
func _camera() -> void:
	game._toggle_camera()
func _credits() -> void:
	game._toggle_pause()
	game._toggle_credits()

func _text(parent: Control,value: String,size_px: int,color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",size_px)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label
func _panel_box(bg: Color,border: Color,radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style
func _button(parent: Control,label: String,callback: Callable,sz: Vector2) -> Button:
	var button := Button.new()
	button.custom_minimum_size = sz
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size",14)
	button.add_theme_color_override("font_color",WHITE)
	button.add_theme_color_override("font_pressed_color",Color("#0b211c"))
	button.add_theme_stylebox_override("normal",_panel_box(Color("#172b32"),Color("#365658"),5))
	button.add_theme_stylebox_override("hover",_panel_box(Color("#26464a"),Color("#74a59f"),5))
	button.add_theme_stylebox_override("pressed",_panel_box(ICE,ICE,5))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
func _card(parent: Control,min_size: Vector2) -> VBoxContainer:
	var sheet := PanelContainer.new()
	sheet.custom_minimum_size = min_size
	sheet.add_theme_stylebox_override("panel",_panel_box(Color("#11242d"),Color("#325058"),7))
	parent.add_child(sheet)
	var edge := MarginContainer.new()
	edge.add_theme_constant_override("margin_left",17)
	edge.add_theme_constant_override("margin_right",17)
	edge.add_theme_constant_override("margin_top",13)
	edge.add_theme_constant_override("margin_bottom",13)
	sheet.add_child(edge)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	edge.add_child(body)
	return body
