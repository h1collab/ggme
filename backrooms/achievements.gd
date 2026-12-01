extends Node
## Stable IDs shared with provider adapters. Local unlocks never depend on network.

signal unlocked(id: String)
const PATH := "user://backrooms-achievements.cfg"
const DEFINITIONS := [
	{"id":"first_exit","title":"First Exit","description":"Find the first way out of Level 0.","xp":1000,"hidden":false},
	{"id":"steel_door","title":"Steel Door","description":"Escape the red corridor through the steel door.","xp":2000,"hidden":false},
	{"id":"power_restored","title":"Power Restored","description":"Reset all three breakers in Level 1.","xp":2000,"hidden":false},
	{"id":"on_the_air","title":"On the Air","description":"Activate all three relays in Level 94.","xp":2000,"hidden":false},
	{"id":"below_the_surface","title":"Below the Surface","description":"Prime both pumps in Level 37.","xp":2000,"hidden":false},
	{"id":"floor_1000","title":"Floor 1000","description":"Complete the Floor 1000 ending.","xp":5000,"hidden":false},
	{"id":"dont_look_back","title":"Don't Look Back","description":"Turn toward the thing following you in the red corridor.","xp":3000,"hidden":true},
	{"id":"that_door_wasnt_there","title":"That Door Wasn't There","description":"Step inside the impossible room in House 01.","xp":5000,"hidden":true},
	{"id":"it_saw_you","title":"It Saw You","description":"Have your first encounter with a hostile entity.","xp":3000,"hidden":true},
	{"id":"you_never_left","title":"You Never Left","description":"Listen to the second call after the Floor 1000 ending.","xp":10000,"hidden":true},
]
var _earned: Dictionary = {}
var _dirty := false

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK: return
	for entry in DEFINITIONS:
		if bool(cfg.get_value("unlocked", entry.id, false)):
			_earned[entry.id]=true

func definition(id: String) -> Dictionary:
	for entry in DEFINITIONS:
		if entry.id==id: return entry
	return {}

func unlocked_ids() -> Array[String]:
	var ids: Array[String]=[]
	for entry in DEFINITIONS:
		if has_unlocked(entry.id): ids.append(entry.id)
	return ids

func has_unlocked(id: String) -> bool:
	return _earned.has(id)

func unlock(id: String) -> bool:
	if has_unlocked(id) or definition(id).is_empty(): return false
	_earned[id]=true
	_dirty=true
	flush()
	unlocked.emit(id)
	return true

func flush() -> void:
	if not _dirty: return
	var cfg := ConfigFile.new()
	for id in _earned.keys(): cfg.set_value("unlocked",id,true)
	var next := PATH+".next"
	if cfg.save(next)==OK and DirAccess.rename_absolute(next,PATH)==OK: _dirty=false

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST]: flush()
