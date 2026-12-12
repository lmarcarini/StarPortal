class_name GateDeskLayer
extends Control
## The portal view's diegetic controls: the ledge in the foreground (PortalLedge: the
## communicator, the mission clipboard and the Close breaker) and a click spot (DeskSpot) over
## the Drone's launch pad in the hall (GateDesk3D), kept in step with what the rail's keys would
## show (SendRailRules). The communicator hails the world on W and a team of ours on T (the knob
## follows: T while a team is on the Ring's world); the clipboard opens the mission sheet; the
## pad launches the Drone; the breaker shuts the wormhole, its cover lifted first while the
## Drone is out (MainKeyRules.close_needs_confirm). Every press goes through the portal view's
## rail, which stays as the logic (hidden) and still takes the keys 1 to 3.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal ledge)

## The breaker was pulled: the wormhole should close.
signal breaker_pulled

## Smallest spot, in pixels.
const MIN_SPOT: float = 96.0
## Seconds the breaker's cover stays up waiting for the pull.
const ARMED_SECONDS: float = 3.0
## Lamp colours.
const GREEN: Color = Color(0.35, 1.0, 0.45)
const AMBER: Color = Color(1.0, 0.7, 0.2)

var _simulation: Simulation = null
var _station: StationScene = null
var _rail: SendRail = null
var _ledge: PortalLedge = PortalLedge.new()
var _pad: DeskSpot = DeskSpot.new()
var _armed: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.name = "SpotCradle"
	_pad.pressed.connect(_press_rail.bind(&"drone"))
	add_child(_pad)
	_ledge.name = "PortalLedge"
	_ledge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_ledge)
	_ledge.communicator.pressed.connect(_on_communicator)
	_ledge.clipboard.pressed.connect(_press_rail.bind(&"team"))
	_ledge.breaker.pressed.connect(_on_breaker)


## Reads [param simulation] over [param station] (the Gate hall); presses go to [param rail].
func setup(simulation: Simulation, station: StationScene, rail: SendRail) -> void:
	_simulation = simulation
	_station = station
	_rail = rail


## The hall's Drone pad, or null when the station is not 3D.
func get_desk() -> GateDesk3D:
	if _station == null or _station.get_3d() == null or _station.get_3d().get_root() == null:
		return null
	return _station.get_3d().get_root().find_child("GateDesk", true, false) as GateDesk3D


## The ledge of props.
func get_ledge() -> PortalLedge:
	return _ledge


## The spot over the Drone pad.
func get_pad_spot() -> DeskSpot:
	return _pad


## True while the breaker's cover is up, waiting for the pull.
func is_armed() -> bool:
	return _armed > 0.0


## Shows the props and the pad for the state now.
func refresh() -> void:
	var desk: GateDesk3D = get_desk()
	if _simulation == null or desk == null:
		return
	var state: GameState = _simulation.state
	var looks: Dictionary[StringName, SendRailRules.KeyLook] = {}
	for look: SendRailRules.KeyLook in SendRailRules.looks(state):
		looks[look.id] = look
	var team_hail: bool = SendRailRules.team_is_hail(state)
	var comms: SendRailRules.KeyLook = looks[&"team"] if team_hail else looks[&"hail"]
	_ledge.communicator.team_channel = team_hail
	_apply(_ledge.communicator, comms, "PORTAL_PROP_COMMUNICATOR", comms.shown)
	var team: SendRailRules.KeyLook = looks[&"team"]
	_apply(_ledge.clipboard, team, "PORTAL_PROP_CLIPBOARD", not team_hail)
	if team_hail:
		_ledge.clipboard.set_help("PORTAL_DESK_TEAM_OUT")
	_ledge.clipboard.world_name = PortalViewText.world_line(state).get_slice("·", 1).strip_edges()
	_ledge.breaker.armed = is_armed()
	_ledge.breaker.set_help("PORTAL_DESK_ARMED" if is_armed() else "PORTAL_PROP_BREAKER")
	_refresh_pad(desk, looks[&"drone"])


func _apply(prop: LedgeProp, look: SendRailRules.KeyLook, help: String, own: bool) -> void:
	prop.state = look.state if own else IconKey.KeyState.UNAVAILABLE
	prop.set_help(help if own and prop.can_act() else String(look.reason))


func _refresh_pad(desk: GateDesk3D, look: SendRailRules.KeyLook) -> void:
	_pad.state = look.state
	_pad.set_help("PORTAL_DESK_CRADLE" if _pad.can_act() else String(look.reason))
	var colour: Color = GateDesk3D.DARK
	if look.state == IconKey.KeyState.READY:
		colour = GREEN
	elif look.state == IconKey.KeyState.ACTIVE:
		colour = AMBER
	desk.set_lamp(&"desk_cradle", colour, colour == AMBER)
	desk.set_docked(look.state == IconKey.KeyState.READY)
	var centre: Vector2 = _station.anchor(&"desk_cradle")
	var side: float = maxf(_station.radius(&"desk_cradle") * 2.0, MIN_SPOT)
	_pad.size = Vector2(side, side * 0.8)
	_pad.global_position = _station.get_global_transform() * centre - _pad.size * 0.5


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


func _on_communicator() -> void:
	_press_rail(&"team" if SendRailRules.team_is_hail(_simulation.state) else &"hail")


func _on_breaker() -> void:
	var needs_cover: bool = MainKeyRules.close_needs_confirm(_simulation.state)
	if needs_cover and not is_armed():
		_armed = ARMED_SECONDS
		refresh()
		return
	_armed = 0.0
	breaker_pulled.emit()
