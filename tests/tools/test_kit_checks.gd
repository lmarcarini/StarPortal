## Tests for ContentCheckKits and KitDef's own content errors (M13-01): the real kits and their
## projects pass; a kit whose band disagrees with ConditionRules, a missing or doubled project,
## a wrong tier or need, a reveal on another condition, and bad kit fields are reported.
## Bible: docs/content/act1-locations.md section 3 (kits)
extends GdUnitTestSuite

const KITS_DIR: String = "res://data/kits/"


func _kits() -> Array[KitDef]:
	var list: Array[KitDef] = []
	for file: String in DirAccess.get_files_at(KITS_DIR):
		if file.ends_with(".tres"):
			list.append(load(KITS_DIR + file) as KitDef)
	return list


func _research() -> Array[ResearchDef]:
	var list: Array[ResearchDef] = []
	list.assign(ResearchFixture.state(false).research_defs.values())
	return list


func _replaced(id: StringName, extra: ResearchDef) -> Array[ResearchDef]:
	var list: Array[ResearchDef] = []
	for def: ResearchDef in _research():
		if def.id != id:
			list.append(def)
	if extra != null:
		list.append(extra)
	return list


func _copy(id: StringName) -> ResearchDef:
	for def: ResearchDef in _research():
		if def.id == id:
			return def.duplicate(true)
	return null


func test_real_content_passes() -> void:
	var keys: Dictionary[String, bool] = {}
	assert_array(ContentCheckKits.check(_kits(), _research(), keys)).is_empty()
	var defs: Dictionary[StringName, DefBase] = {}
	for kit: KitDef in _kits():
		defs[kit.id] = kit
	for kit: KitDef in _kits():
		assert_array(kit.get_content_errors(defs)).is_empty()


func test_project_problems_are_reported() -> void:
	var keys: Dictionary[String, bool] = {}
	var missing: Array[String] = ContentCheckKits.check(
		_kits(), _replaced(&"develop_rebreathers", null), keys
	)
	assert_array(missing).is_not_empty()
	var tier: ResearchDef = _copy(&"develop_desert_gear")
	tier.tier = 2
	assert_array(ContentCheckKits.check(_kits(), _replaced(tier.id, tier), keys)).is_not_empty()
	var need: ResearchDef = _copy(&"develop_cooled_suits")
	need.needs = []
	assert_array(ContentCheckKits.check(_kits(), _replaced(need.id, need), keys)).is_not_empty()
	var reveal: ResearchDef = _copy(&"develop_dosimetry")
	(reveal.reveal_when[0] as RecordShowsCondition).conditions = [KitDef.Condition.HEAT]
	assert_array(ContentCheckKits.check(_kits(), _replaced(reveal.id, reveal), keys)).is_not_empty()


func test_kit_problems_are_reported() -> void:
	var keys: Dictionary[String, bool] = {}
	var kits: Array[KitDef] = _kits()
	var wrong: KitDef = kits[0].duplicate()
	wrong.band = KitDef.Band.BEYOND
	kits[0] = wrong
	assert_array(ContentCheckKits.check(kits, _research(), keys)).is_not_empty()
	var defs: Dictionary[StringName, DefBase] = {}
	var bad := KitDef.new()
	bad.id = &"kit_bad"
	bad.needs_kit = &"kit_bad"
	bad.tier = 4
	bad.band = KitDef.Band.NORMAL
	bad.covers = [KitDef.Condition.AIR, KitDef.Condition.AIR]
	assert_array(bad.get_content_errors(defs)).has_size(5)
