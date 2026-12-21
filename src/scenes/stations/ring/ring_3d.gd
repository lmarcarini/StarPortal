class_name Ring3D
extends Node3D
## The Ring in 3D (M5-03; the Blender model since 2026-12-16): the band with the game's 36 glyphs
## on a track that turns while the Ring dials and stops as each seal locks, eight clamps whose
## lamps light with the seals while their bolts slide in and their jaws close on the lamp (a
## failed dial flashes them and lets go; an incoming wormhole holds them all shut), the event
## horizon with its
## opening surge, a Ring-blue light that spills on the hall while open and flickers with the
## surface, and the Shutter as an iris of eight blades closing over the hole. Follows the
## [RingLayer]'s animation (open amount, shimmer, look, failure flash) so 2D and 3D agree.
## Reads the simulation's state only.
## Bible: docs/content/interface-reference.md sections 5 and 7

## Horizon light at full open: energy and range (metres).
const LIGHT_ENERGY: float = 10.0
const LIGHT_RANGE: float = 22.0
## Iris blades.
const BLADES: int = 8
## Clamps: how fast one locks or lets go (share per second).
const LOCK_SPEED: float = 3.0
## Glyph track: top speed while dialing (radians a second, clockwise), how fast it speeds up or
## slows down, and how long it stops as a seal locks (seconds).
const TRACK_SPEED: float = 0.7
const TRACK_ACCEL: float = 2.5
const TRACK_HOLD: float = 0.7
## Height of a person's middle above their feet (metres): where they touch the horizon.
const BODY_CENTRE: float = 0.9

var _ring: RingLayer = null
var _horizon: MeshInstance3D = MeshInstance3D.new()
var _horizon_material: ShaderMaterial = ShaderMaterial.new()
var _light: OmniLight3D = OmniLight3D.new()
var _lamps: Array[MeshInstance3D] = []
var _locks: Array[Node3D] = []
var _track: Node3D = null
var _track_speed: float = 0.0
var _track_hold: float = 0.0
var _seals_seen: int = 0
var _blades: Array[Node3D] = []
var _burst_age: float = -1.0
var _was_open: float = 0.0
var _ripples: HorizonRipples = HorizonRipples.new()


func _init() -> void:
	name = &"Ring3D"
	Ring3DBuild.body(self)
	_track = get_node("Track") as Node3D
	_locks = Ring3DBuild.locks(self)
	for lock: Node3D in _locks:
		_lamps.append(Ring3DBuild.lens_of(lock))
	_blades = Ring3DBuild.iris(self, BLADES)
	_horizon_material.shader = preload("res://src/scenes/stations/ring/horizon_3d.gdshader")
	_horizon.mesh = Ring3DBuild.disc()
	_horizon.scale = Vector3.ONE * (RingMesh.R_IN + 0.02)
	_horizon.material_override = _horizon_material
	_horizon.visible = false
	add_child(_horizon)
	_light.light_color = Color(0.36, 0.66, 1.0)
	_light.omni_range = LIGHT_RANGE
	_light.position = Vector3(0, 0, 2.5)
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(_light)


## Follows [param ring] (the 2D ring layer, which owns the animation).
func bind(ring: RingLayer) -> void:
	_ring = ring
	advance(0.0)
	_seals_seen = _ring.look.seals
	for i: int in _locks.size():
		Ring3DBuild.set_lock(_locks[i], 1.0 if _clamped(i) else 0.0, false)


## The horizon's material (for tests).
func get_horizon_material() -> ShaderMaterial:
	return _horizon_material


## The horizon light.
func get_light() -> OmniLight3D:
	return _light


## Starts a ripple on the horizon where someone went through, their feet at [param at] (global).
func ripple_at(at: Vector3) -> void:
	var body: Vector3 = to_local(at + Vector3(0, BODY_CENTRE, 0))
	_ripples.add(Vector2(body.x, body.y) / RingMesh.R_IN)


## The ripples running on the horizon.
func get_ripples() -> HorizonRipples:
	return _ripples


## Lamps lit now.
func lit_lamps() -> int:
	var count: int = 0
	for lamp: MeshInstance3D in _lamps:
		if lamp.material_override == Ring3DBuild.lamp_on:
			count += 1
	return count


## How far clamp [param i] is locked, 0 (open) to 1.
func lock_amount(i: int) -> float:
	return _locks[i].get_meta(&"amount", 0.0)


## How fast the glyph track turns now (radians a second).
func track_speed() -> float:
	return _track_speed


## How far the iris is closed, 0 to 1.
func iris_amount() -> float:
	return 0.0 if _blades.is_empty() else _blades[0].get_meta(&"amount", 0.0)


func _process(delta: float) -> void:
	advance(delta)


## Moves the Ring on by [param delta] seconds from the ring layer's state.
func advance(delta: float) -> void:
	if _ring == null:
		return
	_step_burst(delta)
	_ripples.advance(delta)
	_horizon_material.set_shader_parameter(&"ripples", _ripples.packed())
	var open: float = _ring.open_amount
	_horizon.visible = open > 0.0
	_horizon_material.set_shader_parameter(&"amount", open)
	_horizon_material.set_shader_parameter(&"time", _ring.shimmer)
	_horizon_material.set_shader_parameter(&"burst", HorizonLayer.burst_at(_burst_age))
	_horizon_material.set_shader_parameter(&"settle", settle_at(_burst_age))
	_horizon_material.set_shader_parameter(&"hostile", 1.0 if _ring.look.hostile else 0.0)
	var flicker: float = 0.9 + 0.1 * sin(_ring.shimmer * 7.0) * sin(_ring.shimmer * 2.3)
	var surge: float = 1.0 + 2.0 * HorizonLayer.burst_at(_burst_age)
	_light.light_energy = LIGHT_ENERGY * open * flicker * surge
	_light.visible = open > 0.0
	_light.light_color = Color(0.95, 0.4, 0.3) if _ring.look.hostile else Color(0.36, 0.66, 1.0)
	_show_lamps()
	_step_locks(delta)
	_step_track(delta)
	Ring3DBuild.set_iris(_blades, _ring.shutter_amount)


func _show_lamps() -> void:
	for i: int in _lamps.size():
		var lit: bool = i < _ring.look.seals
		if _ring.look.phase == RingLook.Phase.INCOMING:
			lit = int(_ring.shimmer * 6.0) % RingLook.SEALS == i or i == 0
		if _ring.is_flashing_failure():
			lit = Ring3DBuild.flash_on(_ring)
		_lamps[i].material_override = Ring3DBuild.lamp_on if lit else Ring3DBuild.lamp_off


## Whether clamp [param i] should be locked: its seal has locked, or a wormhole is coming in.
func _clamped(i: int) -> bool:
	if _ring.look.phase == RingLook.Phase.INCOMING:
		return true
	return i < _ring.look.seals and _ring.look.phase != RingLook.Phase.IDLE


## Moves each clamp toward its state (at once with reduced motion).
func _step_locks(delta: float) -> void:
	var still: bool = not Settings.get_bool(&"display", &"ambient_movement")
	for i: int in _locks.size():
		var target: float = 1.0 if _clamped(i) else 0.0
		var now: float = lock_amount(i)
		if is_equal_approx(now, target):
			continue
		var step: float = 1.0 if still else delta * LOCK_SPEED
		Ring3DBuild.set_lock(_locks[i], move_toward(now, target, step), target > now)


## Turns the glyph track while the Ring dials, stopping briefly as each seal locks (never with
## reduced motion).
func _step_track(delta: float) -> void:
	var seals: int = _ring.look.seals
	var dialing: bool = _ring.look.phase == RingLook.Phase.DIALING
	if dialing and seals > _seals_seen:
		_track_hold = TRACK_HOLD
	_seals_seen = seals
	_track_hold = maxf(0.0, _track_hold - delta)
	var want: float = TRACK_SPEED if dialing and _track_hold <= 0.0 else 0.0
	if not Settings.get_bool(&"display", &"ambient_movement"):
		want = 0.0
		_track_speed = 0.0
	var rate: float = TRACK_ACCEL * (3.0 if want < _track_speed else 1.0)
	_track_speed = move_toward(_track_speed, want, rate * delta)
	_track.rotation.z -= _track_speed * delta


## Starts the surge as the horizon begins to open (not with reduced motion) and ages it.
func _step_burst(delta: float) -> void:
	var opening: bool = _was_open <= 0.0 and _ring.open_amount > 0.0
	_was_open = _ring.open_amount
	if opening and Settings.get_bool(&"display", &"ambient_movement"):
		_burst_age = 0.0
	elif _burst_age >= 0.0:
		_burst_age += delta
		if _burst_age >= HorizonLayer.BURST_SECONDS:
			_burst_age = -1.0


## The ripple ring's progress [param age] seconds into the surge: 0 until the surge peaks,
## then 0 to 1 as it settles; 0 outside it.
static func settle_at(age: float) -> float:
	var peak: float = HorizonLayer.BURST_SECONDS * 0.35
	if age < peak or age >= HorizonLayer.BURST_SECONDS:
		return 0.0
	return (age - peak) / (HorizonLayer.BURST_SECONDS - peak)


## The surge strength now, 0 to 1.
func burst() -> float:
	return HorizonLayer.burst_at(_burst_age)


## Puts a Ring into [param station]'s 3D scene at its ring_inner marker, following
## [param ring]; returns it, or null when the station is not 3D.
static func install(station: StationScene, ring: RingLayer) -> Ring3D:
	var view: Station3D = station.get_3d()
	if view == null:
		return null
	var marker: Node3D = view.marker(&"ring_inner")
	var ring_3d: Ring3D = Ring3D.new()
	view.get_root().add_child(ring_3d)
	ring_3d.global_position = marker.global_position if marker != null else Vector3(0, 4.9, -0.2)
	ring_3d.bind(ring)
	var ramp: Node = view.get_root().get_node_or_null(^"TeamOnRamp")
	if ramp != null:
		ramp.connect(&"went_through", ring_3d.ripple_at)
	return ring_3d
