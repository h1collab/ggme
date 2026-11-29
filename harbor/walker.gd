extends Node3D

var animation_player: AnimationPlayer
var clip_states: Dictionary = {}
var using_import := false
var movement_state := "idle"
var limbs := {}
var pelvis: Node3D
var phase := 0.0
var strength := 0.0

func construct(city: Node3D) -> void:
	var model: Node3D = city.model_kit.place("walker",Vector3(0.55,1.75,0.45))
	if model:
		var players := model.find_children("*","AnimationPlayer",true,false)
		if players.size()>0:
			animation_player = players[0] as AnimationPlayer
			_find_clips()
			if clip_states.size()==3:
				add_child(model)
				using_import = true
				# Motion comes from the controller. Keep the animation in place.
				_play("idle",1.0)
				return
		animation_player = null
		model.free()
	_build_fallback(city)

func _find_clips() -> void:
	var primary := StringName()
	for id in animation_player.get_animation_list():
		var anim := animation_player.get_animation(id)
		var key := String(id).to_lower()
		if key == "reset":
			continue
		if primary.is_empty() or anim.length > animation_player.get_animation(primary).length:
			primary = id
		for state in ["idle","walk","run"]:
			if (key.contains(state) or (state=="run" and key.contains("jog"))) and not clip_states.has(state):
				anim.loop_mode = Animation.LOOP_LINEAR
				clip_states[state] = [id,-1.0,-1.0]
	if clip_states.size()<3 and not primary.is_empty():
		var anim := animation_player.get_animation(primary)
		# Creator's source animation has Idle 1-80, Run 201-228, Walk 229-268.
		if anim.length >= 5.0:
			var l := anim.length/267.0
			anim.loop_mode = Animation.LOOP_LINEAR
			clip_states = {"idle":[primary,0.0,79*l],"run":[primary,200*l,227*l],"walk":[primary,228*l,267*l]}
	if not primary.is_empty():
		for name in animation_player.get_animation_list():
			var anim := animation_player.get_animation(name)
			for track in anim.get_track_count():
				var track_path := str(anim.track_get_path(track)).to_lower()
				if anim.track_get_type(track)==Animation.TYPE_POSITION_3D and (
					track_path.ends_with(":hips") or track_path.ends_with(":pelvis") or track_path.ends_with(":mixamorig_hips") or track_path.ends_with(":root")
				):
					for i in anim.track_get_key_count(track):
						var v: Vector3 = anim.track_get_key_value(track,i)
						v.x = 0.0
						v.z = 0.0
						anim.track_set_key_value(track,i,v)

func _play(state: String, speed: float) -> void:
	if not using_import or not clip_states.has(state):
		return
	var clip: Array = clip_states[state]
	var tempo := clampf(speed/4.4,0.8,1.18) if state=="walk" else (clampf(speed/7.1,0.83,1.16) if state=="run" else 1.0)
	if clip[1] < 0:
		animation_player.play(clip[0],0.16,tempo)
	else:
		animation_player.play_section(clip[0],clip[1],clip[2],0.14,tempo)
		animation_player.seek(clip[1],true)
	animation_player.advance(0.0)

func locomotion(dt: float, speed: float, sprint: bool) -> void:
	var next := "idle" if speed < 0.3 else ("run" if sprint and speed>4.6 else "walk")
	if using_import:
		animation_player.active = visible
		if next != movement_state or not animation_player.is_playing():
			_play(next,speed)
		movement_state = next
		return
	movement_state = next
	var running := next=="run"
	strength = lerpf(strength,0.0 if next=="idle" else 1.0,1.0-exp(-dt*11.0))
	phase = fposmod(phase+dt*(13.8 if running else 10.3),TAU)
	pelvis.position.y = 0.96 + absf(sin(phase))*strength*(0.065 if running else 0.034)
	pelvis.rotation.z = sin(phase)*0.033*strength
	pelvis.rotation.x = (0.17 if running else 0.04)*strength
	for side in [-1,1]:
		var wave: float = sin(phase)*float(side)
		var leg: Node3D = limbs["hip%d"%side]
		leg.rotation.x = wave*strength*(0.80 if running else 0.49)
		var knee: Node3D = limbs["knee%d"%side]
		knee.rotation.x = -maxf(0.0,wave)*strength*(1.05 if running else 0.62)
		var arm: Node3D = limbs["arm%d"%side]
		arm.rotation.x = -wave*strength*(0.74 if running else 0.35)
		var elbow: Node3D = limbs["elbow%d"%side]
		elbow.rotation.x = (0.24+(0.79 if running else 0.27)*strength) - wave*0.14*strength

func pause_motion() -> void:
	if animation_player:
		animation_player.active = false

func _joint(parent: Node3D, at: Vector3, id: String = "") -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	parent.add_child(pivot)
	if not id.is_empty(): limbs[id] = pivot
	return pivot

func _body(city: Node3D,parent: Node3D,at: Vector3,radius: float,height: float,mat: Material) -> void:
	var shape := CapsuleMesh.new()
	shape.radius = radius
	shape.height = height
	shape.radial_segments = 12
	shape.rings = 6
	city.piece(parent,shape,at,mat)

func _build_fallback(city: Node3D) -> void:
	pelvis = _joint(self,Vector3(0,0.96,0))
	var jacket: Material = city.make_mat(Color("#28676e"),0.79)
	var pants: Material = city.make_mat(Color("#282d37"),0.83)
	var shoes: Material = city.make_mat(Color("#231e22"),0.79)
	var skin: Material = city.make_mat(Color("#b87752"),0.74)
	_body(city,pelvis,Vector3(0,0.29,0),0.22,0.63,jacket)
	_body(city,pelvis,Vector3(0,0.745,0),0.134,0.29,skin)
	for side in [-1,1]:
		var hip := _joint(pelvis,Vector3(side*0.115,0,0),"hip%d"%side)
		_body(city,hip,Vector3(0,-0.20,0),0.105,0.43,pants)
		var knee := _joint(hip,Vector3(0,-0.40,0),"knee%d"%side)
		_body(city,knee,Vector3(0,-0.20,0),0.077,0.42,pants)
		var sole := BoxMesh.new()
		sole.size = Vector3(0.15,0.11,0.30)
		city.piece(knee,sole,Vector3(0,-0.45,-0.07),shoes)
		var arm := _joint(pelvis,Vector3(side*0.24,0.49,0),"arm%d"%side)
		arm.rotation.z = side*0.15
		_body(city,arm,Vector3(0,-0.14,0),0.074,0.30,jacket)
		var elbow := _joint(arm,Vector3(0,-0.265,0),"elbow%d"%side)
		_body(city,elbow,Vector3(0,-0.11,0),0.064,0.27,jacket)
		_body(city,elbow,Vector3(0,-0.25,0),0.05,0.12,skin)
