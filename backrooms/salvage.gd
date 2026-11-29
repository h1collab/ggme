extends RefCounted
## One independent solo extraction run. Campaign state is never written here.
const ZONE := 95
const QUOTA := 320
const LIMIT := 165.
const CAPACITY := 3
const MAP := [
	"############",
	"#S...#.....#",
	"#.#..#.##..#",
	"#...#......#",
	"##..#.#.##.#",
	"#..........#",
	"#.#.##.#.#.#",
	"#.....#....#",
	"############",
]
const CACHE_CELLS := [Vector2i(3,1),Vector2i(1,3),Vector2i(3,5),Vector2i(2,7),Vector2i(5,3),Vector2i(7,5),Vector2i(9,1),Vector2i(10,4),Vector2i(10,7),Vector2i(8,7)]
const LOOT := [
	["SERVICE BADGE",65],["BRASS KEY",78],["QUARTZ RELAY",105],
	["SILVER REEL",146],["BLACK BOX",194],["AMBER WATCH",128],
	["SIGNAL CRYSTAL",162],["CERAMIC SEAL",86]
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
