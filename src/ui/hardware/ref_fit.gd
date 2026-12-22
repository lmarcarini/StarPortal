class_name RefFit
extends RefCounted
## Fits a name of any length into the room it has (player names run to WorldNames.MAX_LENGTH):
## a style shrunk to a smallest size, a text cut with an ellipsis, and a text wrapped at its
## spaces. Pure.
## Bible: docs/content/interface-reference.md section 3

const ELLIPSIS: String = "…"


## [param style] at its size, or smaller (down to [param min_px]) until [param text] is at most
## [param room] pixels wide. The tracking shrinks with it.
static func shrunk(style: RefText, text: String, room: float, min_px: int) -> RefText:
	var fitted: RefText = style
	while fitted.size > min_px and fitted.width(text) > room:
		var px: int = fitted.size - 1
		fitted = RefText.make(style.face, px, style.color, style.tracking * px / style.size)
	return fitted


## [param text] cut with an ellipsis so it is at most [param room] pixels wide in [param style].
static func clipped(style: RefText, text: String, room: float) -> String:
	if style.width(text) <= room:
		return text
	var kept: int = text.length() - 1
	while kept > 0 and style.width(text.left(kept).strip_edges() + ELLIPSIS) > room:
		kept -= 1
	return text.left(kept).strip_edges() + ELLIPSIS


## [param text] broken at its spaces into at most [param most] lines of [param room] pixels in
## [param style]; what does not fit is cut with an ellipsis.
static func wrapped(style: RefText, text: String, room: float, most: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	var line: String = ""
	for word: String in text.split(" ", false):
		var longer: String = word if line.is_empty() else line + " " + word
		var is_last: bool = lines.size() == most - 1
		if line.is_empty() or is_last or style.width(longer) <= room:
			line = longer
			continue
		lines.append(clipped(style, line, room))
		line = word
	if not line.is_empty():
		lines.append(clipped(style, line, room))
	return lines


## Draws [param text] left aligned and centred on [param mid] in [param room] pixels: on one line
## in [param style], a little smaller if that is enough, else on two lines at half its size (14
## at least).
static func draw_name(
	item: CanvasItem, mid: Vector2, style: RefText, text: String, room: float
) -> void:
	var fitted: RefText = shrunk(style, text, room, roundi(style.size * 0.8))
	if fitted.width(text) <= room:
		fitted.draw(item, mid, text, "lm")
		return
	var small: RefText = RefText.make(style.face, maxi(14, style.size / 2), style.color, 1.0)
	var lines: PackedStringArray = wrapped(small, text, room, 2)
	var pitch: float = small.size + 2.0
	for k: int in lines.size():
		var y: float = mid.y + (k - (lines.size() - 1) * 0.5) * pitch
		small.draw(item, Vector2(mid.x, y), lines[k], "lm")
