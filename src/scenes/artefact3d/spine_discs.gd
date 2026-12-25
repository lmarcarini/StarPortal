class_name SpineDiscs
extends RefCounted
## The Spine's 36 discs, one for each glyph, answering the Ring it stands beside: while the Ring
## dials they stir, and as each seal locks that glyph's disc swings out of line and warms to a
## glow, its mark brightest; the eight stay out while the wormhole is open. A wormhole from the
## far side, whose address nobody can read, sends one long wave through the column. At rest it
## hardly breathes, and seven discs drift slowly out of line and back: the address it holds
## ([constant CALL]), the nearest seal furthest out. Presentation only.
## Bible: docs/content/m4-core-systems.md section 5 (The Spine)

## How far a locked glyph's disc swings out, in radians, one to each side in turn.
const OUT: float = 0.7
## How quickly a disc follows (share of the gap a second, roughly).
const EASE: float = 3.0
## How many times brighter the mark of a locked glyph is.
const LIT: float = 5.0
## The glow of a locked glyph's whole disc, so it reads from across the hall.
const WARM: Color = Color(1.0, 0.42, 0.1)
const WARMTH: float = 0.55
## The address the quiet column spells, first seal first: world_barrow's, dialed from Earth.
## The rubbings of the old writing end with the same seven (tools/document_art/writing_art.gd).
const CALL: Array[int] = [35, 10, 19, 24, 29, 5, 15]
## How far the first seal's disc drifts, and how much less each later one does, in radians.
const FURTHEST: float = 0.96
const DRIFT_STEP: float = 0.13
## Seconds of one drift out and back.
const DRIFT_SECONDS: float = 36.0
const _GLYPH_NAME: String = "SpineGlyph"
const _METAL_NAME: String = "SpineMetal"

var _discs: Array[MeshInstance3D] = []
var _rest: Array[Basis] = []
var _angles: PackedFloat32Array = PackedFloat32Array()
var _marks: PackedInt32Array = PackedInt32Array()
var _metals: PackedInt32Array = PackedInt32Array()
var _lit: Dictionary[int, bool] = {}
var _bright: StandardMaterial3D = null
var _warm: StandardMaterial3D = null
var _time: float = 0.0


## The discs of [param model], or null when it is not the Spine.
static func of(model: Node3D) -> SpineDiscs:
	var found := SpineDiscs.new()
	for i: int in GateAddress.GLYPH_COUNT:
		var disc := model.find_child("Disc%02d" % i, true, false) as MeshInstance3D
		if disc == null:
			return null
		found._discs.append(disc)
		found._rest.append(disc.transform.basis)
		found._marks.append(_surface(disc.mesh, _GLYPH_NAME))
		found._metals.append(_surface(disc.mesh, _METAL_NAME))
	found._angles.resize(GateAddress.GLYPH_COUNT)
	return found


## The glyphs whose discs stand out for [param look] while [param address] is dialed, in the
## order they locked.
static func locked(look: RingLook, address: GateAddress) -> Array[int]:
	if address == null or look.phase not in [RingLook.Phase.DIALING, RingLook.Phase.OPEN]:
		return []
	return address.seals().slice(0, look.seals)


## Moves the discs on by [param delta] seconds; without [param motion] they jump, and no wave
## runs through them and the drifting discs stay out.
func advance(delta: float, look: RingLook, address: GateAddress, motion: bool) -> void:
	_time += delta
	var out: Array[int] = locked(look, address)
	var share: float = 1.0 - exp(-delta * EASE) if motion else 1.0
	for i: int in _discs.size():
		var want: float = wave(look.phase, i, _time) if motion else 0.0
		if look.phase == RingLook.Phase.IDLE:
			want += drift(i) * (tide(_time) if motion else 1.0)
		var turn: int = out.find(i)
		if turn >= 0:
			want = OUT if turn % 2 == 0 else -OUT
		_angles[i] = lerpf(_angles[i], want, share)
		_discs[i].transform.basis = _rest[i] * Basis(Vector3.UP, _angles[i])
		_light(i, turn >= 0)


## The turn of disc [param i], in radians.
func angle(i: int) -> float:
	return _angles[i]


## Whether the mark of disc [param i] is lit.
func is_lit(i: int) -> bool:
	return _lit.get(i, false)


## The turn of disc [param i] at [param time] in the wave that runs in [param phase].
static func wave(phase: RingLook.Phase, i: int, time: float) -> float:
	match phase:
		RingLook.Phase.DIALING:
			return 0.16 * sin(time * 2.4 - i * 0.5)
		RingLook.Phase.OPEN:
			return 0.05 * sin(time * 1.1 - i * 0.3)
		RingLook.Phase.INCOMING:
			return 0.45 * sin(time * 2.6 - i * 0.3)
	return 0.03 * sin(time * 0.6 - i * 0.25)


## How far disc [param i] drifts out at rest, in radians: 0 for one outside [constant CALL].
static func drift(i: int) -> float:
	var seal: int = CALL.find(i)
	return 0.0 if seal < 0 else FURTHEST - seal * DRIFT_STEP


## How far out the drifting discs are at [param time], from 0 (in line) to 1; they rest at each
## end.
static func tide(time: float) -> float:
	return smoothstep(0.25, 0.75, 0.5 - 0.5 * cos(time * TAU / DRIFT_SECONDS))


func _light(i: int, on: bool) -> void:
	if on == is_lit(i) or _marks[i] < 0 or _metals[i] < 0:
		return
	_lit[i] = on
	if on and _bright == null:
		_bright = _copy(i, _marks[i])
		_bright.emission_energy_multiplier *= LIT
		_warm = _copy(i, _metals[i])
		_warm.emission_enabled = true
		_warm.emission = WARM
		_warm.emission_energy_multiplier = WARMTH
	_discs[i].set_surface_override_material(_marks[i], _bright if on else null)
	_discs[i].set_surface_override_material(_metals[i], _warm if on else null)


func _copy(i: int, surface: int) -> StandardMaterial3D:
	return _discs[i].mesh.surface_get_material(surface).duplicate() as StandardMaterial3D


static func _surface(mesh: Mesh, material_name: String) -> int:
	for i: int in mesh.get_surface_count():
		var found: Material = mesh.surface_get_material(i)
		if found is StandardMaterial3D and found.resource_name == material_name:
			return i
	return -1
