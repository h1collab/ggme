extends RefCounted
## Playable adaptations of the cited Backrooms Wiki levels. Coordinates use the campaign's six-metre grid.
const IDS:=[106,117,129,141,152]
const LABELS:=["36","2","4","5","11"]
const TITLES:=["TIMELESS AIRPORT","ABANDONED UTILITY HALLS","ABANDONED OFFICE","TERROR HOTEL","THE CITY THAT NEVER SLEEPS"]
const CUES:=[5,7,8,6,4]
const PLANS:=[
	["###########", "#....D....#", "#a.......b#", "#..###.#..#", "#.........#", "#c.......E#", "#....S....#", "###########"],
	["###########", "#D.......E#", "#.#####.#.#", "#...~.#.#.#", "###.~.#.#.#", "#a....#.#b#", "#........S#", "###########"],
	["###########", "#..b.....E#", "#..##.....#", "#...#..#..#", "#.#...#...#", "#D#...#..a#", "#....S....#", "###########"],
	["###########", "#....E....#", "#a##...##c#", "#.........#", "#.###D###.#", "#....b....#", "#.##...##.#", "#....S....#", "###########"],
	["###########", "#.a..E..c.#", "#..#...#..#", "#.........#", "#.##...##.#", "#....D....#", "#....S....#", "###########"],
]
const ARRIVALS:=[
	"MIRA / Baggage claim. I put our outbound recording in one of the cases.",
	"ELIAS / We banked the hot pressure line. You have thirty seconds after the intake opens.",
	"NORA / Don’t trust the bright windows. Black out the office before you read the safe marker.",
	"MIRA / The gramophones play the hotel’s music. One sequence is our reply.",
	"NORA / The empty avenue has two call boxes. One can carry our recording beyond the city.",
]
const CLUES:=[
	"TRANSFER 041 / Collect your crew’s case. Gate 02 is bound for the utility halls.",
	"OPERATING CARD / Start the amber intake, then reach the blue return within 30 seconds. Follow the floor stripe.",
	"SUPPLY NOTE / Lower the office blackout shutter, then switch off your flashlight to see the safe dispenser label.",
	"GUEST LEDGER / The three records were played 01, 03, 02. Reply in reverse: 02, 03, 01.",
	"ANTENNA LOG / Open the WEST uplink. EAST returns the signal to the sender.",
]
const PROMPTS:=[
	["CLAIM CASE 014","CLAIM CASE 041","CLAIM CASE 104"],
	["START AMBER INTAKE","OPEN BLUE RETURN",""],
	["LOWER BLACKOUT SHUTTER","TAKE ALMOND WATER",""],
	["PLAY RECORD 01","PLAY RECORD 02","PLAY RECORD 03"],
	["OPEN WEST UPLINK","","OPEN EAST LOOPBACK"],
]
const TAGS:=[
	["CASE 014","CASE 041","CASE 104"],
	["AMBER / INTAKE","BLUE / RETURN",""],
	["BLACKOUT CONTROL","ALMOND WATER",""],
	["SIDE 01","SIDE 02","SIDE 03"],
	["WEST / UPLINK","","EAST / LOOPBACK"],
]
const ORDER:=[1,2,0]
const PALETTES:=[
	["555c62","8c8980","465159","c2e0eb","e6bd64"],
	["323234","6a5a48","3e3a34","e1ac87","ff9e59"],
	["50595b","958e73","566568","ccdebb","9fcbbb"],
	["653b36","795a43","523f31","ffc587","d9a855"],
	["3c4656","62737d","344a57","cdd5e1","d1b278"],
]
const OUTBOUND:=[
	"CLAIM VERIFIED / Gate 02, now boarding for the utility halls.",
	"PRESSURE STABLE / The service stairs have unlocked.",
	"SUPPLIES FOUND / A stairwell marked HOTEL has opened.",
	"REPLY ACCEPTED / Do not answer the same recording twice.",
	"UPLINK ACCEPTED / One copy sent to the outside.",
]
const READY:=[1,2,2,3,1]

static func index(level:int)->int:
	return IDS.find(level)

static func header(i:int)->String:
	return "LEVEL %s   /   %s"%[LABELS[i],TITLES[i]]

static func activate(i:int, panel:int, step:int, timer:float, torch_on:bool)->Dictionary:
	var result:={"step":step,"timer":timer,"message":"","ok":false}
	if step>=READY[i]:
		result.message="VERIFIED / The exit is open."
		return result
	match i:
		0:
			if panel==1: _accept(result,1,0.,OUTBOUND[i])
			else: result.message="CLAIM REJECTED / Check the number on the dispatch card."
		1:
			if panel==0: _accept(result,1,30.,"INTAKE RUNNING / Follow the stripe to the blue return.")
			elif timer>0.: _accept(result,2,0.,OUTBOUND[i])
			else: result.message="NO PRESSURE / Start the amber intake first."
		2:
			if panel==0: _accept(result,1,0.,"SHUTTERS DOWN / Find the safe dispenser in the dark.")
			elif step==0: result.message="WINDOWS EXPOSED / Lower the blackout shutter first."
			elif torch_on: result.message="GLARE / Put the flashlight away to read the safe label."
			else: _accept(result,2,0.,OUTBOUND[i])
		3:
			if panel==ORDER[step]:
				_accept(result,step+1,0.,OUTBOUND[i] if step==2 else "REPLY RECORDED / %d OF 3"%(step+1))
			else:
				result.step=1 if panel==ORDER[0] else 0
				result.message="REPLY RESET / Read the order and answer in reverse."
		4:
			if panel==0: _accept(result,1,0.,OUTBOUND[i])
			else: result.message="LOOPBACK / That's your own voice. Try the west uplink."
	return result

static func _accept(result:Dictionary,step:int,timer:float,message:String)->void:
	result.merge({"step":step,"timer":timer,"message":message,"ok":true},true)

static func objective(i:int,step:int,timer:float)->String:
	if step>=READY[i]: return "FOLLOW THE GREEN EXIT"
	match i:
		0: return "CHECK THE CLAIM CARD"
		1: return "BLUE RETURN   /   %02d S"%ceili(timer) if timer>0. else "START THE AMBER INTAKE"
		2: return "LIGHT OFF BY THE DISPENSER" if step else "LOWER THE BLACKOUT SHUTTER"
		3: return "REVERSE THE CALL   /   %d OF 3"%step
		4: return "SEND THE RECORDING OUTSIDE"
	return ""

static func checkpoint(i:int,step:int)->int:
	# A timed state cannot be restored mid-countdown. Finish, or retry from intake.
	if i==1 and step==1: return 0
	return clampi(step,0,READY[i])
