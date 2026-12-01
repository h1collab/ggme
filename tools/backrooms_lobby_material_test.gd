extends SceneTree

const World=preload("res://backrooms/world.gd")
var checks:=0
var failures:=0

func _initialize()->void:
	call_deferred("run")

func verify(ok:bool, label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func contact(world: Node3D, at:Vector2)->float:
	var image:Image=world.lobby_contact_map.get_image()
	var pixel:=Vector2i(((at+Vector2(3.,3.))*4.).floor())
	return image.get_pixelv(pixel).r

func run()->void:
	var desk:=World.new(0,0)
	var compat:=World.new(0,0,false,true,true,true)
	var rerolled:=World.new(0,1,false,false,true)
	var title:=World.new(0,0,true)
	for scene in [desk,compat,rerolled,title]: root.add_child(scene)
	var passes:=0
	while not compat.build_lobby_batch(2):
		passes+=1
		if passes>20: break
	verify(passes<20 and compat.zone==0 and compat.zero_event!=null,"Staged Android/recovery lobby reaches ready")
	for scene in [desk,compat,rerolled,title]:
		var mat:ShaderMaterial=scene.materials[1]
		verify(mat.get_shader_parameter("carpet_data")==World.CARPET,"Share one mipmapped carpet texture")
		var scan:Texture2D=mat.get_shader_parameter("flat_carpet_scan")
		verify(scan==World.CARPET_SCAN and scan.get_size()==Vector2(512.,512.) and scan.get_image().has_mipmaps(),"Shared compact scan has the mipmapped 3-channel floor information")
		verify(mat.shader==World.COMPAT and scene.materials[0].shader==World.COMPAT,"Room lighting shared across Android, desktop and title")
		verify(scene.materials[0].get_shader_parameter("room_finish")==World.WALLPAPER,"Wallpaper texture bound on all profiles")
		verify(scene.materials[2].get_shader_parameter("room_finish")==World.CEILING_TILE,"Ceiling texture bound on all profiles")
		verify(mat.get_shader_parameter("carpet_edges")==scene.lobby_contact_map,"Contact map bound before drawing")
		verify(scene.lobby_contact_map.get_size()==Vector2(360,264),"Small single-channel contact map")
	verify(contact(desk,Vector2(6.,3.22))>.65,"Contact falls under North wall")
	verify(contact(desk,Vector2(6.,4.7))<.01,"Contact falls off before the hall center")
	verify(desk.lobby_contact_map.get_image().get_data()==compat.lobby_contact_map.get_image().get_data(),"Identical shadow layout on desktop and recovery for the same map")
	verify(desk.lobby_contact_map.get_image().get_data()!=rerolled.lobby_contact_map.get_image().get_data(),"Opening a seeded alternate passage changes the baked contact texture")
	verify(compat.blocks==desk.blocks and compat.map==desk.map and compat.spawn==desk.spawn,"Matching collision, grid and player spawn across profiles")
	for scene in [desk,compat]:
		verify(scene.items.filter(func(item):return item.kind=="task").size()==3,"All audio tapes still available")
		verify(scene.items.filter(func(item):return item.kind=="exit").size()==1,"Original exit intact")
		scene.blackout_lights(3.)
		verify(scene.materials[1].get_shader_parameter("breaker_clock")==3.,"Carpet responds to the existing blackout")
		verify(scene.zero_lamps.all(func(record):return record.node.light_cull_mask==1),"Legacy emitters only light individual props")
		verify(scene.zero_lamps.all(func(record):return not record.node.visible),"All physical fluorescent pools shut off")
	print("LOBBY_MATERIAL_TEST: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
