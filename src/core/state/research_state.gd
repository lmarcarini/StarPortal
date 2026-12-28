class_name ResearchState
extends RefCounted
## Saved state of research (docs/content/research-and-progression.md sections 2-3): one
## bench per research building (its project, progress and queue), the projects done, the
## projects revealed so far (each revealed once, with a "new research" event) and those the
## player has opened in the Lab (no NEW lamp), the kits developed (v36), and the projects paid
## for that no bench runs now, with their progress. Only research commands and ResearchSystem
## change it.
## Saved shape: {"done": [ids], "revealed": [ids], "opened": [ids], "kits": [kit ids],
## "benches": {room id: ResearchBench}} and the optional "paid": {project id: ticks done}.
## Bible: docs/content/research-and-progression.md sections 2-3,
## docs/content/act1-locations.md section 3 (kits), technical-architecture.md#data-model

## Saved keys, in to_dict() order.
const _KEYS: Array[String] = ["done", "revealed", "opened", "kits", "benches"]

## Projects cut from the game that a save may still name (the Drone's Relay, Dial records and Ring
## echo analysis, owner 2026-12-24; Glyph frequency, owner 2026-12-26): from_dict() drops them, so
## none is left running on a bench or blocking its queue.
const _CUT: Array[StringName] = [
	&"moth_mk3", &"dial_records", &"ring_echo_analysis", &"glyph_frequency"
]

## The two halves of the old Bank array (_split_bank_array).
const _FIRST_HALF: StringName = &"fast_charging"
const _SECOND_HALF: StringName = &"bank_array"

## Projects finished, in the order they finished; no duplicates.
var done: Array[StringName] = []
## Projects revealed so far, in the order they appeared; no duplicates.
var revealed: Array[StringName] = []
## Revealed projects the player has opened in the Lab; no duplicates.
var opened: Array[StringName] = []
## Kits developed (KitDef ids), in the order they were; no duplicates. Every team can take them.
var kits: Array[StringName] = []
## Bench of each research building that has run or queued something, by room id; the permit
## desk's is under ResearchRules.PERMIT_DESK.
var benches: Dictionary[StringName, ResearchBench] = {}
## Ticks done on each project paid for that no bench runs: queued, or set aside for another.
## Saved as the optional key "paid", written only when there is one.
var paid: Dictionary[StringName, int] = {}


## True when any bench runs a project.
func is_running() -> bool:
	for bench: ResearchBench in benches.values():
		if bench.is_running():
			return true
	return false


## True when [param project_id] is finished.
func is_done(project_id: StringName) -> bool:
	return project_id in done


## The bench of [param room_id], or null when it has none yet.
func bench_of(room_id: StringName) -> ResearchBench:
	return benches.get(room_id)


## The bench of [param room_id], made when missing.
func ensure_bench(room_id: StringName) -> ResearchBench:
	if not benches.has(room_id):
		benches[room_id] = ResearchBench.new()
	return benches[room_id]


## The room whose bench runs [param project_id], or &"".
func room_running(project_id: StringName) -> StringName:
	for room_id: StringName in benches:
		if benches[room_id].active == project_id:
			return room_id
	return &""


## The room whose queue holds [param project_id], or &"".
func room_queuing(project_id: StringName) -> StringName:
	for room_id: StringName in benches:
		if benches[room_id].queue.has(project_id):
			return room_id
	return &""


## Every project running, in bench order.
func running() -> Array[StringName]:
	var found: Array[StringName] = []
	for bench: ResearchBench in benches.values():
		if bench.is_running():
			found.append(bench.active)
	return found


## True when [param project_id] is paid for and waits, off every bench.
func is_paid(project_id: StringName) -> bool:
	return paid.has(project_id)


## Takes the running project off [param room_id]'s bench; it stays paid for and keeps its
## progress. Returns it (&"" when none runs).
func set_aside(room_id: StringName) -> StringName:
	var bench: ResearchBench = benches.get(room_id)
	if bench == null or not bench.is_running():
		return &""
	var project_id: StringName = bench.active
	paid[project_id] = bench.ticks_done
	bench.active = &""
	bench.ticks_done = 0
	return project_id


## True when [param project_id] is revealed and not yet opened in the Lab.
func is_new(project_id: StringName) -> bool:
	return revealed.has(project_id) and not opened.has(project_id)


## Returns JSON-safe data for saving.
func to_dict() -> Dictionary:
	var bench_data: Dictionary = {}
	for room_id: StringName in benches:
		bench_data[String(room_id)] = benches[room_id].to_dict()
	var data: Dictionary = {
		"done": SaveFields.write_ids(done),
		"revealed": SaveFields.write_ids(revealed),
		"opened": SaveFields.write_ids(opened),
		"kits": SaveFields.write_ids(kits),
		"benches": bench_data,
	}
	if not paid.is_empty():
		var paid_data: Dictionary = {}
		for project_id: StringName in paid:
			paid_data[String(project_id)] = paid[project_id]
		data["paid"] = paid_data
	return data


## Builds a ResearchState from saved [param data]. Unreadable entries are skipped. Call
## validate_dict() first for untrusted data.
static func from_dict(data: Dictionary) -> ResearchState:
	var research := ResearchState.new()
	research.done = SaveFields.read_ids(data.get("done"))
	research.revealed = SaveFields.read_ids(data.get("revealed"))
	research.opened = SaveFields.read_ids(data.get("opened"))
	research.kits = SaveFields.read_ids(data.get("kits"))
	var bench_data: Dictionary = SaveFields.dict_or_empty(data.get("benches"))
	for key: Variant in bench_data:
		var entry: Dictionary = SaveFields.dict_or_empty(bench_data[key])
		if key is String and not str(key).is_empty():
			research.benches[StringName(str(key))] = ResearchBench.from_dict(entry)
	var paid_data: Dictionary = SaveFields.dict_or_empty(data.get("paid"))
	for key: Variant in paid_data:
		if key is String and not str(key).is_empty():
			research.paid[StringName(str(key))] = SaveFields.read_int(paid_data[key])
	for project_id: StringName in _CUT:
		research._forget(project_id)
	research._split_bank_array()
	return research


## Bank array was split in two (owner, 2026-12-28): a save that has it done, or paid for, from
## before the split has its first half, Faster charging, done as well; one that only queued it
## drops it from the queue.
func _split_bank_array() -> void:
	if is_done(_FIRST_HALF) or not room_running(_FIRST_HALF).is_empty():
		return
	if is_paid(_FIRST_HALF) or not room_queuing(_FIRST_HALF).is_empty():
		return
	if is_done(_SECOND_HALF):
		done.insert(done.find(_SECOND_HALF), _FIRST_HALF)
	elif is_paid(_SECOND_HALF) or not room_running(_SECOND_HALF).is_empty():
		done.append(_FIRST_HALF)
	else:
		for bench: ResearchBench in benches.values():
			bench.queue.erase(_SECOND_HALF)


func _forget(project_id: StringName) -> void:
	for ids: Array[StringName] in [done, revealed, opened]:
		ids.erase(project_id)
	paid.erase(project_id)
	for bench: ResearchBench in benches.values():
		bench.queue.erase(project_id)
		if bench.active == project_id:
			bench.active = &""
			bench.ticks_done = 0


## Returns human-readable errors for saved [param data], empty when it is valid: every key
## present; "done", "revealed", "opened" and "kits" arrays of distinct non-empty strings;
## "benches" a dictionary of valid benches; "paid", when present, whole numbers by id.
static func validate_dict(data: Dictionary) -> Array[String]:
	var errors: Array[String] = SaveFields.missing(data, _KEYS)
	if not errors.is_empty():
		return errors
	for key: String in ["done", "revealed", "opened", "kits"]:
		errors.append_array(SaveFields.id_list_errors(data[key], key))
	if not data["benches"] is Dictionary:
		errors.append("'benches' is not a dictionary")
		return errors
	var bench_data: Dictionary = data["benches"]
	for key: Variant in bench_data:
		if not (key is String and bench_data[key] is Dictionary):
			errors.append("bench '%s' is not a dictionary" % str(key))
			continue
		var entry: Dictionary = bench_data[key]
		errors.append_array(ResearchBench.validate_dict(entry, "bench " + str(key)))
	errors.append_array(_paid_errors(data.get("paid", {})))
	return errors


static func _paid_errors(value: Variant) -> Array[String]:
	if not value is Dictionary:
		return ["'paid' is not a dictionary"]
	var errors: Array[String] = []
	var entries: Dictionary = value
	for key: Variant in entries:
		if not SaveFields.is_id(key) or not RoomState.is_count(entries[key]):
			errors.append("paid '%s' is not a whole number of at least 0" % str(key))
	return errors
