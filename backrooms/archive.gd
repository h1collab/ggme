extends RefCounted

const RECORDS := [
	{"key":"TAPE 01  /  23:43","title":"THE NIGHT SHIFT","source":"NORA  /  LOCAL RECORDING","body":"Dispatch said the fluorescent hum was just a loose ballast. I was checking it when the service floor gave way. If they send anyone after me, check the clock. It keeps coming back to 23:47."},
	{"key":"TAPE 02  /  SIGNAL COPY","title":"IT COPIES SOUND","source":"NORA  /  LOCAL RECORDING","body":"I heard Dispatch say my name. Then it used my own voice to say my name again. If you hear somebody calling from a ward in the red corridor, don't stop. Only the steel door at the far end is real."},
	{"key":"TAPE 03  /  GARAGE ROUTE","title":"FOLLOW THE AMBER PIPE","source":"NORA  /  LOCAL RECORDING","body":"The garage has three manual breakers. Follow the amber pipe to the service bays. The lift is on its own circuit. When the speaker comes back, ask for Nora. The copy answers before you finish speaking."},
	{"key":"REPORT 04  /  LIFT LOG","title":"TWO CALLS, ONE CAR","source":"MAINTENANCE TERMINAL  /  AUDIT","body":"23:46 — Level 1 called Lift 01. Passenger: Nora Vale.\n23:47 — Ground called Lift 01. Passenger: Nora Vale.\nOperator note: the car had not moved between the calls."},
	{"key":"RECORD 05  /  STATION 94","title":"SOMEBODY TURNS THE WIND","source":"NORA  /  OUTGOING SIGNAL","body":"I tried all three relays. For a second the village played in reverse. The grass started moving before the wind came back. Find the station before the next loop. If the station says my name, let me finish first."}
]
const BREAKERS := [
	"LIGHT CIRCUIT  /  The lift landing is lit.",
	"DOOR CIRCUIT  /  Steel doors are unlocked.",
	"SPEAKER CIRCUIT  /  Someone is on the line."
]
const LIFT_LINES := [
	"YOU  /  Nora? Is that really you?",
	"NORA  /  Wait for me to finish. Then listen.",
	"NORA  /  Whatever presses GROUND next, it isn't me."
]


const FIELD_LINES := [
	"NORA / The house clocks have the same time. That isn't the sun you remember.",
	"NORA / If the shadows start moving in little jumps, stay on the road.",
	"NORA / All three relays. The station can hear you now."
]
