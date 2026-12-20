class_name AddressCode
extends RefCounted
## A location's short address code (docs/content/m18-simple-record.md section 2): a stable label
## such as "K7·3A" built from its address key, for a location the player has not named and as a
## second handle for one they have. A 32-bit FNV-1a hash of the key, written letter, digit, middle
## dot, digit, letter; letters without I, O and Q. Two locations may share a code: it is a label,
## never an id. Pure static.
## Bible: docs/content/m18-simple-record.md section 2

## The letters a code uses.
const LETTERS: String = "ABCDEFGHJKLMNPRSTUVWXYZ"
const _FNV_OFFSET: int = 2166136261
const _FNV_PRIME: int = 16777619
const _MASK: int = 0xFFFFFFFF


## The code of [param address]; "" for null.
static func of(address: GateAddress) -> String:
	if address == null:
		return ""
	return of_key(address.key())


## The code of the address key [param key] (or any stable text, such as a world id).
static func of_key(key: String) -> String:
	var value: int = fnv1a(key)
	var first: String = LETTERS[value % LETTERS.length()]
	value /= LETTERS.length()
	var second: int = value % 10
	value /= 10
	var third: int = value % 10
	value /= 10
	var fourth: String = LETTERS[value % LETTERS.length()]
	return "%s%d·%d%s" % [first, second, third, fourth]


## The code of [param world_id] in [param state]: from its address when the base holds one, else
## from the world id.
static func of_world(world_id: StringName, state: GameState) -> String:
	var record: WorldRecord = null
	if state != null and state.galaxy != null:
		record = state.galaxy.get_world(world_id)
	if record != null and state.galaxy.home() != null:
		return of(state.galaxy.address_of(world_id, state.galaxy.home().origin_glyph))
	return of_key(String(world_id))


## The 32-bit FNV-1a hash of [param text]'s UTF-8 bytes.
static func fnv1a(text: String) -> int:
	var value: int = _FNV_OFFSET
	for byte: int in text.to_utf8_buffer():
		value = ((value ^ byte) * _FNV_PRIME) & _MASK
	return value
