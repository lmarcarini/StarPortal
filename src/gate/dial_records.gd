class_name DialRecords
extends RefCounted
## The Research Lab's start projects that read the Dial Log (S15 Dial records, S16 Ring echo
## analysis): earlier attempts at an address, and what a Blocked dial's echo says about the far
## Ring. Pure static over a GameState; empty answers until the research is done.
## Bible: docs/content/research-and-progression.md section 10 (S15, S16)

## Echo of a Blocked dial at a buried Ring.
const ECHO_BURIED: StringName = &"buried"
## Echo of a Blocked dial at a shielded Ring.
const ECHO_SHIELDED: StringName = &"shielded"


## The earlier Dial Log entries of [param address], oldest first; empty before Dial records or
## for a null address.
static func earlier(state: GameState, address: GateAddress) -> Array[DialLogEntry]:
	if address == null or not ResearchPerks.has(state, ResearchPerks.DIAL_RECORDS):
		return []
	return GateQueries.previous_attempts(state, address)


## The echo of a Blocked dial at [param world_id] ([constant ECHO_BURIED] or
## [constant ECHO_SHIELDED]); &"" before Ring echo analysis, for an unknown world or an open
## Ring.
static func echo_of(state: GameState, world_id: StringName) -> StringName:
	if not ResearchPerks.has(state, ResearchPerks.RING_ECHO) or state.galaxy == null:
		return &""
	var world: WorldRecord = state.galaxy.get_world(world_id)
	if world == null:
		return &""
	match world.ring_status:
		WorldDef.RingStatus.BURIED:
			return ECHO_BURIED
		WorldDef.RingStatus.SHIELDED:
			return ECHO_SHIELDED
	return &""


## The echo of Dial Log entry [param entry]: [method echo_of] its world when it was Blocked,
## else &"".
static func echo_of_entry(state: GameState, entry: DialLogEntry) -> StringName:
	if entry == null or entry.outcome != DialOutcome.Kind.BLOCKED:
		return &""
	return echo_of(state, entry.world_id)
