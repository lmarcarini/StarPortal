class_name Mustering
extends RefCounted
## The team the player has marked to leave as soon as everyone is in the Gate Room (M16-07, the
## MUSTERING phase of docs/content/base-3d.md section 8): the GO of a team that has not gathered.
## It departs in the tick the last member arrives (MusterDeparture.tick_departure) through the
## wormhole open to [member world_id]. It is kept while the wormhole is closed and goes when
## someone is released from it, the team can no longer go, or it departs. Saved on
## ExpeditionsState as the optional key "mustering": {"world_id", "pick": TeamPick data, "tick"}.
## Bible: docs/content/base-3d.md section 8

## The world the team is to go to; &"" when nobody is mustering.
var world_id: StringName = &""
## The team to send.
var pick: TeamPick = TeamPick.new()
## The tick GO was pressed.
var since_tick: int = -1


## True while a team waits to depart.
func is_active() -> bool:
	return not world_id.is_empty() and not pick.leader_id.is_empty()


## Marks [param team] to leave for [param world] from [param tick].
func start(team: TeamPick, world: StringName, tick: int) -> void:
	pick = team.duplicate()
	world_id = world
	since_tick = tick


## Forgets the team.
func clear() -> void:
	pick = TeamPick.new()
	world_id = &""
	since_tick = -1


## JSON-safe data.
func to_dict() -> Dictionary:
	return {"world_id": String(world_id), "pick": pick.to_dict(), "tick": since_tick}


## Reads [method to_dict] data; anything missing or malformed gives no mustering.
static func from_dict(data: Variant) -> Mustering:
	var found := Mustering.new()
	if not data is Dictionary:
		return found
	var d: Dictionary = data
	var read: Result = TeamPick.from_dict(d.get("pick"))
	if not read.is_ok or not d.get("world_id") is String:
		return found
	var team: TeamPick = read.value
	found.start(team, StringName(str(d["world_id"])), SaveFields.read_int(d.get("tick", -1)))
	return found


## Errors for saved [param data] (the optional "mustering" key): empty when valid.
static func errors(data: Variant) -> Array[String]:
	if data == null:
		return []
	if not data is Dictionary:
		return ["'mustering' is not an object"]
	var d: Dictionary = data
	var found: Array[String] = []
	if not d.get("world_id") is String:
		found.append("mustering 'world_id' is not a string")
	if not TeamPick.from_dict(d.get("pick")).is_ok:
		found.append("mustering 'pick' is not a team")
	if d.has("tick") and not JsonLimits.is_exact_int(d["tick"]):
		found.append("mustering 'tick' is not a whole number")
	return found
