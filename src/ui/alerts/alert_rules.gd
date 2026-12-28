class_name AlertRules
extends RefCounted
## Derives the top bar's alerts from the state with no side effects, so they are right after
## a load and nothing new is saved. Standing alerts last while their cause does; event-style
## ones (research_done, artefact_hazard) come from the last day of the Log.
## site_finished is added by the alert list from this session's events (no Log entry exists).
## Bible: docs/content/interface-pass.md section 3 (Alerts)

## How long an event-style alert stays, in ticks: one in-game day.
const EVENT_TICKS: int = TimeMath.TICKS_PER_DAY
## An active request is due when its deadline is this close, in ticks.
const DUE_TICKS: int = 2 * TimeMath.TICKS_PER_DAY


## Every alert of [param state], newest first.
static func current(state: GameState) -> Array[AlertEntry]:
	var found: Array[AlertEntry] = []
	found.append_array(_base_alerts(state))
	found.append_array(_staff_alerts(state))
	found.append_array(_request_alerts(state))
	found.append_array(_artefact_alerts(state))
	found.append_array(_health_alerts(state))
	found.append_array(_log_alerts(state))
	sort_newest_first(found)
	return found


## Sorts [param entries] newest first, worse first on a tie.
static func sort_newest_first(entries: Array[AlertEntry]) -> void:
	entries.sort_custom(_newer)


## The worst severity in [param entries], or &"" when there are none.
static func worst(entries: Array[AlertEntry]) -> StringName:
	var level: StringName = &""
	for entry: AlertEntry in entries:
		if AlertEntry.rank(entry.severity) > AlertEntry.rank(level):
			level = entry.severity
	return level


static func _base_alerts(state: GameState) -> Array[AlertEntry]:
	var found: Array[AlertEntry] = []
	var now: int = state.clock.tick
	if state.budget.funds_k < 0:
		var red := AlertEntry.create(&"funds_red", AlertEntry.ALARM, ViewSwitcher.COMMAND, now)
		red.args = {"funds": state.budget.funds_k}
		found.append(red)
	var idle: RoomState = _idle_bench(state)
	if idle != null:
		var bench := AlertEntry.create(&"lab_idle", AlertEntry.WARN, ViewSwitcher.RESEARCH, now)
		bench.args = {"room": String(idle.id)}
		found.append(bench)
	var shut_in: Array[RoomState] = RoomDoors.rooms_without_way_in(state.base)
	if not shut_in.is_empty():
		var lost := AlertEntry.create(&"no_way_in", AlertEntry.WARN, ViewSwitcher.BASE, now)
		lost.target = shut_in[0].id
		lost.args = {"count": shut_in.size()}
		found.append(lost)
	return found


## The first staffed research building with nothing to do and a project it could start now, or
## null: with nothing to start, idle is no news.
static func _idle_bench(state: GameState) -> RoomState:
	for room: RoomState in state.base.rooms:
		var def: RoomDef = state.room_defs.get(room.def_id)
		if def == null or def.research_discipline.is_empty():
			continue
		var bench: ResearchBench = state.research.bench_of(room.id)
		var busy: bool = bench != null and (bench.is_running() or not bench.queue.is_empty())
		if busy or ResearchSpeed.speed(state, room) <= 0:
			continue
		if _has_project(state, room, def.research_discipline):
			return room
	return null


static func _has_project(state: GameState, room: RoomState, discipline: StringName) -> bool:
	for def: ResearchDef in state.research_defs.values():
		if def.discipline != discipline:
			continue
		if ResearchRules.can_start(state, def.id, room.id).is_ok:
			return true
	return false


static func _staff_alerts(state: GameState) -> Array[AlertEntry]:
	var found: Array[AlertEntry] = []
	var now: int = state.clock.tick
	var idle: int = 0
	for person: PersonState in state.staff.people:
		if person.room_id == &"" and person.arrives_tick <= now:
			if not StaffRules.is_on_team(state, person.id):
				idle += 1
	if idle > 0:
		var entry := AlertEntry.create(
			&"staff_unassigned", AlertEntry.WARN, ViewSwitcher.PERSONNEL, now
		)
		entry.args = {"count": idle}
		found.append(entry)
	if not state.recruitment.candidates.is_empty():
		var waiting := AlertEntry.create(
			&"candidate_waiting", AlertEntry.INFO, ViewSwitcher.PERSONNEL, now
		)
		waiting.args = {"count": state.recruitment.candidates.size()}
		found.append(waiting)
	return found


static func _request_alerts(state: GameState) -> Array[AlertEntry]:
	var found: Array[AlertEntry] = []
	var now: int = state.clock.tick
	for record: RequestRecord in state.requests.items:
		if record.state != RequestRecord.RequestState.ACTIVE or record.deadline_tick < 0:
			continue
		if record.deadline_tick - now > DUE_TICKS:
			continue
		var entry := AlertEntry.create(&"request_due", AlertEntry.WARN, ViewSwitcher.OFFICE, now)
		entry.sub_tab = &"requests"
		entry.target = StringName(str(record.uid))
		entry.args = {"request_id": String(record.request), "ticks": record.deadline_tick - now}
		found.append(entry)
	return found


static func _artefact_alerts(state: GameState) -> Array[AlertEntry]:
	var found: Array[AlertEntry] = []
	_failure_alerts(state, found)
	for record: ArtefactRecord in state.artefacts.items:
		if record.room_uid != ArtefactRecord.AT_GATE:
			continue
		var entry := AlertEntry.create(
			&"artefact_at_gate", AlertEntry.WARN, ViewSwitcher.GATE_ROOM, record.arrived_tick
		)
		entry.target = StringName(str(record.uid))
		entry.args = {"artefact_id": String(record.artefact)}
		found.append(entry)
	return found


## The incursion (M4c-11) and the Shutdown and Bankruptcy countdowns (M4c-14).
static func _failure_alerts(state: GameState, found: Array[AlertEntry]) -> void:
	var now: int = state.clock.tick
	var order: MissionOrder = state.expeditions.order
	if order.phase == MissionOrder.Phase.FAILED and order.reason != &"cancelled":
		var stopped := AlertEntry.create(
			&"mission_order_failed", AlertEntry.WARN, ViewSwitcher.GATE_ROOM, order.phase_tick
		)
		stopped.args = {
			"reason": TranslationServer.translate(SendRailRules.reason_key(order.reason))
		}
		found.append(stopped)
	for plan: ExpeditionState in state.expeditions.queue():
		if plan.overdue:
			var overdue := AlertEntry.create(
				&"team_overdue", AlertEntry.ALARM, ViewSwitcher.GATE_ROOM, now
			)
			overdue.args = {"number": plan.number}
			found.append(overdue)
		if TeamContactRules.is_waiting(state, plan):
			var waiting := AlertEntry.create(
				&"team_waiting", AlertEntry.WARN, ViewSwitcher.GATE_ROOM, now
			)
			waiting.args = {"number": plan.number}
			found.append(waiting)
	if state.incursion.is_active():
		var alarm := AlertEntry.create(&"incursion", AlertEntry.ALARM, ViewSwitcher.BASE, now)
		alarm.sub_tab = &"security"
		found.append(alarm)
	var bankrupt: int = FailureRules.bankruptcy_left(state)
	if bankrupt >= 0:
		var entry := AlertEntry.create(
			&"bankruptcy_countdown", AlertEntry.ALARM, ViewSwitcher.COMMAND, now
		)
		entry.args = {"days": bankrupt}
		found.append(entry)


## What the Health tracker (S24) shows of the teams away: someone critical (with the time they have
## left), cut off, or someone hurt.
static func _health_alerts(state: GameState) -> Array[AlertEntry]:
	var found: Array[AlertEntry] = []
	if not TeamHealth.tracks(state):
		return found
	for plan: ExpeditionState in state.expeditions.queue():
		var kind: StringName = &""
		var critical: Array[PersonState] = CriticalRules.critical(state, plan)
		if not critical.is_empty():
			kind = &"team_critical"
		elif TeamHealth.in_trouble(state, plan):
			kind = &"team_in_trouble"
		elif not TeamHealth.hurt(state, plan).is_empty():
			kind = &"team_hurt"
		if kind.is_empty():
			continue
		var level: StringName = AlertEntry.WARN if kind == &"team_hurt" else AlertEntry.ALARM
		var entry := AlertEntry.create(kind, level, ViewSwitcher.GATE_ROOM, state.clock.tick)
		entry.target = StringName(str(plan.number))
		entry.args = {"number": plan.number}
		if not critical.is_empty():
			var left: Array = critical.map(func(p: PersonState) -> int: return p.recovery_left)
			entry.args["ticks"] = left.min()
		found.append(entry)
	return found


## research_done and artefact_hazard from the last day of the Log.
static func _log_alerts(state: GameState) -> Array[AlertEntry]:
	var found: Array[AlertEntry] = []
	var since: int = state.clock.tick - EVENT_TICKS
	var entries: Array[LogEntry] = state.operations_log.entries
	for index: int in range(entries.size() - 1, -1, -1):
		var entry: LogEntry = entries[index]
		if entry.tick < since:
			break
		var alert: AlertEntry = _from_log(entry)
		if alert != null:
			alert.dismissible = true
			found.append(alert)
	return found


static func _from_log(entry: LogEntry) -> AlertEntry:
	var reason: String = str(entry.args.get("reason", ""))
	if entry.kind == &"research":
		var done := AlertEntry.create(
			&"research_done", AlertEntry.INFO, ViewSwitcher.RESEARCH, entry.tick
		)
		done.target = StringName(str(entry.args.get("project_id", "")))
		done.args = {"project_id": String(done.target)}
		return done
	if entry.kind == &"faction" and reason == "hazard":
		var hazard := AlertEntry.create(
			&"artefact_hazard", AlertEntry.ALARM, ViewSwitcher.GATE_ROOM, entry.tick
		)
		hazard.sub_tab = &"artefacts"
		hazard.args = {"artefact_id": str(entry.args.get("artefact_id", ""))}
		return hazard
	return null


static func _newer(a: AlertEntry, b: AlertEntry) -> bool:
	if a.tick != b.tick:
		return a.tick > b.tick
	return AlertEntry.rank(a.severity) > AlertEntry.rank(b.severity)
