extends RefCounted

const TITLES := ["THE PASSENGER MANIFEST", "THE PUMP ROOM CARBON COPY", "THE WATCHMAN'S LETTER"]
const TABS := ["MANIFEST", "PUMP ORDER", "LETTER"]
const LOCATIONS := ["Ticket hall / the desk beyond the forms window.", "Pump room / the low workbench beside the north wall.", "Freight / a small desk behind the west loading lane."]
const TEXT := [
	"41 passengers on the return crossing. No one was logged disembarking. Someone pencilled in a forty-second name, then erased it. Under the graphite you can still make out: \"Mara Venn, relief watch.\" In the margin: \"Don't close the list until she calls in.\"",
	"03:16, emergency order. The pier beacon failed in fog. The recall circuit began replaying the last minute, keeping the crossing from leaving harbor. The main switch won't break the cycle. Rebuild the radio call and return power to the auxiliary beacon at Pier 04.",
	"If you see me walking the terminal, don't come looking for me. The circuit keeps copying my last inspection. I'm out on the launch with the passengers, listening. Take the ferry if you have to. If you can, give us one clean light to follow home. — Mara"
]
const DISCOVERY := ["A passenger list was left open at 03:17.", "The carbon copy describes an emergency recall circuit.", "The Watchman leaves a note signed Mara Venn."]

const DISPATCH_TITLE := "THE RETURN LINE"
const DISPATCH_LOG := [
	"The return line is silent. Its handset is on the left wall of the corridor before Pier 04. Reconstruct the radio call to power it.",
	"DISPATCH, 03:17: Forty-one on the list. Close the return ledger.\nMARA: I'm off the list, not off the boat. Don't answer with a count. Answer with my name.",
	"YOU: Mara Venn. Forty-one passengers. Pier Four is clear.\nMARA: That's the first time the line has let me answer. Keep it open. We're coming ashore."
]

const SEALED_TITLE := "THE UNSENT LETTER"
const SEALED_TEXT := "Mara — the office marked our return ticket VOID before we reached the quay. I hid the original blue stub under the maintenance tray in the pump room. It proves who was on duty, even if the ink disappears again. Bring it to Pier Four. — S."
const TICKET_TEXT := "ORIGINAL RETURN TICKET / Pier 04 / Relief watch M. Venn. A blue stamp crosses the void mark. The handwritten date is tomorrow."
