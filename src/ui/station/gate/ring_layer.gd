class_name RingLayer
extends Control
## The Ring's live layer over the Gate plate: a seal lamp on each clamp, lit as its seal locks
## (a failed dial plays its reason, HorizonFailure, then flashes them), and the shared animation
## the horizon, light and Shutter layers read: [member open_amount] grows as the water covers the
## hole on a lock, once the lock sequence has left the screen (RingLook), and shrinks on a close.
## Reads the simulation's state only.
## Bible: docs/content/interface-rethink.md sections 4 (Gate) and 7

## Seconds the horizon takes to cover the hole (then comes the surge, HorizonMotion) and to
## drain away (to the thump of the sound gate_close).
const OPEN_SECONDS: float = 1.3
const CLOSE_SECONDS: float = 1.1
## Seconds the Shutter takes to close or open.
const SHUTTER_SECONDS: float = 3.0
## Seconds the lamps flash at the end of a failed dial.
const FAIL_SECONDS: float = 0.8
## Lamp colours: lit amber, the Ring's blue once open.
const LAMP_LIT: Color = Color("#ffb347")
const LAMP_OFF: Color = Color("#3a3128")

## How open the horizon is, 0 to 1.
var open_amount: float = 0.0
## Seconds of shimmer so far (frozen when motion is reduced).
var shimmer: float = 0.0
## The look being animated towards.
var look: RingLook = RingLook.new()
## How closed the Shutter is, 0 to 1.
var shutter_amount: float = 0.0
## The 3D Ring when the station is 3D (it draws the lamps, horizon, light and Shutter).
var ring_3d: Ring3D = null
## The dial failing now, if any.
var failure: HorizonFailure = HorizonFailure.new()

var _simulation: Simulation = null
var _station: StationScene = null
var _horizon: HorizonLayer = null
var _fail_left: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _enter_tree() -> void:
	EventBus.dial_resolved.connect(_on_dial_resolved)


func _exit_tree() -> void:
	EventBus.dial_resolved.disconnect(_on_dial_resolved)


## Follows [param simulation]'s Gate, drawn over [param station]. Snaps to the state.
func bind(simulation: Simulation, station: StationScene) -> void:
	_simulation = simulation
	_station = station
	_read()
	open_amount = 1.0 if look.phase == RingLook.Phase.OPEN else 0.0
	shutter_amount = 1.0 if look.shutter_closed else 0.0
	queue_redraw()


## Shows a dial failing for [param reason] on the Ring; its lamps flash as it ends.
func fail(reason: HorizonFailure.Kind) -> void:
	failure.start(reason)


## Ends a failing dial at once.
func end_failure() -> void:
	_fail_left = 0.0
	if failure.is_playing():
		failure.stop()
		open_amount = 0.0


## Moves the animation on by [param delta] real seconds.
func advance(delta: float) -> void:
	_fail_left = maxf(0.0, _fail_left - delta)
	if failure.advance(delta):
		_fail_left = FAIL_SECONDS
		open_amount = 0.0
	_read()
	if failure.is_playing():
		open_amount = failure.amount()
	else:
		var target: float = 1.0 if look.phase == RingLook.Phase.OPEN else 0.0
		var seconds: float = OPEN_SECONDS if target > open_amount else CLOSE_SECONDS
		open_amount = move_toward(open_amount, target, delta / seconds)
	var shut: float = 1.0 if look.shutter_closed else 0.0
	shutter_amount = move_toward(shutter_amount, shut, delta / SHUTTER_SECONDS)
	if Settings.get_bool(&"display", &"ambient_movement"):
		shimmer += delta
	queue_redraw()


## True while a failed dial's lamps flash.
func is_flashing_failure() -> bool:
	return _fail_left > 0.0


## The Drone hit the middle of the horizon: a ripple stronger than a person's.
func splash() -> void:
	var on_3d: bool = is_instance_valid(ring_3d)
	if not on_3d and _horizon == null:
		return
	var ripples: HorizonRipples = ring_3d.get_ripples() if on_3d else _horizon.get_ripples()
	ripples.add(Vector2.ZERO, HorizonRipples.DRONE_STRENGTH)


func _process(delta: float) -> void:
	advance(delta)


func _read() -> void:
	if _simulation == null:
		return
	look = RingLook.of_state(_simulation.state)
	if not failure.is_playing():
		return
	if look.phase != RingLook.Phase.IDLE:
		# Something else has the Ring now: a new dial, or a call.
		end_failure()
		return
	look.phase = RingLook.Phase.DIALING
	look.seals = failure.seals()


# A dial nobody watches on the dialing screen (GateDialFlow plays those once it has gone).
func _on_dial_resolved(outcome: int, _key: String) -> void:
	var reason: HorizonFailure.Kind = HorizonFailure.of_outcome(outcome as DialOutcome.Kind)
	if reason == HorizonFailure.Kind.NONE or _simulation == null:
		return
	if not _simulation.state.clock.holds.has(GateDialFlow.HOLD):
		fail(reason)


func _draw() -> void:
	if _station == null or ring_3d != null:
		return
	var r: float = maxf(4.0, _station.radius(&"ring_outer") * 0.05)
	for i: int in RingLook.SEALS:
		var at: Vector2 = _station.anchor(StringName("clamp_%d" % i))
		var lit: bool = i < look.seals
		if look.phase == RingLook.Phase.INCOMING:
			lit = int(shimmer * 6.0) % RingLook.SEALS == i or i == 0
		if _fail_left > 0.0:
			lit = int(_fail_left * 8.0) % 2 == 0
		draw_circle(at, r * 1.3, Color(0, 0, 0, 0.6))
		draw_circle(at, r, LAMP_LIT if lit else LAMP_OFF)
		if lit:
			draw_circle(at, r * 2.4, Color(LAMP_LIT, 0.22))


## Adds the Ring's layers to [param station] for [param simulation]: the hall light, the
## horizon, the Shutter and the seal lamps, in that order. Returns the ring layer.
static func install(station: StationScene, simulation: Simulation) -> RingLayer:
	var ring: RingLayer = RingLayer.new()
	ring.name = "RingLayer"
	var light: GateLightLayer = GateLightLayer.new()
	light.name = "GateLight"
	var horizon: HorizonLayer = HorizonLayer.new()
	horizon.name = "Horizon"
	ring._horizon = horizon
	var shutter: ShutterLayer = ShutterLayer.new()
	shutter.name = "Shutter"
	station.add_layer(light, 10)
	station.add_layer(horizon, 20)
	station.add_layer(shutter, 30)
	station.add_layer(ring, 40)
	ring.bind(simulation, station)
	light.bind(ring, station)
	horizon.bind(ring, station)
	shutter.bind(ring, station)
	var layers: Array[CanvasItem] = [light, horizon, shutter]
	ring.fit_3d(layers)
	station.mode_changed.connect(ring.fit_3d.bind(layers))
	return ring


## Shows the 3D Ring when the station is 3D (the 2D [param layers] stand down), else the 2D
## layers.
func fit_3d(layers: Array[CanvasItem]) -> void:
	if not is_instance_valid(ring_3d):
		ring_3d = null
	if _station.get_3d() == null:
		ring_3d = null
	elif ring_3d == null:
		ring_3d = Ring3D.install(_station, self)
	var on_3d: bool = ring_3d != null
	for layer: CanvasItem in layers:
		layer.visible = not on_3d
		layer.process_mode = Node.PROCESS_MODE_DISABLED if on_3d else Node.PROCESS_MODE_INHERIT
	queue_redraw()
