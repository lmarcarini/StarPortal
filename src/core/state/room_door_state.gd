class_name RoomDoorState
extends RefCounted
## A doorway on the edge between a room cell and a hall cell (corridor, lift or stairs): the
## room's own cell and which side of it the door is on. Side is an int 0..3 in the order of
## [constant STEPS] (RIGHT, LEFT, DOWN, UP), so the hall cell is cell + STEPS[side]. A door is
## PLAIN or BLAST (data only until M16-03); a BLAST door is OPEN or SEALED, and a SEALED one
## blocks BasePaths. Saved shape: {"cell": [x, y], "side", "kind", "mode", "breach_ticks",
## "build_ticks_left", "paid_k", "installations"}.
## Bible: docs/content/base-3d.md sections 5 and 9

## PLAIN lets everyone through; BLAST can be sealed.
enum Kind { PLAIN, BLAST }
## OPEN lets everyone through; SEALED blocks everyone (BLAST doors only) until breached.
enum Mode { OPEN, SEALED }

## Saved names of the kinds, indexed by Kind value.
const KIND_NAMES: Array[String] = ["plain", "blast"]
## Saved names of the modes, indexed by Mode value.
const MODE_NAMES: Array[String] = ["open", "sealed"]
## Unit steps for sides 0..3: RIGHT, LEFT, DOWN, UP.
const STEPS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
## Saved keys, in to_dict() order (the "installations" key is optional when loading).
const KEYS: Array[String] = [
	"cell", "side", "kind", "mode", "breach_ticks", "build_ticks_left", "paid_k"
]

## The room's own cell the door is in.
var cell: Vector2i = Vector2i.ZERO
## Side of that cell, 0..3 (see STEPS).
var side: int = 0
## PLAIN or BLAST.
var kind: Kind = Kind.PLAIN
## OPEN or SEALED.
var mode: Mode = Mode.OPEN
## Ticks of breaching done so far.
var breach_ticks: int = 0
## Ticks left to build the blast upgrade; 0 once built.
var build_ticks_left: int = 0
## What was paid for the upgrade, $k.
var paid_k: int = 0
## Installations fitted to it; optional when loading.
var installations: Array[InstallationState] = []


## A plain open door at [param at] on [param on_side].
static func create(at: Vector2i, on_side: int) -> RoomDoorState:
	var door := RoomDoorState.new()
	door.cell = at
	door.side = on_side
	return door


## The cell outside the door, on the hall's side.
func outside() -> Vector2i:
	return cell + STEPS[clampi(side, 0, 3)]


## True when this door is a sealed blast door that has been built.
func blocks() -> bool:
	return kind == Kind.BLAST and mode == Mode.SEALED and build_ticks_left == 0


## Returns JSON-safe data for saving.
func to_dict() -> Dictionary:
	return {
		"cell": [cell.x, cell.y],
		"side": side,
		"kind": StateNames.write(KIND_NAMES, kind),
		"mode": StateNames.write(MODE_NAMES, mode),
		"breach_ticks": breach_ticks,
		"build_ticks_left": build_ticks_left,
		"paid_k": paid_k,
		"installations": InstallationState.write_all(installations),
	}


## Builds one from valid saved [param data].
static func from_dict(data: Dictionary) -> RoomDoorState:
	var door := RoomDoorState.new()
	door.cell = RoomState.read_cell(data.get("cell"))
	door.side = clampi(SaveFields.read_int(data.get("side")), 0, 3)
	door.kind = StateNames.read(KIND_NAMES, data.get("kind")) as Kind
	door.mode = StateNames.read(MODE_NAMES, data.get("mode")) as Mode
	door.breach_ticks = SaveFields.read_int(data.get("breach_ticks"))
	door.build_ticks_left = SaveFields.read_int(data.get("build_ticks_left"))
	door.paid_k = SaveFields.read_int(data.get("paid_k"))
	door.installations = InstallationState.read_all(data.get("installations"))
	return door


## Errors of saved [param data], empty when valid.
static func validate_dict(data: Dictionary) -> Array[String]:
	var errors: Array[String] = SaveFields.missing(data, KEYS)
	if not errors.is_empty():
		return errors
	if not RoomState.is_cell(data["cell"]):
		errors.append("'cell' is not two whole numbers of at least 0")
	if not (SaveFields.is_int(data["side"]) and data["side"] >= 0 and data["side"] <= 3):
		errors.append("'side' is not a whole number from 0 to 3")
	if not StateNames.is_name(KIND_NAMES, data["kind"]):
		errors.append("'kind' is not plain or blast")
	if not StateNames.is_name(MODE_NAMES, data["mode"]):
		errors.append("'mode' is not open or sealed")
	for key: String in ["breach_ticks", "build_ticks_left", "paid_k"]:
		if not (SaveFields.is_int(data[key]) and data[key] >= 0):
			errors.append("'%s' is not a whole number of at least 0" % key)
	if data.has("installations"):
		errors.append_array(
			SaveFields.record_list_errors(
				data["installations"], "installations", InstallationState.validate_dict
			)
		)
	return errors
