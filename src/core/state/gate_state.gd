class_name GateState
extends RefCounted
## Saved state of CAIRN's Ring: its mode, the dial in progress or the open wormhole, and the
## Dial Log. The fields of the current dial are set only in the modes
## that have one; validate_dict() rejects any other combination.
## Saved shape: {"mode": "idle" | "dialing" | "locked", "current_address": address or null,
## "dial_started_tick", "lock_energy_mwh": ExactFloat string, "connected_world_id",
## "lock_started_tick",
## "strain", "steadiness" (may be missing), "is_hostile",
## "dial_log": [DialLogEntry], "incoming": {} | {"faction", "conversation",
## "until_tick"}}. Unset ticks are -1.
## Bible: technical-architecture.md#data-model, technical-architecture.md#state-machines,
## gate-and-address-spec.md#dialing-outcomes-and-energy, gate-and-address-spec.md#player-tools

## Ring modes. IDLE: no dial. DIALING: seals engaging. LOCKED: wormhole open.
enum RingMode { IDLE, DIALING, LOCKED }
## The Shutter over the Ring (M4c-10). Only an installed Shutter closes.
enum Shutter { OPEN, CLOSED }

## Saved names of the Shutter states.
const SHUTTER_NAMES: Array[String] = ["open", "closed"]
## Saved names of the modes, indexed by RingMode value.
const _MODE_NAMES: Array[String] = ["idle", "dialing", "locked"]
## Value of a tick field that is not set.
const _NO_TICK: int = -1
## Ring fields that are set exactly in the listed modes; unset otherwise.
const _SET_WHILE: Dictionary[String, Array] = {
	"current_address": ["dialing", "locked"],
	"dial_started_tick": ["dialing", "locked"],
	"connected_world_id": ["locked"],
	"lock_started_tick": ["locked"],
}

## Ring fields an answered incoming lock may leave unset: it was never dialled.
const _NOT_DIALLED_KEYS: Array[String] = ["current_address", "dial_started_tick"]

## Type rule of each scalar field: [check Callable(Variant) -> bool, what it must be].
## A static var, not a const: a Callable is not a constant expression.
static var _field_rules: Dictionary[String, Array] = {
	"mode": [_is_mode_name, "one of %s" % str(_MODE_NAMES)],
	"current_address": [_is_address_or_null, "null or an object"],
	"dial_started_tick": [_is_tick_or_unset, "-1 or a whole number from 0 to 2^53"],
	"lock_energy_mwh": [ExactFloat.is_finite_non_negative, "an exact float, finite and at least 0"],
	"connected_world_id": [_is_string, "a string"],
	"lock_started_tick": [_is_tick_or_unset, "-1 or a whole number from 0 to 2^53"],
	"strain": [_is_strain, "a whole number from 0 to 100"],
	"is_hostile": [_is_bool, "a bool"],
	"operating": [_is_bool, "a bool"],
	"shutter": [_is_shutter_name, "open or closed"],
}

## Current mode of the Ring.
var mode: RingMode = RingMode.IDLE
## The address being dialed or connected; set while DIALING or LOCKED.
var current_address: GateAddress = null
## Tick the current dial started; set while DIALING or LOCKED.
var dial_started_tick: int = -1
## Lock energy of the current dial, in MWh.
var lock_energy_mwh: float = 0.0
## The world at the far side; set while LOCKED.
var connected_world_id: StringName = &""
## Tick the wormhole opened; set while LOCKED.
var lock_started_tick: int = -1
## While LOCKED: what has passed through has strained the wormhole this much, 0 to 100
## (InstabilityRules; saved since format v43).
var strain: int = 0
## While LOCKED: how much steadier the Control Room's analysts made this wormhole, in percent
## (ControlRoomRules), fixed when it opened. Optional in saves: 0 when missing.
var steadiness: int = 0
## While LOCKED: true when the lock was a hostile lock.
var is_hostile: bool = false
## While LOCKED: the gate operations panel is up and slows the clock (gate_ops). Saved
## (format v18).
var operating: bool = false
## The Shutter over the Ring (M4c-10): OPEN or CLOSED.
var shutter: Shutter = Shutter.OPEN
## Every dial attempt, oldest first.
var dial_log: Array[DialLogEntry] = []
## An incoming wormhole from a faction: the faction, the conversation and the tick the far
## side gives up; &"" / −1 when none. While the Ring is IDLE it waits for Answer or Ignore;
## once answered the Ring is LOCKED and the fields stay until it closes (that wormhole costs
## CAIRN no energy).
var incoming_faction: StringName = &""
var incoming_conversation: StringName = &""
var incoming_until_tick: int = -1

## The portal view plays incoming calls seal by seal and settles them (IncomingCalls); set by the
## game's screens through SimClock.stage_calls(), never saved.
var staged_calls: bool = false


## True while an incoming wormhole waits for an answer.
func has_incoming() -> bool:
	return not incoming_faction.is_empty() and mode == RingMode.IDLE


## True while the open wormhole is an answered incoming one.
func is_incoming_lock() -> bool:
	return not incoming_faction.is_empty() and mode == RingMode.LOCKED


## Forgets the incoming wormhole.
func clear_incoming() -> void:
	incoming_faction = &""
	incoming_conversation = &""
	incoming_until_tick = -1


## Returns JSON-safe data for saving. The mode is a lowercase name; a missing address is null.
func to_dict() -> Dictionary:
	var log_data: Array[Dictionary] = []
	for entry: DialLogEntry in dial_log:
		log_data.append(entry.to_dict())
	var address_data: Variant = current_address.to_dict() if current_address != null else null
	return {
		"mode": _MODE_NAMES[mode],
		"current_address": address_data,
		"dial_started_tick": dial_started_tick,
		"lock_energy_mwh": ExactFloat.encode(lock_energy_mwh),
		"connected_world_id": String(connected_world_id),
		"lock_started_tick": lock_started_tick,
		"strain": strain,
		"steadiness": steadiness,
		"is_hostile": is_hostile,
		"operating": operating,
		"shutter": SHUTTER_NAMES[shutter],
		"dial_log": log_data,
		"incoming": _incoming_to_dict(),
	}


func _incoming_to_dict() -> Dictionary:
	if incoming_faction.is_empty():
		return {}
	return {
		"faction": String(incoming_faction),
		"conversation": String(incoming_conversation),
		"until_tick": incoming_until_tick,
	}


## Builds a GateState from saved [param data]; JSON floats become ints where needed.
## Missing or unreadable values keep their defaults. Call validate_dict() first for
## untrusted data.
static func from_dict(data: Dictionary) -> GateState:
	var gate := GateState.new()
	var mode_index: int = _MODE_NAMES.find(str(data.get("mode", "")))
	gate.mode = maxi(mode_index, RingMode.IDLE) as RingMode
	var address_data: Variant = data.get("current_address")
	if address_data is Dictionary:
		var address_dict: Dictionary = address_data
		gate.current_address = GateAddress.from_dict(address_dict)
	gate.dial_started_tick = type_convert(data.get("dial_started_tick", _NO_TICK), TYPE_INT)
	var energy: Variant = data.get("lock_energy_mwh")
	if ExactFloat.is_encoded(energy):
		var energy_text: String = energy
		gate.lock_energy_mwh = ExactFloat.decode(energy_text)
	gate.connected_world_id = StringName(str(data.get("connected_world_id", "")))
	gate.lock_started_tick = type_convert(data.get("lock_started_tick", _NO_TICK), TYPE_INT)
	gate.strain = SaveFields.read_int(data.get("strain"), 0)
	gate.steadiness = clampi(SaveFields.read_int(data.get("steadiness"), 0), 0, 100)
	var hostile: Variant = data.get("is_hostile")
	if hostile is bool:
		gate.is_hostile = hostile
	gate.shutter = maxi(0, SHUTTER_NAMES.find(str(data.get("shutter", "open")))) as Shutter
	var operating_data: Variant = data.get("operating")
	if operating_data is bool:
		gate.operating = operating_data
	for item: Dictionary in _dicts_in(data.get("dial_log")):
		gate.dial_log.append(DialLogEntry.from_dict(item))
	var incoming_data: Dictionary = SaveFields.dict_or_empty(data.get("incoming"))
	if not incoming_data.is_empty():
		gate.incoming_faction = SaveFields.read_id(incoming_data.get("faction"))
		gate.incoming_conversation = SaveFields.read_id(incoming_data.get("conversation"))
		gate.incoming_until_tick = SaveFields.read_int(incoming_data.get("until_tick"), -1)
	return gate


## Returns human-readable errors for saved [param data], empty when it is valid. Types: "mode" a
## mode name; "current_address" null or a valid address; both ticks -1 or a whole number from 0 to
## 2^53; "lock_energy_mwh" an ExactFloat string of a finite number of at least 0;
## "connected_world_id" a string; "is_hostile" a bool; "dial_log" an array of valid DialLogEntry
## objects. Then the Ring fields must fit the mode: IDLE has no address, ticks, world or hostility;
## DIALING has an address and a dial tick but no world, lock tick or hostility; LOCKED has all of
## them, and the lock tick is not before the dial tick.
static func validate_dict(data: Dictionary) -> Array[String]:
	var errors := _field_errors(data)
	errors.append_array(_list_errors(data, "dial_log", DialLogEntry.validate_dict))
	errors.append_array(_incoming_errors(data))
	if data.has("steadiness") and not _is_strain(data["steadiness"]):
		errors.append("'steadiness' is not a whole number from 0 to 100")
	if not errors.is_empty():
		return errors
	return _mode_errors(data)


## Errors of "incoming": an object, empty or with a faction, a conversation (may be "" for a
## team's call or return) and a tick.
static func _incoming_errors(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not data.has("incoming"):
		errors.append("missing 'incoming'")
		return errors
	if not data["incoming"] is Dictionary:
		errors.append("'incoming' is not an object")
		return errors
	var incoming: Dictionary = data["incoming"]
	if incoming.is_empty():
		return errors
	errors.append_array(SaveFields.missing(incoming, ["faction", "conversation", "until_tick"]))
	if not errors.is_empty():
		return errors
	var ok: bool = SaveFields.is_id(incoming["faction"])
	# A team's own call or return wormhole has no conversation id (TeamContactRules).
	ok = ok and incoming["conversation"] is String
	if not ok or not SaveFields.is_tick(incoming["until_tick"]):
		errors.append("'incoming' is not {faction, conversation, until_tick}")
	return errors


## Type errors of every field except the Dial Log.
static func _field_errors(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for key: String in _field_rules:
		if not data.has(key):
			errors.append("missing '%s'" % key)
			continue
		var rule: Array = _field_rules[key]
		var check: Callable = rule[0]
		var message: String = rule[1]
		if not check.call(data[key]):
			errors.append("'%s' is not %s" % [key, message])
	var address_data: Variant = data.get("current_address")
	if address_data is Dictionary:
		var address_dict: Dictionary = address_data
		for error: String in GateAddress.validate_dict(address_dict):
			errors.append("current_address: " + error)
	return errors


## Errors for the array at [param key]: each item must be an object that passes
## [param item_check], a Callable(Dictionary) -> Array[String].
static func _list_errors(data: Dictionary, key: String, item_check: Callable) -> Array[String]:
	if not data.has(key):
		return ["missing '%s'" % key]
	if not data[key] is Array:
		return ["'%s' is not an array" % key]
	var errors: Array[String] = []
	var list: Array = data[key]
	for index: int in list.size():
		if not list[index] is Dictionary:
			errors.append("%s %d is not an object" % [key, index])
			continue
		var item_errors: Array[String] = item_check.call(list[index])
		for error: String in item_errors:
			errors.append("%s %d: %s" % [key, index, error])
	return errors


## Errors where the Ring fields of type-checked [param data] do not fit its mode.
## An answered incoming wormhole (a faction's or a team's) may leave the dial fields unset.
static func _mode_errors(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var mode_name: String = data["mode"]
	var incoming: Dictionary = data["incoming"]
	var answered: bool = mode_name == "locked" and not incoming.is_empty()
	for key: String in _SET_WHILE:
		var modes: Array = _SET_WHILE[key]
		var should_be_set: bool = modes.has(mode_name)
		var is_set: bool = _is_set(data[key])
		if answered and key in _NOT_DIALLED_KEYS:
			# An answered incoming wormhole was never dialled: no address, no dial tick.
			continue
		if should_be_set and not is_set:
			errors.append("'%s' is not set while \"%s\"" % [key, mode_name])
		elif is_set and not should_be_set:
			errors.append("'%s' is set while \"%s\"" % [key, mode_name])
	if data["is_hostile"] == true and mode_name != "locked":
		errors.append("'is_hostile' is true while \"%s\"" % mode_name)
	if data["strain"] != 0 and mode_name != "locked":
		errors.append("'strain' is not 0 while \"%s\"" % mode_name)
	if errors.is_empty() and mode_name == "locked" and _is_set(data["dial_started_tick"]):
		var dial_tick: float = data["dial_started_tick"]
		var lock_tick: float = data["lock_started_tick"]
		if lock_tick < dial_tick:
			errors.append("'lock_started_tick' is before 'dial_started_tick'")
	return errors


## True when a Ring field holds a value: not null, not an unset tick, not an empty id.
static func _is_set(value: Variant) -> bool:
	if value == null:
		return false
	if value is String:
		return not str(value).is_empty()
	if value is int or value is float:
		var number: float = value
		return number != float(_NO_TICK)
	return true


static func _is_mode_name(value: Variant) -> bool:
	return value is String and _MODE_NAMES.has(value)


static func _is_address_or_null(value: Variant) -> bool:
	return value == null or value is Dictionary


## True for -1, or an int or whole float from 0 to 2^53.
static func _is_tick_or_unset(value: Variant) -> bool:
	if not JsonLimits.is_exact_int(value):
		return false
	var number: float = value
	return number >= float(_NO_TICK)


## True for a whole number from 0 to 100.
static func _is_strain(value: Variant) -> bool:
	if not JsonLimits.is_exact_int(value):
		return false
	var number: float = value
	return number >= 0.0 and number <= 100.0


static func _is_string(value: Variant) -> bool:
	return value is String


static func _is_shutter_name(value: Variant) -> bool:
	return value is String and SHUTTER_NAMES.has(str(value))


static func _is_bool(value: Variant) -> bool:
	return value is bool


## Returns the Dictionaries in [param value] when it is an Array; other items are skipped.
static func _dicts_in(value: Variant) -> Array[Dictionary]:
	var dicts: Array[Dictionary] = []
	if not value is Array:
		return dicts
	var list: Array = value
	for item: Variant in list:
		if item is Dictionary:
			dicts.append(item)
	return dicts
