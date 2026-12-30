class_name CallLog
extends RefCounted
## The Log's lines about calls at the Ring (IncomingCalls): a caller the closed Shutter kept out,
## and a stranger who came through an open one. The base writes only what it could tell: where the
## call came from once origins are traced (S06), and that it was a team of ours with its signature
## known (S25). Pure.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)

## The entry's "reason".
const REASON: String = "call"


## The entries of [param event_name] with [param args] in [param state] at [param tick]:
## incoming_ended (shut out only), team_shut_out and stranger_called.
static func entries(
	event_name: StringName, args: Array, state: GameState, tick: int
) -> Array[LogEntry]:
	var what: String = ""
	var number: int = 0
	var world: StringName = StringName(str(args[-1]))
	match event_name:
		&"incoming_ended":
			var ours: bool = args[1] == TeamContactRules.TEAM_CALLER
			if args[0] == true or (ours and _has(state, ResearchPerks.TEAM_SIGNATURE)):
				return []
			what = "shut_out"
		TeamReturn.SHUT_OUT_EVENT:
			var team: ExpeditionState = state.expeditions.at_world(world)
			if team == null or not _has(state, ResearchPerks.TEAM_SIGNATURE):
				return []
			what = "team_shut_out"
			number = team.number
		StrangerRules.EVENT:
			what = str(args[0])
	var known: bool = _has(state, ResearchPerks.ORIGIN_TRACING)
	var details: Dictionary = {"reason": REASON, "what": what, "traced": known, "number": number}
	return [LogEntry.create(tick, &"faction", world if known else &"", details)]


## The line of an entry's [param args]; [param world] is the name of its world.
static func line(args: Dictionary, world: String) -> String:
	var key: String = "LOG_LINE_CALL_" + str(args.get("what", "")).to_upper()
	var text: String = TranslationServer.translate(key)
	text = text.format({"number": args.get("number", 0)})
	if args.get("traced", false) != true:
		return text
	var origin: String = TranslationServer.translate(&"LOG_LINE_CALL_ORIGIN")
	return text + " " + origin.format({"world": world})


static func _has(state: GameState, perk: StringName) -> bool:
	return ResearchPerks.has(state, perk)
