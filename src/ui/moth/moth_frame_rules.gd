class_name MothFrameRules
extends RefCounted
## Pure rules of the Drone's camcorder stills (M11-04; the MOTH's before): each frame is
## generated from the world scene as it stands now (SceneNow, ScenePhotoRules) and framed for
## one of the Drone's photos. WIDE shows the scene from the Drone's height; SKY tilts up to the
## sky and sun; CLOSE_LOOK fills the frame with its target (nothing, when the target is gone).
## Cheap: a few dozen shapes, no texture.
## Bible: docs/content/m3-beyond-the-ring.md section 2 (a 2D scan screen) and section 7;
## location-record.md section 4 (Steps 2 and 3)

## The Drone's views.
enum View { WIDE, SKY, CLOSE_LOOK }

## How much higher the horizon sits than in the photo from the ground.
const HEIGHT: float = 0.06


## Returns the frame of [param scene] for [param view], of [param target_id] for a close look.
static func params_for(
	scene: WorldScene, view: View = View.WIDE, target_id: StringName = &""
) -> HorizonPhotoRules.Params:
	var params: HorizonPhotoRules.Params = ScenePhotoRules.params_for(scene)
	params.horizon = minf(params.horizon + HEIGHT, 0.8)
	match view:
		View.CLOSE_LOOK:
			_frame_target(params, target_id)
		View.SKY:
			params.horizon = 0.94
			_keep_only(params, -1)
			for index: int in params.suns.size():
				var sun: Vector3 = params.suns[index]
				params.suns[index] = Vector3(sun.x, 0.45, sun.z * 2.0)
	return params


static func _frame_target(params: HorizonPhotoRules.Params, target_id: StringName) -> void:
	var index: int = ScenePhotoRules.silhouette_of(params, target_id)
	var kind: HorizonPhotoRules.Silhouette = HorizonPhotoRules.Silhouette.ROCK
	if index >= 0:
		kind = params.silhouette_kinds[index]
	_keep_only(params, -1)
	params.horizon = 0.62
	params.life_marks *= 2
	if index >= 0:
		_add_one(params, kind, target_id, 0.42)


## Keeps the silhouette at [param index] only (none when -1).
static func _keep_only(params: HorizonPhotoRules.Params, index: int) -> void:
	var kept := HorizonPhotoRules.Params.new()
	if index >= 0:
		kept.silhouette_kinds.append(params.silhouette_kinds[index])
		kept.silhouette_x.append(params.silhouette_x[index])
		kept.silhouette_height.append(params.silhouette_height[index])
		kept.silhouette_targets.append(params.silhouette_targets[index])
	params.silhouette_kinds = kept.silhouette_kinds
	params.silhouette_x = kept.silhouette_x
	params.silhouette_height = kept.silhouette_height
	params.silhouette_targets = kept.silhouette_targets


static func _add_one(
	params: HorizonPhotoRules.Params,
	kind: HorizonPhotoRules.Silhouette,
	target_id: StringName,
	height: float
) -> void:
	params.silhouette_kinds.append(kind)
	params.silhouette_x.append(0.5)
	params.silhouette_height.append(height)
	params.silhouette_targets.append(target_id)
