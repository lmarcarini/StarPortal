class_name SaveMigrator
extends RefCounted
## Brings saved data forward to the current save format, one version at a time. Each step is a
## function Dictionary -> Dictionary that turns data at version N into data at version N + 1. Steps
## are pure: no side effects, no autoloads. M2, M2.5 (v12, docs/content/m25-lean-start.md section
## 7), M2.6 (v13, docs/content/m26-staff-and-money.md section 8) and M2.7 (v14,
## docs/content/m27-daily-rhythm.md section 7) and M3 (v15, docs/content/m3-beyond-the-ring.md
## section 9) are clean breaks: saves older than [constant OLDEST_VERSION] are not migrated but
## rejected with &"old_format_version" (owner ruling on card #133). v26 (M4.9-16, address pins and
## the alien panel's draft) is a clean break too: save compatibility does not matter before alpha
## (owner, 2026-11-16). v27 (M7-01, research benches per building) and v28 (M7-03, specimens), v29
## (M8-01, appearance records), v30 (M8-05, build and height), v31 (M9-02, free teams with a
## leader and a purpose) and v32 (M9-04, far logs copied by teams instead of consoles read) are
## clean breaks too. v33 (M10-01, a list of teams) migrates from v32 (SaveStepV33), and v34
## (M11-02, the player's names for worlds) from v33 (SaveStepV34), v35 (M12-05, saved faction
## alignment steps) from v34 (SaveStepV35), v36 (M13-01, developed kits and team loadouts)
## from v35 (SaveStepV36), v37 (M11-04, the Drone) from v36 (SaveStepV37), v38 (M11-07,
## what the reports were paid for) from v37 (SaveStepV38), v39 (M12-02, the Survey purpose
## and the blind rule and O11 retired) from v38 (SaveStepV39), v40 (M12-04, the trip pages)
## from v39 (SaveStepV40), v41 (no more lent soldiers) from v40 (SaveStepV41), v42 (no more
## world dossiers) from v41 (SaveStepV42), and v43 (the wormhole's strain) from v42
## (SaveStepV43). Steps for later versions go in built_in_steps().
## Bible: technical-architecture.md#save-system

## The save format version the game writes and loads.
const TARGET_VERSION: int = 43
## The oldest save format the game still loads; older saves fail with &"old_format_version".
const OLDEST_VERSION: int = 32


## Returns the built-in steps, keyed by the version they migrate from. (A function, not a
## constant: a Callable is not a constant expression.)
static func built_in_steps() -> Dictionary[int, Callable]:
	var built_in: Dictionary[int, Callable] = {}
	built_in[32] = SaveStepV33.migrate
	built_in[33] = SaveStepV34.migrate
	built_in[34] = SaveStepV35.migrate
	built_in[35] = SaveStepV36.migrate
	built_in[36] = SaveStepV37.migrate
	built_in[37] = SaveStepV38.migrate
	built_in[38] = SaveStepV39.migrate
	built_in[39] = SaveStepV40.migrate
	built_in[40] = SaveStepV41.migrate
	built_in[41] = SaveStepV42.migrate
	built_in[42] = SaveStepV43.migrate
	return built_in


## Returns [param data] migrated to [constant TARGET_VERSION] with the built-in steps.
## Fails with &"bad_format_version", &"old_format_version" (below
## [constant OLDEST_VERSION]), &"newer_format_version", &"missing_migration_step" or
## &"migration_failed". The input dictionary is never modified.
static func migrate(data: Dictionary) -> Result:
	var version_result := read_version(data)
	if not version_result.is_ok:
		return version_result
	var version: int = version_result.value
	if version < OLDEST_VERSION:
		return Result.fail(
			&"old_format_version",
			"save is v%d, this game reads v%d and later" % [version, OLDEST_VERSION]
		)
	return migrate_with_steps(data, built_in_steps(), TARGET_VERSION)


## Returns [param data] migrated to [param target] by running [param steps] in version
## order. [param steps] maps a from-version to a Callable(Dictionary) -> Dictionary.
## After each step "format_version" is set to the step's to-version.
static func migrate_with_steps(
	data: Dictionary, steps: Dictionary[int, Callable], target: int
) -> Result:
	var version_result := read_version(data)
	if not version_result.is_ok:
		return version_result
	var version: int = version_result.value
	if version > target:
		return Result.fail(
			&"newer_format_version", "save is v%d, this game reads up to v%d" % [version, target]
		)
	var current: Dictionary = data.duplicate(true)
	while version < target:
		if not steps.has(version):
			return Result.fail(&"missing_migration_step", "no step from v%d" % version)
		var migrated: Variant = steps[version].call(current)
		if not migrated is Dictionary:
			return Result.fail(&"migration_failed", "step from v%d returned no data" % version)
		current = migrated
		version += 1
		current["format_version"] = version
	return Result.ok(current)


## Returns the whole-number "format_version" of [param data] as an int, or fails with
## &"bad_format_version" when it is missing, not a number, fractional, negative or above
## [constant JsonLimits.MAX_EXACT_INT] (2^53, so the float-to-int conversion never
## overflows).
static func read_version(data: Dictionary) -> Result:
	var raw: Variant = data.get("format_version")
	if not (raw is int or raw is float):
		return Result.fail(&"bad_format_version", "format_version is missing or not a number")
	var as_float: float = raw
	var limit: float = float(JsonLimits.MAX_EXACT_INT)
	if not (as_float == floorf(as_float) and as_float >= 0.0 and as_float <= limit):
		return Result.fail(&"bad_format_version", "format_version %s is invalid" % str(raw))
	var version: int = raw
	return Result.ok(version)
