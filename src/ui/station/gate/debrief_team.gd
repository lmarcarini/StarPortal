class_name DebriefTeam
extends HFlowContainer
## Who went, on the team report: face, name, role, and how each came home. Presentation only.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## Face tile size.
const FACE_SIZE := Vector2(72, 84)


func _init() -> void:
	name = &"Faces"
	add_theme_constant_override(&"h_separation", 24)
	add_theme_constant_override(&"v_separation", 10)


## Shows the team of [param debrief], leader first, read from [param state].
func show_team(debrief: DebriefRules.Debrief, state: GameState) -> void:
	for member: Dictionary in _members(debrief):
		var person: PersonState = state.staff.find_person(StringName(str(member["id"])))
		add_child(_card(debrief, member, person))


## The members: the page's people (leader first) when there is a page, else the debrief's.
static func _members(debrief: DebriefRules.Debrief) -> Array[Dictionary]:
	var members: Array[Dictionary] = []
	if debrief.page != null and not debrief.page.people.is_empty():
		members.assign(debrief.page.people)
		return members
	for person: PersonState in debrief.people:
		members.append({"id": String(person.id), "name": person.name, "role": String(person.role)})
	return members


static func _card(
	debrief: DebriefRules.Debrief, member: Dictionary, person: PersonState
) -> HBoxContainer:
	var card := HBoxContainer.new()
	card.add_theme_constant_override(&"separation", 10)
	var person_id: String = str(member.get("id", ""))
	var leader: bool = StringName(person_id) == debrief.leader_id
	card.add_child(_face(leader))
	(card.get_child(0) as FaceTile).show_person(person)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	card.add_child(words)
	var person_name: String = str(member.get("name", ""))
	words.add_child(DebriefParts.label("Name", person_name, 20, UiPalette.TEXT))
	var role: String = DebriefText.role_line(StringName(str(member.get("role", ""))), leader)
	words.add_child(DebriefParts.label("Role", role, 16, UiPalette.TEXT_DIM))
	var status: String = DebriefText.status(debrief, person_id, person)
	var ink: Color = DebriefText.status_colour(debrief, person_id, person)
	words.add_child(DebriefParts.label("Status", status, 16, ink))
	return card


static func _face(leader: bool) -> FaceTile:
	var face := FaceTile.new()
	face.custom_minimum_size = FACE_SIZE
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if not leader:
		return face
	face.name = "Leader"
	var tab := LeaderTab.new()
	tab.name = "LeaderTab"
	tab.position = Vector2(0, FACE_SIZE.y + 2)
	tab.size = Vector2(FACE_SIZE.x, 12)
	face.add_child(tab)
	return face
