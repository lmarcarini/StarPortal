class_name DossierPaint
extends RefCounted
## The page inside the candidate dossier (owner, 2026-12-16; larger, 2026-12-28): a sheet in the
## manila folder with the photo, the name, role and skill, a line each for preferred work, pay,
## fee and days left on the list, and the rooms the candidate could work in. Drawing only.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Line pitch of the facts and of the rooms, in pixels.
const PITCH: float = 46.0
## The photo's scale and where it lies in the folder.
const PHOTO_SCALE: int = 3
const PHOTO_AT: Vector2 = Vector2(56, 56)
## From the start of a fact's name to its value.
const _VALUE_X: float = 170.0
## The most rooms the page lists; those with a free post come first.
const MOST_ROOMS: int = 4


## Draws [param candidate]'s page in [param folder] on [param item].
static func page(
	item: CanvasItem, folder: Rect2, state: GameState, candidate: CandidateState
) -> void:
	DeskPaint.sheet(item, folder.grow(-16.0))
	var side: float = PortraitPainter.SIZE * PHOTO_SCALE
	var photo: Rect2 = Rect2(folder.position + PHOTO_AT, Vector2(side, side)).grow(8.0)
	DeskPaint.shadow(item, photo)
	item.draw_rect(photo, Color8(244, 242, 234))
	item.draw_rect(photo.grow(-8.0), Color8(60, 66, 70))
	var x: float = photo.end.x + 44.0
	RefText.make(RefText.LABEL, 42, DeskPaint.INK, 1.0).draw(
		item, Vector2(x, photo.position.y + 22), candidate.name, "lm"
	)
	RefText.make(RefText.LABEL, 25, CandidateLook.ink_of(candidate.role)).draw(
		item, Vector2(x, photo.position.y + 66), PersonnelText.role_name(candidate.role), "lm"
	)
	SkillMarks.draw(item, Vector2(x, photo.position.y + 106), candidate.skill, 12.0, DeskPaint.INK)
	var rows: Array[PackedStringArray] = facts(state, candidate)
	for i: int in rows.size():
		_fact(item, Vector2(x, photo.position.y + 156 + i * PITCH), rows[i])
	_rooms(
		item,
		Rect2(photo.position.x, photo.end.y + 40, folder.end.x - 52 - photo.position.x, 0),
		state,
		candidate
	)


## The page's facts as [label, value] pairs: preferred work, pay, fee, days left on the list.
static func facts(state: GameState, candidate: CandidateState) -> Array[PackedStringArray]:
	var fee: String = MoneyLabel.format_k(RecruitmentRules.fee_k(candidate))
	var found: Array[PackedStringArray] = [
		[_tr(&"DESK_DOSSIER_PAY"), PersonnelText.salary(candidate.salary_k)],
		[_tr(&"DESK_DOSSIER_FEE"), fee],
		[_tr(&"DESK_DOSSIER_LIST"), PersonnelText.leaves(state, candidate)],
	]
	var hint: String = PersonnelText.lean_hint(candidate.lean)
	if not hint.is_empty():
		found.push_front(PackedStringArray([_tr(&"DESK_DOSSIER_PREFERS"), hint]))
	return found


static func _fact(item: CanvasItem, at: Vector2, words: PackedStringArray) -> void:
	RefText.make(RefText.LABEL_MEDIUM, 18, DeskPaint.INK_DIM, 1.0).draw(item, at, words[0], "lm")
	RefText.make(RefText.LABEL_MEDIUM, 23, DeskPaint.INK).draw(
		item, at + Vector2(_VALUE_X, 0), words[1], "lm"
	)


## The rooms the candidate could work in and how many of their posts are taken.
static func _rooms(
	item: CanvasItem, area: Rect2, state: GameState, candidate: CandidateState
) -> void:
	var at: Vector2 = area.position
	RefText.make(RefText.LABEL, 18, DeskPaint.INK_DIM, 2.0).draw(
		item, at, _tr(&"STAFF_CAN_WORK_IN"), "lm"
	)
	var line: RefText = RefText.make(RefText.LABEL_MEDIUM, 23, DeskPaint.INK)
	var rooms: Array[RoomState] = StaffPicks.rooms_of_role(state, candidate.role)
	if rooms.is_empty():
		line.tinted(DeskPaint.INK_DIM).draw(
			item, at + Vector2(0, PITCH), _tr(&"STAFF_NOWHERE_YET"), "lm"
		)
	for i: int in mini(MOST_ROOMS, rooms.size()):
		var y: float = at.y + (i + 1) * PITCH
		item.draw_line(
			Vector2(at.x, y - PITCH * 0.5),
			Vector2(area.end.x, y - PITCH * 0.5),
			Color(DeskPaint.INK, 0.2),
			1.0
		)
		line.draw(item, Vector2(at.x, y), PersonnelText.room_name(state, rooms[i]), "lm")
		var is_open: bool = StaffRules.free_slots(state, rooms[i]) > 0
		line.tinted(DeskPaint.INK_GREEN if is_open else DeskPaint.INK_DIM).draw(
			item, Vector2(area.end.x, y), PersonnelText.posts(state, rooms[i]), "rm"
		)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
