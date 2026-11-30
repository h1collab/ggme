extends RefCounted

# Archive IDs are persisted in a bit mask. Append, never reorder.
const C324_BLUE:=5
const C324_TALLY:=6
const C324_LAST:=7
const RECORD_TOTAL:=8
const HINTS := [
	"Search the first stretch of yellow rooms for the night-shift tape.",
	"Search the yellow rooms for Nora’s warning about the red ward.",
	"Search the yellow rooms for the garage-route tape.",
	"Check the maintenance nook near the garage lift.",
	"Complete the broadcast at Station 94.",
	"Check the cabinet to the left of the lift doors on C-324.",
	"Inspect the wall rack to the right of the lift doors on C-324.",
	"Look on the rear dispatch shelf inside Car 324."
]

const RECORDS := [
	{"key":"TAPE 01  /  23:43","level":"LEVEL 0","class":2,"title":"THE NIGHT SHIFT","source":"NORA  /  LOCAL RECORDING","body":"Dispatch said the fluorescent hum was just a loose ballast. I was checking it when the service floor gave way. If they send anyone after me, check the clock. It keeps coming back to 23:47."},
	{"key":"TAPE 02  /  SIGNAL COPY","level":"LEVEL !","class":5,"title":"IT COPIES SOUND","source":"NORA  /  LOCAL RECORDING","body":"I heard Dispatch say my name. Then it used my own voice to say my name again. If you hear somebody calling from a ward in the red corridor, don't stop. Only the steel door at the far end is real."},
	{"key":"TAPE 03  /  GARAGE ROUTE","level":"LEVEL 1","class":3,"title":"FOLLOW THE AMBER PIPE","source":"NORA  /  LOCAL RECORDING","body":"The garage has three manual breakers. Follow the amber pipe to the service bays. The lift is on its own circuit. When the speaker comes back, ask for Nora. The copy answers before you finish speaking."},
	{"key":"REPORT 04  /  LIFT LOG","level":"LIFT 01","class":7,"title":"TWO CALLS, ONE CAR","source":"MAINTENANCE TERMINAL  /  AUDIT","body":"23:46 — Level 1 called Lift 01. Passenger: Nora Vale.\n23:47 — Ground called Lift 01. Passenger: Nora Vale.\nOperator note: the car had not moved between the calls."},
	{"key":"RECORD 05  /  STATION 94","level":"LEVEL 94","class":7,"title":"SOMEBODY TURNS THE WIND","source":"NORA  /  OUTGOING SIGNAL","body":"I tried all three relays. For a second the village played in reverse. The grass started moving before the wind came back. Find the station before the next loop. If the station says my name, let me finish first."},
	{"key":"MEMO 06  /  C-324 SERVICE ALCOVE","level":"LEVEL C-324","class":0,"title":"THE BLUE STRIPE","source":"MIRA  /  SERVICE MEMO","body":"No entities on the landings we checked. The floor plan still shifts. On the real car, a blue stripe continues from the wall onto the door. I painted it after the lights went out. Follow it when the numbers stop agreeing."},
	{"key":"MANIFEST 07  /  CAR 324","level":"LEVEL C-324","class":0,"title":"THE PASSENGER TALLY","source":"ELIAS  /  HANDWRITTEN MANIFEST","body":"The panel insists on counting passengers. We sent the car up empty and logged the stops that answered. There's a space left beside my name. That's for whoever finds the route, not whoever drew it."},
	{"key":"MESSAGE 08  /  FINAL ASCENT","level":"LEVEL C-324","class":0,"title":"THE LAST STOP","source":"NORA  /  OUTGOING RECORDING","body":"Mira marked the doors. Elias wrote down the stops. I put their notes in order. When the display reaches 1000, don't wait for our voices. The car takes a while to hear the doors open. Your feet won't."}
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
