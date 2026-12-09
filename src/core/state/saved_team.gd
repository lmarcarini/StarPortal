class_name SavedTeam
extends RefCounted
## A team the player saved as a favourite (docs/content/m9-expeditions-first.md section 10; card
## #587): its leader, its other members in saved order and the kits it takes. Never the target,
## the long stay or the world. One per leader. Held by StaffState.saved_teams.
## Saved shape: {"leader_id", "member_ids": [person id], "loadout": [kit id]}.
## Bible: docs/content/m9-expeditions-first.md section 10

## The leader's person id; names the tab.
var leader_id: StringName = &""
## The other members' person ids, in saved order.
var member_ids: Array[StringName] = []
## The kits, in the order chosen.
var loadout: Array[StringName] = []


## A saved team of [param pick]'s people and kits.
static func of_pick(pick: TeamPick) -> SavedTeam:
	var saved: SavedTeam = SavedTeam.new()
	saved.leader_id = pick.leader_id
	saved.member_ids = pick.member_ids.duplicate()
	saved.loadout = pick.loadout.duplicate()
	return saved


## Everyone: the leader first, then the members.
func ids() -> Array[StringName]:
	var found: Array[StringName] = [leader_id]
	found.append_array(member_ids)
	return found


## Takes [param person_id] off the team (not the leader: the team is forgotten instead).
func remove_member(person_id: StringName) -> void:
	member_ids.erase(person_id)


## JSON-safe data.
func to_dict() -> Dictionary:
	return {
		"leader_id": String(leader_id),
		"member_ids": SaveFields.write_ids(member_ids),
		"loadout": SaveFields.write_ids(loadout),
	}


## Builds a saved team from [method to_dict] data (call validate_dict() first for untrusted data).
static func from_dict(data: Dictionary) -> SavedTeam:
	var saved: SavedTeam = SavedTeam.new()
	saved.leader_id = SaveFields.read_id(data.get("leader_id"))
	saved.member_ids = SaveFields.read_ids(data.get("member_ids"))
	saved.loadout = SaveFields.read_ids(data.get("loadout"))
	return saved


## Errors of saved [param data], empty when valid: a leader id and arrays of distinct ids.
static func validate_dict(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not SaveFields.is_id(data.get("leader_id")):
		errors.append("'leader_id' is not an id")
	for key: String in ["member_ids", "loadout"]:
		if not _is_distinct_ids(data.get(key)):
			errors.append("'%s' is not an array of distinct ids" % key)
	return errors


static func _is_distinct_ids(value: Variant) -> bool:
	if not value is Array:
		return false
	var entries: Array = value
	var seen: Dictionary[String, bool] = {}
	for entry: Variant in entries:
		if not SaveFields.is_id(entry) or seen.has(str(entry)):
			return false
		seen[str(entry)] = true
	return true
