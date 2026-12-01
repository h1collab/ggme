extends Node
## Passes previously earned gameplay keys to the optional Android singleton; no
## Android configuration or account is required to earn or keep a local reward.

const NATIVE_NAME := &"BackroomsPlayGamesNative"
const RETRY_SECONDS := 5.0
var _native: Object
var _achievements: Node


func _ready() -> void:
	if not Engine.has_singleton(NATIVE_NAME):
		return
	_native = Engine.get_singleton(NATIVE_NAME)
	if not is_configured():
		return
	_achievements = get_node_or_null("/root/BackroomsAchievements")
	if not is_instance_valid(_achievements):
		return
	_achievements.connect(&"unlocked", _on_unlocked)
	var retry := Timer.new()
	retry.name = "PlayGamesSyncRetry"
	retry.wait_time = RETRY_SECONDS
	retry.process_mode = Node.PROCESS_MODE_ALWAYS
	retry.timeout.connect(_sync)
	add_child(retry)
	retry.start()
	_sync()


func is_configured() -> bool:
	return is_instance_valid(_native) and bool(_native.call(&"isConfigured"))


func status_text() -> String:
	if not is_configured():
		return "Not configured in this build"
	if not _native.has_method(&"getStatus"):
		return "Status unavailable in this build"
	return str(_native.call(&"getStatus"))


func open_achievements() -> bool:
	if not is_configured():
		return false
	_native.call(&"openAchievements")
	return true


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN] and is_node_ready():
		_sync()


func _on_unlocked(_id: String) -> void:
	_sync()


func _sync() -> void:
	if not is_instance_valid(_native) or not is_instance_valid(_achievements):
		return
	var earned: Array = _achievements.call(&"unlocked_ids")
	_native.call(&"syncUnlocked", ",".join(PackedStringArray(earned)))
