class_name GateDeskLayer
extends Control
## The gate desk's click spots in the portal view (diegetic portal controls, step 1): one
## DeskSpot over each instrument of the hall's GateDesk3D, placed where its marker projects,
## and the desk's lamps and Drone kept in step with what the rail's keys would show
## (SendRailRules). The radio hails the world; its TEAM channel hails a team that is through;
## the clipboard opens the mission sheet; the cradle launches the Drone; the breaker shuts the
## wormhole, its flip cover lifted first while the Drone is out
## (MainKeyRules.close_needs_confirm). Every press goes through the portal view's rail, which
## stays as the logic (hidden) and still takes the keys 1 to 3.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The gate desk)

## The breaker was pulled: the wormhole should close.
signal breaker_pulled

## Smallest spot, in pixels.
const MIN_SPOT: float = 96.0
## Seconds the breaker's cover stays up waiting for the pull.
const ARMED_SECONDS: float = 3.0
## Lamp colours.
const GREEN: Color = Color(0.35, 1.0, 0.45)
const AMBER: Color = Color(1.0, 0.7, 0.2)
const RED: Color = Color(1.0, 0.2, 0.15)
## The rail key each spot reads its look from and presses.
const RAIL_KEY: Dictionary[StringName, StringName] = {
	&"desk_radio": &"hail",
	&"desk_radio_team": &"team",
	&"desk_clipboard": &"team",
	&"desk_cradle": &"drone",
}

var _simulation: Simulation = null
var _station: StationScene = null
var _rail: SendRail = null
var _spots: Dictionary[StringName, DeskSpot] = {}
var _armed: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: StringName in GateDesk3D.PARTS:
		var spot := DeskSpot.new()
		spot.name = "Spot" + String(part).trim_prefix("desk_").to_pascal_case()
		spot.pressed.connect(_on_pressed.bind(part))
		_spots[part] = spot
		add_child(spot)


## Reads [param simulation] over [param station] (the Gate hall); presses go to [param rail].
func setup(simulation: Simulation, station: StationScene, rail: SendRail) -> void:
	_simulation = simulation
	_station = station
	_rail = rail


## The hall's desk, or null when the station is not 3D (the layer then has nothing to show).
func get_desk() -> GateDesk3D:
	if _station == null or _station.get_3d() == null or _station.get_3d().get_root() == null:
		return null
	return _station.get_3d().get_root().find_child("GateDesk", true, false) as GateDesk3D


## The spot over part [param part] (one of GateDesk3D.PARTS).
func get_spot(part: StringName) -> DeskSpot:
	return _spots[part]


## True while the breaker's cover is up, waiting for the pull.
func is_armed() -> bool:
	return _armed > 0.0


## Shows the desk for the state now and puts each spot over its part.
func refresh() -> void:
	var desk: GateDesk3D = get_desk()
	if _simulation == null or desk == null:
		return
	var state: GameState = _simulation.state
	var looks: Dictionary[StringName, SendRailRules.KeyLook] = {}
	for look: SendRailRules.KeyLook in SendRailRules.looks(state):
		looks[look.id] = look
	var team_hail: bool = SendRailRules.team_is_hail(state)
	for part: StringName in RAIL_KEY:
		var look: SendRailRules.KeyLook = looks[RAIL_KEY[part]]
		var own: bool = look.shown and (part != &"desk_clipboard" or not team_hail)
		own = own and (part != &"desk_radio_team" or team_hail)
		_show(part, look, own)
	desk.set_docked(looks[&"drone"].state == IconKey.KeyState.READY)
	desk.set_cover_open(is_armed())
	desk.set_lamp(&"desk_breaker", RED, is_armed())
	_spots[&"desk_breaker"].set_help("PORTAL_DESK_ARMED" if is_armed() else "PORTAL_DESK_BREAKER")
	_place()


func _show(part: StringName, look: SendRailRules.KeyLook, own: bool) -> void:
	var spot: DeskSpot = _spots[part]
	spot.state = look.state if own else IconKey.KeyState.UNAVAILABLE
	spot.visible = own or part != &"desk_radio_team"
	var ready: bool = own and spot.can_act()
	spot.set_help(_help(part) if ready else String(look.reason) if own else _off_help(part))
	var colour: Color = GateDesk3D.DARK
	if own and look.state == IconKey.KeyState.READY:
		colour = GREEN
	elif own and look.state == IconKey.KeyState.ACTIVE:
		colour = AMBER
	get_desk().set_lamp(part, colour, colour == AMBER)


func _help(part: StringName) -> String:
	return "PORTAL_DESK_" + String(part).trim_prefix("desk_").to_upper()


func _off_help(part: StringName) -> String:
	return "PORTAL_DESK_TEAM_OUT" if part == &"desk_clipboard" else "STATION_REASON_UNAVAILABLE"


func _place() -> void:
	for part: StringName in GateDesk3D.PARTS:
		var centre: Vector2 = _station.anchor(part)
		var side: float = maxf(_station.radius(part) * 2.0, MIN_SPOT)
		var spot: DeskSpot = _spots[part]
		spot.size = Vector2(side, side)
		spot.global_position = _station.get_global_transform() * centre - spot.size * 0.5


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _armed > 0.0:
		_armed = maxf(_armed - delta, 0.0)
	refresh()


func _on_pressed(part: StringName) -> void:
	if part == &"desk_breaker":
		_on_breaker()
		return
	if _rail != null:
		_rail.press(RAIL_KEY[part])
	refresh()


func _on_breaker() -> void:
	var needs_cover: bool = MainKeyRules.close_needs_confirm(_simulation.state)
	if needs_cover and not is_armed():
		_armed = ARMED_SECONDS
		refresh()
		return
	_armed = 0.0
	breaker_pulled.emit()
