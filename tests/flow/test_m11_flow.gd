## M11 The location record end to end on the real content, driving commands and ticks (no UI),
## from a base that is already open (ClassicStart: the Drone bay built and the classic crew):
## SILL is dialled, the Drone takes its first photo (the record goes from Preliminary to
## Imaged; its three facts pay nothing, M18), the player names the location, a team's terrain
## finding is on file, the REPORT pays at once and a second report has
## nothing new to pay; then a month of daily settlements pays the fixed $15k stipend while the
## running costs are charged, the report income shows in
## the last 30 days and then rolls off.
## Bible: docs/content/location-record.md sections 4 and 6
extends GdUnitTestSuite

const PowerFixture := preload("res://tests/power/power_fixture.gd")
const SILL: StringName = &"world_sill"
const NAME: String = "Salt Steps"
const MAX_TICKS: int = 2 * TimeMath.TICKS_PER_DAY

var _simulation: Simulation = null


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var balance: BalanceConfig = defs.balance.duplicate()
	balance.capacitor_bank_capacity_mwh = 100000.0
	var state: GameState = ClassicStart.new_game(11, balance)
	PowerFixture.add_bank(state, 100)
	var built: Result = GameSetup.build(state, defs)
	assert_bool(built.is_ok).override_failure_message(str(built.detail)).is_true()
	_simulation = built.value


func _state() -> GameState:
	return _simulation.state


func test_dial_drone_record_report_and_a_month_of_stipend() -> void:
	_dial(SILL)
	_fly_the_drone()
	_name_the_location()
	_a_team_maps_the_terrain()
	var paid_k: int = _report()
	_a_month_of_stipend(paid_k)


func _dial(world: StringName) -> void:
	var state: GameState = _state()
	var truth: GateAddress = state.galaxy.address_of(world, state.galaxy.home().origin_glyph)
	state.power.stored_mwh = PowerRules.capacity_of(state, PowerRules.totals(state))
	assert_bool(_submit(DialCommand.create(truth))).is_true()
	_until(func() -> bool: return state.gate.mode == GateState.RingMode.LOCKED)
	assert_str(String(state.gate.connected_world_id)).is_equal(String(world))
	assert_int(_record_status(world)).is_equal(WorldsState.RecordStatus.PRELIMINARY)


## The Drone's first flight takes the photo: the record is Imaged, with nothing to report yet
## (the Drone's three facts are free, M18).
func _fly_the_drone() -> void:
	var state: GameState = _state()
	assert_bool(_submit(LaunchDroneCommand.new())).is_true()
	_until(func() -> bool: return state.worlds.horizon_records.has(SILL))
	assert_bool(state.worlds.horizon_records.has(SILL)).is_true()
	assert_int(_record_status(SILL)).is_equal(WorldsState.RecordStatus.IMAGED)
	assert_int(ReportRules.total_k(ReportRules.due(state, SILL))).is_equal(0)
	assert_bool(_submit(CloseWormholeCommand.new())).is_true()
	_simulation.advance_tick()


func _name_the_location() -> void:
	assert_bool(_submit(RenameWorldCommand.create(SILL, NAME))).is_true()
	assert_str(_state().worlds.name_of(SILL)).is_equal(NAME)


## Stands in for a team's return: the terrain is on file, worth a report.
func _a_team_maps_the_terrain() -> void:
	var change := WorldProgress.FactChange.create(
		SILL, WorldReport.Fact.TERRAIN, WorldReport.Confidence.FAIR, &"team"
	)
	assert_bool(WorldProgress.raise_fact(_state(), change)).is_true()
	assert_int(ReportRules.total_k(ReportRules.due(_state(), SILL))).is_greater(0)


## Sends the report: paid at once, counted in today's report income; nothing left to pay.
func _report() -> int:
	var state: GameState = _state()
	var due_k: int = ReportRules.total_k(ReportRules.due(state, SILL))
	var funds: int = state.budget.funds_k
	var reports_before: int = FundingRules.reports_last_period_k(state.committee)
	assert_bool(_submit(ReportWorldCommand.create(SILL))).is_true()
	assert_int(state.budget.funds_k).is_equal(funds + due_k)
	assert_int(FundingRules.reports_last_period_k(state.committee)).is_equal(reports_before + due_k)
	var again: CommandResult = _simulation.submit(ReportWorldCommand.create(SILL))
	assert_str(String(again.error_code)).is_equal("nothing_to_report")
	return due_k


## Thirty settlements: each pays the stipend and charges the running costs; the report stays in the
## last 30 days until it rolls off.
func _a_month_of_stipend(paid_k: int) -> void:
	var state: GameState = _state()
	var room_defs: Array[RoomDef] = []
	room_defs.assign(state.room_defs.values())
	var economy := EconomySystem.new(state.balance, room_defs)
	var stipend_k: int = state.balance.daily_stipend_k
	assert_int(stipend_k).is_equal(15)
	assert_int(CommandLedger.lines(state)[0].per_period_k).is_equal(stipend_k * 30)
	assert_str(CommandText.line_name(state, CommandLedger.lines(state)[0])).is_equal("Stipend")
	var day: int = TimeMath.day_index(state.clock.tick) + 1
	for settlement: int in 29:
		_settle(day + settlement, economy, stipend_k)
	assert_int(FundingRules.reports_last_period_k(state.committee)).is_equal(paid_k)
	_settle(day + 29, economy, stipend_k)
	assert_int(FundingRules.reports_last_period_k(state.committee)).is_equal(0)


## Runs the settlement of [param day] and checks it paid [param stipend_k] less the day's charge.
func _settle(day: int, economy: EconomySystem, stipend_k: int) -> void:
	var state: GameState = _state()
	state.clock.tick = day * TimeMath.TICKS_PER_DAY
	var owed: int = economy.costs_k(state) + state.committee.cost_carry
	var charge: int = owed / FundingRules.PERIOD_DAYS
	var funds: int = state.budget.funds_k
	economy.on_day(state)
	assert_int(state.budget.funds_k).is_equal(funds + stipend_k - charge)


func _record_status(world: StringName) -> WorldsState.RecordStatus:
	return WorldsState.record_status_for(_state().worlds.status_of(world))


func _submit(command: Command) -> bool:
	var result: CommandResult = _simulation.submit(command)
	(
		assert_bool(result.is_ok)
		. override_failure_message("%s: %s" % [command.get_type(), result.error_code])
		. is_true()
	)
	return result.is_ok


## Runs ticks until [param done] holds; fails past MAX_TICKS.
func _until(done: Callable) -> void:
	for tick: int in MAX_TICKS:
		if done.call():
			return
		_simulation.advance_tick()
	assert_bool(done.call()).override_failure_message("waited too long").is_true()
