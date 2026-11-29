extends Node3D

const Page = preload("res://ferry/intro_page.gd")
const Clerk = preload("res://ferry/intro_actor.gd")
const DURATION := 15.65
const VANISH := 5.27
const RADIO_SHOT := 10.27
const PLAYER_SHOT := 14.64
const BOOK := Vector3(-.78,.950,.22)
var ledger: Page
var paper_view: SubViewport
var figure: Node3D
var figure_anim: AnimationPlayer
var real_clerk: Clerk
var shadow_contact: MeshInstance3D
var shadow_mat: ShaderMaterial
var silhouette_key: SpotLight3D
var fog: MeshInstance3D
var fog_mat: ShaderMaterial
var actor_mark := Vector3(1.57,0,-1.98)
var mat := {}
var elapsed := 0.0
var shot := 0
var vanished := false
var radio_glow: OmniLight3D
var real_radio := false

func build(depot: Node3D) -> void:
	position=Vector3(176,0,0)
	mat=depot.materials.duplicate()
	for row in [["cover","#9d9888",.71,.12],["paper_low","#e0d4af",.85,0.0],["spine","#534b3c",.65,0.0],["desk","#2d2723",.45,.10],
			["coat","#182624",.79,.0],["coat_edge","#35413d",.64,.05],["leather","#171c1a",.83,.0],["skin","#49423a",.76,0.0]]:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(row[1])
		m.roughness=row[2]
		m.metallic=row[3]
		mat[row[0]]=m
	_block(Vector3(0,-.115,0),Vector3(10.5,.23,11.5),"floor")
	_block(Vector3(0,1.64,-4.30),Vector3(10.4,3.28,.29),"wall")
	for x in [-4.89,4.89]:
		_block(Vector3(x,1.64,0),Vector3(.24,3.28,8.50),"wall")
		_block(Vector3(x*.977,.18,0),Vector3(.09,.36,8.50),"trim")
	_block(Vector3(0,3.23,0),Vector3(10.4,.18,9.60),"ceiling")
	_block(Vector3(0,.82,-4.10),Vector3(10.1,1.32,.14),"dado")
	_block(Vector3(0,1.50,-4.04),Vector3(10.1,.045,.16),"pipe")
	var shutter:=Vector3(1.59,1.10,-4.02)
	_block(shutter,Vector3(2.72,2.18,.18),"trim")
	for i in 16:
		_block(shutter+Vector3(0,-1.0+i*.126,.115),Vector3(2.54,.103,.050),"pipe")
	_block(shutter+Vector3(0,1.21,.11),Vector3(2.87,.17,.28),"pipe")
	for side in [-1,1]:
		_block(shutter+Vector3(side*1.39,.06,.20),Vector3(.14,2.25,.15),"pipe")
	_block(Vector3(-.76,.86,.21),Vector3(1.97,.146,1.05),"desk")
	_block(Vector3(-.76,.766,.65),Vector3(1.89,.066,.088),"pipe")
	for x in [-1.63,.10]:
		for z in [-.17,.61]:
			_block(Vector3(x,.421,z),Vector3(.084,.84,.089),"trim")
	for x in [-1.30,-1.12,-.94]:
		_block(Vector3(x,.938,-.122),Vector3(.114,.008,.036),"paper_dark")
	_block(BOOK+Vector3(0,-.013,0),Vector3(1.19,.031,.737),"cover")
	_block(BOOK+Vector3(-.288,.004,0),Vector3(.560,.027,.699),"paper_low")
	_block(BOOK+Vector3(.288,.004,0),Vector3(.560,.027,.699),"paper_low")
	for y in [.944,.951,.957]:
		_block(Vector3(BOOK.x,y,BOOK.z+.351),Vector3(1.133,.003,.002),"spine")
	_create_ledger()
	_create_opening_radio(depot)
	# A compact brass lamp physically lights the desk and open pages.
	var base:=CylinderMesh.new()
	base.top_radius=.086
	base.bottom_radius=.111
	base.height=.042
	_mesh(base,Vector3(-1.59,.945,-.04),"brass")
	_block(Vector3(-1.595,1.179,-.110),Vector3(.023,.465,.025),"brass")
	_block(Vector3(-1.451,1.426,-.110),Vector3(.31,.023,.027),"brass")
	var shade:=CylinderMesh.new()
	shade.top_radius=.068
	shade.bottom_radius=.165
	shade.height=.151
	_mesh(shade,Vector3(-1.31,1.385,-.110),"brass")
	_block(Vector3(-1.31,1.307,-.110),Vector3(.161,.012,.132),"amber")
	_light(Vector3(-1.22,1.25,-.04),Color("#ffd6a6"),1.04,3.1)
	_light(Vector3(-.52,1.83,1.22),Color("#c5e2d9"),.66,3.8)
	_light(Vector3(1.47,2.42,-2.51),Color("#a7bec6"),.77,5.4)
	_light(Vector3(2.13,1.86,.21),Color("#f0dbc0"),.57,4.6)
	_light(Vector3(2.85,1.28,-.67),Color("#94b9bd"),.32,4.0)
	_block(Vector3(1.47,2.42,-3.12),Vector3(.45,.081,.16),"cool")
	_create_figure(depot)
	_create_shadows()
	_create_fog()
	hide()
	paper_view.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _create_opening_radio(depot:Node3D) -> void:
	var at:=Vector3(-2.65,.855,1.03)
	_block(at,Vector3(1.44,.14,.95),"desk")
	for x in [-.60,.60]:
		for z in [-.34,.34]:
			_block(Vector3(at.x+x,.39,at.z+z),Vector3(.078,.78,.078),"trim")
	var body:=at+Vector3(0,.27,-.015)
	if depot.assets.has("radio"):
		var radio:=depot.assets["radio"].instantiate() as Node3D
		var bounds: AABB=depot._bounds(radio,Transform3D.IDENTITY)
		if bounds.has_volume():
			var root:=Node3D.new()
			root.position=at+Vector3(0,.073,-.015)
			root.rotation.y=.12
			add_child(root)
			root.add_child(radio)
			var k:=minf(.69/bounds.size.x,.41/bounds.size.y)
			var center:=bounds.get_center()
			radio.scale*=k
			radio.position=-Vector3(center.x,bounds.position.y,center.z)*k
			real_radio=true
		else:
			radio.free()
	if not real_radio:
		# Wall dispatch set: slotted speaker, two dials and an amber pilot lamp.
		_block(body,Vector3(.64,.26,.30),"pipe")
		_block(body+Vector3(0,0,.154),Vector3(.58,.213,.036),"trim")
		for i in 6:
			_block(body+Vector3(-.125,-.076+i*.028,.177),Vector3(.263,.010,.014),"ink")
		var dial:=CylinderMesh.new()
		dial.top_radius=.046
		dial.bottom_radius=.046
		dial.height=.036
		for y in [-.055,.055]:
			_mesh(dial,body+Vector3(.192,y,.187),"brass").rotation.x=PI*.5
		_block(body+Vector3(.11,.072,.184),Vector3(.045,.018,.018),"amber")
		_block(body+Vector3(-.245,.205,-.087),Vector3(.012,.19,.015),"pipe").rotation.z=.32
	radio_glow=OmniLight3D.new()
	radio_glow.position=body+Vector3(.06,.11,.27)
	radio_glow.light_color=Color("#ffb658")
	radio_glow.omni_range=2.55
	radio_glow.light_energy=.10
	add_child(radio_glow)
	_light(body+Vector3(.42,.49,.21),Color("#82aeab"),.56,3.1)

func _create_ledger() -> void:
	paper_view=SubViewport.new()
	paper_view.size=Vector2i(1280,768)
	paper_view.disable_3d=true
	paper_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(paper_view)
	ledger=Page.new()
	ledger.size=Vector2(paper_view.size)
	paper_view.add_child(ledger)
	var quad:=QuadMesh.new()
	quad.size=Vector2(1.133,.680)
	var page:=MeshInstance3D.new()
	page.mesh=quad
	page.position=BOOK+Vector3.UP*.019
	page.rotation.x=-PI*.5
	var surface:=StandardMaterial3D.new()
	surface.albedo_texture=paper_view.get_texture()
	surface.roughness=.86
	surface.emission_enabled=true
	surface.emission=Color(.41,.36,.26)
	surface.emission_energy_multiplier=.18
	page.material_override=surface
	add_child(page)

func _create_figure(depot: Node3D) -> void:
	figure=Node3D.new()
	figure.position=actor_mark
	add_child(figure)
	var actor:=Clerk.new()
	figure.add_child(actor)
	if actor.build(depot):
		real_clerk=actor
		return
	actor.queue_free()
	if depot.assets.has("walker"):
		var model:Node3D=depot.assets["walker"].instantiate()
		var b:AABB=depot._bounds(model,Transform3D.IDENTITY)
		if b.has_volume():
			figure.add_child(model)
			var fit:=1.77/b.size.y
			var mid:=b.get_center()
			model.scale*=fit
			model.position=-Vector3(mid.x,b.position.y,mid.z)*fit
			for part in model.find_children("*","MeshInstance3D",true,false):
				part.material_override=mat["coat"]
			for animation in model.find_children("*","AnimationPlayer",true,false):
				if animation.has_animation("Walk"):
					figure_anim=animation
					break
			return
		model.free()
	var torso:=CylinderMesh.new()
	torso.top_radius=.241
	torso.bottom_radius=.176
	torso.height=.582
	torso.radial_segments=16
	var body:=_mesh(torso,Vector3(0,1.145,0),"coat",figure)
	body.scale.z=.69
	_capsule(Vector3(0,.889,0),.199,.43,"coat",figure).scale.z=.72
	_capsule(Vector3(0,1.479,0),.083,.211,"coat_edge",figure)
	_capsule(Vector3(0,1.608,.028),.129,.279,"skin",figure).scale=Vector3(.92,1,.93)
	_capsule(Vector3(0,1.696,-.009),.138,.226,"coat",figure)
	_block(Vector3(0,1.662,.080),Vector3(.238,.024,.156),"coat_edge",figure)
	for x: float in [-1.0,1.0]:
		_capsule(Vector3(x*.107,.482,0),.083,.790,"coat",figure).rotation.z=x*.047
		_block(Vector3(x*.111,.081,.061),Vector3(.146,.159,.256),"leather",figure)
		_capsule(Vector3(x*.242,1.128,.008),.077,.552,"coat",figure).rotation.z=x*.14
		_capsule(Vector3(x*.273,.852,.037),.052,.142,"skin",figure)
		_block(Vector3(x*.109,1.263,.129),Vector3(.077,.044,.016),"coat_edge",figure)
	_block(Vector3(0,1.109,.137),Vector3(.017,.478,.020),"coat_edge",figure)

func _create_shadows() -> void:
	silhouette_key=SpotLight3D.new()
	silhouette_key.position=Vector3(2.57,2.86,-3.31)
	silhouette_key.light_color=Color("#d1e1de")
	silhouette_key.light_energy=2.22
	silhouette_key.spot_range=6.0
	silhouette_key.spot_angle=48
	silhouette_key.shadow_enabled=true
	silhouette_key.shadow_bias=.025
	silhouette_key.shadow_normal_bias=.48
	silhouette_key.shadow_blur=1.7
	add_child(silhouette_key)
	silhouette_key.look_at(to_global(Vector3(1.24,.72,-.76)))
	var glow_plane:=QuadMesh.new()
	glow_plane.size=Vector2(.59,.70)
	shadow_contact=MeshInstance3D.new()
	shadow_contact.mesh=glow_plane
	shadow_contact.rotation.x=-PI*.5
	shadow_contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow_mat=ShaderMaterial.new()
	shadow_mat.shader=preload("res://ferry/intro_contact.gdshader")
	shadow_contact.material_override=shadow_mat
	add_child(shadow_contact)

func _create_fog() -> void:
	fog=MeshInstance3D.new()
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(4.40,2.80)
	fog.mesh=sheet
	fog.position=actor_mark+Vector3(0,1.04,.48)
	fog_mat=ShaderMaterial.new()
	fog_mat.shader=preload("res://ferry/intro_mist.gdshader")
	fog.material_override=fog_mat
	add_child(fog)
	fog.hide()

func start(camera: Camera3D) -> void:
	show()
	vanished=false
	paper_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	ledger.set_erase(0.0)
	if figure_anim:
		figure_anim.play("Walk",0.0,.51)
		figure_anim.advance(.45)
		figure_anim.pause()
	sample(0,camera)

func sample(at: float,camera:Camera3D) -> void:
	elapsed=at
	fog.hide()
	# Latch while the fog is still dense, not when its tail exits the frame.
	if at>=VANISH: vanished=true
	figure.visible=not vanished
	var step:=smoothstep(3.15,4.55,at)
	figure.position=actor_mark+Vector3(-.63*(1.0-step),0,-1.00*(1.0-step))
	figure.rotation.y=.55-.32*smoothstep(4.10,4.74,at)
	if real_clerk and figure.visible:
		real_clerk.animate(at)
		real_clerk.pin_walk(self,actor_mark,at)
	elif figure_anim and at>=3.32 and figure.visible:
		figure_anim.seek(.45+clampf(at-3.32,0.0,1.2)*.56,true)
	var shadow_weight:=1.0-smoothstep(5.08,VANISH,at)
	shadow_contact.visible=figure.visible
	shadow_contact.position=Vector3(figure.position.x,.007,figure.position.z+.095)
	shadow_mat.set_shader_parameter("strength",.55*shadow_weight)
	var erase:=floorf(smoothstep(6.87,9.37,at)*55.0)/55.0
	if not is_equal_approx(ledger.erased,erase):
		ledger.set_erase(erase)
		paper_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	if at<3.32:
		shot=0
		var k:=smoothstep(.0,3.32,at)
		_aim(camera,Vector3(.13,1.99,2.58).lerp(Vector3(-.64,1.67,1.19),k),Vector3(-.26,1.08,.15).lerp(BOOK+Vector3.UP*.03,k),49.0-k*7.0)
	elif at<6.42:
		shot=1
		var k:=smoothstep(3.32,6.42,at)
		_aim(camera,Vector3(2.61,1.41,1.65).lerp(Vector3(1.97,1.32,.86),k),actor_mark+Vector3(-.25*(1.0-step),.90,-.08),43.5-k*1.5)
		if at>=4.45:
			fog.show()
			fog_mat.set_shader_parameter("phase",clampf((at-4.45)/1.83,0.0,1.0))
			fog_mat.set_shader_parameter("strength",.68+.62*smoothstep(4.61,5.39,at))
	elif at<RADIO_SHOT:
		shot=2
		var k:=smoothstep(6.42,10.0,at)
		var pos_:Vector3=Vector3(-.78,2.08,.62).lerp(Vector3(-.46,1.67,.55),k)
		var focus:=BOOK+Vector3(.12+(.24*k),.032,.073+k*.062)
		_aim(camera,pos_,focus,37.5-k*3.8)
	else:
		shot=3
		var beat:=smoothstep(RADIO_SHOT,14.31,at)
		_aim(camera,Vector3(-1.90,1.50,2.60).lerp(Vector3(-2.27,1.40,2.11),beat),Vector3(-2.65,1.115,1.04),39.0-beat*4.0)
	radio_glow.light_energy=.17+(0.8 if at>=10.63 and at<13.80 else 0.0)

func stop() -> void:
	hide()
	if figure_anim: figure_anim.stop()
	paper_view.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _aim(camera:Camera3D,at:Vector3,focus:Vector3,fov:float) -> void:
	camera.global_position=to_global(at)
	camera.look_at(to_global(focus))
	camera.fov=fov

func _block(at: Vector3,size: Vector3,key: String,parent: Node3D=null) -> MeshInstance3D:
	var box:=BoxMesh.new()
	box.size=size
	return _mesh(box,at,key,parent)

func _capsule(at:Vector3,r:float,h:float,key:String,parent:Node3D) -> MeshInstance3D:
	var cap:=CapsuleMesh.new()
	cap.radius=r
	cap.height=h
	cap.radial_segments=12
	cap.rings=5
	return _mesh(cap,at,key,parent)

func _mesh(resource:Mesh,at: Vector3,key: String,parent:Node3D=null) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=resource
	n.position=at
	n.material_override=mat[key]
	(self if parent==null else parent).add_child(n)
	return n

func _light(at:Vector3,tint:Color,energy:float,radius:float) -> void:
	var lamp:=OmniLight3D.new()
	lamp.position=at
	lamp.light_color=tint
	lamp.light_energy=energy
	lamp.omni_range=radius
	lamp.omni_attenuation=1.2
	add_child(lamp)
