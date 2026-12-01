extends RefCounted
## Public, SDK-free configuration. The licensed exporter must supply switch_port.
const FEATURE := "switch_port"
const DEAD_ZONE := 0.19
const MOVE_X := JOY_AXIS_LEFT_X
const MOVE_Y := JOY_AXIS_LEFT_Y
const LOOK_X := JOY_AXIS_RIGHT_X
const LOOK_Y := JOY_AXIS_RIGHT_Y
# Godot's face-button names describe positions, not Nintendo button labels.
const CONFIRM := JOY_BUTTON_B # east = Nintendo A
const BACK := JOY_BUTTON_A # south = Nintendo B
const MAP := JOY_BUTTON_Y # north = Nintendo X
const LIGHT := JOY_BUTTON_X # west = Nintendo Y
const SPRINT := JOY_BUTTON_LEFT_SHOULDER
const PAUSE := JOY_BUTTON_START

static func enabled() -> bool:
	return OS.has_feature(FEATURE) or "--switch-preview" in OS.get_cmdline_user_args()

static func deadzone(raw: Vector2) -> Vector2:
	var strength := raw.length()
	if strength <= DEAD_ZONE: return Vector2.ZERO
	return raw / strength * clampf((strength - DEAD_ZONE) / (1.0 - DEAD_ZONE), 0.0, 1.0)

static func stick(device: int, x: JoyAxis, y: JoyAxis) -> Vector2:
	if device < 0: return Vector2.ZERO
	return deadzone(Vector2(Input.get_joy_axis(device, x), Input.get_joy_axis(device, y)))

static func scale_for(pixels: Vector2) -> float:
	return clampf(sqrt(921600.0 / maxf(1.0, pixels.x * pixels.y)), 0.5, 1.0)
