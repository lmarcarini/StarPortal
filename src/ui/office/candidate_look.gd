class_name CandidateLook
extends RefCounted
## How a candidate's file looks on the Office desk (owner, 2026-12-16): the colour of its
## role tab and of the words on it. Pure.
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


## The ink of the words that name [param role] on paper: its tab colour, dark enough to read.
static func ink_of(role: StringName) -> Color:
	return color_of(role).darkened(0.28)
