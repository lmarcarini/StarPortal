class_name ContentValidator
extends RefCounted
## Runs every content check against a loaded Registry and the real CSV tables, and returns the
## problems, one line each. The headless script tools/validate_content.gd prints them and turns
## them into an exit code. Tool code only; never referenced by the game.
## Bible: technical-architecture.md#testing-and-tooling

const RegistryScript := preload("res://src/content/registry.gd")
## Galaxy seeds checked by default: 1..20.
const DEFAULT_SEEDS: int = 20
## Tables holding the research names (base) and lines (research).
const RESEARCH_TABLE: String = "research.csv"
const BASE_TABLE: String = "base.csv"


## Returns the problems found in [param registry] (already loaded with load_all(), whose own
## errors are passed as [param load_errors]), checking the galaxies of seeds 1..[param seeds].
## Prints a progress line per stage when [param is_verbose].
static func run(
	registry: RegistryScript, load_errors: Array[String], seeds: int, is_verbose: bool
) -> Array[String]:
	var errors: Array[String] = []
	errors.append_array(load_errors)
	errors.append_array(_check_content(registry))
	_say(is_verbose, "content: %d problem(s) so far" % errors.size())
	if not errors.is_empty():
		_say(is_verbose, "galaxy checks skipped until the content is valid")
		return errors
	var started: int = Time.get_ticks_msec()
	errors.append_array(_check_seeds(registry, seeds))
	_say(is_verbose, "%d seed(s) checked in %d ms" % [seeds, Time.get_ticks_msec() - started])
	return errors


## Checks 2, 3, 4, the balance tunables, the rooms, the research, the kits, the story conditions and
## effects and the documents:
## everything that needs no generated galaxy.
static func _check_content(registry: RegistryScript) -> Array[String]:
	var errors: Array[String] = []
	var glyphs: Array[GlyphDef] = []
	for def: DefBase in registry.get_all_of(GlyphDef):
		glyphs.append(def as GlyphDef)
	errors.append_array(
		ContentCheckGlyphs.check(glyphs, ContentSource.read_keys(ContentSource.GLYPH_TABLE))
	)
	errors.append_array(ContentCheckBalance.check(registry.balance()))
	var rooms: Array[RoomDef] = []
	for def: DefBase in registry.get_all_of(RoomDef):
		rooms.append(def as RoomDef)
	errors.append_array(ContentCheckRooms.check(rooms))
	errors.append_array(_check_research(registry))
	errors.append_array(_check_kits(registry))
	errors.append_array(ContentCheckStory.check_registry(registry))
	errors.append_array(_check_factions(registry))
	errors.append_array(_check_conversations(registry))
	errors.append_array(_check_research_tree(registry))
	var field: AnchorFieldDef = ContentSource.home_field(registry)
	for def: DefBase in registry.get_all_of(AnchorFieldDef):
		var each: AnchorFieldDef = def as AnchorFieldDef
		errors.append_array(ContentCheckWorlds.check_field(each, each == field))
	if field == null:
		errors.append("expected exactly one anchor field for the home domain")
		return errors
	var worlds: Array[WorldDef] = ContentSource.authored_worlds(registry)
	errors.append_array(ContentCheckWorlds.check_worlds(worlds, field.positions_ly))
	errors.append_array(ContentCheckWorlds.check_unique_addresses(worlds, field.positions_ly))
	errors.append_array(_check_documents(registry, worlds, field.positions_ly))
	return errors


## The research projects and their categories (sub-tabs), with their text keys.
static func _check_research(registry: RegistryScript) -> Array[String]:
	var research: Array[ResearchDef] = []
	for def: DefBase in registry.get_all_of(ResearchDef):
		research.append(def as ResearchDef)
	var categories: Array[ResearchCategoryDef] = []
	for def: DefBase in registry.get_all_of(ResearchCategoryDef):
		categories.append(def as ResearchCategoryDef)
	var research_keys: Dictionary[String, bool] = ContentSource.read_keys(RESEARCH_TABLE)
	research_keys.merge(ContentSource.read_keys(BASE_TABLE))
	var errors: Array[String] = ContentCheckResearch.check(research, research_keys)
	errors.append_array(ContentCheckResearch.check_categories(research, categories, research_keys))
	return errors


## The kits against ConditionRules and their research projects.
static func _check_kits(registry: RegistryScript) -> Array[String]:
	var kits: Array[KitDef] = []
	for def: DefBase in registry.get_all_of(KitDef):
		kits.append(def as KitDef)
	var research: Array[ResearchDef] = []
	for def: DefBase in registry.get_all_of(ResearchDef):
		research.append(def as ResearchDef)
	return ContentCheckKits.check(kits, research, ContentSource.read_keys(RESEARCH_TABLE))


## The research tree checks (cycles, never-visible needs, orders per branch).
static func _check_research_tree(registry: RegistryScript) -> Array[String]:
	var research: Array[ResearchDef] = []
	for def: DefBase in registry.get_all_of(ResearchDef):
		research.append(def as ResearchDef)
	var revealed: Dictionary[StringName, bool] = ContentCheckResearchTree.revealed_ids(
		registry.get_all_of(DefBase)
	)
	var errors: Array[String] = ContentCheckResearchTree.check(research, revealed)
	var rooms: Array[RoomDef] = []
	for def: DefBase in registry.get_all_of(RoomDef):
		rooms.append(def as RoomDef)
	var ids: Dictionary[StringName, bool] = {}
	for def: DefBase in registry.get_all_of(DefBase):
		ids[def.id] = true
	errors.append_array(ContentCheckResearchReveal.check(research, rooms, ids))
	return errors


## The checks of conversations: nested conditions and effects, and text keys (speakers'
## names and titles included).
static func _check_conversations(registry: RegistryScript) -> Array[String]:
	var conversations: Array[ConversationDef] = []
	var known: Dictionary[StringName, DefBase] = {}
	for def: DefBase in registry.get_all_of(DefBase):
		known[def.id] = def
		if def is ConversationDef:
			conversations.append(def as ConversationDef)
	var table: Dictionary[String, PackedStringArray] = ContentCheckDocuments.read_table(
		ContentCheckConversations.TABLE
	)
	var errors: Array[String] = ContentCheckConversations.check(conversations, known, table)
	for def: DefBase in registry.get_all_of(SpeakerDef):
		errors.append_array(ContentCheckConversations.check_speaker(def as SpeakerDef, table))
	return errors


## The checks across factions (the Committee, contacts).
static func _check_factions(registry: RegistryScript) -> Array[String]:
	var factions: Array[FactionDef] = []
	var known: Dictionary[StringName, DefBase] = {}
	for def: DefBase in registry.get_all_of(DefBase):
		known[def.id] = def
		if def is FactionDef:
			factions.append(def as FactionDef)
	return ContentCheckFactions.check(factions, known)


## The document checks: answers, reach, keys in both locales, pairs, far-side readings, decoys.
static func _check_documents(
	registry: RegistryScript, worlds: Array[WorldDef], anchors_ly: Array[Vector3i]
) -> Array[String]:
	var documents: Array[DocumentDef] = []
	for def: DefBase in registry.get_all_of(DocumentDef):
		documents.append(def as DocumentDef)
	var table: Dictionary[String, PackedStringArray] = ContentCheckDocuments.read_table(
		ContentCheckDocuments.TABLE
	)
	var errors: Array[String] = []
	errors.append_array(ContentCheckDocuments.check_answers(documents, worlds, anchors_ly))
	errors.append_array(ContentCheckDocuments.check_reach(worlds, anchors_ly, registry.balance()))
	errors.append_array(ContentCheckDocuments.check_keys(documents, table))
	errors.append_array(ContentCheckDocuments.check_pairs(documents))
	errors.append_array(
		ContentCheckDocuments.check_far_side(
			documents, worlds, anchors_ly, ContentCheckDocuments.far_side_readings()
		)
	)
	errors.append_array(
		ContentCheckDocuments.check_decoys(
			ContentCheckDocuments.decoys(), worlds, anchors_ly, documents
		)
	)
	errors.append_array(ContentCheckMarks.check(documents, worlds, anchors_ly))
	errors.append_array(ContentCheckMarks.check_decoys(ContentCheckMarks.decoys()))
	errors.append_array(
		ContentCheckDocuments.check_decoys(
			ContentCheckMarks.decoys(), worlds, anchors_ly, documents
		)
	)
	return errors


## Check 5, and that no decoy is a real address, for seeds 1..[param seeds].
static func _check_seeds(registry: RegistryScript, seeds: int) -> Array[String]:
	var errors: Array[String] = []
	for seed_number: int in range(1, seeds + 1):
		var galaxy: GalaxyCatalogue = ContentSource.galaxy(registry, seed_number)
		var worlds: Array[WorldRecord] = galaxy.all_worlds()
		var found: Array[String] = ContentCheckGalaxy.check(
			worlds, galaxy.anchors_ly(), GeneratorParams.new(), registry.balance()
		)
		found.append_array(
			ContentCheckDocuments.check_galaxy_decoys(ContentCheckDocuments.decoys(), galaxy)
		)
		found.append_array(
			ContentCheckDocuments.check_galaxy_decoys(ContentCheckMarks.decoys(), galaxy)
		)
		for line: String in found:
			errors.append("seed %d: %s" % [seed_number, line])
	return errors


static func _say(is_verbose: bool, text: String) -> void:
	if is_verbose:
		print("validate: " + text)
