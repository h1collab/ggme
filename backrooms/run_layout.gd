extends RefCounted

# Add cross-passages to authored layouts without moving keys, cuts, or puzzle gates.
# Every chosen wall has two existing open neighbours, so no new room is isolated.
const LOBBY := [Vector2i(8,2),Vector2i(9,2),Vector2i(9,4),Vector2i(10,4),Vector2i(8,6),Vector2i(7,8),Vector2i(10,8)]
const GARAGE := [Vector2i(6,1),Vector2i(3,2),Vector2i(4,2),Vector2i(8,2),Vector2i(4,4),Vector2i(6,4),Vector2i(9,4)]
const POOLS := [Vector2i(7,2),Vector2i(4,4),Vector2i(5,4),Vector2i(7,4),Vector2i(6,8)]

static func grid(base:Array,choices:Array,seed_value:int)->Array:
	if seed_value<=0: return base
	var result:=base.duplicate()
	var layout_id:=seed_value-1
	var first:=layout_id%choices.size()
	var second:=(first+1+floori(float(layout_id)/float(choices.size()))%(choices.size()-1))%choices.size()
	for index in [first,second]:
		var c:Vector2i=choices[index]
		var row:String=result[c.y]
		result[c.y]=row.substr(0,c.x)+"."+row.substr(c.x+1)
	return result

static func cart(base:Vector2,index:int,seed_value:int)->Vector2:
	if seed_value<=0: return base
	# Always alternate sides and keep the full-width recovery space between carts.
	var variant:=seed_value-1
	var flip:=-1. if variant%2==0 else 1.
	var shift:=float(posmod(variant*2+index*3,7)-3)*.65
	return Vector2(base.x*flip,base.y+shift)
