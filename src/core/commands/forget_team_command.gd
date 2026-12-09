class_name ForgetTeamCommand
extends Command
## Forget team (card #587, docs/content/m9-expeditions-first.md section 10): takes the saved team
## led by a person off the mission sheet's tabs.
## Bible: docs/content/m9-expeditions-first.md section 10

## The command's stable type id.
const TYPE: StringName = &"forget_team"
## Refusal: no team is saved under that leader.
const NO_SAVED_TEAM: StringName = &"no_saved_team"

## The saved team's leader.
var leader_id: StringName = &""


## A command forgetting the team led by [param leader].
static func create(leader: StringName) -> ForgetTeamCommand:
	var command: ForgetTeamCommand = ForgetTeamCommand.new()
	command.leader_id = leader
	return command


## Rebuilds a command from its to_dict() data ({"type", "leader_id"}).
static func from_dict(data: Dictionary) -> Result:
	if not data.get("leader_id") is String:
		return Result.fail(&"malformed_command", "forget team needs a leader id")
	return Result.ok(create(StringName(str(data["leader_id"]))))


## Returns &"forget_team".
func get_type() -> StringName:
	return TYPE


## Rejects with &"no_saved_team" when the leader leads none.
func validate(state: GameState) -> CommandResult:
	if SavedTeamRules.find(state, leader_id) == null:
		return CommandResult.fail(NO_SAVED_TEAM)
	return CommandResult.ok()


## Forgets the team.
func apply(state: GameState) -> void:
	var saved: SavedTeam = SavedTeamRules.find(state, leader_id)
	state.staff.saved_teams.erase(saved)


## Returns JSON-safe data: the type and the leader.
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "leader_id": String(leader_id)}
