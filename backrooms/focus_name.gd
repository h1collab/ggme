extends RefCounted
## Screen-space focus for nearby objects. Never changes the existing interaction range.

const RANGE_SQ := 16.0
const WHITE := Color("fbfcff")

static func point_height(kind: String, zone: int) -> float:
	match kind:
		"exit", "field_exit", "field_house", "pool_exit", "court_exit", "field_secret_door": return 1.48
		"task": return 1.02 if zone == 0 else 1.46
		"report", "court_log", "window", "valve", "c324_console": return 1.22
		"field_task": return 1.13
		"pool_log", "c324_record": return .95
		_: return 1.15

static func radius(kind: String) -> float:
	match kind:
		"exit", "field_exit", "field_house", "pool_exit", "court_exit", "field_secret_door": return .53
		"task", "report", "court_log", "window", "valve", "c324_console": return .30
		_: return .21

static func label_for(item: Dictionary, zone: int) -> String:
	var i := int(item.get("i", 0))+1
	match str(item.get("kind", "")):
		"task": return ("Tape Recorder %02d" if zone == 0 else "Power Breaker %02d") % i
		"exit": return "Exit Door" if zone == 0 else "Lift 01"
		"report": return "Lift Audit"
		"field_task": return "Relay %02d" % i
		"field_house": return "House 01"
		"field_bedside": return "Nora’s Bedside Tape"
		"field_future": return "Future Recording"
		"field_exit": return "Broadcast Station 94"
		"valve": return "Pump Control %02d" % i
		"pool_log": return "Nora’s Recording"
		"pool_exit": return "Poolrooms Exit"
		"court_log": return "Night-Shift Directory"
		"window": return "Observation Window %02d" % i
		"court_exit": return "Service Door"
		"c324_record": return "Passenger Record %02d" % i
		"c324_console": return "Landing Relay"
	return str(item.get("focus_name", ""))

static func pick(cam: Camera3D, world: Node, origin: Vector2, omitted_records: int) -> String:
	var view := cam.get_viewport().get_visible_rect()
	var center := view.get_center()
	var best := INF
	var answer := ""
	for item: Dictionary in world.items:
		var kind := str(item.kind)
		if kind == "c324_record" and (omitted_records & (1 << int(item.i))) != 0: continue
		var at: Vector2 = item.at
		var diff := at-origin
		var distance_sq := diff.length_squared()
		if distance_sq > RANGE_SQ: continue
		var name := label_for(item, world.zone)
		if name.is_empty(): continue
		var center_3d := Vector3(at.x, world.ground(at)+point_height(kind,world.zone), at.y)
		var prop: Variant = item.get("recorder")
		if is_instance_valid(prop):
			center_3d = prop.global_position + Vector3.UP*.11
		if cam.is_position_behind(center_3d): continue
		var projected := cam.unproject_position(center_3d)
		var right := cam.global_transform.basis.x.normalized()
		var extent := cam.unproject_position(center_3d+right*radius(kind)).distance_to(projected)
		var tolerance := clampf(extent, view.size.y*.018, view.size.y*.072)
		var miss := projected.distance_to(center)
		if miss > tolerance: continue
		var score := miss/maxf(1.,tolerance)+distance_sq*.023
		if score >= best: continue
		# Don't show names through a wall; stop just outside prop colliders.
		var edge := at-diff.normalized()*minf(.50,sqrt(distance_sq)*.5)
		if not world.clear_line(origin,edge): continue
		best=score
		answer=name
	return answer
