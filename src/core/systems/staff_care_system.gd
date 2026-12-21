class_name StaffCareSystem
extends SimSystem
## People between expeditions (docs/content/m3-beyond-the-ring.md section 4): unlocks
## Expeditions once the first world is Locked (ExpeditionUnlock.is_due()) and runs a tick of
## injury recovery (InjuryRules.recover()). A healed person goes back to the room they kept. The
## team away recovers nothing until it returns. Posts staff_healed(person id) for each.
## Bible: docs/content/m3-beyond-the-ring.md sections 4 and 9

## Id of the system.
const ID: StringName = &"staff_care"
## Event posted when an injured person heals (args: person id); not logged.
const HEALED_EVENT: StringName = &"staff_healed"


## Returns &"staff_care".
func get_id() -> StringName:
	return ID


## Unlocks when due, then recovers the injured by one tick.
func tick(state: GameState) -> void:
	if ExpeditionUnlock.is_due(state):
		ExpeditionUnlock.unlock(state)
	for person: PersonState in InjuryRules.recover(state, state.expeditions.away_ids()):
		state.events.post(HEALED_EVENT, [person.id])
