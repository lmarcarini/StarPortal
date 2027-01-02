class_name ControlRoomRules
extends RefCounted
## What the analysts of the Control Room do for the portal (owner, 2027-01-01): without one the
## Ring cannot dial, and each skill point they have together makes a dialled wormhole steadier by
## STEADY_PER_SKILL %: it stays open that much longer, and what passes strains it that much less
## (strain ÷ (100% + steadiness)). They are on call, so their rest, breaks and walks do not count
## against them; the injured and those away with a team do. A wormhole keeps the steadiness it
## opened with (GateState.steadiness), so an analyst who goes through it cannot bring it down.
## A base with no Control Room (bare test states) dials freely. Pure.
## Bible: docs/content/m26-staff-and-money.md section 3

## The Control Room's def id.
const DEF_ID: StringName = &"room_control"
## Steadiness each skill point adds, in percent (Base lean counts one more, LeanRules).
const STEADY_PER_SKILL: int = 10
## Most steadiness, in percent: a wormhole lasts twice as long.
const MAX_STEADY: int = 100
## Refusal of a dial with nobody to run the Ring.
const NO_ANALYST: StringName = &"no_analyst"


## The standing Control Room of [param state], or null.
static func room(state: GameState) -> RoomState:
	for found: RoomState in RoomIndex.of_def(state.base, DEF_ID):
		if PowerRules.is_standing(found):
			return found
	return null


## The analysts who run the Ring: posted in the Control Room, on base and fit.
static func crew(state: GameState) -> Array[PersonState]:
	var found: Array[PersonState] = []
	var control: RoomState = room(state)
	if control == null:
		return found
	for person: PersonState in StaffRules.assigned(state, control):
		if is_fit(state, person):
			found.append(person)
	return found


## True when [param person] could run the Ring from the Control Room now: not injured, on base.
static func is_fit(state: GameState, person: PersonState) -> bool:
	if person.is_injured() or not person.is_on_base(state.clock.tick):
		return false
	return not StaffRules.is_on_team(state, person.id)


## True when the Ring of [param state] has someone to dial it.
static func can_dial(state: GameState) -> bool:
	return room(state) == null or not crew(state).is_empty()


## Steadiness [param person] gives in the Control Room, in percent.
static func share_of(person: PersonState) -> int:
	return STEADY_PER_SKILL * LeanRules.room_skill(person)


## Steadiness of [param people] together, in percent, at most MAX_STEADY.
static func steadiness_of(people: Array[PersonState]) -> int:
	var total: int = 0
	for person: PersonState in people:
		total += share_of(person)
	return mini(total, MAX_STEADY)


## Steadiness a wormhole dialled now would have, in percent.
static func steadiness(state: GameState) -> int:
	return steadiness_of(crew(state))


## How much less a passage strains a wormhole of [param steady] %, in percent rounded.
static func strain_cut(steady: int) -> int:
	return 100 - roundi(10000.0 / (100 + steady))
