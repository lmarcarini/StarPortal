class_name StaffNames
extends RefCounted
## Seeded staff names (docs/content/m26-staff-and-money.md section 1): a title of the role, a
## given name and a surname drawn from the name list with the caller's own generator, so the
## same seed always gives the same names. Hiring (card M2.6-06) draws candidates with it.
## Bible: docs/content/m26-staff-and-money.md section 1


## Returns a name for a person of [param role] and [param sex] ("female" or "male") drawn with
## [param rng] from [param names]: "<title> <given> <surname>", or "<given> <surname>" for an
## empty title. The given name comes from the sex's list plus the unisex names (M8-01). Draws,
## in order, the title, the given name and the surname, each with one rng.randi_range().
static func draw(
	rng: RandomNumberGenerator, names: StaffNameListDef, role: RoleDef, sex: String
) -> String:
	var title: String = _pick(rng, role.titles)
	var given: String = _pick(rng, names.given_names_for(sex))
	var surname: String = _pick(rng, names.surnames)
	var parts: Array[String] = [given, surname]
	if not title.is_empty():
		parts.push_front(title)
	return " ".join(parts)


## True when [param wanted] is, titles aside, one of [param taken]: "Dr Ana Ferreira" and
## "Ana Ferreira" are the same name. [param roles] gives the titles.
static func is_taken(wanted: String, taken: Array[String], roles: Array[RoleDef]) -> bool:
	var bare: String = without_title(wanted, roles)
	return taken.any(func(other: String) -> bool: return without_title(other, roles) == bare)


## [param full_name] without the title of any of [param roles].
static func without_title(full_name: String, roles: Array[RoleDef]) -> String:
	for role: RoleDef in roles:
		for title: String in role.titles:
			if not title.is_empty() and full_name.begins_with(title + " "):
				return full_name.trim_prefix(title + " ")
	return full_name


static func _pick(rng: RandomNumberGenerator, options: Array[String]) -> String:
	if options.is_empty():
		return ""
	return options[rng.randi_range(0, options.size() - 1)]
