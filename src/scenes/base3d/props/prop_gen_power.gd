class_name PropGenPower
extends RefCounted
## The power room props (M16-16), each a few matte boxes and drums in the kit's blunt style: a
## diesel generator, a capacitor bank on its rail with a cable tray, and a switchboard cabinet.
## The generator and the capacitors come in two variants: "<name>" is the dark (off) one and
## "<name>_on" has its strips lit; BaseDressing3D picks one per room from PowerRules.is_running.
## Real sizes in metres (the dressing's scale is 1), standing on y = 0 with their middle on the
## origin and their front towards south (+z).
## Design: docs/content/base-3d.md section 3

const GENERATOR: StringName = &"gen_generator"
const GENERATOR_ON: StringName = &"gen_generator_on"
const CAPACITORS: StringName = &"gen_capacitors"
const CAPACITORS_ON: StringName = &"gen_capacitors_on"
const SWITCHBOARD: StringName = &"gen_switchboard"

## Every power piece name.
const NAMES: Array[StringName] = [GENERATOR, GENERATOR_ON, CAPACITORS, CAPACITORS_ON, SWITCHBOARD]

const _FRAME: Color = Color(0.2, 0.21, 0.23)
const _STEEL: Color = Color(0.4, 0.42, 0.44)
const _OLIVE: Color = Color(0.25, 0.29, 0.2)
const _CASE: Color = Color(0.3, 0.33, 0.36)
const _PAPER: Color = Color(0.62, 0.6, 0.52)


## The mesh of a power piece, or null for another name.
static func make(piece: StringName) -> Mesh:
	match piece:
		GENERATOR, GENERATOR_ON:
			return PropParts.build(_generator(), piece == GENERATOR_ON)
		CAPACITORS, CAPACITORS_ON:
			return PropParts.build(_capacitors(), piece == CAPACITORS_ON)
		SWITCHBOARD:
			return PropParts.build(_switchboard(), false)
	return null


## True when [param piece] has an "_on" variant.
static func glows(piece: StringName) -> bool:
	return piece == GENERATOR or piece == CAPACITORS


## The lit variant of [param piece].
static func lit(piece: StringName) -> StringName:
	return StringName(String(piece) + "_on")


## A diesel generator 4.2 x 1.3 m, 2.2 m to the top of the exhaust: a skid, a long engine block
## with a radiator at the west end, the alternator, a control box on its south face, an exhaust
## stack and a lit strip along the engine.
static func _generator() -> Array:
	var out: Array = []
	out.append(PropParts.box(0.0, 0.0, 0.0, Vector3(4.2, 0.15, 1.3), _FRAME))
	out.append(PropParts.box(-0.35, 0.15, 0.0, Vector3(2.4, 1.0, 1.0), _OLIVE))
	out.append(PropParts.box(-0.35, 1.15, 0.0, Vector3(2.0, 0.12, 0.8), _FRAME))
	out.append(PropParts.box(-1.9, 0.15, 0.0, Vector3(0.3, 1.25, 1.1), _FRAME))
	out.append(PropParts.box(-1.76, 0.3, 0.0, Vector3(0.04, 0.95, 0.9), _STEEL))
	out.append(PropParts.box(1.25, 0.15, 0.0, Vector3(1.4, 0.85, 0.9), _STEEL))
	out.append(PropParts.box(1.25, 1.0, 0.0, Vector3(1.0, 0.1, 0.7), _FRAME))
	out.append(PropParts.drum(-0.9, 1.27, -0.25, 0.1, 0.9, _FRAME))
	out.append(PropParts.drum(-0.9, 2.17, -0.25, 0.14, 0.05, _STEEL))
	out.append(PropParts.box(1.2, 0.3, 0.52, Vector3(0.7, 0.55, 0.14), _CASE))
	out.append(PropParts.box(1.2, 0.72, 0.6, Vector3(0.5, 0.05, 0.02), PropParts.STRIP_ON))
	out.append(PropParts.box(1.2, 0.48, 0.6, Vector3(0.3, 0.1, 0.02), _PAPER))
	out.append(PropParts.box(-0.35, 0.95, 0.505, Vector3(1.8, 0.05, 0.02), PropParts.STRIP_ON))
	for x: float in [-1.5, 0.8, 1.9]:
		out.append(PropParts.box(x, 0.0, 0.0, Vector3(0.3, 0.15, 1.3), _STEEL))
	return out


## A capacitor bank 3.2 x 1.0 m, 1.7 m high: six tall cylinders on a rail, a lit strip on each,
## and a cable tray along the top at the back.
static func _capacitors() -> Array:
	var out: Array = []
	out.append(PropParts.box(0.0, 0.0, 0.0, Vector3(3.2, 0.1, 0.9), _FRAME))
	for i: int in 6:
		var x: float = -1.25 + i * 0.5
		out.append(PropParts.drum(x, 0.1, 0.05, 0.2, 1.2, _CASE))
		out.append(PropParts.drum(x, 1.3, 0.05, 0.13, 0.1, _STEEL))
		out.append(PropParts.box(x, 0.35, 0.26, Vector3(0.06, 0.7, 0.02), PropParts.STRIP_ON))
		out.append(PropParts.box(x, 0.0, -0.38, Vector3(0.08, 1.5, 0.08), _FRAME))
	out.append(PropParts.box(0.0, 1.5, -0.38, Vector3(3.2, 0.06, 0.26), _FRAME))
	out.append(PropParts.box(0.0, 1.56, -0.5, Vector3(3.2, 0.1, 0.03), _FRAME))
	out.append(PropParts.box(0.0, 1.56, -0.26, Vector3(3.2, 0.1, 0.03), _FRAME))
	out.append(PropParts.box(0.0, 1.45, 0.05, Vector3(3.0, 0.04, 0.08), _OLIVE))
	return out


## A switchboard cabinet 1.2 x 0.5 m, 1.9 m high: three door panels with handles and a row of
## dull dials on the south face.
static func _switchboard() -> Array:
	var out: Array = []
	out.append(PropParts.box(0.0, 0.0, 0.0, Vector3(1.2, 1.9, 0.5), _STEEL))
	for i: int in 3:
		var x: float = -0.4 + i * 0.4
		out.append(PropParts.box(x, 0.1, 0.26, Vector3(0.36, 1.1, 0.03), _FRAME))
		out.append(PropParts.box(x + 0.12, 0.6, 0.29, Vector3(0.03, 0.2, 0.03), _PAPER))
		out.append(PropParts.box(x, 1.4, 0.26, Vector3(0.2, 0.2, 0.03), _PAPER))
	return out
