class_name TripPages
extends RefCounted
## Writes the Expedition history's pages (M12-04, docs/content/location-record.md section 5):
## a page opens when a team goes through (SendTeamCommand), each field day adds its event, check
## and outcome (ExpeditionFieldDay), and the page closes when the team is home (ExpeditionSystem:
## with what each member added and the injuries), rescued (with those who did not survive) or
## lost. A page's photo_pose is its place among the world's trips (the ground photos' camera
## angles, DroneGroundPose). Pages are kept in ExpeditionsState.trips, oldest first. Call only
## from Command.apply() or SimSystem.tick().
## Bible: docs/content/location-record.md section 5 (Expedition history)

## Outcome of a field day with no event.
const QUIET: String = "quiet"
## Outcome of the day of a team that found an Extreme condition and came straight home (M13-02).
const TURNED_BACK: String = "turned_back"


## Opens the page of [param plan] (just departed) in [param state].
static func open(state: GameState, plan: ExpeditionState) -> TripPage:
	var page := TripPage.new()
	page.number = plan.number
	page.world_id = plan.world_id
	page.purpose = plan.purpose
	page.departed_tick = plan.departed_tick
	page.photo_pose = of_world(state, plan.world_id).size()
	for person_id: StringName in plan.member_ids():
		var person: PersonState = state.staff.find_person(person_id)
		if person != null:
			page.people.append(
				{"id": String(person.id), "name": person.name, "role": String(person.role)}
			)
	state.expeditions.trips.append(page)
	return page


## The open page of team [param number] in [param state]; null when none.
static func open_page(state: GameState, number: int) -> TripPage:
	for index: int in range(state.expeditions.trips.size() - 1, -1, -1):
		var page: TripPage = state.expeditions.trips[index]
		if page.number == number and page.is_open():
			return page
	return null


## The page of team [param number] in [param state], open or closed; null when none.
static func numbered(state: GameState, number: int) -> TripPage:
	for page: TripPage in state.expeditions.trips:
		if page.number == number:
			return page
	return null


## Adds a field day to [param plan]'s page: [param event_id] (&"" for a quiet day), the
## [param outcome] ("finding", a setback name, or QUIET) and who rolled. A day whose roller was not
## trained for the check is marked "untrained".
static func add_day(
	state: GameState, plan: ExpeditionState, event_id: StringName, outcome: String, roller: String
) -> void:
	var page: TripPage = open_page(state, plan.number)
	if page == null:
		return
	var day: Dictionary = {"event_id": String(event_id), "roller": roller, "outcome": outcome}
	var def: FieldEventDef = FieldEvents.find(event_id)
	var role: StringName = page.role_of(roller)
	if def != null and not role.is_empty() and role != def.role:
		day["untrained"] = true
	page.days.append(day)


## Notes [param value] as [param key] on the last field day of [param plan]'s page: the "chance" of
## its check in percent, or the "conditions" (KitDef.Condition) that turned the team back.
static func note_day(state: GameState, plan: ExpeditionState, key: String, value: Variant) -> void:
	var page: TripPage = open_page(state, plan.number)
	if page != null and not page.days.is_empty():
		page.days[-1][key] = value


## The outcome of the last day on [param plan]'s page; "" without one.
static func last_outcome(state: GameState, plan: ExpeditionState) -> String:
	var page: TripPage = numbered(state, plan.number)
	if page == null or page.days.is_empty():
		return ""
	return str(page.days[-1].get("outcome", ""))


## Closes [param plan]'s page (call before the plan clears) with [param outcome]
## (TripPage.OUTCOMES), [param added] (fact names by person id) and the team's injuries now;
## [param deceased] are marked as such.
static func close(
	state: GameState, plan: ExpeditionState, outcome: String, added: Dictionary = {}
) -> void:
	close_with(state, plan, outcome, added, [])


## As close(), with [param deceased] (person ids) who did not survive.
static func close_with(
	state: GameState,
	plan: ExpeditionState,
	outcome: String,
	added: Dictionary,
	deceased: Array[StringName]
) -> void:
	var page: TripPage = open_page(state, plan.number)
	if page == null:
		return
	page.outcome = outcome
	page.ended_tick = state.clock.tick
	for person_id: Variant in added:
		var names: Array = added[person_id]
		page.added[str(person_id)] = names.duplicate()
	for person_id: StringName in plan.member_ids():
		var person: PersonState = state.staff.find_person(person_id)
		if person_id in deceased:
			page.injuries[String(person_id)] = "deceased"
		elif person != null and person.is_injured():
			var is_dead: bool = person.injury == PersonState.Injury.DEAD
			var injury: String = PersonState.INJURY_NAMES[person.injury]
			page.injuries[String(person_id)] = "deceased" if is_dead else injury


## The pages about [param world_id], oldest first.
static func of_world(state: GameState, world_id: StringName) -> Array[TripPage]:
	var pages: Array[TripPage] = []
	for page: TripPage in state.expeditions.trips:
		if page.world_id == world_id:
			pages.append(page)
	return pages
