extends RefCounted
## Reads a team leader's call about a find (FindCall) to its end, as the player does before
## anything else, for flow tests that send teams and run the clock by hand. Other
## conversations are left alone.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## Most lines read before giving up.
const MAX_LINES: int = 20


## Plays the open call of [param simulation] to its end when it is a leader's.
static func hear(simulation: Simulation) -> void:
	for line: int in MAX_LINES:
		var active: ActiveConversation = simulation.state.conversations.active
		if active == null or not FindCall.is_call(active.conversation):
			return
		simulation.submit(AdvanceConversationCommand.new())
