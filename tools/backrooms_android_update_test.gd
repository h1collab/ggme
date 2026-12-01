extends SceneTree

const Checker=preload("res://backrooms/android_update.gd")
var checks:=0
var failures:=0

func _initialize()->void:
	call_deferred("_run")

func require(satisfied:bool, message:String)->void:
	checks+=1
	if not satisfied:
		failures+=1
		push_error(message)

func _body(code:Variant=59, name:Variant="1.10.5", notes:Variant="New flashlight settings.") -> PackedByteArray:
	return JSON.stringify({"schema":1,"package":Checker.PACKAGE,"channel":Checker.CHANNEL,"versionCode":code,"versionName":name,"notes":notes}).to_utf8_buffer()

func _run()->void:
	var real := root.get_node("BackroomsAndroidUpdate")
	require(real._request==null and real._card==null,"No network or UI on desktop/Switch")
	var updater := Checker.new()
	root.add_child(updater)
	updater._setup_ui()
	updater.set_screen(true,false)
	require(updater.installed_code>0,"Uses a packaged version code")
	var preset:=ConfigFile.new()
	require(preset.load("res://export_presets.cfg")==OK and preset.get_value("preset.0.options","version/code",0)==updater.installed_code,"Android export and packaged version code match")
	require(preset.get_value("preset.0.options","version/name","")==ProjectSettings.get_setting("application/config/version"),"Android version name matches")
	require(preset.get_value("preset.0.options","permissions/internet",false),"Export includes Internet permission")
	updater.installed_code=58
	var published:=Checker.parse_feed(FileAccess.get_file_as_bytes("res://updates/android-early-access.json"))
	require(not published.is_empty(),"Repository feed follows the Android Early Access schema")
	for invalid in ["", "not JSON", "null", "[]", "true", "{", " ".repeat(12001)]:
		require(Checker.parse_feed(invalid.to_utf8_buffer()).is_empty(),"Reject invalid or oversized JSON")
	for code in [-1,0,58.4,2147483648,"999",true,null]:
		require(Checker.parse_feed(_body(code)).is_empty(),"Reject invalid version code %s"%str(code))
	require(Checker.parse_feed(_body(59,"http://example.test")).is_empty(),"Reject unsafe version names")
	require(Checker.parse_feed(_body(59,"1.10.5","M".repeat(1201))).is_empty(),"Reject oversized notes")
	require(Checker.parse_feed(_body(59,"1.10.5",false)).is_empty(),"Reject non-string notes")
	require(Checker.parse_feed(_body().get_string_from_utf8().replace(Checker.PACKAGE,"other.app").to_utf8_buffer()).is_empty(),"Reject other packages")
	require(Checker.parse_feed(_body().get_string_from_utf8().replace(Checker.CHANNEL,"production").to_utf8_buffer()).is_empty(),"Reject other tracks")
	require(Checker.parse_feed(_body().get_string_from_utf8().replace('"schema":1','"schema":2').to_utf8_buffer()).is_empty(),"Reject unsupported schema")
	updater._response(HTTPRequest.RESULT_SUCCESS,200,[],_body(57))
	require(not updater._card.visible,"No prompt for older store build")
	updater._response(HTTPRequest.RESULT_SUCCESS,200,[],_body(58))
	require(not updater._card.visible,"No prompt for same build")
	updater._response(HTTPRequest.RESULT_SUCCESS,200,[],_body(59,"1.10.5","[url=https://other.test]plain text[/url]"))
	require(updater._card.visible and updater._heading.text.ends_with("1.10.5"),"Newer version immediately shows menu card")
	require(updater._notes.text.begins_with("[url="),"Remote notes remain literal plain text")
	updater._response(HTTPRequest.RESULT_SUCCESS,200,[],_body(59,"1.10.5","Fresh notes revised on GitHub"))
	require(updater._notes.text=="Fresh notes revised on GitHub","Editing notes refreshes same candidate")
	updater._response(HTTPRequest.RESULT_TIMEOUT,0,[],PackedByteArray())
	require(updater._card.visible,"Network failure preserves previously verified notice")
	updater._response(HTTPRequest.RESULT_SUCCESS,429,[],_body(75))
	require(updater.latest.versionCode==59,"Ignore HTTP rate-limit errors")
	updater._response(HTTPRequest.RESULT_SUCCESS,302,[],_body(75))
	require(updater.latest.versionCode==59,"Ignore redirects")
	updater._dismiss()
	require(not updater._card.visible,"Later dismisses this version")
	updater._response(HTTPRequest.RESULT_SUCCESS,200,[],_body(59))
	require(not updater._card.visible,"Polling does not reopen a dismissed version")
	updater._response(HTTPRequest.RESULT_SUCCESS,200,[],_body(60,"1.10.6"))
	require(updater._card.visible,"A newer version after dismissal does reopen the card")
	updater.set_screen(false,true)
	require(not updater._card.visible and updater._badge.visible,"Gameplay shows non-blocking banner; move and look aren't interrupted")
	updater.set_screen(false,false)
	require(not updater._card.visible and not updater._badge.visible,"No overlay during a cutscene")
	updater.set_screen(true,false)
	require(updater._card.visible,"Pause menu exposes the full release notes")
	updater._foreground=false
	updater._response(HTTPRequest.RESULT_SUCCESS,200,[],_body(61))
	require(updater.latest.versionCode==60,"Background response cannot change active UI")
	updater._foreground=true
	updater._response(HTTPRequest.RESULT_SUCCESS,200,[],_body(58))
	require(not updater._card.visible and updater.latest.is_empty(),"Reverting manifest withdraws offer")
	require(Checker.STORE_URL=="https://play.google.com/store/apps/details?id=com.zorixgames.backrooms.exitprotocol","Google Play destination is fixed and local")
	updater.queue_free()
	await process_frame
	print("ANDROID_UPDATE_TEST: %d checks; %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
