class_name BalanceConfig
extends DefBase
## Every tunable number of the game in one definition, always with the id &"balance".
## Fields are added by the cards that need them; defaults are the bible's starting values.
## Bible: technical-architecture.md#data-model, docs/content/m2-base.md,
## gate-and-address-spec.md#dialing-outcomes-and-energy, gate-and-address-spec.md#the-dial-console

## The id every BalanceConfig has.
const BALANCE_ID: StringName = &"balance"

@export_group("Gate energy")
## E_base: lock energy of an 8-seal dial at distance 0, in MWh.
@export var lock_energy_base_mwh: float = 300.0
## d_ref: distance at which the lock energy doubles, in light years.
@export var lock_reference_distance_ly: float = 10000.0
## M_seals for an 8-seal address.
@export var seal_multiplier_8: float = 1.0
## M_seals for a 9-seal address.
@export var seal_multiplier_9: float = 25.0
## M_seals for a 10-seal address.
@export var seal_multiplier_10: float = 400.0
## Power drawn while an 8-seal wormhole is open, in MW.
@export var open_drain_mw_8: float = 20.0
## Power drawn while a 9-seal wormhole is open, in MW. The 10-seal drain is set by the story.
@export var open_drain_mw_9: float = 200.0

@export_group("Starting power")
## Output of the starting diesel plant, in MW.
@export var starting_plant_output_mw: float = 30.0
## Capacitor storage a new game starts with, in MWh: none, the player installs the first bank.
@export var starting_capacity_mwh: float = 0.0

@export_group("Capacitor banks")
## Storage one installed capacitor bank adds, in MWh.
@export var capacitor_bank_capacity_mwh: float = 400.0
## Ticks installing one capacitor bank takes: one in-game hour (m25-lean-start.md section 5).
@export var capacitor_bank_install_ticks: int = 60
## Capacitor banks a new game may build (the starting bank cap); the Bank array research
## raises it (UnlockState.bank_cap).
@export var max_capacitor_banks: int = 1

@export_group("Base")
## Cells of every level a new game has (width × height), 3 m each: small, so the player soon
## wants to dig (m25-lean-start.md section 2). A save keeps the size it started with.
@export var base_grid_size: Vector2i = Vector2i(20, 13)
## Underground levels a new game starts with, all dug; the Ring is on Level 1
## (m25-lean-start.md section 1).
@export var starting_levels: int = 1
## Cost of digging each extra level, in $k, in order (Level 2, 3, 4); its size is the most
## extra levels M2.5 allows (m25-lean-start.md section 2).
@export var dig_level_costs_k: Array[int] = [600, 1000, 1400]
## Ticks of digging each extra level, in order: 3, 4 and 5 in-game days.
@export var dig_level_ticks: Array[int] = [4320, 5760, 7200]
## Cost of one lift segment, in $k: a lift extended into a newly dug level
## (m25-lean-start.md section 2; used by card M2.5-07).
@export var lift_segment_cost_k: int = 100
## Ticks one lift segment takes to build: one in-game hour.
@export var lift_segment_ticks: int = 60
## A blast door (M4c): cost in $k and build time in ticks.
@export var door_cost_k: int = 50
@export var door_build_ticks: int = 120
## Squads (M4c): cells walked per tick, and ticks to change level in a lift or stairs.
@export var squad_cells_per_tick: int = 2
@export var squad_level_ticks: int = 1
## Breaks (M16-06): chance a worker at work takes a break in each hour of the day (owner
## decision 2026-12-09: about one every two days over 16 working hours), and a break's stay in
## ticks, low and high.
@export var break_chance_per_hour: float = 0.03
@export var break_min_ticks: int = 10
@export var break_max_ticks: int = 30
## Combat (M4c): a soldier's health; the seeded roll on each side's damage; the share the
## side defending a room (there first) does not take; walking cells within which squads and
## intruders in corridors fight.
@export var soldier_health: int = 10
@export var combat_roll_min: float = 0.75
@export var combat_roll_max: float = 1.25
@export var defender_reduction: float = 0.25
@export var combat_reach_cells: int = 3
## A sentry gun's attack per tick (M4c-21).
@export var sentry_attack: float = 3.0
## Failure states (M4c): ticks intruders must hold the Control Room for an Overrun; days in a
## row in the red for Bankruptcy; and whether Bankruptcy ends the game (owner decision
## 2026-11-14: it only warns for now).
@export var overrun_ticks: int = 30
@export var bankruptcy_days: int = 30
@export var bankruptcy_ends_game: bool = false
## Room def ids a new game may build before any research (m25-lean-start.md section 1).
@export var starting_room_unlocks: Array[StringName] = [
	&"room_capacitor_bank",
	&"room_research_lab",
	&"room_workshop",
	&"room_corridor",
	&"room_quarters",
]

@export_group("Dial outcomes")
## Fraction of the lock energy spent on a No gate outcome.
@export var cost_fraction_no_gate: float = 0.10
## Fraction of the lock energy spent on a Blocked outcome.
@export var cost_fraction_blocked: float = 0.25
## Fraction of the lock energy spent on an Origin rejected outcome.
@export var cost_fraction_origin_rejected: float = 0.25
## Ticks the seals take to engage: two in-game minutes.
@export var dial_duration_ticks: int = 2
## Longest a wormhole stays open, in ticks.
@export var max_open_ticks: int = 60

@export_group("Instability")
## What one Drone flight adds to an open wormhole's instability (it collapses at 100): the least
## and the most of the roll. A Drone and then a team of four, sent at once, always get through.
@export var drone_strain: Vector2i = Vector2i(15, 35)
## What each member of a team adds: the least and the most of the roll.
@export var member_strain: Vector2i = Vector2i(8, 14)

@export_group("Money")
## Budget a new game starts with, in thousands of dollars (m25-lean-start.md section 1; $4M
## since the owner playtest of 2026-12-10; the first two requests pay $2M each).
@export var starting_budget_k: int = 4000
## The fixed government stipend paid at each daily settlement, in $k a day (owner decision
## 2026-12-09, location-record.md section 6): a minimal portal costs about $12.3k a day, so it
## leaves a small margin and growth is paid by reports.
@export var daily_stipend_k: int = 15
## Salary per 30 days in $k for skill 1 to 5 (index 0 is skill 1). Steeper than skill
## (owner decision 2026-12-16, docs/content/m26-staff-and-money.md section 1): about $0.4k,
## $0.9k, $1.5k, $2.4k and $3.5k a day, so a cheap hire is better value per dollar and a strong
## one better value per bed. The hiring fee is 30 days of it.
@export var salary_by_skill_k: Array[int] = [12, 27, 45, 72, 105]

@export_group("Recruitment")
## Candidates the rolling list holds (m27-daily-rhythm.md section 3).
@export var candidates_per_list: int = 8
## Candidates arriving on each arrival day before Recruitment drive (owner, 2026-12-28).
@export var candidates_per_arrival: int = 1
## Days between two arrival days: at the start, with Fast-track I and with Fast-track II.
@export var candidate_arrival_every_days: Array[int] = [3, 2, 1]
## Weights of a drawn candidate's skill 1 to 5, in percent, before any Headhunter network:
## mostly 1 or 2 (owner, 2026-12-28).
@export var candidate_skill_weights: Array[int] = [55, 35, 10, 0, 0]
## The same with Headhunter network I (mostly 2 to 4).
@export var candidate_skill_weights_tier_2: Array[int] = [10, 40, 35, 15, 0]
## The same with Headhunter network II (mostly 3 to 5).
@export var candidate_skill_weights_tier_3: Array[int] = [0, 10, 40, 35, 15]
## Days from hiring to arrival per role id, i.e. per pipeline (section 2: Academia 5,
## Military 3, Intelligence 7; M3: soldier 3, medic 5).
@export var hire_arrival_days: Dictionary[StringName, int] = {
	&"role_scientist": 5,
	&"role_engineer": 3,
	&"role_analyst": 7,
	&"role_soldier": 3,
	&"role_medic": 5,
}

## Factions (m4-core-systems.md sections 2 and 3): a met faction starts a contact at most once
## every this many days; an unanswered phone call expires after this many days; an incoming
## wormhole waits this many in-game minutes for Answer or Ignore.
@export var faction_contact_days: int = 4
@export var phone_expiry_days: int = 2
@export var incoming_answer_minutes: int = 30
## Minutes from the first report on living people to the liaison's call about it.
@export var people_call_minutes: int = 120
## The day (0 = the first) the unknown caller rings if no inhabitants have been reported by then
## (act1-locations.md section 5, The caller).
@export var caller_day: int = 25
## Artefacts Gate Room holding can keep (m4-core-systems.md section 5).
@export var holding_capacity: int = 2
## Research projects the player may queue (m4-core-systems.md section 7).
@export var research_queue_max: int = 5

@export_group("Drone")
## Percent chance a Drone flight loses the Drone, indexed by the highest real level it rolls
## against (ThreatRules.Level: None, Low, Moderate, High; location-record.md section 4, Step 3).
## Starting values to tune.
@export var drone_loss_percent: Array[int] = [0, 0, 3, 12]

@export_group("Reports")
## Full value ($k) of each kind of finding a report to the government pays, by ReportRules
## price key (location-record.md section 6). Placeholders to tune in the playtest.
@export var report_prices_k: Dictionary[StringName, int] = {
	&"threat": 40,
	&"threat_level": 200,
	&"climate": 30,
	&"atmosphere": 30,
	&"temperature": 30,
	&"gravity": 30,
	&"radiation": 30,
	&"terrain": 20,
	&"weather": 20,
	&"day_length": 20,
	&"star_system": 80,
	&"water": 100,
	&"plants": 120,
	&"animals": 180,
	&"landmark": 60,
	&"inhabitants": 500,
	&"no_inhabitants": 50,
	&"inscriptions": 120,
	&"historical": 250,
	&"retrievable_located": 150,
	&"retrievable_recovered": 400,
	&"address": 100,
	&"minerals": 200,
	&"minerals_workable": 100,
	&"biological_resources": 200,
	&"energy_potential": 350,
	&"rare_material": 800,
}
## Percent of its full value a finding pays at each state of knowledge, indexed by
## WorldReport.Confidence (Unknown, Estimated, Measured, Confirmed). Unused since M18: a finding
## pays in full once on file (ReportRules).
@export var report_state_percent: Array[int] = [0, 10, 50, 100]
## Percent of its value the first location with a kind of finding pays (first of its kind: x2).
@export var report_first_percent: int = 200
## Each further location with the same kind of finding pays this many percent less than the
## full value per location before it...
@export var report_repeat_step_percent: int = 20
## ...down to this percent of the full value.
@export var report_repeat_floor_percent: int = 40


func _init() -> void:
	id = BALANCE_ID
