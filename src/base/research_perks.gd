class_name ResearchPerks
extends RefCounted
## The flags research sets to switch on a new verb or plan (M7: research-and-progression.md
## section 10), read by the rules they change. Pure.
## Bible: docs/content/research-and-progression.md section 10

## E10: the blast door plan.
const BLAST_DOOR: StringName = &"plan_blast_door"
## The BUILD tray's id of the blast door (BuildPalette.DOOR_ID).
const DOOR_ID: StringName = &"blast_door"
## E14: a stopped wave costs no charge.
const SHUTTER_MK2: StringName = &"shutter_mk2"
## S01: the charge gauge marks what a dial needs.
const GATE_CALIBRATION: StringName = &"gate_calibration"
## S18: the portal console's Comms: hail a world, or a team out on it, through the open Ring;
## a team in trouble calls while it stays open (FieldTrouble).
const RING_RADIO: StringName = &"ring_radio"
## S24: the condition of a team away, with the Ring closed too.
const HEALTH_TRACKER: StringName = &"health_tracker"
## E36: research buildings keep a weak output while their staff rest.
const AUTOMATED_INSTRUMENTS: StringName = &"automated_instruments"
## S19: the plasma device on the portal console shows how unstable the wormhole is.
const INSTABILITY_GAUGE: StringName = &"instability_gauge"
## S21: the plasma device also reads the instability as a number.
const GAUGE_SCALE: StringName = &"gauge_scale"
## S23: a wormhole pushes the stone out of a buried Ring.
const RING_BREACHING: StringName = &"ring_breaching"
## S06: incoming wormholes show their origin; warnings show their objective.
const ORIGIN_TRACING: StringName = &"origin_tracing"
## S25: the address screen tells a call of one of our teams from the rest.
const TEAM_SIGNATURE: StringName = &"team_signature"
## S26: each seal of an incoming call locks more slowly, so there is longer to decide.
const SEAL_DAMPING: StringName = &"seal_damping"
## S09: alien text in documents is partly translated.
const XENOLINGUISTICS: StringName = &"xenolinguistics"
## S11 prefix: "envoys_<faction>" marks an envoy exchange (its one alignment step is the
## project's own effect).
const ENVOYS_PREFIX: String = "envoys_"


## True when research has set [param flag] in [param state].
static func has(state: GameState, flag: StringName) -> bool:
	return state != null and state.flags.get(flag, false) == true


## The rooms the BUILD tray offers in [param state]: its unlocked rooms, and the blast door
## once its plan is known.
static func plans(state: GameState) -> Array[StringName]:
	var found: Array[StringName] = state.unlocks.rooms.duplicate()
	if has(state, BLAST_DOOR):
		found.append(DOOR_ID)
	return found
