class_name WireText
extends RefCounted
## Words for the wire: a refused key's hover reason. Pure.
## Bible: docs/content/interface-rethink.md section 6

## Where a refusal code may have its words, in the order they are looked for.
const _REASONS: Array[String] = [
	"STAFF_ERR_", "GATE_ERR_", "EXPEDITION_ERR_", "LAB_ERR_", "BASE_BUILD_ERR_"
]


## The hover reason for refusal [param code]: the words the command's own screen uses, else
## "Not now.". Never the code itself.
static func refusal(code: StringName) -> String:
	for prefix: String in _REASONS:
		var key: String = prefix + String(code).to_upper()
		var text: String = TranslationServer.translate(key)
		if text != key:
			return text
	return TranslationServer.translate(&"STATION_REASON_UNAVAILABLE")
