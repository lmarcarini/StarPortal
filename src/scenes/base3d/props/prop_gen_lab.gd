class_name PropGenLab
extends RefCounted
## The laboratory props (M16-18), each a few matte boxes in the kit's blunt style: a lab bench
## with a sample rack, a fridge-like sample cabinet and the frame of an alien-tech test rig (the
## object under test, a small gen_ring, is placed inside it by the dressing). Real sizes in
## metres (the dressing's scale is 1), standing on y = 0 with their middle on the origin and their
## front towards south (+z). No blue here: the Ring's is the only saturated blue of the palette.
## Design: docs/content/base-3d.md section 3

const BENCH: StringName = &"gen_labbench"
const CABINET: StringName = &"gen_samplecabinet"
const RIG: StringName = &"gen_testrig"

## Every lab piece name.
const NAMES: Array[StringName] = [BENCH, CABINET, RIG]

## Where the test object (a gen_ring at scale 0.14) is centred above a rig's middle, in metres.
const RIG_RING_Y: float = 1.35
const RIG_RING_SCALE: float = 0.14

const _FRAME: Color = Color(0.2, 0.21, 0.23)
const _STEEL: Color = Color(0.4, 0.42, 0.44)
const _TOP: Color = Color(0.62, 0.65, 0.66)
const _WHITE: Color = Color(0.7, 0.72, 0.72)
const _VIAL_A: Color = Color(0.45, 0.55, 0.3)
const _VIAL_B: Color = Color(0.6, 0.42, 0.2)
const _VIAL_C: Color = Color(0.55, 0.55, 0.5)
const _SCOPE: Color = Color(0.17, 0.19, 0.2)
const _RIG: Color = Color(0.24, 0.26, 0.27)
const _CLAMP: Color = Color(0.5, 0.36, 0.2)
const _CABLE: Color = Color(0.1, 0.1, 0.11)


## The mesh of a lab piece, or null for another name.
static func make(piece: StringName) -> Mesh:
	match piece:
		BENCH:
			return PropParts.build(_bench(), false)
		CABINET:
			return PropParts.build(_cabinet(), false)
		RIG:
			return PropParts.build(_rig(), false)
	return null


## A lab bench 2.4 x 0.8 m, 0.9 m to the top: a work top on two cupboards, and on it a rack of
## sample vials at the back, a microscope and a tray.
static func _bench() -> Array:
	var out: Array = []
	out.append(PropParts.box(0.0, 0.78, 0.0, Vector3(2.4, 0.06, 0.8), _TOP))
	for x: float in [-0.85, 0.85]:
		out.append(PropParts.box(x, 0.0, 0.0, Vector3(0.7, 0.78, 0.74), _STEEL))
		out.append(PropParts.box(x, 0.08, 0.38, Vector3(0.6, 0.6, 0.02), _FRAME))
	out.append(PropParts.box(0.0, 0.0, 0.0, Vector3(0.9, 0.2, 0.7), _FRAME))
	out.append(PropParts.box(-0.1, 0.84, -0.3, Vector3(1.3, 0.04, 0.16), _FRAME))
	out.append(PropParts.box(-0.1, 0.84, -0.37, Vector3(1.3, 0.34, 0.02), _FRAME))
	var colors: Array[Color] = [_VIAL_A, _VIAL_B, _VIAL_C]
	for i: int in 9:
		out.append(
			PropParts.box(-0.65 + i * 0.15, 0.88, -0.3, Vector3(0.07, 0.2, 0.07), colors[i % 3])
		)
	out.append(PropParts.box(0.85, 0.84, -0.05, Vector3(0.3, 0.1, 0.3), _SCOPE))
	out.append(PropParts.box(0.85, 0.94, -0.12, Vector3(0.1, 0.3, 0.1), _SCOPE))
	out.append(PropParts.box(0.5, 0.84, 0.1, Vector3(0.4, 0.03, 0.3), _STEEL))
	return out


## A sample cabinet 0.9 x 0.7 m, 1.9 m high: a fridge-like pale body with two doors, long
## handles and a dim status strip.
static func _cabinet() -> Array:
	var out: Array = []
	out.append(PropParts.box(0.0, 0.0, 0.0, Vector3(0.9, 1.9, 0.7), _WHITE))
	out.append(PropParts.box(0.0, 0.1, 0.36, Vector3(0.82, 0.85, 0.03), _TOP))
	out.append(PropParts.box(0.0, 1.02, 0.36, Vector3(0.82, 0.8, 0.03), _TOP))
	out.append(PropParts.box(0.34, 0.5, 0.39, Vector3(0.03, 0.4, 0.03), _FRAME))
	out.append(PropParts.box(0.34, 1.2, 0.39, Vector3(0.03, 0.4, 0.03), _FRAME))
	out.append(PropParts.box(0.0, 0.0, 0.0, Vector3(0.9, 0.08, 0.7), _FRAME))
	out.append(PropParts.box(0.0, 1.75, 0.37, Vector3(0.3, 0.05, 0.02), _VIAL_A))
	return out


## A test rig 2.2 x 1.4 m, 2.1 m high: a steel table, two uprights with a cross bar, clamps
## and cables holding the object in the frame (a small gen_ring at 1.35 m up), a control box on
## the front.
static func _rig() -> Array:
	var out: Array = []
	out.append(PropParts.box(0.0, 0.0, 0.0, Vector3(2.2, 0.75, 1.4), _RIG))
	out.append(PropParts.box(0.0, 0.75, 0.0, Vector3(2.2, 0.06, 1.4), _STEEL))
	for x: float in [-0.75, 0.75]:
		out.append(PropParts.box(x, 0.81, 0.0, Vector3(0.1, 1.25, 0.14), _FRAME))
		out.append(PropParts.box(x * 0.78, 1.25, 0.0, Vector3(0.12, 0.2, 0.2), _CLAMP))
	out.append(PropParts.box(0.0, 2.0, 0.0, Vector3(1.6, 0.1, 0.14), _FRAME))
	out.append(PropParts.box(0.0, 0.81, 0.0, Vector3(0.4, 0.1, 0.4), _FRAME))
	out.append(PropParts.box(0.0, 1.88, 0.0, Vector3(0.06, 0.12, 0.06), _CLAMP))
	out.append(PropParts.box(-0.5, 0.81, 0.45, Vector3(0.6, 0.3, 0.4), _SCOPE))
	out.append(PropParts.box(-0.5, 1.0, 0.64, Vector3(0.4, 0.06, 0.02), _VIAL_B))
	out.append(PropParts.box(0.75, 0.81, 0.4, Vector3(0.3, 0.12, 0.5), _CABLE))
	out.append(PropParts.box(0.85, 0.81, -0.1, Vector3(0.05, 0.05, 0.5), _CABLE))
	return out
