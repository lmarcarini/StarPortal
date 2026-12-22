class_name RequestBoardRules
extends RefCounted
## Where each request sits on the Office's request board and rail (owner, 2026-12-16; pure).
## ACCEPTED holds the active requests the player took on in a call and has not started, and
## the optional ones a call pinned there (RequestDef.optional); IN PROGRESS holds the ones they
## moved there, and every issued order from the start; CLOSED holds the fulfilled, failed and
## lapsed ones. Offers are answered in the call, so they are not on the board, and neither are
## declined offers.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## The board's columns, left to right.
const ACCEPTED: StringName = &"accepted"
const IN_PROGRESS: StringName = &"in_progress"
const CLOSED: StringName = &"closed"
const COLUMNS: Array[StringName] = [ACCEPTED, IN_PROGRESS, CLOSED]
## Closed requests pinned on the board; the rest are filed in the log.
const CLOSED_SHOWN: int = 2
## The opening request: the orders memo stands for it on the rail while the checklist is open.
const OPENING: StringName = &"request_opening"


## The column of [param record] in [param state], or &"" when it is not on the board.
static func column(state: GameState, record: RequestRecord) -> StringName:
	match record.state:
		RequestRecord.RequestState.ACTIVE:
			return IN_PROGRESS if is_order(state, record) or record.worked_on else ACCEPTED
		RequestRecord.RequestState.OFFERED, RequestRecord.RequestState.DECLINED:
			return &""
	return CLOSED


## True when [param record] is an issued order: it starts in progress and cannot be moved. An
## optional request is not one.
static func is_order(state: GameState, record: RequestRecord) -> bool:
	var def: RequestDef = state.request_defs.get(record.request)
	return def != null and def.issued and not def.optional


## The requests in [param column_id], newest first (by acceptance, or closing when closed).
static func cards(state: GameState, column_id: StringName) -> Array[RequestRecord]:
	var found: Array[RequestRecord] = []
	for record: RequestRecord in state.requests.items:
		if column(state, record) == column_id:
			found.append(record)
	found.sort_custom(func(a: RequestRecord, b: RequestRecord) -> bool: return _when(a) > _when(b))
	return found


## The cards pinned in [param column_id]: CLOSED keeps only the newest [constant CLOSED_SHOWN].
static func pinned(state: GameState, column_id: StringName) -> Array[RequestRecord]:
	var found: Array[RequestRecord] = cards(state, column_id)
	if column_id == CLOSED and found.size() > CLOSED_SHOWN:
		return found.slice(0, CLOSED_SHOWN)
	return found


## The in-progress requests hanging on the desk's rail, newest first; the opening request is
## left out while its orders memo hangs there instead.
static func rail(state: GameState) -> Array[RequestRecord]:
	var memo: bool = DeskRules.shows_orders(state)
	var hung: Array[RequestRecord] = []
	for record: RequestRecord in cards(state, IN_PROGRESS):
		if not (memo and record.request == OPENING):
			hung.append(record)
	return hung


## Closed requests not pinned (filed in the log).
static func filed(state: GameState) -> int:
	return maxi(0, cards(state, CLOSED).size() - CLOSED_SHOWN)


## The command that moves [param record] to [param column_id], or null when it cannot go
## there (an order, a closed request, or the column it is already in).
static func move(state: GameState, record: RequestRecord, column_id: StringName) -> Command:
	var from: StringName = column(state, record)
	if from == column_id or is_order(state, record):
		return null
	if from == ACCEPTED and column_id == IN_PROGRESS:
		return WorkOnRequestCommand.create(record.uid, true)
	if from == IN_PROGRESS and column_id == ACCEPTED:
		return WorkOnRequestCommand.create(record.uid, false)
	return null


## Ticks left to [param record]'s deadline, or −1 without one.
static func ticks_left(state: GameState, record: RequestRecord) -> int:
	if record.deadline_tick < 0:
		return -1
	return maxi(0, record.deadline_tick - state.clock.tick)


static func _when(record: RequestRecord) -> int:
	if record.closed_tick >= 0:
		return record.closed_tick * 100000 + record.uid
	return maxi(record.accepted_tick, record.offered_tick) * 100000 + record.uid
