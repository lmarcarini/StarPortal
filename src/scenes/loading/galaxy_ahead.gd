class_name GalaxyAhead
extends RefCounted
## Makes a game's galaxy away from the picture, on a worker thread: it is the longest part of
## setting a game up (GameSetup) and touches no node, so the main menu and the loading screen
## keep moving meanwhile.
## Bible: docs/bible/technical-architecture.md#signals-and-scenes


## Returns the galaxy of [param galaxy_seed] over [param defs] once it is made; the frames of
## [param tree] go on meanwhile.
static func make(galaxy_seed: int, defs: GameDefs, tree: SceneTree) -> GalaxyCatalogue:
	var made: Array[GalaxyCatalogue] = []
	var task: int = WorkerThreadPool.add_task(
		func() -> void: made.append(GameSetup.build_galaxy(galaxy_seed, defs))
	)
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return null if made.is_empty() else made[0]
