class_name WireCardData
extends RefCounted
## One card on the wire: what happened (kind, icon, a two-word title, the detail sentence for
## the hover card), how bad it is, when, whether it is an event or a condition (it goes with
## its cause), and its action keys. Every card may be dismissed. Built by WireRules; never
## saved.
## Bible: docs/content/interface-rethink.md sections 3 and 6

## Kind (an old alert kind, or request_offered, incoming_call, phone_call, team_returned).
var kind: StringName = &""
## HardwareIcons id.
var icon_id: StringName = &""
## Two-word title key: WIRE_<KIND>.
var title_key: StringName = &""
## The full sentence, for the hover card.
var detail: String = ""
## The place the card is about, for its line (a returned team's world); "" for none.
var place: String = ""
## AlertEntry severity.
var severity: StringName = AlertEntry.INFO
## Tick of the cause.
var tick: int = 0
## Every card may be dismissed (owner, 2026-12-05).
var dismissible: bool = true
## A condition card (its tick is "now"): its key leaves the tick out, so a dismissed one stays
## hidden while its cause holds.
var condition: bool = false
## The alert the card came from (for the shell's select step), or null.
var entry: AlertEntry = null
## Action keys, left to right.
var actions: Array[WireAction] = []
## What tells apart cards of one kind and tick (an alignment move's "faction/step"); "" for
## none.
var cause: String = ""
## The cards this one stands for (several finished rooms in one card); empty for a plain card.
var group: Array[WireCardData] = []


## A key naming this card's cause (dismissal).
func key() -> String:
	if entry != null:
		return entry.key()
	if condition:
		return "%s/%s" % [kind, cause]
	if not cause.is_empty():
		return "%s/%d/%s" % [kind, tick, cause]
	return "%s/%d" % [kind, tick]
