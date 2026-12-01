extends CanvasLayer
## Read-only release feed. The only possible update destination is Google Play.

const FEED_URL := "https://raw.githubusercontent.com/h1collab/ggme/backrooms-android-update-check/updates/android-early-access.json"
const PACKAGE := "com.zorixgames.backrooms.exitprotocol"
const CHANNEL := "early_access"
const STORE_URL := "https://play.google.com/store/apps/details?id=" + PACKAGE
const MARKET_URL := "market://details?id=" + PACKAGE
const POLL_SECONDS := 30.0
const MAX_BYTES := 12000
const MAX_NOTES := 1200
const MAX_CODE := 2100000000
const FONT := preload("res://ferry/fonts/SourceSans3-Regular.otf")

var latest: Dictionary = {}
var installed_code := 0
var dismissed_code := 0
var _foreground := true
var _inflight := false
var _interactive := false
var _playing := false
var _request: HTTPRequest
var _timer: Timer
var _toast_for: Timer
var _card: PanelContainer
var _badge: Label
var _heading: Label
var _notes: Label
var _scroll: ScrollContainer
var _launch_problem: Label

func _ready() -> void:
	layer = 52
	installed_code = int(ProjectSettings.get_setting("application/config/android_version_code", 0))
	if not OS.has_feature("android") or installed_code <= 0:
		return
	_setup_ui()
	_request = HTTPRequest.new()
	_request.timeout = 6.0
	_request.max_redirects = 0
	_request.body_size_limit = MAX_BYTES
	_request.use_threads = true
	_request.request_completed.connect(_response)
	add_child(_request)
	_timer = Timer.new()
	_timer.wait_time = POLL_SECONDS
	_timer.ignore_time_scale = true
	_timer.timeout.connect(check_now)
	add_child(_timer)
	_timer.start()
	check_now.call_deferred()

static func _integer(value: Variant) -> int:
	if value is int and value > 0 and value <= MAX_CODE: return value
	# The Godot JSON parser represents numbers as floats.
	if value is float and is_finite(value) and value > 0 and value <= MAX_CODE and floor(value) == value:
		return int(value)
	return 0

static func parse_feed(body: PackedByteArray) -> Dictionary:
	if body.size() > MAX_BYTES or body.is_empty(): return {}
	var parser := JSON.new()
	if parser.parse(body.get_string_from_utf8()) != OK: return {}
	var data: Variant = parser.data
	if not data is Dictionary: return {}
	if _integer(data.get("schema")) != 1 or data.get("package") != PACKAGE or data.get("channel") != CHANNEL:
		return {}
	var code := _integer(data.get("versionCode"))
	var name: Variant = data.get("versionName")
	var notes: Variant = data.get("notes")
	if code <= 0 or not name is String or not notes is String: return {}
	if name.length() < 1 or name.length() > 32 or notes.length() > MAX_NOTES: return {}
	for character in name:
		if character not in "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ.-+":
			return {}
	# Notes use a plain Label: no BBCode, HTML, auto-links, or remote commands.
	return {"versionCode": code, "versionName": name, "notes": notes.strip_edges()}

func check_now() -> void:
	if not _foreground or _inflight or not is_instance_valid(_request): return
	# Ask for a fresh read without putting any player or device identifiers in the URL.
	var cache_bucket := int(floor(Time.get_unix_time_from_system()))
	var target := FEED_URL + "?poll=" + str(cache_bucket)
	_inflight = _request.request(target, ["Cache-Control: no-cache", "Accept: application/json"]) == OK

func _notification(what: int) -> void:
	if not is_instance_valid(_request): return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_foreground = false
		_timer.stop()
		_request.cancel_request()
		_inflight = false
	elif what == NOTIFICATION_APPLICATION_RESUMED and not _foreground:
		_foreground = true
		_timer.start()
		check_now.call_deferred()

func set_screen(interactive: bool, playing: bool) -> void:
	if _playing != playing and is_instance_valid(_badge):
		_badge.hide()
	_interactive = interactive
	_playing = playing
	_refresh()
	if _playing: _show_badge()

func _response(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_inflight = false
	if not _foreground or result != HTTPRequest.RESULT_SUCCESS or code != 200: return
	var candidate := parse_feed(body)
	if candidate.is_empty(): return
	if candidate.versionCode <= installed_code:
		latest.clear()
		_refresh()
		return
	var changed := latest != candidate
	latest = candidate
	_refresh()
	if changed: _show_badge()

func should_show() -> bool:
	return not latest.is_empty() and latest.versionCode > installed_code and latest.versionCode != dismissed_code

func _refresh() -> void:
	if not is_instance_valid(_card): return
	_card.visible = _interactive and should_show()
	if not _card.visible:
		if not should_show(): _badge.hide()
		return
	_heading.text = "UPDATE AVAILABLE  /  " + latest.versionName
	var message: String = latest.notes if not latest.notes.is_empty() else "A newer version is ready on Google Play."
	if _notes.text != message:
		_notes.text = message
		_scroll.set_deferred("scroll_vertical", 0)

func _show_badge() -> void:
	if not _playing or not should_show() or not is_instance_valid(_badge) or _badge.visible: return
	_badge.text = "UPDATE AVAILABLE  /  %s  ·  PAUSE TO VIEW" % latest.versionName
	_badge.show()
	_toast_for.start()

func _dismiss() -> void:
	dismissed_code = int(latest.get("versionCode", 0))
	_refresh()

func _open_store() -> void:
	_launch_problem.hide()
	if OS.shell_open(MARKET_URL) != OK and OS.shell_open(STORE_URL) != OK:
		_launch_problem.show()

func _label_at(node: Control, pixels: int, text_color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", text_color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(label)
	return label

func _setup_ui() -> void:
	var layout := Control.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_card = PanelContainer.new()
	layout.add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_card.offset_left = -433.0
	_card.offset_right = -28.0
	_card.offset_top = 34.0
	_card.offset_bottom = 224.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101b1a")
	style.border_color = Color("c49f63")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 17
	style.content_margin_right = 17
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	_card.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_card.add_child(box)
	_heading = _label_at(box, 23, Color("f5d994"))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(365, 66)
	box.add_child(_scroll)
	_notes = _label_at(_scroll, 19, Color("eef3e4"))
	_notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_launch_problem = _label_at(box, 17, Color("f5d994"))
	_launch_problem.text = "Open Google Play and search Backrooms: Exit Protocol."
	_launch_problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_launch_problem.hide()

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	for action in [["OPEN GOOGLE PLAY", _open_store], ["LATER", _dismiss]]:
		var button := Button.new()
		button.text = action[0]
		button.custom_minimum_size.y = 42
		button.add_theme_font_override("font", FONT)
		button.pressed.connect(action[1])
		actions.add_child(button)

	_badge = _label_at(layout, 18, Color("ffe6a9"))
	_badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_badge.offset_left = -365
	_badge.offset_right = 365
	_badge.offset_top = 16
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.add_theme_color_override("font_outline_color", Color("101715"))
	_badge.add_theme_constant_override("outline_size", 7)
	_toast_for = Timer.new()
	_toast_for.one_shot = true
	_toast_for.wait_time = 6.0
	_toast_for.timeout.connect(_badge.hide)
	add_child(_toast_for)
	_badge.hide()
	_card.hide()
