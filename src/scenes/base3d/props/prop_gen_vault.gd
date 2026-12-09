class_name PropGenVault
extends RefCounted
## The security and vault props (M16-17), each a few matte boxes in the kit's blunt style: a weapon
## rack, a tall steel vault shelf, a containment cell (frame and translucent panels around a
## pedestal) and an artefact crate. Real sizes in metres (the dressing's scale is 1), standing on
## y = 0 with their middle on the origin and their front towards south (+z).
## Design: docs/content/base-3d.md section 3

const WEAPONRACK: StringName = &"gen_weaponrack"
const VAULTSHELF: StringName = &"gen_vaultshelf"
const CONTAINMENT: StringName = &"gen_containment"
const CRATE: StringName = &"gen_artefact_crate"

## Every vault piece name.
const NAMES: Array[StringName] = [WEAPONRACK, VAULTSHELF, CONTAINMENT, CRATE]

const _FRAME: Color = Color(0.2, 0.21, 0.23)
const _STEEL: Color = Color(0.4, 0.42, 0.44)
const _GUN: Color = Color(0.12, 0.13, 0.13)
const _STOCK: Color = Color(0.3, 0.24, 0.18)
const _BIN: Color = Color(0.32, 0.36, 0.38)
const _CRATE: Color = Color(0.3, 0.27, 0.2)
const _LABEL: Color = Color(0.62, 0.6, 0.52)
const _GLASS: Color = Color(0.55, 0.62, 0.62, 0.2)
const _PEDESTAL: Color = Color(0.34, 0.35, 0.36)


## The mesh of a vault piece, or null for another name.
static func make(piece: StringName) -> Mesh:
	match piece:
		WEAPONRACK:
			return PropParts.build(_weaponrack(), false)
		VAULTSHELF:
			return PropParts.build(_vaultshelf(), false)
		CONTAINMENT:
			return PropParts.build(_containment(), false)
		CRATE:
			return PropParts.build(_crate(), false)
	return null


## A weapon rack 1.8 x 0.4 m, 1.7 m high: a back panel on a base with six rifles standing in a
## rail, and a shelf of side arms.
static func _weaponrack() -> Array:
	var out: Array = []
	out.append(PropParts.box(0.0, 0.0, 0.0, Vector3(1.8, 0.1, 0.4), _FRAME))
	out.append(PropParts.box(0.0, 0.1, -0.17, Vector3(1.8, 1.55, 0.04), _STEEL))
	out.append(PropParts.box(0.0, 0.35, 0.08, Vector3(1.7, 0.04, 0.12), _FRAME))
	out.append(PropParts.box(0.0, 1.2, 0.08, Vector3(1.7, 0.04, 0.12), _FRAME))
	for i: int in 6:
		var x: float = -0.7 + i * 0.28
		out.append(PropParts.box(x, 0.39, 0.0, Vector3(0.05, 0.8, 0.05), _GUN))
		out.append(PropParts.box(x, 0.39, 0.03, Vector3(0.06, 0.3, 0.07), _STOCK))
	out.append(PropParts.box(-0.7, 1.24, 0.08, Vector3(0.4, 0.14, 0.1), _GUN))
	out.append(PropParts.box(0.0, 1.24, 0.08, Vector3(0.4, 0.14, 0.1), _GUN))
	out.append(PropParts.box(0.7, 1.24, 0.08, Vector3(0.4, 0.14, 0.1), _GUN))
	return out


## A vault shelf 2.4 x 0.7 m, 2.3 m high: four uprights, four boards (the second, 0.84 m up, is
## where a held artefact's crate stands) and a few bins on the others.
static func _vaultshelf() -> Array:
	var out: Array = []
	for x: float in [-1.17, 1.17]:
		for z: float in [-0.32, 0.32]:
			out.append(PropParts.box(x, 0.0, z, Vector3(0.06, 2.3, 0.06), _STEEL))
	for y: float in [0.1, 0.8, 1.5, 2.2]:
		out.append(PropParts.box(0.0, y, 0.0, Vector3(2.4, 0.04, 0.7), _FRAME))
	out.append(PropParts.box(0.0, 0.1, -0.34, Vector3(2.3, 2.1, 0.02), _STEEL))
	for x: float in [-0.8, 0.1, 0.8]:
		out.append(PropParts.box(x, 0.14, 0.02, Vector3(0.5, 0.3, 0.45), _BIN))
		out.append(PropParts.box(x + 0.05, 1.54, 0.02, Vector3(0.45, 0.24, 0.45), _BIN))
	return out


## A containment cell 2.4 x 2.4 m, 2.5 m high: a plinth, four corner posts and a top frame
## holding translucent panels (a door frame on the south side) around a pedestal.
static func _containment() -> Array:
	var out: Array = []
	out.append(PropParts.box(0.0, 0.0, 0.0, Vector3(2.4, 0.12, 2.4), _FRAME))
	for x: float in [-1.15, 1.15]:
		for z: float in [-1.15, 1.15]:
			out.append(PropParts.box(x, 0.12, z, Vector3(0.1, 2.3, 0.1), _STEEL))
	out.append(PropParts.box(0.0, 2.38, 0.0, Vector3(2.4, 0.1, 2.4), _FRAME))
	out.append(PropParts.box(0.0, 0.12, -1.15, Vector3(2.2, 2.26, 0.03), _GLASS))
	out.append(PropParts.box(-1.15, 0.12, 0.0, Vector3(0.03, 2.26, 2.2), _GLASS))
	out.append(PropParts.box(1.15, 0.12, 0.0, Vector3(0.03, 2.26, 2.2), _GLASS))
	out.append(PropParts.box(0.0, 0.12, 1.15, Vector3(2.2, 2.26, 0.03), _GLASS))
	out.append(PropParts.box(0.0, 0.12, 1.17, Vector3(0.06, 2.26, 0.04), _FRAME))
	out.append(PropParts.box(0.0, 1.9, 1.17, Vector3(1.2, 0.05, 0.04), _FRAME))
	out.append(PropParts.box(0.0, 0.12, 0.0, Vector3(0.9, 0.5, 0.9), _PEDESTAL))
	return out


## An artefact crate 0.5 x 0.4 m, 0.35 m high: a body with a darker lid, two straps and a label
## on its south face.
static func _crate() -> Array:
	var out: Array = []
	out.append(PropParts.box(0.0, 0.0, 0.0, Vector3(0.5, 0.3, 0.4), _CRATE))
	out.append(PropParts.box(0.0, 0.3, 0.0, Vector3(0.52, 0.05, 0.42), _FRAME))
	for x: float in [-0.15, 0.15]:
		out.append(PropParts.box(x, 0.0, 0.0, Vector3(0.04, 0.31, 0.42), _FRAME))
	out.append(PropParts.box(0.0, 0.1, 0.2, Vector3(0.14, 0.1, 0.01), _LABEL))
	return out
