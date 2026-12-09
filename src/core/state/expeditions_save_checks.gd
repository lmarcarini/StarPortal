class_name ExpeditionsSaveChecks
extends RefCounted
## Validation of saved ExpeditionsState data. Pure static.
## Bible: docs/content/m10-many-teams.md section 5


## Errors for saved [param data], empty when valid: "teams" an array of teams that each pass
## ExpeditionSaveChecks and are out (away or missing), on distinct worlds, with nobody on two
## teams and distinct numbers from 1, all below "next_number"; "next_number" a whole number of
## at least 1; "caller" (optional) 0 or a whole number below "next_number"; "documents" valid
## document entries; "order" an object; "trips" (optional) an array of valid TripPage data (M12-04);
## "mustering" (optional) a valid Mustering (M16-07).
static func errors(data: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var next: Variant = data.get("next_number")
	if not (JsonLimits.is_exact_int(next) and next >= 1):
		found.append("'next_number' is not a whole number of at least 1")
	var caller: Variant = data.get("caller", 0)
	if not (JsonLimits.is_exact_int(caller) and caller >= 0):
		found.append("'caller' is not 0 or a team number")
	if not data.get("teams") is Array:
		found.append("'teams' is not an array")
	if not data.get("order") is Dictionary:
		found.append("'order' is not an object")
	found.append_array(ExpeditionSaveChecks.document_errors(data.get("documents")))
	found.append_array(_trip_errors(data.get("trips", [])))
	found.append_array(Mustering.errors(data.get("mustering")))
	if not found.is_empty():
		return found
	var teams: Array = data["teams"]
	var next_number: float = next
	for index: int in teams.size():
		for error: String in _team_errors(teams[index], next_number):
			found.append("team %d: %s" % [index, error])
	if found.is_empty():
		found.append_array(_overlap_errors(teams))
	return found


static func _trip_errors(trips: Variant) -> Array[String]:
	if not trips is Array:
		return ["'trips' is not an array"]
	var found: Array[String] = []
	var list: Array = trips
	for index: int in list.size():
		var entry: Variant = list[index]
		if not entry is Dictionary:
			found.append("trip %d is not an object" % index)
			continue
		var page: Dictionary = entry
		for error: String in TripPage.validate_dict(page):
			found.append("trip %d: %s" % [index, error])
	return found


static func _team_errors(entry: Variant, next: float) -> Array[String]:
	if not entry is Dictionary:
		return ["is not an object"]
	var team: Dictionary = entry
	var found: Array[String] = ExpeditionSaveChecks.errors(team)
	if not found.is_empty():
		return found
	if team["mode"] == ExpeditionState.MODE_NAMES[ExpeditionState.Mode.IDLE]:
		found.append("a saved team is away or missing")
	var number: Variant = team.get("number", 0)
	if not (JsonLimits.is_exact_int(number) and number >= 1 and number < next):
		found.append("'number' is not a whole number from 1, below 'next_number'")
	return found


static func _overlap_errors(teams: Array) -> Array[String]:
	var found: Array[String] = []
	var worlds: Array[String] = []
	var people: Array[String] = []
	var numbers: Array[int] = []
	for entry: Variant in teams:
		var team: Dictionary = entry
		var world: String = team["world_id"]
		if world in worlds:
			found.append("two teams are on '%s'" % world)
		worlds.append(world)
		var number: int = SaveFields.read_int(team["number"])
		if number in numbers:
			found.append("two teams have number %d" % number)
		numbers.append(number)
		var ids: Array = [team["leader_id"]] + team["member_ids"]
		for person: Variant in ids:
			if str(person) in people:
				found.append("'%s' is on two teams" % str(person))
			people.append(str(person))
	return found
