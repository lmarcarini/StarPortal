class_name PersonWalk
extends RefCounted
## Makes one person's walk out of the shared one, once, when the person is
## built: every key of the model's "walk" is turned further by the numbers of [PersonGait], and the
## hips are set so that the lower foot stays on the floor. Playing it costs what the shared one
## does.
## Bible: docs/content/portraits.md

const SIDES: Dictionary[String, float] = {"L": 1.0, "R": -1.0}
const ARM: Array[String] = ["arm", "forearm", "hand", "fingers"]
const LEG: Array[String] = ["leg", "shin", "foot", "toes"]
## Keys in one stride.
const KEYS: int = 16
## The shared walk's arm swing, in degrees (tools/people/movement.py).
const SWING: float = 14.0
## The heel under the ankle and the tip before the toes' joint, in metres.
const HEEL := Vector3(0.0, -0.075, -0.05)
const TIP := Vector3(0.0, -0.025, 0.07)
## A limp: how much of the stride is left, how stiff the bad (right) knee stays, how far the body
## drops over it in degrees, how much faster it leaves that foot, and how the hand is held to the
## side (the elbow's bend, and the turn inward).
const LIMP_STRIDE: float = 0.72
const LIMP_KNEE: float = 0.5
const LIMP_DROP: float = 8.0
const LIMP_LEAN: float = 5.0
const LIMP_HASTE: float = 0.32
const LIMP_ELBOW: float = 62.0
const LIMP_INWARD: float = 50.0

## The movement, ready for an AnimationPlayer.
var animation: Animation = null
## Metres a figure of scale 1 covers in one second of it.
var pace: float = 1.3

var _gait: Dictionary[String, float] = {}
var _limps: bool = false
var _rests: Dictionary[String, Vector3] = {}
var _parents: Dictionary[String, String] = {}
var _order: Array[String] = []


## The walk of someone with [param gait] made from [param shared], the walk of the model of
## [param skeleton]; limping when [param limps].
static func make(
	shared: Animation, skeleton: Skeleton3D, gait: Dictionary[String, float], limps: bool
) -> PersonWalk:
	var walk := PersonWalk.new()
	walk._gait = gait
	walk._limps = limps
	walk._read(skeleton)
	walk._bake(shared)
	return walk


func _read(skeleton: Skeleton3D) -> void:
	for bone: int in skeleton.get_bone_count():
		var bone_name: String = skeleton.get_bone_name(bone)
		var above: int = skeleton.get_bone_parent(bone)
		_order.append(bone_name)
		_rests[bone_name] = skeleton.get_bone_rest(bone).origin
		_parents[bone_name] = skeleton.get_bone_name(above) if above >= 0 else ""


func _bake(shared: Animation) -> void:
	var turns: Dictionary[String, int] = {}
	var hips: int = -1
	for track: int in shared.get_track_count():
		var bone: String = String(shared.track_get_path(track).get_concatenated_subnames())
		if shared.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			turns[bone] = track
		elif shared.track_get_type(track) == Animation.TYPE_POSITION_3D:
			hips = track
	var node: String = String(shared.track_get_path(hips).get_concatenated_names())
	_start_tracks(node, shared.length)
	var reach := Vector2(INF, -INF)
	for key: int in KEYS + 1:
		var phase: float = float(key % KEYS) / KEYS
		var at: float = _warped(phase)
		var world: Dictionary[String, Quaternion] = _pose(shared, turns, at * shared.length)
		var place: Vector3 = shared.position_track_interpolate(hips, at * shared.length)
		var before: float = _lowest(world)
		_restyle(world, at)
		place.y += before - _lowest(world) + _lift(at)
		_write_key(float(key) / KEYS * shared.length, place, world)
		var ankle: float = _place(world, "foot.L").z
		reach = Vector2(minf(reach.x, ankle), maxf(reach.y, ankle))
	# The foot on the floor goes back by its whole reach in a little under half the stride's time.
	pace = 2.0 * (reach.y - reach.x) / shared.length


## Track 0 moves the hips; track 1 + n turns bone n.
func _start_tracks(node: String, seconds: float) -> void:
	animation = Animation.new()
	animation.length = seconds
	animation.loop_mode = Animation.LOOP_LINEAR
	animation.track_set_path(
		animation.add_track(Animation.TYPE_POSITION_3D), NodePath("%s:%s" % [node, _order[0]])
	)
	for bone: String in _order:
		var track: int = animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(track, NodePath("%s:%s" % [node, bone]))


func _write_key(time: float, place: Vector3, world: Dictionary[String, Quaternion]) -> void:
	animation.position_track_insert_key(0, time, place)
	for index: int in _order.size():
		var bone: String = _order[index]
		var above: Quaternion = world.get(_parents[bone], Quaternion.IDENTITY)
		var own: Quaternion = (above.inverse() * world[bone]).normalized()
		animation.rotation_track_insert_key(index + 1, time, own)


## Someone who limps hurries off the bad foot: their time runs unevenly.
func _warped(phase: float) -> float:
	return phase + LIMP_HASTE / TAU * (cos(phase * TAU) - 1.0) if _limps else phase


func _lift(phase: float) -> float:
	return _gait["bounce"] * (0.5 - 0.5 * cos(phase * TAU * 2.0))


## Every bone's turn seen from outside at [param time].
func _pose(
	shared: Animation, turns: Dictionary[String, int], time: float
) -> Dictionary[String, Quaternion]:
	var world: Dictionary[String, Quaternion] = {}
	for bone: String in _order:
		var above: Quaternion = world.get(_parents[bone], Quaternion.IDENTITY)
		var own := Quaternion.IDENTITY
		if turns.has(bone):
			own = shared.rotation_track_interpolate(turns[bone], time)
		world[bone] = above * own
	return world


func _restyle(world: Dictionary[String, Quaternion], phase: float) -> void:
	var step: float = cos(phase * TAU)
	var rock: float = _gait["roll"] * sin(phase * TAU)
	if _limps:
		rock -= LIMP_DROP * maxf(0.0, -sin(phase * TAU))
	var lean: float = _gait["lean"] + (LIMP_LEAN if _limps else 0.0)
	_turn(world, ["hips"], Vector3(lean * 0.25, 0.0, -rock * 0.3))
	_turn(world, ["spine"], Vector3(lean * 0.7, 0.0, -rock * 0.6))
	_turn(world, ["chest", "shoulder.L", "shoulder.R"], Vector3(lean, 0.0, -rock))
	_turn(world, ["neck"], Vector3(lean * 0.6 + _gait["head"] * 0.6, 0.0, -rock * 0.4))
	_turn(world, ["skull"], Vector3(_gait["head"], 0.0, 0.0))
	for side: String in SIDES:
		_restyle_arm(world, side, step)
		_restyle_leg(world, side)


func _restyle_arm(world: Dictionary[String, Quaternion], side: String, step: float) -> void:
	var sign_of: float = SIDES[side]
	var swing: float = (_gait["arms"] - 1.0) * SWING * step * sign_of
	var held: bool = _limps and side == "R"
	var elbow: float = LIMP_ELBOW if held else _gait["elbows"]
	if held:
		swing = SWING * step
	for index: int in ARM.size():
		var bend: float = swing - (elbow if index > 0 else 0.0)
		var inward: float = LIMP_INWARD if held and index > 0 else 0.0
		var turned := Vector3(bend, inward, sign_of * _gait["out"])
		_turn(world, ["%s.%s" % [ARM[index], side]], turned)


func _restyle_leg(world: Dictionary[String, Quaternion], side: String) -> void:
	var stride: float = _gait["stride"] * (LIMP_STRIDE if _limps else 1.0)
	var thigh: Quaternion = world["leg." + side]
	var knee: Quaternion = thigh.inverse() * world["shin." + side]
	var ankle: Quaternion = world["shin." + side].inverse() * world["foot." + side]
	var toes: Quaternion = world["foot." + side].inverse() * world["toes." + side]
	var bend: float = LIMP_KNEE if _limps and side == "R" else 1.0
	thigh = _scaled(thigh, stride)
	knee = _scaled(knee, lerpf(1.0, stride, 0.6) * bend)
	world["leg." + side] = thigh
	world["shin." + side] = thigh * knee
	world["foot." + side] = world["shin." + side] * _scaled(ankle, stride)
	world["toes." + side] = world["foot." + side] * _scaled(toes, stride)
	var inward: float = _inward(world, side)
	for part: String in LEG:
		_turn(world, ["%s.%s" % [part, side]], Vector3(0.0, 0.0, inward if part != "foot" else 0.0))


## The degrees the leg of [param side] must turn sideways at the hip for the ankles to pass as far
## apart as the gait's "feet" says, whatever the stride.
func _inward(world: Dictionary[String, Quaternion], side: String) -> float:
	if _gait["feet"] <= 0.0:
		return 0.0
	var hip: Vector3 = _place(world, "leg." + side)
	var leg: Vector3 = _place(world, "foot." + side) - hip
	var wanted: float = _rests["leg." + side].x * _gait["feet"] - hip.x
	var long: float = Vector2(leg.x, leg.y).length()
	return rad_to_deg(asin(clampf(wanted / long, -1.0, 1.0)) - atan2(leg.x, -leg.y))


func _turn(world: Dictionary[String, Quaternion], bones: Array[String], degrees: Vector3) -> void:
	var more := Quaternion.from_euler(degrees * (PI / 180.0))
	for bone: String in bones:
		world[bone] = more * world[bone]


## The turn [param turned] made [param share] as large.
static func _scaled(turned: Quaternion, share: float) -> Quaternion:
	var axis := Vector3(turned.x, turned.y, turned.z)
	if axis.length() < 0.0001:
		return turned
	var angle: float = wrapf(2.0 * atan2(axis.length(), turned.w), -PI, PI)
	return Quaternion(axis.normalized(), angle * share)


## Where [param bone]'s joint is, from the hips' joint.
func _place(world: Dictionary[String, Quaternion], bone: String) -> Vector3:
	var out := Vector3.ZERO
	var at: String = bone
	while _parents[at] != "":
		out += world[_parents[at]] * _rests[at]
		at = _parents[at]
	return out


## The height of the lower foot's lowest point, from the hips' joint.
func _lowest(world: Dictionary[String, Quaternion]) -> float:
	var low: float = INF
	for side: String in SIDES:
		var foot: String = "foot." + side
		var toes: String = "toes." + side
		low = minf(low, (_place(world, foot) + world[foot] * HEEL).y)
		low = minf(low, (_place(world, toes) + world[toes] * TIP).y)
		low = minf(low, (_place(world, toes) + world[toes] * Vector3(0.0, TIP.y, 0.0)).y)
	return low
