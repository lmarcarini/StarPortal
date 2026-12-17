class_name CandidateLook
extends RefCounted
## How a candidate's file looks on the Office desk (owner, 2026-12-16): the colour of its
## role tab and the short role mark on it. Pure.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Tab colour of each role.
const ROLE_COLORS: Dictionary[StringName, Color] = {
	StartingStaff.SOLDIER: Color8(120, 132, 84),
	StartingStaff.ENGINEER: Color8(206, 130, 52),
	StartingStaff.SCIENTIST: Color8(84, 140, 168),
	StartingStaff.MEDIC: Color8(184, 78, 70),
	StartingStaff.ANALYST: Color8(132, 104, 160),
}
## Tab colour of an unknown role.
const OTHER: Color = Color8(150, 146, 132)


## The tab colour of [param role].
static func color_of(role: StringName) -> Color:
	return ROLE_COLORS.get(role, OTHER)


## The short role mark: the role's name cut to four letters, upper case ("ENGI").
static func mark_of(role: StringName) -> String:
	return PersonnelText.role_name(role).substr(0, 4).to_upper()


## A manila file with its role tab over [param rect] on [param item]: the tab above the
## file's top edge at [param tab_x].
static func draw_file(item: CanvasItem, rect: Rect2, role: StringName, tab_x: float) -> void:
	var tab: Rect2 = Rect2(rect.position + Vector2(tab_x, -20), Vector2(64, 24))
	item.draw_rect(tab, color_of(role))
	DeskPaint.tiled(item, tab, DeskPaint.PLASTIC, Color(1, 1, 1, 0.25))
	RefText.make(RefText.LABEL, 15, DeskPaint.INK, 2.0).draw(
		item, tab.get_center() + Vector2(0, 1), mark_of(role), "mm"
	)
	DeskPaint.sheet(item, rect, DeskPaint.MANILA)
