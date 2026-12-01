class_name ContentCheckKits
extends RefCounted
## Content checks for the kits (docs/content/act1-locations.md section 3): every kit's covered
## conditions and band are the ones ConditionRules gives it, every kit ConditionRules names
## exists, each kit is developed by exactly one research project of the kit's tier, which needs
## the project of the kit it needs and shows once a record shows any condition the kit covers, and
## every kit name key is in [param keys]. Pure; one line per problem.
## Bible: docs/content/act1-locations.md section 3 (kits)


## The problems of [param kits] against [param research], checking name keys against
## [param keys] (skipped when empty).
static func check(
	kits: Array[KitDef], research: Array[ResearchDef], keys: Dictionary[String, bool]
) -> Array[String]:
	var errors: Array[String] = []
	var by_id: Dictionary[StringName, KitDef] = {}
	for kit: KitDef in kits:
		by_id[kit.id] = kit
		for condition: KitDef.Condition in kit.covers:
			if ConditionRules.kit_for(condition, kit.band) != kit.id:
				errors.append(
					"kit %s: ConditionRules gives condition %d another kit" % [kit.id, condition]
				)
		if not keys.is_empty() and not keys.has(String(kit.name_key)):
			errors.append("kit %s: text key '%s' is in no table" % [kit.id, kit.name_key])
	for pair: Array in ConditionRules.KITS:
		for kit_id: StringName in pair:
			if not kit_id.is_empty() and not by_id.has(kit_id):
				errors.append("ConditionRules names kit %s, which has no KitDef" % kit_id)
	var developers: Dictionary[StringName, Array] = developers_of(research)
	for kit: KitDef in kits:
		errors.append_array(_project_errors(kit, developers))
	return errors


## The research projects developing each kit, by kit id.
static func developers_of(research: Array[ResearchDef]) -> Dictionary[StringName, Array]:
	var found: Dictionary[StringName, Array] = {}
	for def: ResearchDef in research:
		for effect: EffectDef in def.effects:
			if effect is DevelopKitEffect:
				var kit: StringName = (effect as DevelopKitEffect).kit
				if not found.has(kit):
					found[kit] = []
				found[kit].append(def)
	return found


static func _project_errors(
	kit: KitDef, developers: Dictionary[StringName, Array]
) -> Array[String]:
	var projects: Array = developers.get(kit.id, [])
	if projects.size() != 1:
		return ["kit %s: developed by %d projects, not one" % [kit.id, projects.size()]]
	var project: ResearchDef = projects[0]
	var errors: Array[String] = []
	if project.tier != kit.tier:
		errors.append("kit %s: tier %d, its project tier %d" % [kit.id, kit.tier, project.tier])
	if not kit.needs_kit.is_empty():
		var needed: Array = developers.get(kit.needs_kit, [])
		var first: ResearchDef = null if needed.size() != 1 else needed[0]
		if first == null or not project.needs.has(first.id):
			errors.append("kit %s: its project does not need %s's" % [kit.id, kit.needs_kit])
	if not _shows_its_condition(kit, project):
		errors.append("kit %s: its project does not show on a record of its condition" % kit.id)
	return errors


static func _shows_its_condition(kit: KitDef, project: ResearchDef) -> bool:
	for condition: ConditionDef in project.reveal_when:
		var shows: RecordShowsCondition = condition as RecordShowsCondition
		if shows != null and shows.band == kit.band and shows.conditions == kit.covers:
			return true
	return false
