class_name RejectCandidateCommand
extends Command
## The player stamps a candidate's file REJECT on the Office desk (owner, 2026-12-16): the
## candidate leaves the list at once, as if their stay had ended; nothing is paid. Posts
## candidates_changed.
## Bible: docs/content/interface-reference.md section 10 (the Office desk),
## docs/content/m26-staff-and-money.md section 2

## The command's stable type id.
const TYPE: StringName = &"reject_candidate"

## Id of the candidate to reject.
var candidate_id: StringName = &""


## Returns a command that rejects [param candidate].
static func create(candidate: StringName) -> RejectCandidateCommand:
	var command := RejectCandidateCommand.new()
	command.candidate_id = candidate
	return command


## Rebuilds a command from its to_dict() [param data]. Fails with &"malformed_command" when
## "candidate_id" is not a String.
static func from_dict(data: Dictionary) -> Result:
	var candidate: Variant = data.get("candidate_id")
	if not candidate is String:
		return Result.fail(&"malformed_command", "%s needs a string candidate_id" % TYPE)
	return Result.ok(create(StringName(str(candidate))))


## Returns &"reject_candidate".
func get_type() -> StringName:
	return TYPE


## &"unknown_candidate" when the candidate is not on the list.
func validate(state: GameState) -> CommandResult:
	if state.recruitment.find_candidate(candidate_id) == null:
		return CommandResult.fail(RecruitmentRules.UNKNOWN_CANDIDATE)
	return CommandResult.ok()


## Takes the candidate off the list.
func apply(state: GameState) -> void:
	state.recruitment.remove_candidate(candidate_id)
	state.events.post(&"candidates_changed", [])


## Returns JSON-safe data: the type and "candidate_id".
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "candidate_id": String(candidate_id)}
