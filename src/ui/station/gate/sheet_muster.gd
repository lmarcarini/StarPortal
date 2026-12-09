class_name SheetMuster
extends RefCounted
## What the mission sheet tells the simulation about who is called to the Gate Room (M16-07,
## docs/content/base-3d.md section 8): adding someone to the draft submits MUSTER for them, taking
## them off (or closing the sheet without GO) submits RELEASE, and the GO key's caption says how
## many are still on the way and the longest walk left. UI only: it submits commands.
## Bible: docs/content/base-3d.md section 8


## Submits MUSTER for who is in [param after] and not in [param before], RELEASE for the reverse.
static func sync(
	simulation: Simulation, before: Array[StringName], after: Array[StringName]
) -> void:
	for person_id: StringName in after:
		if not person_id in before:
			simulation.submit(MusterCommand.create(person_id))
	for person_id: StringName in before:
		if not person_id in after:
			simulation.submit(ReleaseCommand.create(person_id))


## Submits RELEASE for everyone in [param people] (the sheet closed without GO).
static func release_all(simulation: Simulation, people: Array[StringName]) -> void:
	for person_id: StringName in people:
		simulation.submit(ReleaseCommand.create(person_id))


## The caption of the GO key for [param people]: "n ON THE WAY · m min" while some have not
## reached the Gate Room, else "".
static func caption(state: GameState, people: Array[StringName]) -> String:
	var way: Vector2i = MusterRules.on_the_way(state, people)
	if way.x <= 0:
		return ""
	return TranslationServer.translate("STATION_GO_WAY").format({"n": way.x, "m": way.y})
