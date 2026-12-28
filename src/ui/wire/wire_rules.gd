class_name WireRules
extends RefCounted
## Derives the wire's cards and their action keys from the state and the alerts (pure: no
## side effects, nothing saved). Every old alert kind becomes a card; the wire adds offered
## requests, incoming wormholes and phone calls, a team's return and faction alignment moves.
## What the frame already shows for good has no card: a full base (beds), low charge and
## an open wormhole (owner, 2026-12-23). WireDigest picks what is a card and what is news.
## Each key carries the very command the old screens sent.
## Bible: docs/content/interface-rethink.md sections 3 and 6

## Icon of each card kind.
const ICONS: Dictionary[StringName, StringName] = {
	&"funds_red": &"funds",
	&"lab_idle": &"lab",
	&"new_research": &"lab",
	&"research_done": &"lab",
	&"staff_unassigned": &"people",
	&"candidate_waiting": &"candidate",
	&"request_due": &"clock",
	&"mission_order_failed": &"team",
	&"team_overdue": &"rescue",
	&"team_in_trouble": &"rescue",
	&"team_critical": &"rescue",
	&"team_hurt": &"team",
	&"team_waiting": &"team",
	&"incursion": &"threat",
	&"bankruptcy_countdown": &"funds",
	&"artefact_at_gate": &"crate",
	&"artefact_hazard": &"threat",
	&"site_finished": &"base",
	&"rescue": &"rescue",
	&"request_offered": &"report",
	&"incoming_call": &"gate",
	&"phone_call": &"phone",
	&"team_returned": &"team",
	&"alignment_changed": &"hail",
	&"world_reported": &"funds",
	&"opening_checklist": &"base",
	&"blackout": &"power",
	&"no_way_in": &"base",
	&"new_papers": &"office",
	&"drone_lost": &"drone",
}
## Kinds that wait for the player even with only navigation keys (optional action cards:
## interface-rethink.md section 6, owner 2026-12-16).
const WAITS: Array[StringName] = [&"candidate_waiting", &"request_offered", &"opening_checklist"]
## Kinds that are news whatever their keys: an idle lab has its own card
## (owner, 2026-12-23).
const NEWS: Array[StringName] = [&"research_done", &"new_research"]
## Next projects offered on a lab card.
const PROJECTS: int = 3


## The cards of [param state] from [param entries] (the alert list's), newest first.
static func cards(state: GameState, entries: Array[AlertEntry]) -> Array[WireCardData]:
	var found: Array[WireCardData] = []
	for entry: AlertEntry in entries:
		found.append(from_alert(state, entry))
	found.append_array(extra_cards(state))
	found.sort_custom(func(a: WireCardData, b: WireCardData) -> bool: return a.tick > b.tick)
	return found


## Whether [param card] is info only (owner, 2026-12-16): an event, not a condition, of info
## severity, whose keys only go somewhere or dismiss it, and not of a kind that waits; or a kind
## in [constant NEWS]. It goes on the news line, which leaves by itself after
## [constant Wire.INFO_SECONDS].
static func is_info_only(card: WireCardData) -> bool:
	if NEWS.has(card.kind):
		return true
	if card.condition or card.severity != AlertEntry.INFO or WAITS.has(card.kind):
		return false
	for action: WireAction in card.actions:
		if action.command != null:
			return false
		if not action.special.is_empty() and action.special != &"dismiss":
			return false
	return true


## The card of alert [param entry].
static func from_alert(state: GameState, entry: AlertEntry) -> WireCardData:
	var card: WireCardData = _card(entry.kind, entry.tick, entry.severity)
	card.entry = entry
	card.detail = AlertText.line(entry)
	card.actions = WireActions.for_alert(state, entry)
	return card


## Cards the old alerts did not have: offered requests, an incoming wormhole, waiting phone
## calls, a team's return and each alignment move (from the last day of the Log)
## and new research.
static func extra_cards(state: GameState) -> Array[WireCardData]:
	var found: Array[WireCardData] = []
	for record: RequestRecord in state.requests.items:
		if record.state == RequestRecord.RequestState.OFFERED:
			found.append(_request_card(state, record))
	if state.gate.has_incoming():
		var call: WireCardData = _condition(&"incoming_call", state, AlertEntry.WARN)
		call.cause = "%s/%d" % [state.gate.incoming_faction, state.gate.incoming_until_tick]
		call.actions = WireActions.incoming()
		found.append(call)
	var pending: int = ContactRules.next_pending(state, &"phone")
	if pending >= 0:
		var phone: WireCardData = _condition(&"phone_call", state, AlertEntry.INFO)
		var contact: PendingContact = state.factions.pending[pending]
		phone.cause = "%s/%d" % [contact.faction, contact.since_tick]
		phone.actions = WireActions.phone()
		found.append(phone)
	if PowerAlarm.is_blackout(state):
		found.append(blackout(state))
	if OpeningChecklist.is_open(state):
		found.append(checklist(state))
	var papers: WireCardData = new_papers(state)
	if papers != null:
		found.append(papers)
	if DroneRules.has_bay(state) and DroneRules.owned(state) == 0:
		found.append(drone_lost(state))
	found.append_array(_returns(state))
	found.append_array(alignment_moves(state))
	found.append_array(world_reports(state))
	var fresh: WireCardData = new_research(state)
	if fresh != null:
		found.append(fresh)
	return found


## The pinned BLACKOUT card while no plant runs (owner, 2026-12-16): an alarm with a hazard
## edge and no close key; its key opens the Base on Energy, where the plant is started. A
## condition card: it goes when a plant runs.
static func blackout(state: GameState) -> WireCardData:
	var card: WireCardData = _condition(&"blackout", state, AlertEntry.ALARM)
	card.dismissible = false
	card.detail = TranslationServer.translate(&"WIRE_BLACKOUT_DETAIL")
	card.actions = [WireAction.go(&"go_to", &"go_to", ViewSwitcher.BASE, BaseSubTabs.ENERGY)]
	return card


## The DRONE LOST card while the bay stands empty and nothing is being rebuilt: its key pays for
## the new Drone, as the key on the Gate station does. A condition card.
static func drone_lost(state: GameState) -> WireCardData:
	var card: WireCardData = _condition(&"drone_lost", state, AlertEntry.WARN)
	card.detail = TranslationServer.translate(&"GATE_ERR_BAY_EMPTY")
	var order: OrderDroneCommand = OrderDroneCommand.new()
	card.actions = [WireAction.submit(&"rebuild", &"drone", "STATION_ORDER_DRONE", order)]
	return card


## The opening checklist card (M14-02): "Ring running · 1 of 3", its hover text the three
## lines with a tick on each that holds; its key opens the Base. A condition card: it goes
## when the last line is done.
static func checklist(state: GameState) -> WireCardData:
	var card: WireCardData = _condition(&"opening_checklist", state, AlertEntry.INFO)
	card.detail = OpeningChecklist.text(state)
	card.actions = [WireAction.go(&"go_to", &"go_to", ViewSwitcher.BASE, BaseSubTabs.ENERGY)]
	return card


## The NEW RESEARCH card while visible projects wait unopened: its line names the discipline
## of the newest one and how many there are ("Xenotech · 1"); its key opens that discipline
## in the Lab (the Lab opens as soon as a project is visible). Dismissed, it comes back only
## when another project is revealed. Null when there are none.
static func new_research(state: GameState) -> WireCardData:
	var fresh: Array[StringName] = []
	for id: StringName in state.research.revealed:
		var def: ResearchDef = state.research_defs.get(id)
		if def != null and state.research.is_new(id) and ResearchRules.visible(state, def):
			fresh.append(id)
	if fresh.is_empty():
		return null
	var newest: ResearchDef = state.research_defs.get(fresh[-1])
	var card: WireCardData = _condition(&"new_research", state, AlertEntry.INFO)
	card.cause = String(state.research.revealed[-1])
	card.detail = "%s · %d" % [LabText.discipline_name(newest.discipline), fresh.size()]
	card.actions = [WireAction.go(&"go_to", &"go_to", ViewSwitcher.RESEARCH, newest.discipline)]
	return card


## The NEW PAPERS card while papers the game released by itself wait unread (owner, 2026-12-24:
## four 1958 papers came unannounced): those a Drone's first photo, a Blocked dial or a first dig
## delivers (DocumentDelivery). A paper a team, a call or research hands over is told there. Its
## line is the title, or how many there are; its key opens the Archive. Dismissed, it comes back
## only when another arrives. Null when there are none.
static func new_papers(state: GameState) -> WireCardData:
	var waiting: Array[DocumentDef] = []
	for def: DocumentDef in state.document_defs:
		if def.arrival < DocumentDef.Arrival.ON_FIRST_LOCK:
			continue
		if state.archive.has_document(def.id) and not state.archive.is_read(def.id):
			waiting.append(def)
	if waiting.is_empty():
		return null
	var card: WireCardData = _condition(&"new_papers", state, AlertEntry.INFO)
	card.cause = _newest_of(state, waiting)
	card.detail = DocumentText.title(waiting[0])
	if waiting.size() > 1:
		card.detail = TranslationServer.translate(&"WIRE_LINE_PAPERS").format({"n": waiting.size()})
	card.actions = [WireAction.go(&"read", &"office", ViewSwitcher.ARCHIVE)]
	return card


## The id of the last received of [param defs].
static func _newest_of(state: GameState, defs: Array[DocumentDef]) -> String:
	var last: int = -1
	for def: DocumentDef in defs:
		last = maxi(last, state.archive.received.find(def.id))
	return String(state.archive.received[last])


static func _request_card(state: GameState, record: RequestRecord) -> WireCardData:
	var card: WireCardData = _card(&"request_offered", record.offered_tick, AlertEntry.INFO)
	card.cause = str(record.uid)
	var def: RequestDef = state.request_defs.get(record.request)
	card.detail = (
		"" if def == null else LocationName.fill(TranslationServer.translate(def.title_key), state)
	)
	card.actions = WireActions.request(record.uid)
	return card


## One dismissible card per faction alignment move in the last day of the Log, its line "The
## Kindred are now Friendly."; its key opens the Factions panel. None before people are found
## anywhere: the Factions panel is hidden until then (noise audit, 2026-12-12).
static func alignment_moves(state: GameState) -> Array[WireCardData]:
	var found: Array[WireCardData] = []
	if not state.worlds.people_found():
		return found
	var since: int = state.clock.tick - AlertRules.EVENT_TICKS
	var entries: Array[LogEntry] = state.operations_log.entries
	for index: int in range(entries.size() - 1, -1, -1):
		var entry: LogEntry = entries[index]
		if entry.tick < since:
			break
		if entry.kind == &"faction" and str(entry.args.get("reason", "")) == "alignment":
			var card: WireCardData = _card(&"alignment_changed", entry.tick, AlertEntry.INFO)
			var faction: StringName = StringName(str(entry.args.get("faction_id", "")))
			var step: int = type_convert(entry.args.get("step", 0), TYPE_INT)
			card.detail = StoryText.alignment_line(faction, step)
			card.cause = "%s/%d" % [faction, step]
			card.actions = [WireAction.go(&"go_to", &"go_to", ViewSwitcher.OFFICE, &"factions")]
			found.append(card)
	return found


## One dismissible card per report on a world paid in the last day of the Log (M11-07), its line
## "SILL · $340k"; its key opens the Archive.
static func world_reports(state: GameState) -> Array[WireCardData]:
	var found: Array[WireCardData] = []
	var since: int = state.clock.tick - AlertRules.EVENT_TICKS
	var entries: Array[LogEntry] = state.operations_log.entries
	for index: int in range(entries.size() - 1, -1, -1):
		var entry: LogEntry = entries[index]
		if entry.tick < since:
			break
		if entry.kind != &"committee" or str(entry.args.get("reason", "")) != "world_report":
			continue
		var card: WireCardData = _card(&"world_reported", entry.tick, AlertEntry.INFO)
		var amount: int = type_convert(entry.args.get("amount_k", 0), TYPE_INT)
		var world: String = AddressBookText.name_of_world(entry.world_id, state)
		card.detail = "%s · %s" % [world, MoneyLabel.format_k(amount)]
		card.cause = "%s/%d" % [entry.world_id, entry.tick]
		card.actions = [WireAction.go(&"go_to", &"go_to", ViewSwitcher.ARCHIVE)]
		found.append(card)
	return found


static func _returns(state: GameState) -> Array[WireCardData]:
	var found: Array[WireCardData] = []
	var since: int = state.clock.tick - AlertRules.EVENT_TICKS
	var entries: Array[LogEntry] = state.operations_log.entries
	for index: int in range(entries.size() - 1, -1, -1):
		var entry: LogEntry = entries[index]
		if entry.tick < since:
			break
		if DebriefRules.is_return_entry(entry):
			var card: WireCardData = _card(&"team_returned", entry.tick, AlertEntry.INFO)
			var world: String = AddressBookText.name_of_world(entry.world_id, state)
			card.place = world
			card.detail = ExpeditionLogText.line(entry.args, world.to_upper())
			card.actions = [WireAction.step(&"report", &"report", &"report")]
			found.append(card)
	return found


## A condition card of [param kind] (now, gone with its cause).
static func _condition(kind: StringName, state: GameState, severity: StringName) -> WireCardData:
	var card: WireCardData = _card(kind, state.clock.tick, severity)
	card.condition = true
	return card


static func _card(kind: StringName, tick: int, severity: StringName) -> WireCardData:
	var card: WireCardData = WireCardData.new()
	card.kind = kind
	card.tick = tick
	card.severity = severity
	card.icon_id = ICONS.get(kind, &"log")
	card.title_key = StringName("WIRE_" + String(kind).to_upper())
	return card
