extends Node
## Captures the Drone's summary screen (the photo with the readings card) of a list of worlds,
## for the blind threat-reading experiment (docs/playtest/threat-reading.md), and writes the
## true threat levels beside them. Not part of the game.
## Env: GUESS_WORLDS comma separated world ids; GUESS_OUT the folder of the pictures;
## GUESS_TRUTH the file the truth is written to (keep it away from the pictures).

const SCENARIO: String = "res://data/scenarios/scenario_gate_station.json"
## Longest wait for one photo, in frames.
const MAX_FRAMES: int = 600

var _state: GameState = null
var _screen: DroneScreen = null


func _ready() -> void:
	TranslationServer.set_locale("en")
	SaveService.saves_dir = "user://guess_saves"
	var loaded: Result = SaveService.load_file(SCENARIO, GameDefs.from_registry(Registry))
	_state = loaded.value
	var built: Result = GameSetup.build(_state, GameDefs.from_registry(Registry))
	var root := Control.new()
	root.theme = UiThemeBuilder.build(1.0)
	add_child(root)
	_screen = DroneScreen.new()
	root.add_child(_screen)
	var simulation: Simulation = built.value
	_screen.setup(simulation)
	await _run()
	get_tree().quit()


func _run() -> void:
	var out: String = OS.get_environment("GUESS_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var truth: Dictionary = {}
	for name: String in OS.get_environment("GUESS_WORLDS").split(",", false):
		var id := StringName(name)
		var facts: WorldFacts = WorldFactRules.facts_for_id(_state.galaxy, id)
		if facts == null:
			push_error("no world %s" % name)
			continue
		truth[name] = _truth_of(facts)
		if out.is_empty():
			continue
		await _shoot(id, "%s/%s.png" % [out, name])
	var file := FileAccess.open(OS.get_environment("GUESS_TRUTH"), FileAccess.WRITE)
	file.store_string(JSON.stringify(truth, "\t"))


func _shoot(id: StringName, path: String) -> void:
	DronePhotoSaver.remove(id)
	var no_documents: Array[DocumentDef] = []
	DroneFlightEffects.photograph(_state, id, no_documents)
	_screen.play(id, DroneRules.Outcome.OK)
	_screen.cut_short()
	for _frame: int in MAX_FRAMES:
		await get_tree().process_frame
		if DronePhotoSaver.photo_of(id) != null:
			break
	for _frame: int in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	_screen.close()


func _truth_of(facts: WorldFacts) -> Dictionary:
	var found: Dictionary = {"BIOME": WorldDef.Biome.keys()[facts.biome]}
	for category: ThreatRules.Category in ThreatRules.visible_categories(false):
		var assessment: ThreatRules.Assessment = ThreatRules.assess(facts, category)
		found[ThreatRules.Category.keys()[category]] = {
			"level": assessment.level, "reasons": assessment.reasons
		}
	return found
