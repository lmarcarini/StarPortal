extends Node
## Captures the team report at 1920×1080 with trips of the blind playtest of 2026-12-31: a job done
## with two people hurt (its short screen, its details, and in Portuguese), a job not done, and a
## team turned back. Writes PNGs into CAPTURE_OUT (default build/team_report/). Not part of the
## game. Run under a display (xvfb-run) with --rendering-driver opengl3.
## Reference: docs/content/interface-rethink.md section 4 (Teams come home)

const STILLWATER: StringName = &"world_stillwater"
const LANTERN: StringName = &"world_lantern"
const ARCHAEOLOGICAL := ExpeditionState.Purpose.ARCHAEOLOGICAL

var _out: String = ""
var _state: GameState = null
var _screen: TeamReportScreen = null


func _ready() -> void:
	_out = OS.get_environment("CAPTURE_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://build/team_report/")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = ClassicStart.new_game(11, defs.balance)
	GameSetup.build_new(_state, defs)
	SimClock.start(Simulation.new(_state))
	var holder := Control.new()
	holder.size = Vector2(1920, 1080)
	holder.theme = UiThemeBuilder.build(1.0)
	add_child(holder)
	_screen = TeamReportScreen.new()
	holder.add_child(_screen)
	_screen.setup(SimClock.simulation)
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		await _shoot(_hurt(), "hurt_" + locale)
		_screen.get_action(&"list").pressed.emit()
		await _save("details_" + locale)
		await _shoot(_failed(), "failed_" + locale)
		await _shoot(_turned_back(), "turned_back_" + locale)
	get_tree().quit()


func _shoot(debrief: DebriefRules.Debrief, shot: String) -> void:
	_screen.open(debrief)
	await _save(shot)


func _save(shot: String) -> void:
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot + ".png"))
	print("saved ", shot)


func _hurt() -> DebriefRules.Debrief:
	var debrief: DebriefRules.Debrief = _trip(STILLWATER, DebriefRules.Outcome.SUCCESS)
	debrief.page.days = [_day("buried_chamber", "serious", 0), _day("stalkers", "serious", 1)]
	debrief.page.injuries = {
		String(debrief.people[0].id): "serious", String(debrief.people[1].id): "serious"
	}
	debrief.page.brought = [
		TripFinds.find(TripFinds.PAPER, &"doc_mark_stillwater"),
		TripFinds.find(TripFinds.ADDRESS, &"35-19-22-24-3-29-5-2"),
		TripFinds.find(TripFinds.LEAD, &"iron_object"),
		{"kind": TripFinds.SPECIMENS, "id": "animals", "n": 1},
	]
	return debrief


func _failed() -> DebriefRules.Debrief:
	var debrief: DebriefRules.Debrief = _trip(STILLWATER, DebriefRules.Outcome.FAILED)
	debrief.page.days = [_day("dust_front", "finding", 0), _day("sealed_door", "wasted", 1)]
	debrief.page.days[0]["chance"] = 65
	debrief.page.days[1]["chance"] = 35
	return debrief


func _turned_back() -> DebriefRules.Debrief:
	var debrief: DebriefRules.Debrief = _trip(LANTERN, DebriefRules.Outcome.EARLY)
	debrief.page.days = [
		{
			"event_id": "",
			"roller": "",
			"outcome": TripPages.TURNED_BACK,
			"conditions": [KitDef.Condition.TERRAIN]
		}
	]
	return debrief


func _trip(world: StringName, outcome: DebriefRules.Outcome) -> DebriefRules.Debrief:
	var debrief := DebriefRules.Debrief.new()
	debrief.world_id = world
	debrief.outcome = outcome
	debrief.purpose = ARCHAEOLOGICAL
	debrief.days = 2
	debrief.page = TripPage.new()
	debrief.page.number = 22
	debrief.page.purpose = ARCHAEOLOGICAL
	debrief.page.world_id = world
	debrief.page.ended_tick = 2 * TimeMath.TICKS_PER_DAY
	for person: PersonState in _state.staff.people.slice(0, 2):
		debrief.people.append(person)
		debrief.page.people.append(
			{"id": String(person.id), "name": person.name, "role": String(person.role)}
		)
	debrief.leader = debrief.people[0].name
	debrief.leader_id = debrief.people[0].id
	return debrief


## A field day whose check the person at [param index] of the roster rolled untrained, at 5%.
func _day(event: String, outcome: String, index: int) -> Dictionary:
	return {
		"event_id": event,
		"outcome": outcome,
		"roller": _state.staff.people[index].name,
		"untrained": true,
		"chance": 5,
	}
