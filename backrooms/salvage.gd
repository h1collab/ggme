extends RefCounted
## One independent solo extraction run. Campaign state is never written here.
const ZONE := 95
const QUOTA := 320
const LIMIT := 165.
const CAPACITY := 3
const MAPS := [
	{
		"name":"STORAGE WING","tag":"WIDE AISLES / AMBER SIGNALS","tone":"8fd2bb",
		"layout":[
			"############","#S...#.....#","#.#..#.##..#","#...#......#",
			"##..#.#.##.#","#..........#","#.#.##.#.#.#","#.....#....#","############"
		],
		"sites":[Vector2i(3,1),Vector2i(1,3),Vector2i(3,5),Vector2i(2,7),Vector2i(5,3),Vector2i(7,5),Vector2i(9,1),Vector2i(10,4),Vector2i(10,7),Vector2i(8,7)],
		"signs":[[Vector2i(1,1),"RETURN BAY"],[Vector2i(1,3),"STORAGE"],[Vector2i(5,3),"SERVICE"],[Vector2i(9,1),"RECORDS"],[Vector2i(8,7),"ISOLATION"]],
		"palette":["646e67","4a5653","858982","68756d","62736b","324744","a88758","d0fff4","31514f"],
	},
	{
		"name":"PUMP STATION","tag":"LOOPING TUNNELS / RUST & COPPER","tone":"f4bf85",
		"layout":[
			"#############","#S..........#","#.###.###.#.#","#...#.....#.#",
			"#.#.#.###...#","#.#...#.#.#.#","#.###.#...#.#","#.....#.....#",
			"#.###...###.#","#...........#","#############"
		],
		"sites":[Vector2i(5,1),Vector2i(1,3),Vector2i(8,3),Vector2i(11,4),Vector2i(3,5),Vector2i(9,6),Vector2i(2,7),Vector2i(11,7),Vector2i(3,9),Vector2i(9,9)],
		"signs":[[Vector2i(1,1),"RETURN BAY"],[Vector2i(5,3),"PRESSURE MAIN"],[Vector2i(9,6),"PUMP 03"],[Vector2i(11,7),"PUMP 04"],[Vector2i(3,9),"DRAIN LINE"]],
		"palette":["83725b","60564e","888171","7a6857","776353","453f3c","bf8e58","ffdda0","62484a"],
	},
	{
		"name":"COLD ARCHIVE","tag":"BRANCHING STACKS / BLUE FLUORESCENTS","tone":"96c9fb",
		"layout":[
			"#############","#S..#.......#","#...#.###.#.#","#...........#",
			"###.#.#.###.#","#...#.#.....#","#.#...#.#.#.#","#.#.#.....#.#",
			"#.....###...#","#############"
		],
		"sites":[Vector2i(3,1),Vector2i(6,1),Vector2i(11,1),Vector2i(5,3),Vector2i(10,3),Vector2i(1,5),Vector2i(8,5),Vector2i(5,6),Vector2i(9,7),Vector2i(2,8)],
		"signs":[[Vector2i(1,1),"RETURN BAY"],[Vector2i(6,1),"CATALOGUE"],[Vector2i(10,3),"COLD STORAGE"],[Vector2i(8,5),"STACKS B"],[Vector2i(2,8),"LOWER RECORDS"]],
		"palette":["738896","4c6068","99a8b2","697e88","617483","364f61","78a7af","d2eeff","39566b"],
	}
]
const CHESTS := [
	{"name":"SUPPLY BOX","shell":"616f54","edge":"323f33","glow":"b4d486","size":Vector3(.82,.54,.53)},
	{"name":"STEEL SAFE","shell":"43687a","edge":"b7aeb0","glow":"75d8ed","size":Vector3(.89,.72,.63)},
	{"name":"GILT TRUNK","shell":"653f30","edge":"d5a152","glow":"ffd27c","size":Vector3(1.05,.66,.68)}
]
const LOOT := [
	["SERVICE BADGE",65,0],["BRASS KEY",78,0],["QUARTZ RELAY",105,1],
	["SILVER REEL",146,1],["BLACK BOX",194,2],["AMBER WATCH",128,1],
	["SIGNAL CRYSTAL",162,2],["CERAMIC SEAL",86,0]
]
var left:=LIMIT
var bank:=0
var bag:=0
var slots:=0
var scan:=0.
var cooldown:=0.
var won:=false

func ready_to_leave() -> bool:
	return bank>=QUOTA

func collect(value: int) -> bool:
	if slots>=CAPACITY: return false
	bag+=value
	slots+=1
	return true

func deposit() -> int:
	var amount:=bag
	bank+=amount;bag=0;slots=0
	return amount

func tick(dt: float) -> void:
	left=maxf(0.,left-dt)
	scan=maxf(0.,scan-dt)
	cooldown=maxf(0.,cooldown-dt)

func pulse() -> bool:
	if cooldown>0.: return false
	scan=4.;cooldown=9.
	return true

func clock_text() -> String:
	var remain:=ceili(left)
	return "%02d:%02d" %[remain/60,remain%60]

class Chest extends Node3D:
	var lid: Node3D
	var treasure: MeshInstance3D
	var open_fraction:=0.
	var opening:=false
	var emptied:=false
	var height: float
	var glow: Color

	func setup(tier: int, index: int, title_font: Font) -> void:
		var spec: Dictionary=CHESTS[tier]
		var dimensions: Vector3=spec.size
		height=dimensions.y
		var a:=dimensions.x;var d:=dimensions.z
		glow=Color(spec.glow)
		var body:=_mat(Color(spec.shell),.38 if tier!=0 else .84)
		var edge:=_mat(Color(spec.edge),.38)
		var dark:=_mat(Color("181e20"),.8)
		var lamp:=_mat(glow,.25,true)
		_piece(self,Vector3(0,.08,0),Vector3(a,.12,d),edge)
		for side in [-1.,1.]:
			_piece(self,Vector3(side*(a-.09)*.5,height*.50,0),Vector3(.09,height*.83,d),body)
			_piece(self,Vector3(0,height*.50,side*(d-.09)*.5),Vector3(a-.16,height*.83,.085),body)
			_piece(self,Vector3(side*(a-.14)*.5,.15,d*.5+.008),Vector3(.081,.23,.035),edge)
		_piece(self,Vector3(0,.16,0),Vector3(a-.20,.08,d-.18),dark)
		_piece(self,Vector3(0,height*.67,d*.5+.012),Vector3(.19,.15,.052),edge)
		_piece(self,Vector3(0,height*.67,d*.5+.041),Vector3(.085,.028,.012),lamp)
		if tier==1:
			for n in [-.23,.23]: _piece(self,Vector3(n,height*.7,d*.5+.018),Vector3(.04,.25,.042),edge)
		if tier==2:
			for n in [-.37,.37]: _piece(self,Vector3(n,.37,d*.5+.015),Vector3(.076,.42,.044),edge)
		lid=Node3D.new();add_child(lid);lid.position=Vector3(0,height,-d*.5)
		_piece(lid,Vector3(0,.025,d*.50),Vector3(a+.03,.115,d+.035),body)
		_piece(lid,Vector3(0,.086,d*.56),Vector3(a*.59,.012,d*.37),edge)
		for side in [-1.,1.]:
			_piece(lid,Vector3(side*a*.34,.089,d*.5),Vector3(.052,.024,d+.025),edge)
		var mark:=Label3D.new();mark.font=title_font;mark.font_size=32;mark.pixel_size=.0029
		mark.text=spec.name;mark.modulate=Color("f4f1da");mark.outline_size=2
		mark.rotation.x=-PI/2;mark.position=Vector3(0,.096,d*.58);lid.add_child(mark)
		treasure=MeshInstance3D.new()
		if tier==2:
			var shape:=PrismMesh.new();shape.size=Vector3(.25,.33,.24);treasure.mesh=shape
		elif tier==1:
			var shape:=CylinderMesh.new();shape.top_radius=.15;shape.bottom_radius=.15;shape.height=.078;shape.radial_segments=12
			treasure.mesh=shape
		else:
			var shape:=BoxMesh.new();shape.size=Vector3(.24,.06,.13);treasure.mesh=shape
		treasure.rotation_degrees=Vector3(21.,24.+index*9.,18.)
		treasure.material_override=lamp
		treasure.position=Vector3(0,.18,0);add_child(treasure);treasure.hide()

	func _mat(color: Color,roughness: float,lit: bool=false) -> StandardMaterial3D:
		var mat:=StandardMaterial3D.new();mat.albedo_color=color;mat.roughness=roughness;mat.metallic=.38 if roughness<.5 else .06
		mat.emission_enabled=lit;mat.emission=color;mat.emission_energy_multiplier=.45
		return mat

	func _piece(parent: Node3D,p: Vector3,d: Vector3,mat: Material) -> void:
		var m:=MeshInstance3D.new();var shape:=BoxMesh.new();shape.size=d;shape.material=mat
		m.position=p;m.mesh=shape;parent.add_child(m)

	func animate(dt: float,clock: float) -> void:
		if not opening: return
		open_fraction=move_toward(open_fraction,1.,dt*2.45)
		lid.rotation.x=-1.83*smoothstep(0.,1.,open_fraction)
		treasure.visible=not emptied and open_fraction>.52
		treasure.position.y=.23+height*.87*smoothstep(.45,1.,open_fraction)+.035*sin(clock*4.0)
		if treasure.visible: treasure.rotation.y+=dt*.92


class Blueprint extends Control:
	var layout: Array=[]
	var player:=Vector2.ZERO
	var heading:=0.
	var dock:=Vector2.ZERO
	var exit:=Vector2.ZERO
	var unlocked:=false
	var pings: Array[Vector2]=[]

	func _draw() -> void:
		if layout.is_empty(): return
		var width: int=layout[0].length()
		var cell_size:=floorf(minf((size.x-34.)/width,(size.y-30.)/layout.size()))
		var origin:=size*.5-Vector2(width,layout.size())*cell_size*.5
		draw_style_box(_paper(),Rect2(Vector2.ZERO,size))
		for y in layout.size():
			for x in width:
				var open: bool=layout[y][x]!="#"
				var rect:=Rect2(origin+Vector2(x,y)*cell_size, Vector2.ONE*cell_size).grow(-1.)
				draw_rect(rect,Color("314d50") if open else Color("111f22"))
		_pin(origin+(dock+Vector2(.5,.5))*cell_size,Color("edbf76"),cell_size*.18)
		_pin(origin+(exit+Vector2(.5,.5))*cell_size,Color("a8e8c0") if unlocked else Color("e2a196"),cell_size*.15)
		for ping in pings:
			draw_circle(origin+(ping+Vector2(.5,.5))*cell_size,cell_size*.16,Color("93cfe0"))
		var p:=origin+(player+Vector2(.5,.5))*cell_size
		var d:=Vector2(-sin(heading),-cos(heading))
		var side:=d.orthogonal()
		var scale_px:=cell_size*.29
		draw_colored_polygon(PackedVector2Array([p+d*scale_px*1.45,p-d*scale_px+side*scale_px,p-d*scale_px-side*scale_px]),Color("fff7d9"))

	func _pin(p: Vector2,color: Color,r: float) -> void:
		draw_rect(Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),color)

	func _paper() -> StyleBoxFlat:
		var panel:=StyleBoxFlat.new()
		panel.bg_color=Color("132427");panel.border_color=Color("63817a");panel.set_border_width_all(1)
		return panel
