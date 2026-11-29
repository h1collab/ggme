extends Node3D

const SPRITE = preload("res://backrooms/smiler0.svg")
const SURFACE = preload("res://backrooms/smiler0.gdshader")
const TRIGGER := Rect2(8.75,15.15,6.4,5.7)
const MARK := Vector3(28.8,1.46,18.04)
const BEAM_SECONDS:=2.85
const SHOW_AFTER:=2.55
const GROUP_TICKS:=[.11,.57,1.03,1.49,1.95]

var triggered:=false
var dismissed:=false
var running_time:=0.
var burn:=0.
var power_clock:=0.
var waves:=0
var finish_time:=0.
var face: MeshInstance3D
var material: ShaderMaterial
var intensity:=0.

func _ready() -> void:
	material=ShaderMaterial.new()
	material.shader=SURFACE
	material.set_shader_parameter("face",SPRITE)
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(1.62,.81)
	mesh.material=material
	face=MeshInstance3D.new()
	face.mesh=mesh
	face.position=MARK
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.hide()
	add_child(face)

static func band(at: Vector2) -> int:
	var grid:=Vector2(roundf(at.x/6.),roundf(at.y/6.))
	return clampi(int(absf(grid.x-2.)+.67*absf(grid.y-3.)),0,4)

func begin() -> void:
	triggered=true
	running_time=0.
	burn=0.
	waves=0
	finish_time=0.

func advance(dt: float, head: Vector3, forward: Vector3, light_on: bool, clear: bool) -> void:
	if not triggered: return
	if dismissed:
		finish_time+=dt
		power_clock=lerpf(2.58,-.5,smoothstep(.46,2.25,finish_time))
		return
	running_time+=dt
	power_clock=minf(2.58,running_time)
	var appear:=smoothstep(SHOW_AFTER,SHOW_AFTER+.61,running_time)
	var to_face:=MARK-head
	var dist:=to_face.length()
	if appear>.22 and light_on and clear and dist<16. and forward.dot(to_face.normalized())>.953:
		burn=minf(1.,burn+dt/BEAM_SECONDS)
	intensity=appear*(1.-smoothstep(0.,1.,burn))
	face.visible=intensity>.003
	if face.visible:
		face.rotation.y=atan2(-to_face.x,-to_face.z)
		material.set_shader_parameter("opacity",intensity)
		material.set_shader_parameter("burned",burn)
	if burn>=1.0:
		dismissed=true
		finish_time=0.
		intensity=0.
		face.hide()

func complete_previously() -> void:
	triggered=false
	dismissed=true
	power_clock=-1.
	face.hide()
