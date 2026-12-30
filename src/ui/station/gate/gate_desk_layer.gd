class_name GateDeskLayer
extends Control
## The portal view's console (PortalConsole: communications, mission, horizon cut-off and the
## Drone's controls), kept in step with what the rail's keys would show (SendRailRules). Comms hails
## the world, or a team of ours while one is on the Ring's world (the TEAM channel), once the Lab
## has made the Ring radio (S18; blank plates before); the mission bay opens the mission sheet;
## the Drone's controls launch it from its station in the hall; the cut-off shuts the
## wormhole, its guard lifted first while the Drone is out (MainKeyRules.close_needs_confirm).
## The instability gauge stands on the desk once researched (S19) and shows the wormhole's band.
## Every press goes through the portal view's rail, which stays as the logic (hidden) and still
## takes the keys 1 to 3.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The cut-off was pressed: the wormhole should close.
signal breaker_pulled

## Seconds the cut-off's guard stays up waiting for the press.
const ARMED_SECONDS: float = 3.0

## True while the Drone is away on its flight (seen leaving, or on its feed): the controls show
## it out, their lamps blinking amber. Set by the Gate station (DroneScreen.is_away).
var drone_away: Callable = Callable()
## True while the Shutter moves. Set by the Gate station.
var shutter_moving: Callable = Callable()

var _simulation: Simulation = null
var _station: StationScene = null
var _rail: SendRail = null
var _console: PortalConsole = PortalConsole.new()
var _armed: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_console.name = "PortalConsole"
	_console.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_console)
	_console.comms.pressed.connect(_on_comms)
	_console.mission.pressed.connect(_press_rail.bind(&"team"))
	_console.drone.pressed.connect(_press_rail.bind(&"drone"))
	_console.cutoff.pressed.connect(_on_cutoff)
	_console.shutter.pressed.connect(toggle_shutter)


## Reads [param simulation] over [param station] (the Gate hall); presses go to [param rail].
func setup(simulation: Simulation, station: StationScene, rail: SendRail) -> void:
	_simulation = simulation
	_station = station
	_rail = rail
	if has_hall():
		_console.hang_from(station.get_3d().get_camera())


## True when the hall is 3D (the console stands in for the keys only there).
func has_hall() -> bool:
	return _station != null and _station.get_3d() != null


## The console.
func get_console() -> PortalConsole:
	return _console


## True while the cut-off's guard is up, waiting for the press.
func is_armed() -> bool:
	return _armed > 0.0


## Shows the bays for the state now.
func refresh() -> void:
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	var open: bool = state.gate.mode == GateState.RingMode.LOCKED
	_console.wormhole = open
	_console.hostile = PortalViewText.is_guarded(state)
	_console.charge.stored = state.power.stored_mwh
	_console.charge.capacity = PowerRules.capacity_mwh(state)
	refresh_gauge()
	_refresh_shutter(state)
	var looks: Dictionary[StringName, SendRailRules.KeyLook] = {}
	for look: SendRailRules.KeyLook in SendRailRules.looks(state):
		looks[look.id] = look
	var team_hail: bool = SendRailRules.team_is_hail(state)
	var comms: SendRailRules.KeyLook = looks[&"team"] if team_hail else looks[&"hail"]
	_console.comms.fitted = ResearchPerks.has(state, ResearchPerks.RING_RADIO)
	_console.comms.team_channel = team_hail
	_apply(_console.comms, comms, "PORTAL_HINT_HAIL", comms.shown)
	var team: SendRailRules.KeyLook = looks[&"team"]
	_apply(_console.mission, team, "PORTAL_HINT_TEAM", not team_hail)
	if team_hail and _console.comms.fitted:
		_console.mission.hint = "PORTAL_DESK_TEAM_OUT"
	_mission_screen(team, team_hail)
	var drone: SendRailRules.KeyLook = looks[&"drone"]
	_apply(_console.drone, drone, "PORTAL_HINT_DRONE", true)
	var away: bool = drone_away.is_valid() and drone_away.call()
	var station: DroneStation3D.Status = DroneStation3D.status_of(state, away)
	_console.drone.fitted = DroneRules.is_known(state)
	_console.drone.built = DroneRules.has_bay(state)
	_console.drone.rebuilding = not state.probes.reorders.is_empty()
	if station == DroneStation3D.Status.EMPTY and _console.drone.rebuilding:
		_console.drone.hint = "PORTAL_HINT_DRONE_REBUILDING"
	_console.drone.docked = station == DroneStation3D.Status.DOCKED
	_console.drone.out = station == DroneStation3D.Status.AWAY
	_console.cutoff.state = IconKey.KeyState.READY if open else IconKey.KeyState.UNAVAILABLE
	_console.cutoff.guarded = MainKeyRules.close_needs_confirm(state)
	_console.cutoff.armed = is_armed()
	_console.cutoff.hint = "PORTAL_DESK_ARMED" if is_armed() else "PORTAL_HINT_CUTOFF"
	if not open:
		_console.cutoff.hint = "PORTAL_HINT_NO_WORMHOLE"


## Closes or opens the Shutter, while it can move.
func toggle_shutter() -> void:
	if can_move_shutter():
		_simulation.submit(SetShutterCommand.create(not ShutterRules.is_closed(_simulation.state)))
		refresh()


## True while the Shutter can move: it is installed and no wormhole stands in the Ring (a caller's
## last seal has not locked).
func can_move_shutter() -> bool:
	var shut: bool = ShutterRules.is_closed(_simulation.state)
	var free: bool = RingLook.call_seals < RingLook.SEALS
	return free and SetShutterCommand.create(not shut).validate(_simulation.state).is_ok


## What moving the Shutter does now (a translation key).
func shutter_label() -> String:
	return (
		"GATE_SHUTTER_OPEN" if ShutterRules.is_closed(_simulation.state) else "GATE_SHUTTER_CLOSE"
	)


func _refresh_shutter(state: GameState) -> void:
	var bay: ShutterBay = _console.shutter
	bay.fitted = ShutterRules.is_installed(state)
	bay.closed = ShutterRules.is_closed(state)
	bay.moving = shutter_moving.is_valid() and shutter_moving.call() == true
	var ready_now: bool = can_move_shutter()
	bay.state = IconKey.KeyState.READY if ready_now else IconKey.KeyState.UNAVAILABLE
	bay.hint = shutter_label() if ready_now else "PORTAL_HINT_SHUTTER_JAMMED"
	_console.trace = CallerTrace.of(state, RingLook.call_seals)


## Shows the instability gauge for the state now. The portal view calls it too while the bays wait,
## so the plasma goes on moving as a team walks through or the wormhole collapses.
func refresh_gauge() -> void:
	var state: GameState = _simulation.state
	_console.gauge.visible = ResearchPerks.has(state, ResearchPerks.INSTABILITY_GAUGE)
	_console.gauge.band = InstabilityRules.band(state)
	var scaled: bool = ResearchPerks.has(state, ResearchPerks.GAUGE_SCALE)
	_console.gauge.reading = InstabilityRules.level(state) if scaled else -1


func _apply(bay: ConsoleBay, look: SendRailRules.KeyLook, hint: String, own: bool) -> void:
	bay.state = look.state if own else IconKey.KeyState.UNAVAILABLE
	bay.hint = hint if own and bay.can_act() else String(look.reason)


func _mission_screen(look: SendRailRules.KeyLook, team_hail: bool) -> void:
	var bay: MissionBay = _console.mission
	bay.status_ok = look.state == IconKey.KeyState.READY and not team_hail
	if team_hail:
		bay.status_line = tr("PORTAL_STATUS_THROUGH")
	elif bay.status_ok:
		bay.status_line = tr("PORTAL_STATUS_READY")
	else:
		bay.status_line = tr("PORTAL_STATUS_NOT_READY")
	bay.reason = "" if bay.status_ok or team_hail else tr(String(look.reason))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _armed > 0.0:
		_armed = maxf(_armed - delta, 0.0)
	refresh()


func _press_rail(id: StringName) -> void:
	if _rail != null:
		_rail.press(id)
	refresh()


func _on_comms() -> void:
	_press_rail(&"team" if SendRailRules.team_is_hail(_simulation.state) else &"hail")


func _on_cutoff() -> void:
	var needs_guard: bool = MainKeyRules.close_needs_confirm(_simulation.state)
	if needs_guard and not is_armed():
		_armed = ARMED_SECONDS
		refresh()
		return
	_armed = 0.0
	breaker_pulled.emit()
