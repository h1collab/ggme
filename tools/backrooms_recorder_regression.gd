extends SceneTree

const World=preload("res://backrooms/world.gd")
const Recorder=preload("res://backrooms/recorder_prop.gd")
const Breaker=preload("res://backrooms/breaker_prop.gd")
const House=preload("res://backrooms/house94.gd")
var count:=0

func _initialize()->void:
	call_deferred("verify")

func check(ok:bool,detail:String)->void:
	if not ok:
		push_error(detail)
		quit(1)
		assert(ok,detail)
	count+=1

func verify()->void:
	var lobby:=World.new(0,129,false,false,true)
	root.add_child(lobby)
	var ids:=Vector3i.ZERO
	var resources:Array[Mesh]=[]
	for item in lobby.items:
		if item.kind!="task": continue
		var deck:=item.recorder as Recorder
		ids[item.i]+=1
		check(deck.position.distance_to(Vector3(item.at.x,.932,item.at.y))<.0001,"Recorder contact/position")
		check(deck.reels.size()==2 and deck.lamps.size()==7 and not deck.is_processing(),"Idle mechanism and signal lens count")
		resources.append(deck.get_child(0).mesh)
		var prior:=deck.reels[0].rotation.y
		deck.play_mechanism()
		deck._process(.30)
		check(deck.reels[0].rotation.y>prior+.5 and deck.reels[1].rotation.y!=deck.reels[0].rotation.y,"Independent spool speeds")
		check(deck.lamps[6].emission_energy_multiplier>1.,"Playing REC illumination")
		deck._process(14.1)
		check(not deck.is_processing() and deck.lamps[6].emission_energy_multiplier<.5,"Playback ends and returns to standby")
	check(ids==Vector3i.ONE and resources[0]==resources[1] and resources[1]==resources[2],"All three recordings share compact model resources")
	var garage:=World.new(2,129)
	root.add_child(garage)
	check(garage.switches.size()==3,"All original circuit breakers")
	for item in garage.items:
		if item.kind!="task": continue
		var hit:=Rect2(item.at-Vector2(.51,.19),Vector2(1.02,.38))
		check(hit in garage.blocks,"Original breaker collision footprint")
	var animated:=garage.switches[0] as Breaker
	var start:=animated.handle.rotation.x
	garage.activate(animated.get_meta("breaker"),true)
	check(animated.engaged and is_equal_approx(animated.handle.rotation.x,start),"Actual lever animates, rather than snapping")
	await create_timer(.66).timeout
	check(animated.handle.rotation.x<-.7 and animated.lamp.emission.g>.85,"Switch settles and line indicator turns green")
	var saved:=garage.switches[1] as Breaker
	garage.activate(saved.get_meta("breaker"))
	check(saved.engaged and saved.handle.rotation.x<-.7,"Restore checkpoint snaps to ready state")
	var house:=House.new()
	root.add_child(house)
	var wood=StandardMaterial3D.new()
	house.make(wood,wood)
	check(house.bedside_recorder.lamps.size()==7 and house.future_recorder.reels.size()==2,"Both Level 94 pickup meshes")
	print("Recorder/isolator model verification: ",count," checks passed")
	quit()
