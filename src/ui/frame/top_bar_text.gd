class_name TopBarText
extends RefCounted
## Text and states of the top bar's readouts, read from the simulation state with no side
## effects: today's net change of the funds (the Command ledger's rules), the beds, the
## power, the charge, and the gate chip.
## Bible: docs/content/interface-pass.md section 3

## Gate chip states.
const GATE_IDLE: StringName = &"idle"
const GATE_DIALLING: StringName = &"dialling"
const GATE_OPEN: StringName = &"open"
const GATE_INCOMING: StringName = &"incoming"
## The Shutter is closed (M4c-10).
const GATE_SHUTTER: StringName = &"shutter"
## A team coming home through its own wormhole (M4.9-13).
const GATE_RETURNING: StringName = &"returning"


## Today's net change of the funds in $k per day: the Command ledger's net line, rounded.
static func net_per_day(state: GameState) -> int:
	var lines: Array[CommandLine] = CommandLedger.lines(state)
	if lines.is_empty():
		return 0
	var net: CommandLine = lines.back()
	return roundi(net.per_day_tenths / 10.0)


## "+38/d", "-12/d" or "±0/d" for [param net_k] $k a day.
static func net_text(net_k: int) -> String:
	var sign: String = "+" if net_k > 0 else ("-" if net_k < 0 else "±")
	return _tr(&"TOPBAR_NET_PER_DAY").format({"net": "%s%d" % [sign, absi(net_k)]})


## "3/4": beds taken over beds built.
static func beds_text(state: GameState) -> String:
	return "%d/%d" % [StaffRules.beds_used(state), StaffRules.beds(state)]


## "25/35": MW allocated (running rooms and charging) over the plants' supply.
static func power_text(state: GameState) -> String:
	var used: int = roundi(PowerRules.allocated_mw(state))
	return "%d/%d" % [used, roundi(PowerRules.supply_mw(state))]


## "214/400": MWh stored over the capacitors' capacity.
static func charge_text(state: GameState) -> String:
	return "%d/%d" % [floori(state.power.stored_mwh), roundi(PowerRules.capacity_mwh(state))]


## The gate chip state of [param state]: open (LOCKED), dialling, incoming (a wormhole waits
## to be answered) or idle.
static func gate_status(state: GameState) -> StringName:
	var gate: GateState = state.gate
	var there: ExpeditionState = state.expeditions.at_world(gate.connected_world_id)
	var missing: bool = there != null and there.mode == ExpeditionState.Mode.MISSING
	if TeamContactRules.is_team_call(state) and not missing:
		return GATE_RETURNING
	if gate.mode == GateState.RingMode.LOCKED:
		return GATE_OPEN
	if gate.mode == GateState.RingMode.DIALING:
		return GATE_DIALLING
	if gate.incoming_faction != &"":
		return GATE_INCOMING
	if gate.shutter == GateState.Shutter.CLOSED:
		return GATE_SHUTTER
	return GATE_IDLE


## The gate chip text, three words at most (M4.10-06): "GATE: IDLE", "GATE: DIALLING",
## "GATE: INCOMING", "GATE: SHUTTER" or "OPEN ABYDOS 38m".
static func gate_text(state: GameState) -> String:
	var status: StringName = gate_status(state)
	if status != GATE_OPEN:
		return _tr(StringName("TOPBAR_GATE_" + String(status).to_upper()))
	var world: String = AddressBookText.name_of_world(state.gate.connected_world_id, state)
	var left: String = short_time(GateQueries.open_ticks_left(state))
	# Strained, the wormhole closes before its open time runs out (InstabilityRules).
	if state.gate.strain > 0:
		left = "<" + left
	return _tr(&"TOPBAR_GATE_OPEN").format({"world": world, "left": left})


## "1h05" or "38m" for [param ticks] in-game minutes: one word, for chips and monitors.
static func short_time(ticks: int) -> String:
	var minutes: int = maxi(ticks, 0)
	if minutes < 60:
		return "%dm" % minutes
	return "%dh%02d" % [minutes / 60, minutes % 60]


## "1 h 05 min" or "38 min" for [param ticks] in-game minutes.
static func time_left(ticks: int) -> String:
	var minutes: int = maxi(ticks, 0)
	if minutes < 60:
		return _tr(&"TOPBAR_MINUTES").format({"m": minutes})
	return _tr(&"TOPBAR_HOURS_MINUTES").format({"h": minutes / 60, "m": "%02d" % (minutes % 60)})


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
