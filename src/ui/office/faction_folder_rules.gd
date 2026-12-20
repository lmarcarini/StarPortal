class_name FactionFolderRules
extends RefCounted
## What the Factions folder shows (M19-04): the factions met, a faction's standing lines (what
## its step means right now, derived from the rules: raids, its worlds, contact, research), its
## known locations, its open requests and its dealings (the kept causes, newest first, each with
## the step it reached). Pure static; reads state only.
## Bible: docs/content/m19-factions-and-log.md section 3

## Text key of each trait's tag and of its one-line effect, by FactionDef.Trait.
const TRAIT_KEYS: Array[StringName] = [
	&"FACTION_TRAIT_ANTAGONIST",
	&"FACTION_TRAIT_TERRITORIAL",
	&"FACTION_TRAIT_RECEPTIVE",
	&"FACTION_TRAIT_STEADFAST",
]


## One line of "What their standing means": ticked (good for the base) or crossed.
class Line:
	extends RefCounted
	## Translated text.
	var text: String = ""
	## True for a tick, false for a cross.
	var ticked: bool = false

	static func of(line_text: String, is_ticked: bool) -> Line:
		var line := Line.new()
		line.text = line_text
		line.ticked = is_ticked
		return line


## One dealing: when, why, the move and the step it reached.
class Dealing:
	extends RefCounted
	## Tick of the move.
	var tick: int = 0
	## Translated reason.
	var reason: String = ""
	## Steps moved (+1, -1).
	var delta: int = 0
	## FactionRules.Attitude reached after the move.
	var step: int = 0


## The factions shown, in the order met; the Committee always first.
static func factions(state: GameState) -> Array[StringName]:
	var ids: Array[StringName] = []
	if state.faction_defs.has(FactionRules.COMMITTEE):
		ids.append(FactionRules.COMMITTEE)
	for faction_id: StringName in state.factions.met:
		if not ids.has(faction_id) and state.faction_defs.has(faction_id):
			ids.append(faction_id)
	return ids


## The lines that say what [param faction_id]'s current step means.
static func standing_lines(state: GameState, faction_id: StringName) -> Array[Line]:
	var def: FactionDef = state.faction_defs.get(faction_id)
	var lines: Array[Line] = []
	if def == null:
		return lines
	var step: int = FactionRules.attitude(state, faction_id)
	if not IncursionRules.defs_of(state, faction_id).is_empty():
		var raids: bool = IncursionRules.daily_chance(step) > 0.0
		lines.append(
			Line.of(_tr(&"FACTION_MEANS_RAIDS" if raids else &"FACTION_MEANS_NO_RAIDS"), not raids)
		)
	if def.has_trait(FactionDef.Trait.TERRITORIAL):
		var welcome: bool = step >= FactionRules.Attitude.FRIENDLY
		var key: StringName = &"FACTION_MEANS_WELCOME" if welcome else &"FACTION_MEANS_TRESPASS"
		lines.append(Line.of(_tr(key), welcome))
	if (
		def.has_trait(FactionDef.Trait.RECEPTIVE)
		and not state.factions.contact_gained.has(faction_id)
	):
		lines.append(Line.of(_tr(&"FACTION_MEANS_CONTACT"), true))
	lines.append_array(research_lines(state, faction_id, step))
	return lines


## One line per research project revealed by a standing on [param faction_id]: ticked once
## [param step] reaches it, else crossed with the step it needs.
static func research_lines(state: GameState, faction_id: StringName, step: int) -> Array[Line]:
	var lines: Array[Line] = []
	var ids: Array[StringName] = state.research_defs.keys()
	IdOrder.sort(ids)
	for project_id: StringName in ids:
		var needed: int = standing_needed(state.research_defs[project_id], faction_id)
		if needed < 0:
			continue
		var name: String = ResearchText.name_of(state, project_id)
		var text: String = _tr(&"FACTION_MEANS_RESEARCH").format({"name": name})
		if step < needed:
			text = _tr(&"FACTION_MEANS_RESEARCH_AT").format(
				{"name": name, "step": _tr(FactionRules.attitude_key(needed))}
			)
		lines.append(Line.of(text, step >= needed))
	return lines


## The step of [param faction_id] that reveals [param def], or -1 when no standing does.
static func standing_needed(def: ResearchDef, faction_id: StringName) -> int:
	for condition: ConditionDef in def.reveal_when:
		var standing: StandingAtLeastCondition = condition as StandingAtLeastCondition
		if standing != null and standing.faction == faction_id:
			return standing.step
	return -1


## The known locations [param faction_id] holds (WorldRecord.controller), sorted by name.
static func locations(state: GameState, faction_id: StringName) -> Array[StringName]:
	var ids: Array[StringName] = []
	if state.galaxy == null:
		return ids
	for world: WorldRecord in state.galaxy.all_worlds():
		if world.controller != faction_id:
			continue
		if state.worlds.status_of(world.id) > WorldsState.WorldStatus.UNKNOWN:
			ids.append(world.id)
	ids.sort_custom(
		func(a: StringName, b: StringName) -> bool:
			return LocationName.of(a, state) < LocationName.of(b, state)
	)
	return ids


## The open requests of [param faction_id] (offered or active), oldest first.
static func open_requests(state: GameState, faction_id: StringName) -> Array[RequestRecord]:
	var found: Array[RequestRecord] = []
	for record: RequestRecord in state.requests.items:
		var def: RequestDef = state.request_defs.get(record.request)
		if record.is_open() and def != null and def.faction == faction_id:
			found.append(record)
	return found


## The kept causes of [param faction_id], newest first, each with the step it reached.
static func dealings(state: GameState, faction_id: StringName) -> Array[Dealing]:
	var causes: Array = state.factions.causes.get(faction_id, [])
	var found: Array[Dealing] = []
	var step: int = FactionRules.attitude(state, faction_id)
	for index: int in range(causes.size() - 1, -1, -1):
		var cause: Dictionary = causes[index]
		var dealing := Dealing.new()
		dealing.tick = SaveFields.read_int(cause["tick"])
		dealing.reason = _tr(StringName(str(cause["key"])))
		dealing.delta = SaveFields.read_int(cause["delta"])
		dealing.step = step
		step = clampi(step - dealing.delta, 0, FactionDef.STEP_COUNT - 1)
		found.append(dealing)
	return found


## The text key of the kind line: EARTH AUTHORITY or ALIEN PEOPLE.
static func kind_key(def: FactionDef) -> StringName:
	return &"FACTION_KIND_EARTH" if def.kind == &"earth" else &"FACTION_KIND_ALIEN"


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
