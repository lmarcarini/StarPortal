class_name RequestDef
extends DefBase
## Definition of a request a faction can offer: an objective (conditions that must all hold),
## an optional deadline, how long the offer stands, and the reward, penalty and on-decline
## effects, each with the alignment moves of its outcome (faction id -> +1 or −1 step; a
## request can move several factions, in either direction). Offered only by
## OfferRequestEffect. Read only at runtime.
## Bible: docs/content/m4-core-systems.md section 4; docs/content/location-record.md section 7

## Id of the FactionDef that offers it.
@export var faction: StringName = &""
## Translation key of the title.
@export var title_key: StringName = &""
## Translation key of the text.
@export var text_key: StringName = &""
## Conditions that must all hold to fulfil it; at least one.
@export var objective: Array[ConditionDef] = []
## In-game days from acceptance to the deadline; 0 = no deadline.
@export var deadline_days: int = 0
## True when reaching the deadline with the objective still holding fulfils the request
## (keep-the-Ring-closed requests); needs a deadline.
@export var deadline_succeeds: bool = false
## True for an order: it starts ACTIVE the moment it is offered, with nothing to accept or
## decline (the liaison's opening checklist).
@export var issued: bool = false
## True for an issued request the player may ignore (the field training): it waits in ACCEPTED on
## the request board, unmarked, instead of standing as an order in IN PROGRESS.
@export var optional: bool = false
## In-game days the offer stands before it lapses; at least 1.
@export var offer_days: int = 1
## Effects applied when accepted (e.g. StampFlag for a keep-the-Ring-closed request).
@export var on_accept: Array[EffectDef] = []
## Effects applied when fulfilled.
@export var reward: Array[EffectDef] = []
## Effects applied when failed.
@export var penalty: Array[EffectDef] = []
## Effects applied when declined or lapsed.
@export var on_decline: Array[EffectDef] = []
## Alignment moves when fulfilled: faction id -> +1 or −1 step.
@export var reward_moves: Dictionary[StringName, int] = {}
## Alignment moves when failed.
@export var penalty_moves: Dictionary[StringName, int] = {}
## Alignment moves when declined or lapsed.
@export var decline_moves: Dictionary[StringName, int] = {}


## The offering faction, then every faction its outcomes move.
func get_references() -> Array[StringName]:
	var found: Array[StringName] = [faction]
	for moves: Dictionary[StringName, int] in [reward_moves, penalty_moves, decline_moves]:
		for id: StringName in moves:
			if not found.has(id):
				found.append(id)
	return found


## Problems against the other loaded [param defs]: a faction that is not a FactionDef, no
## title or text key, an empty objective, a negative deadline, deadline_succeeds without a
## deadline, optional without issued, an offer that stands less than a day, or a move that is not
## one step of a faction with an alignment (not the Committee).
func get_content_errors(defs: Dictionary[StringName, DefBase]) -> Array[String]:
	var errors: Array[String] = []
	if defs.has(faction) and not defs[faction] is FactionDef:
		errors.append("faction '%s' is not a faction" % faction)
	if title_key.is_empty() or text_key.is_empty():
		errors.append("needs a title key and a text key")
	if objective.is_empty():
		errors.append("needs at least one objective condition")
	if deadline_days < 0:
		errors.append("deadline days %d is negative" % deadline_days)
	if deadline_succeeds and deadline_days <= 0:
		errors.append("deadline_succeeds needs a deadline")
	if optional and not issued:
		errors.append("optional needs issued: an offer is already optional")
	if offer_days < 1:
		errors.append("offer days must be at least 1")
	for moves: Dictionary[StringName, int] in [reward_moves, penalty_moves, decline_moves]:
		errors.append_array(_move_errors(moves, defs))
	return errors


static func _move_errors(
	moves: Dictionary[StringName, int], defs: Dictionary[StringName, DefBase]
) -> Array[String]:
	var errors: Array[String] = []
	for id: StringName in moves:
		if absi(moves[id]) != 1:
			errors.append("move of '%s' is %d, not one step (+1 or -1)" % [id, moves[id]])
		var def: DefBase = defs.get(id)
		if def != null and not def is FactionDef:
			errors.append("move of '%s' is not a faction with an alignment" % id)
	return errors
