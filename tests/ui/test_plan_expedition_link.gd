## Tests for the World Report's **Plan expedition** (docs/content/m3-beyond-the-ring.md
## section 7): greyed before the unlock, and once Expeditions unlock a click or (A) opens the
## Gate station's mission sheet on that world (interface-rethink.md section 4).
## Bible: docs/content/m3-beyond-the-ring.md section 7 (World Report; gamepad: Worlds);
## docs/content/m19-factions-and-log.md section 1 (the folder is on the Office desk)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const UiInput := preload("res://tests/ui/fixtures/ui_input.gd")
const SWITCHER_SCENE: String = "res://src/ui/views/view_switcher.tscn"

var _root: Control = null
var _switcher: ViewSwitcher = null
var _simulation: Simulation = null


func before_test() -> void:
	_simulation = Fixture.simulation(Fixture.state())
	EventBus.bind_simulation(_simulation)
	_root = Control.new()
	_root.size = Vector2(1280, 680)
	_switcher = (load(SWITCHER_SCENE) as PackedScene).instantiate() as ViewSwitcher
	_root.add_child(_switcher)
	scene_runner(_root)
	_switcher.setup(_simulation)
	await UiInput.settle(_root)


func after_test() -> void:
	EventBus.bind_simulation(null)
	if is_instance_valid(_root):
		_root.free()


## The location's folder on the Office desk (the Archive's Worlds tab went in M19-03).
func _report() -> LocationRecordPanel:
	var office: OfficeView = _switcher.get_view(ViewSwitcher.OFFICE) as OfficeView
	_switcher.show_view(ViewSwitcher.OFFICE)
	office.open_record(Fixture.WORLD_ID)
	return office.location_desk.get_record()


func _station() -> GateStationView:
	return _switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView


func test_click_opens_the_mission_sheet_with_the_world_chosen() -> void:
	var plan: Button = _report().get_plan_button()
	await UiInput.settle(_root)
	assert_bool(plan.disabled).is_false()
	await UiInput.click(plan)
	assert_str(String(_switcher.current_view_id())).is_equal("gate_room")
	assert_bool(_station().get_mission_sheet().visible).is_true()
	var draft: ExpeditionPlanDraft = _station().get_mission_sheet().get_draft()
	assert_str(String(draft.world_id)).is_equal(String(Fixture.WORLD_ID))


func test_gamepad_a_opens_the_gate() -> void:
	var plan: Button = _report().get_plan_button()
	await UiInput.settle(_root)
	await UiInput.pad(plan, JOY_BUTTON_A)
	assert_str(String(_switcher.current_view_id())).is_equal("gate_room")


func test_greyed_before_the_unlock() -> void:
	_simulation.state.flags.erase(ExpeditionUnlock.FLAG)
	_switcher.setup(_simulation)
	assert_bool(_report().get_plan_button().disabled).is_true()
