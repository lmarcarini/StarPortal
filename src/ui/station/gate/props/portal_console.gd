class_name PortalConsole
extends Control
## The portal console: the control panel at the foot of the portal view, as if the player stood at
## it looking out at the Ring. The panel is a 3D model hung from the hall's camera
## (PortalConsole3D); this control lays the places to click over it and tells it what to show. Left
## to right: communications (CommsBay), the instability gauge in its jar (PlasmaGauge), the mission
## (MissionBay), the horizon cut-off in the middle (CutoffBay), the address screen over the
## Shutter's lever (AddressScreen, ShutterBay), the Drone's controls (DroneControlBay) and the
## charge (ChargeDial). GateDeskLayer reads the state into the bays and acts on their presses.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## Where the panel's top edge stands, as a share of the view's height.
const TOP: float = 0.708
## The parts each bay covers, and the one that warms under the pointer.
const COMMS: Array[String] = ["CommsBoard", "CommsDesk"]
const MISSION: Array[String] = ["MissionBoard", "MissionDesk"]
const CUTOFF: Array[String] = ["CutBox"]
const DRONE: Array[String] = ["LaunchBoard", "LaunchDesk", "DialFace"]
const SHUTTER: Array[String] = ["GateBoard", "ShutterDesk"]
const DIAL: Array[String] = ["DialFace"]
const GAUGE: Array[String] = ["GaugeStand", "GaugeJar"]
const DRONE_LAMPS: Array[StringName] = [&"LampDrone1", &"LampDrone2", &"LampDrone3"]

var comms: CommsBay = CommsBay.new()
var mission: MissionBay = MissionBay.new()
var cutoff: CutoffBay = CutoffBay.new()
var drone: DroneControlBay = DroneControlBay.new()
var shutter: ShutterBay = ShutterBay.new()
var charge: ChargeDial = ChargeDial.new()
## The plasma device on the panel (hidden before its research).
var gauge: PlasmaGauge = PlasmaGauge.new()
## What the address screen shows.
var trace: CallerTrace = CallerTrace.new():
	set(value):
		trace = value
		if is_instance_valid(_address):
			_address.trace = value
## True while a wormhole is open: its light falls on the panel.
var wormhole: bool = false
## True while the open wormhole leads to a guarded world: that light is red.
var hostile: bool = false
## True while the controls wait for people on the ramp.
var asleep: bool = false:
	set(value):
		asleep = value
		if _model != null:
			_model.asleep = value

var _model: PortalConsole3D = null
var _camera: Camera3D = null
var _reading: Label3D = null
var _address: AddressScreen = null
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var names: Dictionary[String, Control] = {
		"Comms": comms, "PlasmaGauge": gauge, "Mission": mission, "Cutoff": cutoff
	}
	names["Shutter"] = shutter
	names["Drone"] = drone
	names["Charge"] = charge
	for id: String in names:
		names[id].name = id
		add_child(names[id])
	gauge.visible = false
	comms.pressed.connect(_tap.bind(&"TalkKey"))
	mission.pressed.connect(_tap.bind(&"MissionKey"))
	cutoff.pressed.connect(_tap_cutoff)
	resized.connect(_layout)
	visibility_changed.connect(_raise)
	_layout()


func _process(delta: float) -> void:
	_time += delta
	refresh_model()


## Hangs the 3D panel from [param camera], in place of any it had.
func hang_from(camera: Camera3D) -> void:
	if camera == _camera and is_instance_valid(_model):
		return
	if is_instance_valid(_model):
		_model.queue_free()
	_camera = camera
	_model = PortalConsole3D.new()
	camera.add_child(_model)
	_model.show_picture("ScreenComms", CommsScreen.new(comms))
	_model.show_picture("ScreenMission", MissionScreen.new(mission))
	_address = AddressScreen.new()
	_model.show_picture("ScreenAddress", _address)
	_model.show_picture("ScreenDrone", DroneScopeScreen.new(drone))
	_model.show_pane("GaugeSeat", PlasmaPicture.new(gauge), 0.103)
	_reading = Label3D.new()
	_reading.font = RefText.MONO_BOLD
	_reading.font_size = 48
	_reading.pixel_size = 0.0007
	_reading.outline_size = 0
	_reading.layers = PortalConsole3D.LAYER
	_model.part("GaugeReading").add_child(_reading)
	_layout()
	_raise()
	refresh_model()


## The 3D panel, or null before hang_from.
func get_model() -> PortalConsole3D:
	return _model


## The bays that act, left to right.
func get_bays() -> Array[ConsoleBay]:
	return [comms, mission, cutoff, shutter, drone]


## The y of the panel's top edge.
func top_y() -> float:
	return size.y * TOP


## Shows the bays on the 3D panel: what is fitted, its lamps, and where its parts stand.
func refresh_model() -> void:
	if not is_instance_valid(_model):
		return
	_model.wormhole = wormhole
	_model.hostile = hostile
	_model.fit_kit("Comms", comms.fitted)
	_model.fit_kit("Drone", drone.fitted)
	_model.fit_kit("Shutter", shutter.fitted)
	_model.part("GaugeKit").visible = gauge.visible
	_reading.text = gauge.reading_text()
	_reading.modulate = gauge.ink().lightened(0.45)
	var team: bool = comms.team_channel
	_model.move(&"ToggleWorld", 0.0 if team else 1.0)
	_model.move(&"ToggleTeam", 1.0 if team else 0.0)
	_model.light_lamp(&"LampWorld", ConsoleScreen.PHOSPHOR, comms.can_act() and not team)
	_model.light_lamp(&"LampTeam", ConsoleScreen.PHOSPHOR, comms.can_act() and team)
	_model.light_mission_key(mission.can_act())
	_model.move(&"DialNeedle", charge.share())
	_refresh_cutoff()
	_refresh_shutter()
	_refresh_drone()
	var warm: Dictionary[StringName, ConsoleBay] = {
		&"TalkKey": comms,
		&"MissionKey": mission,
		&"CutButton": cutoff,
		&"ShutterLever": shutter,
		&"LaunchLever": drone
	}
	for id: StringName in warm:
		_model.warm(id, warm[id].get_glow() if warm[id].can_act() else 0.0)


func _refresh_cutoff() -> void:
	var on: bool = cutoff.can_act() and (not cutoff.armed or _blinks(2.0))
	_model.move(&"CutGuard", 1.0 if cutoff.is_guard_up() else 0.0)
	_model.light_lamp(&"LampCut", RefPaint.RED, on)
	_model.light_lamp(&"LampCut2", RefPaint.RED, on)


func _refresh_shutter() -> void:
	var on: bool = not shutter.moving or _blinks(3.0)
	_model.move(&"ShutterLever", 1.0 if shutter.closed else 0.0)
	_model.light_lamp(&"LampOpen", ConsoleScreen.PHOSPHOR, on and not shutter.closed)
	_model.light_lamp(&"LampShut", RefPaint.RED, on and shutter.closed)


func _refresh_drone() -> void:
	var alarm: bool = drone.out or drone.is_warning()
	var ready_now: bool = drone.docked and drone.can_act()
	var ink: Color = ConsoleScreen.AMBER if alarm else ConsoleScreen.PHOSPHOR
	for id: StringName in DRONE_LAMPS:
		_model.light_lamp(id, ink, ready_now or (alarm and _blinks(1.6)))
	_model.move(&"LaunchLever", 1.0 if drone.out else 0.0)


func _blinks(hertz: float) -> bool:
	return fmod(_time * hertz, 1.0) < 0.6


func _tap(part: StringName) -> void:
	if is_instance_valid(_model):
		_model.tap(part)


## The button goes down only when the guard is out of its way.
func _tap_cutoff() -> void:
	if cutoff.armed or not cutoff.guarded:
		_tap(&"CutButton")


func _raise() -> void:
	if is_instance_valid(_model):
		_model.raised = is_visible_in_tree()


func _layout() -> void:
	if not is_instance_valid(_model) or size.y <= 0.0:
		return
	var places: Dictionary[Control, Array] = {
		comms: COMMS,
		mission: MISSION,
		cutoff: CUTOFF,
		shutter: SHUTTER,
		drone: DRONE,
		charge: DIAL,
		gauge: GAUGE
	}
	for control: Control in places:
		var parts: Array[String] = []
		parts.assign(places[control])
		var rect: Rect2 = _model.place_of(parts, size, _camera.fov)
		control.position = rect.position
		control.size = rect.size
	for k: int in get_bays().size() - 1:
		_divide(get_bays()[k], get_bays()[k + 1])


## Ends [param left] where [param right] begins, halfway through what they share.
func _divide(left: Control, right: Control) -> void:
	var middle: float = (left.position.x + left.size.x + right.position.x) * 0.5
	left.size.x = middle - left.position.x
	right.size.x += right.position.x - middle
	right.position.x = middle
