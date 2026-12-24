class_name ResearchSpend
extends RefCounted
## Pays for a project, all at once, when it starts or joins a queue
## (docs/content/research-and-progression.md sections 3 and 4): its cost, its pieces (artefacts of
## its kind, unhoused first) and its specimens. Called only from the research commands, after
## ResearchRules.can_start() or queue_error() passed.
## Bible: docs/content/research-and-progression.md sections 3, 4 and 10


## Pays [param def]'s full price in [param state] and records it as paid for, with no progress
## yet; nothing when it is paid for already. Posts budget_changed.
static func pay(state: GameState, def: ResearchDef) -> void:
	if ResearchRules.is_paid_for(state, def.id):
		return
	state.budget.spend(def.cost_k)
	spend(state, def)
	state.research.paid[def.id] = 0
	state.events.post(&"budget_changed", [state.budget.funds_k])


## Removes [param def]'s pieces from [param state]'s artefacts (those in holding first) and
## its specimens, the oldest first.
static func spend(state: GameState, def: ResearchDef) -> void:
	var left: int = def.piece_count
	for pass_housed: bool in [false, true]:
		for item: ArtefactRecord in state.artefacts.items.duplicate():
			if left <= 0:
				break
			var housed: bool = item.room_uid != ArtefactRecord.IN_HOLDING
			if item.artefact == def.piece_artefact and housed == pass_housed:
				state.artefacts.items.erase(item)
				left -= 1
	SpecimenRules.spend(state, def.specimen_count)
