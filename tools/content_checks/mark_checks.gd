class_name ContentCheckMarks
extends RefCounted
## Content checks for the traveller's marks puzzle (docs/content/act1-locations.md section 5):
## seven worlds each hold a carved mark, one glyph in a ring of notches; the notch count is the
## glyph's place, and the seven glyphs in notch order are HEARTH's address from CAIRN. A mark
## document gives no address of its own, so a partial or wrong order simply fails to lock. The
## checks prove every mark is filed by a target of its world, the notches are 1 to 7 once each,
## the glyphs read out HEARTH's address and nothing else, and the likely wrong readings (decoys)
## are no world's address. Pure functions that return one line per problem.
## Bible: docs/content/act1-locations.md section 5, gate-and-address-spec.md#puzzle-design-rules

## The world the marks dial.
const DESTINATION: StringName = &"world_hearth"
## Places whose swap with the next glyph is listed as a decoy. The swap at place 3 is left out:
## it is a procedural world's address in the opening seeds (generated worlds share HEARTH's
## neighbourhood), so no content can promise it never locks.
const SWAPPED: Array[int] = [1, 2, 4, 5]
## The seven marks in the order a Living-thread player collects them: the document, the world
## that holds it, its notch count and the glyph inside the ring. The notches are not in
## collection order, so counting them is the puzzle.
const MARKS: Array[Dictionary] = [
	{"doc": &"doc_mark_furrow", "world": &"world_furrow", "notches": 3, "glyph": 24},
	{"doc": &"doc_mark_orchard", "world": &"world_orchard", "notches": 1, "glyph": 35},
	{"doc": &"doc_mark_stillwater", "world": &"world_stillwater", "notches": 6, "glyph": 22},
	{"doc": &"doc_mark_mire", "world": &"world_mire", "notches": 2, "glyph": 19},
	{"doc": &"doc_mark_lantern", "world": &"world_lantern", "notches": 7, "glyph": 5},
	{"doc": &"doc_mark_shrine", "world": &"world_shrine", "notches": 4, "glyph": 10},
	{"doc": &"doc_mark_caravan", "world": &"world_caravan", "notches": 5, "glyph": 29},
]


## The seven glyphs the marks give in notch order (nearest anchor first); empty when the notch
## counts are not 1 to 7 once each.
static func notch_order() -> Array[int]:
	var glyphs: Array[int] = []
	glyphs.resize(MARKS.size())
	glyphs.fill(-1)
	for mark: Dictionary in MARKS:
		var place: int = mark["notches"] - 1
		if place < 0 or place >= glyphs.size() or glyphs[place] != -1:
			return []
		glyphs[place] = mark["glyph"]
	return glyphs


## The wrong readings a player is most likely to dial: the marks in the order they were found,
## the reverse of the answer, and the answer with two neighbours swapped (SWAPPED). None may be an
## address. (A partial address has fewer than seven glyphs and cannot be dialed at all.)
static func decoys() -> Array[PackedInt32Array]:
	var list: Array[PackedInt32Array] = []
	var found := PackedInt32Array()
	for mark: Dictionary in MARKS:
		var glyph: int = mark["glyph"]
		found.append(glyph)
	list.append(found)
	var answer: Array[int] = notch_order()
	var reversed: Array[int] = answer.duplicate()
	reversed.reverse()
	list.append(PackedInt32Array(reversed))
	for index: int in SWAPPED:
		var swapped: Array[int] = answer.duplicate()
		swapped[index] = answer[index + 1]
		swapped[index + 1] = answer[index]
		list.append(PackedInt32Array(swapped))
	return list


## Returns one line per problem with the marks over [param documents] and [param worlds]: a mark
## document missing, holding an answer of its own or about another world; its world without a
## target that files it; notch counts that are not 1 to 7 once each; a glyph that is not
## DESTINATION's address glyph for its place from the home origin over [param anchors_ly].
static func check(
	documents: Array[DocumentDef], worlds: Array[WorldDef], anchors_ly: Array[Vector3i]
) -> Array[String]:
	var errors: Array[String] = []
	var home: WorldDef = _find(worlds, true)
	var target: WorldDef = _by_id(worlds, DESTINATION)
	if home == null or target == null or anchors_ly.size() != GateAddress.GLYPH_COUNT:
		return ["marks: no home world, no %s or no anchors" % DESTINATION]
	if notch_order().is_empty():
		errors.append("marks: notch counts are not 1 to %d once each" % MARKS.size())
	var real: Array[int] = (
		AddressRule.address_of(target.position_ly, anchors_ly, home.origin_glyph).coordinates
	)
	for mark: Dictionary in MARKS:
		errors.append_array(_check_mark(mark, documents, worlds, real))
	if not notch_order().is_empty() and notch_order() != real:
		errors.append("marks: the glyphs in notch order are %s, not %s" % [notch_order(), real])
	return errors


## Returns one line per decoy of [param decoy_list] that is the answer itself or is not seven
## glyphs.
static func check_decoys(decoy_list: Array[PackedInt32Array]) -> Array[String]:
	var errors: Array[String] = []
	var answer: Array[int] = notch_order()
	for decoy: PackedInt32Array in decoy_list:
		if Array(decoy) == answer:
			errors.append("mark decoy %s is the answer" % [Array(decoy)])
	return errors


static func _check_mark(
	mark: Dictionary, documents: Array[DocumentDef], worlds: Array[WorldDef], real: Array[int]
) -> Array[String]:
	var errors: Array[String] = []
	var id: StringName = mark["doc"]
	var document: DocumentDef = _document(documents, id)
	if document == null:
		return ["mark %s: no such document" % id]
	if document.world_id != mark["world"]:
		errors.append("mark %s: is about %s, not %s" % [id, document.world_id, mark["world"]])
	if not document.answer_glyphs.is_empty():
		errors.append("mark %s: a mark must give no address of its own" % id)
	var holder_id: StringName = mark["world"]
	var holder: WorldDef = _by_id(worlds, holder_id)
	var filed: bool = (
		holder != null
		and holder.targets.any(
			func(each: WorldTargetDef) -> bool: return each.marks_document_id == id
		)
	)
	if not filed:
		errors.append("mark %s: no target of %s files it" % [id, mark["world"]])
	var place: int = mark["notches"] - 1
	if place >= 0 and place < real.size() and real[place] != mark["glyph"]:
		errors.append(
			(
				"mark %s: %d notches around glyph %d, but place %d of %s is glyph %d"
				% [id, mark["notches"], mark["glyph"], mark["notches"], DESTINATION, real[place]]
			)
		)
	return errors


static func _document(documents: Array[DocumentDef], id: StringName) -> DocumentDef:
	for document: DocumentDef in documents:
		if document.id == id:
			return document
	return null


static func _by_id(worlds: Array[WorldDef], id: StringName) -> WorldDef:
	for world: WorldDef in worlds:
		if world.id == id:
			return world
	return null


static func _find(worlds: Array[WorldDef], home: bool) -> WorldDef:
	for world: WorldDef in worlds:
		if world.is_home == home:
			return world
	return null
