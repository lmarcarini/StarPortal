class_name GateText
extends RefCounted
## What the interface says of the Gate (pure): the state line (IDLE, DIALLING, INCOMING,
## SHUTTER, RETURNING, or OPEN · the world) and the time left while open.
## Bible: docs/content/interface-reference.md section 4 (ring_hub)


## The gate status to show: open while a wormhole is locked.
static func status_of(state: GameState) -> StringName:
	if state.gate.mode == GateState.RingMode.LOCKED:
		return TopBarText.GATE_OPEN
	return TopBarText.gate_status(state)


## The state line of [param state], upper case.
static func line(state: GameState) -> String:
	var status: StringName = status_of(state)
	if status == TopBarText.GATE_INCOMING:
		return _tr("GATE_LINE_INCOMING") + OriginText.incoming(state)
	if status != TopBarText.GATE_OPEN:
		return _tr("GATE_LINE_" + String(status).to_upper())
	var world: String = AddressBookText.name_of_world(state.gate.connected_world_id, state)
	return _tr("GATE_LINE_OPEN").format({"world": world.to_upper()})


## "0:42" (hours:minutes) left on the open wormhole of [param state], or "". "<0:42" once
## something has gone through: strained, it closes sooner than that (InstabilityRules).
static func time_left(state: GameState) -> String:
	if status_of(state) != TopBarText.GATE_OPEN:
		return ""
	var minutes: int = maxi(GateQueries.open_ticks_left(state), 0)
	var most: String = "<" if state.gate.strain > 0 else ""
	return "%s%d:%02d" % [most, minutes / 60, minutes % 60]


## True when the Ring of [param state] is doing something worth showing: dialling, open,
## an incoming wormhole waiting, or an incursion.
static func is_active(state: GameState) -> bool:
	var gate: GateState = state.gate
	if gate.mode != GateState.RingMode.IDLE or gate.has_incoming():
		return true
	return state.incursion.is_active()


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
