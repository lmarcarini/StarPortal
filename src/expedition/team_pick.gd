class_name TeamPick
extends RefCounted
## The team the player picked to send (M9): a leader, up to three other members of any roles
## (four with Expedition training),
## the Salvage target and a long stay. Carried by SendTeamCommand and held by a mission order.
## The loadout (M13-02) is the kits the team takes (LoadoutRules), saved only when not empty.
## Saved shape: {"leader_id", "member_ids": [person id], "target_id", "long_stay", "loadout"
## (optional): [kit id]}.
## Bible: docs/content/m9-expeditions-first.md sections 3 and 9

## The leader's person id; &"" when none was picked.
var leader_id: StringName = &""
## The other members' person ids, in picking order.
var member_ids: Array[StringName] = []
## The target a Salvage goes for; &"" to search (or for any other purpose).
var target_id: StringName = &""
## Twice the field days (needs Field camp, E19).
var long_stay: bool = false
## The kits the team takes (KitDef ids; LoadoutRules.error() says what is allowed).
var loadout: Array[StringName] = []


## A pick led by [param leader] with [param others], going for [param target].
static func create(
	leader: StringName,
	others: Array[StringName] = [],
	target: StringName = &"",
	stay_long: bool = false
) -> TeamPick:
	var pick: TeamPick = TeamPick.new()
	pick.leader_id = leader
	pick.member_ids = others.duplicate()
	pick.target_id = target
	pick.long_stay = stay_long
	return pick


## Everyone picked: the leader first (when there is one), then the members.
func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	if not leader_id.is_empty():
		found.append(leader_id)
	found.append_array(member_ids)
	return found


## A copy.
func duplicate() -> TeamPick:
	var copy: TeamPick = create(leader_id, member_ids, target_id, long_stay)
	copy.loadout = loadout.duplicate()
	return copy


## JSON-safe data.
func to_dict() -> Dictionary:
	var others: Array[String] = []
	for person_id: StringName in member_ids:
		others.append(String(person_id))
	var data: Dictionary = {
		"leader_id": String(leader_id),
		"member_ids": others,
		"target_id": String(target_id),
		"long_stay": long_stay,
	}
	if not loadout.is_empty():
		data["loadout"] = SaveFields.write_ids(loadout)
	return data


## Reads [method to_dict] data; a missing or malformed field fails with &"malformed_command".
static func from_dict(data: Variant) -> Result:
	if not data is Dictionary:
		return Result.fail(&"malformed_command", "a team pick is an object")
	var d: Dictionary = data
	var others: Variant = d.get("member_ids", [])
	if not d.get("leader_id") is String or not others is Array:
		return Result.fail(&"malformed_command", "a team pick needs a leader and members")
	var target: Variant = d.get("target_id", "")
	if not target is String:
		return Result.fail(&"malformed_command", "a team pick's target is a string")
	var member_list: Array = others
	var ids_read: Array[StringName] = []
	for person_id: Variant in member_list:
		if not person_id is String:
			return Result.fail(&"malformed_command", "a team member is a person id")
		ids_read.append(StringName(str(person_id)))
	var pick: TeamPick = create(StringName(str(d["leader_id"])), ids_read, StringName(str(target)))
	pick.long_stay = d.get("long_stay", false) == true
	pick.loadout = SaveFields.read_ids(d.get("loadout"))
	return Result.ok(pick)
