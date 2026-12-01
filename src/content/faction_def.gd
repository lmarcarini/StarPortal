class_name FactionDef
extends DefBase
## Definition of a faction: an Earth power or an alien people the player can deal with. Its
## alignment is one of five steps (Hostile, Unfriendly, Neutral, Friendly, Allied), saved
## directly; the Committee's is derived from Committee Confidence instead. Its traits shape how
## the step moves. Read only at runtime.
## Bible: docs/content/location-record.md section 7

## How a faction reacts (location-record.md section 7): Antagonist never rises above
## Unfriendly; Territorial dislikes teams on its worlds (an uninvited Survey or Salvage there
## costs a step); Receptive gains a step from the first Contact trip to its world; Steadfast
## ignores requests' outcomes (only story choices move it).
enum Trait { ANTAGONIST, TERRITORIAL, RECEPTIVE, STEADFAST }

## Valid kinds.
const KINDS: Array[StringName] = [&"earth", &"alien"]
## The steps, lowest first (FactionRules.Attitude order).
const STEP_COUNT: int = 5
## The step an Antagonist cannot rise above (Unfriendly).
const ANTAGONIST_CAP: int = 1

## &"earth" (starts met, phones) or &"alien" (unknown until first spoken to, dials in).
@export var kind: StringName = &"alien"
## Translation key of the name.
@export var name_key: StringName = &""
## Accent colour of the faction in the UI.
@export var accent: Color = Color.WHITE
## Alignment step at a new game (FactionRules.Attitude); ignored for the Committee.
@export_enum("Hostile", "Unfriendly", "Neutral", "Friendly", "Allied") var start_alignment: int = 2
## Traits, each at most once.
@export var traits: Array[Trait] = []
## True only for the Committee, whose standing is Committee Confidence.
@export var uses_confidence: bool = false
## Ids of the conversations this faction may start itself.
@export var contacts: Array[StringName] = []


## True when the faction has [param value].
func has_trait(value: Trait) -> bool:
	return traits.has(value)


## The highest step the faction can reach: Unfriendly for an Antagonist, else Allied.
func top_step() -> int:
	return ANTAGONIST_CAP if has_trait(Trait.ANTAGONIST) else STEP_COUNT - 1


## Problems of this faction alone: an unknown kind, no name key, a starting step out of range
## or above an Antagonist's cap, a trait listed twice or unknown, or any trait on the
## Committee (uses_confidence: its standing is Confidence). Conversation ids in
## [member contacts] are checked by the content validator.
func get_content_errors(_defs: Dictionary[StringName, DefBase]) -> Array[String]:
	var errors: Array[String] = []
	if not KINDS.has(kind):
		errors.append("has kind '%s', not earth or alien" % kind)
	if name_key.is_empty():
		errors.append("needs a name key")
	if start_alignment < 0 or start_alignment >= STEP_COUNT:
		errors.append("start alignment %d is outside 0..4" % start_alignment)
	elif start_alignment > top_step():
		errors.append("an Antagonist cannot start above Unfriendly")
	if uses_confidence and not traits.is_empty():
		errors.append("the Committee takes no traits")
	var seen: Array[int] = []
	for value: int in traits:
		if value < 0 or value >= Trait.size():
			errors.append("has unknown trait %d" % value)
		elif seen.has(value):
			errors.append("lists trait %d twice" % value)
		seen.append(value)
	return errors
