class_name LogBookLine
extends RefCounted
## One Log book entry worded for the page (M19-05): its line cut round the location it names,
## that location's code, the open key and the dialed address, and the line laid out in words
## that wrap onto as many ruled lines as it needs ([method lay_out]). Built by [method of].
## Bible: docs/content/m19-factions-and-log.md section 4

## Word styles.
enum Style { PLAIN, LINK, CODE }

const _STRIP_WIDTH: float = 200.0
const _CODE_PAD: float = 12.0
const _GAP: float = 8.0

## The line before the location's name (the whole line when it names none).
var before: String = ""
## The location's given name, "Unnamed location" when it has none, or "" when none is named.
var name: String = ""
## The line after the location's name.
var after: String = ""
## The location's address code.
var code: String = ""
## True when the location has no given name (drawn grey, not as a link).
var unnamed: bool = false
## The location named, or &"".
var world_id: StringName = &""
## The key at the right: one of LogBookRules' OPEN_ constants.
var open: StringName = LogBookRules.OPEN_NONE
## The dialed address of a dial, else null.
var address: GateAddress = null
## Pixels kept free at the row's right end for the glyph strip and the key.
var reserve: float = 24.0
## The words of the line (spaces kept at their ends), their styles and, after
## [method lay_out], where each sits: x across the line, y the ruled line (0 the first).
var words: PackedStringArray = []
var styles: Array[Style] = []
var places: PackedVector2Array = []
## Ruled lines the entry takes, after [method lay_out].
var rows: int = 1


## Words [param entry] of [param state].
static func of(entry: LogEntry, state: GameState) -> LogBookLine:
	var out := LogBookLine.new()
	var text: String = LogLineText.line_for(entry, state)
	out.world_id = LogBookRules.link_of(entry, state, text)
	var parts: PackedStringArray = LogBookRules.split_line(text, out.world_id, state)
	out.before = parts[0]
	out.name = parts[1]
	out.after = parts[2]
	if not out.name.is_empty():
		out.code = AddressCode.of_world(out.world_id, state)
		out.unnamed = LocationName.given_name(out.world_id, state).is_empty()
	out.open = LogBookRules.open_key(entry, state)
	out.address = LogLineText.address_of(entry)
	if out.open != LogBookRules.OPEN_NONE:
		out.reserve += LogBookPaint.OPEN_KEY_SIZE.x + LogBookPaint.OPEN_KEY_INSET
	if out.address != null:
		out.reserve += _STRIP_WIDTH
	out._split_words()
	return out


## Places the words in [param width] pixels, wrapping between words (a location's name and
## its code stay together); sets [member places] and [member rows].
func lay_out(width: float) -> void:
	places.clear()
	var x: float = 0.0
	var row: int = 0
	for i: int in words.size():
		var w: float = word_width(i)
		var trimmed: float = w - (_space_width() if words[i].ends_with(" ") else 0.0)
		if styles[i] == Style.LINK and i + 1 < words.size():
			trimmed += word_width(i + 1) - _GAP
		if x > 0.0 and x + trimmed > width:
			x = 0.0
			row += 1
		places.append(Vector2(x, row))
		x += w
	rows = row + 1


## The width of word [param i], with its trailing space (a code box with its gaps).
func word_width(i: int) -> float:
	if styles[i] == Style.CODE:
		return LogBookPaint.code_text().width(words[i]) + _CODE_PAD + _GAP
	if styles[i] == Style.LINK:
		return LogBookPaint.line_text().width(words[i]) + _GAP
	return LogBookPaint.line_text().width(words[i])


func _split_words() -> void:
	_add_plain(before)
	if not name.is_empty():
		words.append(name)
		styles.append(Style.LINK)
		words.append(code)
		styles.append(Style.CODE)
	_add_plain(after)


## Adds [param text] word by word, each keeping the space after it.
func _add_plain(text: String) -> void:
	var start: int = 0
	while start < text.length():
		var space: int = text.find(" ", start)
		var end: int = text.length() if space < 0 else space + 1
		words.append(text.substr(start, end - start))
		styles.append(Style.PLAIN)
		start = end


static func _space_width() -> float:
	return LogBookPaint.line_text().width(" ")
