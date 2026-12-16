class_name DossierPaint
extends RefCounted
## The page inside the candidate dossier (owner, 2026-12-16): a typed sheet clipped into the
## manila folder with the photo's frame, the name, and one line each for role, skill,
## preferred work, pay, fee and days left on the list. Drawing only.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Line pitch of the facts, in pixels.
const PITCH: float = 40.0


## Draws [param candidate]'s page in [param folder] on [param item].
static func page(
	item: CanvasItem, folder: Rect2, state: GameState, candidate: CandidateState
) -> void:
	var sheet: Rect2 = folder.grow(-20.0)
	sheet.position.y += 10
	DeskPaint.sheet(item, sheet)
	var photo: Rect2 = Rect2(folder.position + Vector2(36, 60), Vector2(192, 192)).grow(6.0)
	item.draw_rect(photo, Color8(244, 242, 234))
	item.draw_rect(photo.grow(-6.0), Color8(60, 66, 70))
	var x: float = photo.end.x + 30.0
	RefText.make(RefText.LABEL, 34, DeskPaint.INK, 2.0).draw(
		item, Vector2(x, photo.position.y + 26), candidate.name.to_upper(), "lm"
	)
	var rows: Array[PackedStringArray] = facts(state, candidate)
	for i: int in rows.size():
		var y: float = photo.position.y + 76 + i * PITCH
		RefText.make(RefText.LABEL_MEDIUM, 15, DeskPaint.INK_DIM, 2.0).draw(
			item, Vector2(x, y), rows[i][0].to_upper(), "lm"
		)
		RefText.make(RefText.MONO_BOLD, 19, DeskPaint.INK).draw(
			item, Vector2(x + 120, y), rows[i][1], "lm"
		)
	var hint: String = PersonnelText.lean_hint(candidate.lean)
	RefText.make(RefText.MONO, 16, DeskPaint.INK_DIM).draw(
		item, Vector2(x, photo.position.y + 76 + rows.size() * PITCH + 10), hint, "lm"
	)


## The page's facts as [label, value] pairs: role, skill, preferred work, pay, fee, list.
static func facts(state: GameState, candidate: CandidateState) -> Array[PackedStringArray]:
	return [
		PackedStringArray([_tr(&"DESK_DOSSIER_ROLE"), PersonnelText.role_name(candidate.role)]),
		PackedStringArray([_tr(&"DESK_DOSSIER_SKILL"), PersonnelText.stars(candidate.skill)]),
		PackedStringArray([_tr(&"DESK_DOSSIER_PREFERS"), PersonnelText.lean_name(candidate.lean)]),
		PackedStringArray([_tr(&"DESK_DOSSIER_PAY"), PersonnelText.salary(candidate.salary_k)]),
		PackedStringArray(
			[_tr(&"DESK_DOSSIER_FEE"), MoneyLabel.format_k(RecruitmentRules.fee_k(candidate))]
		),
		PackedStringArray([_tr(&"DESK_DOSSIER_LIST"), PersonnelText.leaves(state, candidate)]),
	]


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
