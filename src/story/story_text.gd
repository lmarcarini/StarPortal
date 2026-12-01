class_name StoryText
extends RefCounted
## Plain-language lines for story effects and conditions in the current locale: an effect's
## preview ("The Kindred one step warmer", "$500k", "An artefact: Kindred Loom"; a hidden
## effect is "?") and a condition's reason ("Requires The Kindred at Friendly or better").
## Names come from the loaded definitions; an unknown id shows as itself. Flag effects have no
## preview line ("").
## Bible: docs/content/m4-core-systems.md section 1; docs/content/location-record.md section 7

## Text key of each world status, in WorldStatusAtLeastCondition.WorldStatus order.
const STATUS_KEYS: Array[StringName] = [
	&"WORLD_STATUS_UNKNOWN",
	&"WORLD_STATUS_LOCKED",
	&"WORLD_STATUS_PROBED",
	&"WORLD_STATUS_SURVEYED",
	&"WORLD_STATUS_CONTACTED",
]


## The preview line of [param effect]; "" for flags and unknown effects.
static func preview(effect: EffectDef) -> String:
	if effect == null:
		return ""
	if effect.hidden:
		return _tr(&"STORY_HIDDEN")
	if effect is ChangeStandingEffect:
		var standing: ChangeStandingEffect = effect
		if standing.faction == FactionRules.COMMITTEE:
			return _tr(&"STORY_FX_CONFIDENCE").format({"amount": signed(standing.delta)})
		return move_line(standing.faction, standing.delta)
	if effect is ChangeMoneyEffect:
		var money: int = (effect as ChangeMoneyEffect).amount_k
		var shown: String = ("+" if money > 0 else "") + MoneyLabel.format_k(money)
		return _tr(&"STORY_FX_MONEY").format({"amount": shown})
	if effect is ModifierEffect:
		var modifier: ModifierEffect = effect
		return _tr(&"STORY_FX_MODIFIER").format(
			{"key": String(modifier.key), "amount": signed(modifier.amount)}
		)
	return _item_preview(effect)


## The reason line of [param condition] (what the player must reach).
static func reason(condition: ConditionDef) -> String:
	if condition == null:
		return ""
	var key: StringName = condition.reason_key()
	var refs: Array[StringName] = condition.get_references()
	var id: StringName = refs[0] if not refs.is_empty() else &""
	var amount: String = ""
	if condition is StandingAtLeastCondition or condition is StandingBelowCondition:
		var at_least: bool = condition is StandingAtLeastCondition
		if id != FactionRules.COMMITTEE:
			return _alignment_reason(condition, at_least)
		amount = str(condition.get(&"amount"))
	var status: String = ""
	if condition is WorldStatusAtLeastCondition:
		var status_index: int = (condition as WorldStatusAtLeastCondition).status
		status = _tr(STATUS_KEYS[clampi(status_index, 0, STATUS_KEYS.size() - 1)])
	return _tr(key).format({"name": name_of(id), "amount": amount, "status": status})


## The translated name of the definition [param id], or the id itself when unknown.
static func name_of(id: StringName) -> String:
	if id.is_empty():
		return ""
	var def: DefBase = Registry.get_def(id)
	for property: String in ["name_key", "title_key"]:
		if def != null and property in def:
			var key: StringName = def.get(property)
			if not key.is_empty():
				return _tr(key)
	return String(id)


## "The Kindred one step warmer" (or colder) for a move of [param steps] of [param faction];
## "The Kindred 2 steps warmer" for more than one.
static func move_line(faction: StringName, steps: int) -> String:
	var key: StringName = &"STORY_FX_ALIGNMENT_UP" if steps > 0 else &"STORY_FX_ALIGNMENT_DOWN"
	if absi(steps) != 1:
		key = &"STORY_FX_ALIGNMENT_UP_MANY" if steps > 0 else &"STORY_FX_ALIGNMENT_DOWN_MANY"
	return _line(key, faction, str(absi(steps)))


## "The Kindred are now Friendly.": [param faction] moved to [param step] (a Log line and a
## wire card).
static func alignment_line(faction: StringName, step: int) -> String:
	var step_name: String = _tr(FactionRules.attitude_key(step as FactionRules.Attitude))
	return _tr(&"LOG_LINE_ALIGNMENT").format({"name": name_of(faction), "step": step_name})


## [param amount] with its sign: "+10", "-2", "0".
static func signed(amount: int) -> String:
	return ("+" if amount > 0 else "") + str(amount)


static func _item_preview(effect: EffectDef) -> String:
	var keys: Dictionary[String, StringName] = {
		"AddDocumentEffect": &"STORY_FX_DOCUMENT",
		"DrainPowerEffect": &"STORY_FX_DRAIN",
		"AddAddressEffect": &"STORY_FX_ADDRESS",
		"OfferRequestEffect": &"STORY_FX_REQUEST",
		"GiveArtefactEffect": &"STORY_FX_GIVE_ARTEFACT",
		"TakeArtefactEffect": &"STORY_FX_TAKE_ARTEFACT",
		"StudyArtefactEffect": &"STORY_FX_STUDY_ARTEFACT",
		"UnlockResearchEffect": &"STORY_FX_UNLOCK_RESEARCH",
		"CompleteResearchEffect": &"STORY_FX_COMPLETE_RESEARCH",
		"DevelopKitEffect": &"STORY_FX_DEVELOP_KIT",
	}
	var script: Script = effect.get_script()
	var key: StringName = keys.get(String(script.get_global_name()), &"")
	if key.is_empty():
		return ""
	var refs: Array[StringName] = effect.get_references()
	var amount: String = str((effect as DrainPowerEffect).mwh) if effect is DrainPowerEffect else ""
	return _line(key, refs[0] if not refs.is_empty() else &"", amount)


static func _alignment_reason(condition: ConditionDef, at_least: bool) -> String:
	var step: int = condition.get(&"step")
	var key: StringName = &"COND_ALIGNMENT_AT_LEAST" if at_least else &"COND_ALIGNMENT_BELOW"
	var faction: StringName = condition.get(&"faction")
	var step_name: String = _tr(FactionRules.attitude_key(step as FactionRules.Attitude))
	return _tr(key).format({"name": name_of(faction), "step": step_name})


static func _line(key: StringName, id: StringName, amount: String) -> String:
	return _tr(key).format({"name": name_of(id), "amount": amount})


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
