extends Node3D
## Model controller only. The existing Level 1 patrol still owns position,
## heading, detection, collision and the capture radius.
const SCENE_PATH: String = "res://backrooms/models/skinstealer.glb"
const WATCH: StringName = &"Watch"
const PATROL: StringName = &"Patrol"
const PURSUIT: StringName = &"Pursuit"
var locomotion: AnimationPlayer
var rig: Skeleton3D
var active_clip: StringName = &""

func _init() -> void:
	name = "SkinstealerPatrol"
	# The rig and its texture are loaded only when Level 1 (zone 2) is built.
	var asset := load(SCENE_PATH) as PackedScene
	if asset == null:
		push_error("Level 1 Skinstealer model was not packaged")
		return
	var character := asset.instantiate() as Node3D
	add_child(character)
	# The glTF importer may leave albedo vertex colors disabled on the first
	# primitive of a model. Explicitly apply the local, painted PBR material.
	var bodies := character.find_children("*", "MeshInstance3D", true, false)
	if not bodies.is_empty():
		var body := bodies[0] as MeshInstance3D
		var source := body.mesh.surface_get_material(0) as StandardMaterial3D
		if source != null:
			var painted := source.duplicate() as StandardMaterial3D
			painted.vertex_color_use_as_albedo = true
			painted.vertex_color_is_srgb = false
			body.set_surface_override_material(0,painted)
	var skeletons := character.find_children("*", "Skeleton3D", true, false)
	var players := character.find_children("*", "AnimationPlayer", true, false)
	if not skeletons.is_empty(): rig = skeletons[0] as Skeleton3D
	if not players.is_empty(): locomotion = players[0] as AnimationPlayer
	if not is_instance_valid(rig) or not is_instance_valid(locomotion):
		push_error("Level 1 Skinstealer scene is missing its skeleton or motion clips")
		return
	for clip in [WATCH, PATROL, PURSUIT]:
		if locomotion.has_animation(clip):
			locomotion.get_animation(clip).loop_mode = Animation.LOOP_LINEAR

func _ready() -> void:
	set_gait(0.0)

func set_gait(pace: float) -> void:
	if not is_instance_valid(locomotion): return
	var clip := WATCH if pace < .08 else (PURSUIT if pace > .68 else PATROL)
	if not locomotion.has_animation(clip): return
	if active_clip != clip:
		locomotion.play(clip, .16 if clip == PURSUIT else .24)
		active_clip = clip
	locomotion.speed_scale = 1.0 if clip == WATCH else (clampf(pace / .89, .78, 1.22) if clip == PURSUIT else clampf(pace / .44, .71, 1.23))
