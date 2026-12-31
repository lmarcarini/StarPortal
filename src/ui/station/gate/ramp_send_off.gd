class_name RampSendOff
extends RefCounted
## The send-off on the Gate hall's ramp when a team goes through. Whoever is not on the ramp yet
## is put just outside the hall (at the blast door) and hurries to a free ramp slot; once all
## stand on the ramp, the team walks up into the horizon together, a step apart. Each leg is
## timed so the whole send-off takes no more than MAX_SECONDS. Pure: no nodes.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)

## Longest the whole send-off may take, in seconds.
const MAX_SECONDS: float = 8.0
## Longest the hurry from the door to a slot takes, and the walk from a slot into the horizon.
const FORM_UP_SECONDS: float = 3.0
const WALK_IN_SECONDS: float = 3.0
## Seconds between two members setting off up the ramp.
const STAGGER: float = 0.25
## Metres before the end of the walk into the horizon at which a member's front touches it. The
## walk ends out of sight, 0.8 m behind the water.
const TOUCH_BEFORE_END: float = 1.0
## Walking speed, metres per second (members hurry faster when the way is long).
const SPEED: float = 1.3
## Where a walk between the ramp and the blast door turns: this far past the ramp's foot (metres),
## clear of the end of its guard rails, and this far off its middle, on the door's side.
const RAIL_CLEAR: float = 0.9
const TURN_ASIDE: float = 0.3
## Where that walk then passes between the artefacts that stand in the hall (HallArtefacts.SPOTS).
const PASS: Vector3 = Vector3(-6.4, 0, 6.9)


## One leg of a walk (TeamOnRamp walks these): a path walked at a speed after a wait, then
## the next leg, if any.
class Leg:
	extends RefCounted
	## The way, from where the member stands.
	var path: PackedVector3Array = PackedVector3Array()
	## Metres per second.
	var speed: float = SPEED
	## Seconds waited before setting off.
	var delay: float = 0.0
	## Metres walked so far.
	var travelled: float = 0.0
	## True when the leg ends in the horizon: the member goes through.
	var through: bool = false
	## The leg walked after this one, or null.
	var next: Leg = null
	## True once the member has touched the horizon.
	var touched: bool = false

	## True the one time the member, now [member travelled] along, touches the horizon.
	func touches_horizon() -> bool:
		if touched or not through:
			return false
		touched = travelled >= RampCrew.length(path) - TOUCH_BEFORE_END
		return touched


## The legs of every member: [param starts] where each stands now, [param slots] the ramp slot
## each forms up on (equal to the start for one already there, else reached round the end of the
## guard rails, by the ramp foot),
## [param ramp] the ramp (top, then foot) and [param depth] how far behind the top the horizon
## is. Each entry is [form-up leg or null, walk-in leg], in the order given (leader first).
static func plan(
	starts: Array[Vector3], slots: Array[Vector3], ramp: PackedVector3Array, depth: float
) -> Array[Array]:
	var top: Vector3 = ramp[0]
	var foot: Vector3 = ramp[1]
	var form_up: Array[Leg] = []
	var gathered: float = 0.0
	for i: int in starts.size():
		var leg: Leg = null
		if not starts[i].is_equal_approx(slots[i]):
			leg = Leg.new()
			var up_from: Vector3 = foot + Vector3(slots[i].x, 0, 0)
			leg.path = way_in(ramp, starts[i])
			leg.path.append_array([up_from, slots[i]])
			var metres: float = RampCrew.length(leg.path)
			leg.speed = maxf(SPEED, metres / FORM_UP_SECONDS)
			gathered = maxf(gathered, metres / leg.speed)
		form_up.append(leg)
	var walk_in: Array[PackedVector3Array] = []
	var longest: float = 0.0
	for slot: Vector3 in slots:
		var up: Vector3 = Vector3(slot.x, top.y, top.z)
		var path := PackedVector3Array([slot, up, up + Vector3(0, 0, -depth)])
		walk_in.append(path)
		longest = maxf(longest, RampCrew.length(path))
	var speed: float = maxf(SPEED, longest / WALK_IN_SECONDS)
	var out: Array[Array] = []
	for i: int in starts.size():
		var leg := Leg.new()
		leg.path = walk_in[i]
		leg.through = true
		leg.speed = speed
		var arrive: float = 0.0
		if form_up[i] != null:
			arrive = RampCrew.length(form_up[i].path) / form_up[i].speed
		leg.delay = gathered - arrive + STAGGER * i
		out.append([form_up[i], leg])
	return out


## Seconds the send-off planned by [method plan] takes, start to the last member gone.
static func duration(legs: Array[Array]) -> float:
	var total: float = 0.0
	for pair: Array in legs:
		var first: Leg = pair[0]
		var second: Leg = pair[1]
		var t: float = 0.0
		if first != null:
			t = RampCrew.length(first.path) / first.speed
		t += second.delay + RampCrew.length(second.path) / second.speed
		total = maxf(total, t)
	return total


## The way member [param index] of a team coming home walks: out of the horizon behind the top of
## [param ramp] (top, then foot), down the ramp a little to one side, past the end of the guard
## rails, to [param door].
static func home_path(
	ramp: PackedVector3Array, door: Vector3, index: int, depth: float
) -> PackedVector3Array:
	var side: Vector3 = Vector3((index % 2 - 0.5) * 0.6, 0, 0)
	var top: Vector3 = ramp[0] + side
	var foot: Vector3 = ramp[1] + side
	var home := PackedVector3Array([top + Vector3(0, 0, -depth), top, foot])
	var out: PackedVector3Array = way_in(ramp, door)
	out.reverse()
	home.append_array(out)
	return home


## The way from [param door] to the foot of [param ramp], up to the turn round its guard rails:
## between the artefacts in the hall for a start on their side.
static func way_in(ramp: PackedVector3Array, door: Vector3) -> PackedVector3Array:
	var way := PackedVector3Array([door])
	if door.x < PASS.x:
		way.append(PASS)
	way.append(turn(ramp, door))
	return way


## Where the way between the foot of [param ramp] and [param door] turns: past the end of the
## guard rails, so nobody cuts the corner through them.
static func turn(ramp: PackedVector3Array, door: Vector3) -> Vector3:
	var aside: float = signf(door.x - ramp[1].x) * TURN_ASIDE
	return ramp[1] + Vector3(aside, 0, RAIL_CLEAR)
