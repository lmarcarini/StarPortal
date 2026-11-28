class_name PurposeLook
extends RefCounted
## How each expedition purpose looks wherever it appears (M9-05,
## docs/content/m9-expeditions-first.md section 5): its colour (never the Ring's blue), its
## icon, its stamp name and its one-line description; and the team's weak spots: one line per
## role that the purpose's field events check and nobody on the team has. Pure.
## Bible: docs/content/m9-expeditions-first.md section 5

## Colour of each purpose, indexed by ExpeditionState.Purpose (NONE is the dim ink).
const COLOURS: Array[Color] = [
	Color8(120, 114, 96),
	Color8(178, 58, 44),
	Color8(52, 128, 74),
	Color8(176, 112, 20),
	Color8(132, 88, 52),
	Color8(112, 76, 150),
]
## HardwareIcons id of each purpose, indexed by ExpeditionState.Purpose.
const ICONS: Array[StringName] = [&"people", &"threat", &"surveyed", &"crate", &"log", &"hail"]


## The colour of [param purpose].
static func colour(purpose: int) -> Color:
	return COLOURS[clampi(purpose, 0, COLOURS.size() - 1)]


## The icon id of [param purpose].
static func icon(purpose: int) -> StringName:
	return ICONS[clampi(purpose, 0, ICONS.size() - 1)]


## The stamp text key of [param purpose]: "STATION_MISSION_KEY_MILITARY" (NO LEADER for NONE).
static func stamp_key(purpose: int) -> String:
	return "STATION_MISSION_KEY_" + PurposeRules.name_of(purpose).to_upper()


## The description key of [param purpose]: what it brings back.
static func line_key(purpose: int) -> String:
	return "STATION_PURPOSE_LINE_" + PurposeRules.name_of(purpose).to_upper()


## The roles whose checks the field events of [param purpose] roll, in pool order; none for NONE.
static func checked_roles(purpose: int) -> Array[StringName]:
	var roles: Array[StringName] = []
	if purpose == ExpeditionState.Purpose.NONE:
		return roles
	for def: FieldEventDef in FieldEvents.all():
		var fits: bool = def.purposes.is_empty() or purpose in def.purposes
		if fits and not def.role in roles:
			roles.append(def.role)
	return roles


## The roles [param purpose] checks that nobody in [param people] (person ids) has in
## [param state], in pool order.
static func weak_roles(
	state: GameState, purpose: int, people: Array[StringName]
) -> Array[StringName]:
	var have: Array[StringName] = []
	for person_id: StringName in people:
		var person: PersonState = state.staff.find_person(person_id)
		if person != null:
			have.append(person.role)
	var missing: Array[StringName] = []
	for role: StringName in checked_roles(purpose):
		if not role in have:
			missing.append(role)
	return missing
