class_name SoakStory
extends RefCounted
## The soak bot's story habits (M4): answers phone calls, answers every other incoming
## wormhole and ignores the rest (and the call of a team about to be cut off), accepts offered
## requests, moves conversations on (Continue, then Close at the end, M4.8-02), picks the first
## enabled answer and hails a held world once per lock while its faction has something to say,
## then looks after artefacts (SoakArtefacts). One command per call at most.

## Ticks between two looks while nothing waits on the bot.
const LOOK_EVERY_TICKS: int = 5


## Submits one story command when one applies and no other command is queued.
static func work(simulation: Simulation) -> void:
	var state: GameState = simulation.state
	if simulation.commands.pending_count() > 0 or not _is_look_tick(state):
		return
	var command: Command = _next(state)
	if command != null and command.validate(state).is_ok:
		simulation.submit(command)


## True on every tick while someone talks, a wormhole is coming in or one is open; else once every
## LOOK_EVERY_TICKS.
static func _is_look_tick(state: GameState) -> bool:
	if state.conversations.active != null or state.gate.has_incoming():
		return true
	if state.gate.mode == GateState.RingMode.LOCKED:
		return true
	return state.clock.tick % LOOK_EVERY_TICKS == 0


static func _next(state: GameState) -> Command:
	if state.conversations.active != null:
		if state.conversations.active.phase != ActiveConversation.Phase.CHOICE:
			return AdvanceConversationCommand.new()
		var shown: Array[Dictionary] = ConversationRules.choices(state)
		for choice: Dictionary in shown:
			if choice["enabled"]:
				var index: int = choice["index"]
				return ChooseOptionCommand.new(index)
		return null
	if state.gate.has_incoming():
		if state.gate.incoming_until_tick % 2 == 0 and not _is_cut_off_call(state):
			return AnswerIncomingCommand.new()
		return IgnoreIncomingCommand.new()
	if ContactRules.next_pending(state, &"phone") >= 0:
		return AnswerCallCommand.new()
	for record: RequestRecord in state.requests.items:
		if record.state == RequestRecord.RequestState.OFFERED:
			return AcceptRequestCommand.new(record.uid)
	if GateQueries.can_hail(state) and _worth_hailing(state):
		return HailCommand.new()
	return SoakArtefacts.next(state)


## True when the call coming in is a team's about trouble that would cut it off. Answered, the first
## answer (wait it out) always saves the team, so the bot lets this one ring: the year needs teams
## that go missing, and their rescue.
static func _is_cut_off_call(state: GameState) -> bool:
	var plan: ExpeditionState = IncomingCalls.team(state)
	if plan == null or plan.trouble == null:
		return false
	return plan.trouble.setback == FieldEventDef.Setback.MISSED


## True when the held world's faction has a conversation to start and none ran on this lock.
static func _worth_hailing(state: GameState) -> bool:
	var faction: StringName = GateQueries.locked_faction(state)
	var world: StringName = state.gate.connected_world_id
	if faction.is_empty() or ConversationRules.pick(faction, &"wormhole", world, state).is_empty():
		return false
	var transcripts: Array[TranscriptRecord] = state.conversations.transcripts
	return transcripts.is_empty() or transcripts[-1].tick < state.gate.lock_started_tick
