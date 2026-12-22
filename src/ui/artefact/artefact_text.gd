class_name ArtefactText
extends RefCounted
## Words about artefacts in the current locale: names and the hazard line.
## Bible: docs/content/m4-core-systems.md section 5


## "The Kindred Loom's hazard struck." for [param artefact_id].
static func hazard_line(artefact_id: StringName) -> String:
	return String(TranslationServer.translate(&"LOG_LINE_ARTEFACT_HAZARD")).format(
		{"name": StoryText.name_of(artefact_id)}
	)


## "Holding 1/2  At the gate: 1".
static func header(state: GameState) -> String:
	return (
		_tr(&"ARTEFACT_HEADER")
		. format(
			{
				"held": ArtefactRules.holding(state).size(),
				"capacity": ArtefactRules.capacity(state),
				"gate": ArtefactRules.at_gate(state).size(),
			}
		)
	)


## "Kindred Loom (Housed) in Artefact Vault. While on: research_speed_pct +10.
## Hazard 5 % a day outside Containment."
static func describe(state: GameState, record: ArtefactRecord) -> String:
	var def: ArtefactDef = state.artefact_defs.get(record.artefact)
	var parts: PackedStringArray = [
		(
			"%s (%s), %s"
			% [StoryText.name_of(record.artefact), _state_name(record), where(state, record)]
		)
	]
	if def != null:
		parts.append_array(PackedStringArray(effects(def)))
		if def.hazard_chance_pct > 0:
			parts.append(_tr(&"ARTEFACT_HAZARD").format({"chance": def.hazard_chance_pct}))
	var study: ResearchDef = study_project(state, record.artefact)
	if study != null and record.state == ArtefactRecord.ArtefactState.STUDIED:
		parts.append(_tr(&"ARTEFACT_STUDIED_BY").format({"project": _tr(study.name_key)}))
	return ". ".join(parts)


## "Housed · in Artefact Vault", or "Studied · ..." for the screen's head.
static func state_line(state: GameState, record: ArtefactRecord) -> String:
	return "%s · %s" % [_state_name(record), where(state, record)]


## The list's row: the name over where it is.
static func list_line(state: GameState, record: ArtefactRecord) -> String:
	return "%s\n%s" % [StoryText.name_of(record.artefact), where(state, record)]


## What [param def] does while housed, one plain line each.
static func effects(def: ArtefactDef) -> Array[String]:
	var found: Array[String] = []
	if def == null:
		return found
	for modifier: ModifierEffect in def.modifiers:
		var key: StringName = StringName("ARTEFACT_FX_" + String(modifier.key).to_upper())
		var words: String = _tr(key)
		if words == String(key):
			words = StoryText.preview(modifier)
		var amount: String = StoryText.signed(modifier.amount)
		found.append(
			_tr(&"ARTEFACT_WHILE_ON").format({"effects": words.format({"amount": amount})})
		)
	return found


## The hazard of [param def]: its daily chance, or that the study of [param record] ended it.
static func hazard_note(def: ArtefactDef, record: ArtefactRecord) -> String:
	if record.state == ArtefactRecord.ArtefactState.STUDIED:
		return _tr(&"ARTEFACT_HAZARD_OVER")
	return _tr(&"ARTEFACT_HAZARD").format({"chance": def.hazard_chance_pct})


## The line under STUDY: done, its progress, or its time and price with what still stands in
## the way.
static func study_line(state: GameState, record: ArtefactRecord, project: ResearchDef) -> String:
	if record.state == ArtefactRecord.ArtefactState.STUDIED:
		return _tr(&"ARTEFACT_STUDY_DONE")
	if not state.research.room_running(project.id).is_empty():
		var progress: String = LabText.running_line(state, project)
		return _tr(&"ARTEFACT_STUDY_RUNNING").format({"progress": progress})
	var price: String = (
		"%s · %s" % [LabText.hours_short(project.hours), LabText.money_short(project.cost_k)]
	)
	if ResearchRules.buildings(state, project.discipline).is_empty():
		return "%s. %s" % [price, _tr(&"ARTEFACT_STUDY_NEEDS_LAB")]
	var check: CommandResult = ResearchRules.can_start(state, project.id)
	return price if check.is_ok else "%s. %s" % [price, LabText.refusal(check, state)]


## A place's button: "Artefact Vault · 1/2", with "it is here" or why it cannot go there.
static func place_line(state: GameState, record: ArtefactRecord, place: int) -> String:
	var name: String = _tr(&"ROOM_GATE_NAME")
	if place != ArtefactRecord.IN_HOLDING:
		name = room_name(state, place)
	var filled: Vector2i = ArtefactMoves.filled(state, place)
	var line: String = "%s · %d/%d" % [name, filled.x, filled.y]
	if record.room_uid == place:
		return "%s · %s" % [line, _tr(&"ARTEFACT_HERE")]
	var check: CommandResult = ArtefactMoves.command(record, place).validate(state)
	return line if check.is_ok else "%s · %s" % [line, refusal(check.error_code)]


## A number that changes when anything the screen shows about [param record] does.
static func fingerprint(state: GameState, record: ArtefactRecord) -> int:
	var parts: Array = [record.uid]
	for item: ArtefactRecord in state.artefacts.items:
		parts.append([item.uid, item.room_uid, item.state])
	for specimen: SpecimenRecord in state.artefacts.specimens:
		parts.append(SpecimenText.line(state, specimen))
	for place: int in ArtefactMoves.places(state):
		parts.append(place_line(state, record, place))
	var project: ResearchDef = study_project(state, record.artefact)
	if project != null:
		parts.append(study_line(state, record, project))
	return hash(parts)


## The research project that studies [param artefact] (a StudyArtefactEffect), or null.
static func study_project(state: GameState, artefact: StringName) -> ResearchDef:
	for def: ResearchDef in state.research_defs.values():
		for effect: EffectDef in def.effects:
			if (
				effect is StudyArtefactEffect
				and (effect as StudyArtefactEffect).artefact == artefact
			):
				return def
	return null


## Where [param record] is: holding, at the gate or a room.
static func where(state: GameState, record: ArtefactRecord) -> String:
	if record.room_uid == ArtefactRecord.AT_GATE:
		return _tr(&"ARTEFACT_AT_GATE")
	if record.room_uid == ArtefactRecord.IN_HOLDING:
		return _tr(&"ARTEFACT_IN_HOLDING")
	return _tr(&"ARTEFACT_IN_ROOM").format({"room": room_name(state, record.room_uid)})


## "Artefact Vault", or "Artefact Vault 2" for the second of its kind.
static func room_name(state: GameState, room_uid: int) -> String:
	var room: RoomState = state.base.find_room(ModifierRules.room_id_of(room_uid))
	var def: RoomDef = null if room == null else state.room_defs.get(room.def_id)
	if def == null:
		return "?"
	var number: int = 0
	for other: RoomState in state.base.rooms:
		if other.def_id == room.def_id:
			number += 1
		if other == room:
			break
	return _tr(def.name_key) if number <= 1 else "%s %d" % [_tr(def.name_key), number]


## The words for a refusal code (unknown codes show as themselves).
static func refusal(code: StringName) -> String:
	var key: StringName = StringName("ARTEFACT_REFUSED_" + String(code).to_upper())
	var text: String = _tr(key)
	return String(code) if text == String(key) else text


static func _state_name(record: ArtefactRecord) -> String:
	var keys: Array[StringName] = [
		&"ARTEFACT_STATE_RECOVERED", &"ARTEFACT_STATE_HOUSED", &"ARTEFACT_STATE_STUDIED"
	]
	return _tr(keys[record.state])


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
