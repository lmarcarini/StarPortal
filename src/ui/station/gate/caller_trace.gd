class_name CallerTrace
extends RefCounted
## What the address screen of the portal console says, pure: the address the Ring is on, seal by
## seal. A caller's glyphs stay "?" until the Lab traces origins (S06); traced, the name of a known
## world comes with the fifth seal. A traced address does not say who dials: only the team
## signature (S25) tells one of our teams from the rest, at the third seal. With a wormhole of our
## own open it shows the address dialled.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)

## How the line under the glyphs reads: plain, a warning, or one of ours.
enum Tone { PLAIN, WARNING, OURS }

## Seals locked before the origin's name and the team signature are read.
const NAME_SEALS: int = 5
const SIGNATURE_SEALS: int = 3
const SEALS: int = 8

## Upper line, seals locked, and the line under the glyphs (translated).
var title: String = ""
var seals: int = 0
var caption: String = ""
var tone: Tone = Tone.PLAIN
## The glyph of each seal, -1 where it is not known; empty with no address.
var glyphs: Array[int] = []


## The screen for [param state] with [param locked] seals of a call locked (all of an open Ring).
static func of(state: GameState, locked: int) -> CallerTrace:
	var trace := CallerTrace.new()
	var gate: GateState = state.gate
	if gate.has_incoming():
		trace.seals = clampi(locked, 0, SEALS)
		trace._read_caller(state)
	elif gate.mode == GateState.RingMode.LOCKED:
		trace.seals = SEALS
		trace._read_open(state)
	elif IncomingCalls.is_jammed(state):
		trace.seals = SEALS
		trace.title = _tr("ADDRESS_CONNECTED")
		trace.tone = Tone.WARNING
		trace.caption = _tr("ADDRESS_UNKNOWN")
		trace._spell(state, &"")
	else:
		trace.title = _tr("ADDRESS_IDLE")
	return trace


## True when the base can tell that the waiting call is a team of ours, [param locked] seals in.
static func knows_team(state: GameState, locked: int) -> bool:
	var signature: bool = ResearchPerks.has(state, ResearchPerks.TEAM_SIGNATURE)
	return signature and locked >= SIGNATURE_SEALS and IncomingCalls.is_ours(state)


func _read_caller(state: GameState) -> void:
	title = _tr("ADDRESS_INCOMING")
	tone = Tone.WARNING
	var traced: bool = ResearchPerks.has(state, ResearchPerks.ORIGIN_TRACING)
	var world: StringName = IncomingCalls.origin(state)
	_spell(state, world if traced else &"")
	caption = _tr("ADDRESS_TRACING" if traced else "ADDRESS_UNKNOWN")
	if traced and seals >= NAME_SEALS:
		caption = _from(state, world)
	if knows_team(state, seals):
		tone = Tone.OURS
		caption = _tr("ADDRESS_OURS").format({"number": IncomingCalls.team(state).number})
	elif seals >= SIGNATURE_SEALS and ResearchPerks.has(state, ResearchPerks.TEAM_SIGNATURE):
		caption = "%s · %s" % [_tr("ADDRESS_NOT_OURS"), caption]


func _read_open(state: GameState) -> void:
	var gate: GateState = state.gate
	title = _tr("ADDRESS_CONNECTED")
	var dialled: bool = not gate.is_incoming_lock()
	var known: bool = dialled or TeamContactRules.is_team_call(state)
	known = known or ResearchPerks.has(state, ResearchPerks.ORIGIN_TRACING)
	_spell(state, gate.connected_world_id if known else &"")
	caption = _name(state, gate.connected_world_id) if known else _tr("ADDRESS_UNKNOWN")


## The glyphs of [param world] from the base, one for each seal; unknown for &"".
func _spell(state: GameState, world: StringName) -> void:
	glyphs.resize(SEALS)
	glyphs.fill(-1)
	if world.is_empty() or state.galaxy == null or state.galaxy.get_world(world) == null:
		return
	var address: GateAddress = state.galaxy.address_of(world, state.galaxy.home().origin_glyph)
	for index: int in address.coordinates.size():
		glyphs[index] = address.coordinates[index]
	glyphs[SEALS - 1] = address.origin


static func _from(state: GameState, world: StringName) -> String:
	for entry: AddressEntry in state.address_book.entries:
		if entry.world_id == world and not world.is_empty():
			return _tr("ADDRESS_FROM").format({"world": _name(state, world)})
	return _tr("ADDRESS_NEW")


static func _name(state: GameState, world: StringName) -> String:
	return AddressBookText.name_of_world(world, state).to_upper()


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
