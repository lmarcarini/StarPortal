class_name SaveTeamCommand
extends Command
## Save team (card #587, docs/content/m9-expeditions-first.md section 10): keeps the picked
## people (leader first) and kits as a favourite on the mission sheet's tabs, or, when the
## leader already leads a saved team, replaces it in the same position. Not the target, the long
## stay or the world. Refused as SavedTeamRules.save_error() says; the people need not be free.
## Bible: docs/content/m9-expeditions-first.md section 10

## The command's stable type id.
const TYPE: StringName = &"save_team"

## The team to save.
var pick: TeamPick = TeamPick.new()


## A command saving [param team].
static func create(team: TeamPick) -> SaveTeamCommand:
	var command: SaveTeamCommand = SaveTeamCommand.new()
	command.pick = team.duplicate()
	return command


## Rebuilds a command from its to_dict() data ({"type", "pick"}).
static func from_dict(data: Dictionary) -> Result:
	var read: Result = TeamPick.from_dict(data.get("pick"))
	if not read.is_ok:
		return read
	var team: TeamPick = read.value
	return Result.ok(create(team))


## Returns &"save_team".
func get_type() -> StringName:
	return TYPE


## Rejects what SavedTeamRules.save_error() gives.
func validate(state: GameState) -> CommandResult:
	var error: StringName = SavedTeamRules.save_error(state, pick)
	if not error.is_empty():
		return CommandResult.fail(error)
	return CommandResult.ok()


## Saves the team, in place of the one its leader already leads.
func apply(state: GameState) -> void:
	var saved: SavedTeam = SavedTeam.of_pick(pick)
	var teams: Array[SavedTeam] = state.staff.saved_teams
	for index: int in teams.size():
		if teams[index].leader_id == pick.leader_id:
			teams[index] = saved
			return
	teams.append(saved)


## Returns JSON-safe data: the type and the pick.
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "pick": pick.to_dict()}
