## Tests for the 3D people's walks (trial, 2026-12-29): the profession sets the style, a person
## always walks the same way, an injury shows, and nobody's feet leave the floor.
## Bible: docs/content/portraits.md
extends GdUnitTestSuite

const FIELDS: Array[String] = ["military", "science", "engineering", "office", "medicine"]


func _skeleton() -> Skeleton3D:
	var model: Node = _model()
	return model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func _model() -> Node:
	var path: String = PersonLook.model_path({"sex": "male"})
	var model: Node = auto_free((load(path) as PackedScene).instantiate())
	add_child(model)
	return model


func _walk(gait: Dictionary[String, float], limps: bool = false) -> PersonWalk:
	var skeleton: Skeleton3D = _skeleton()
	var found: Array[Node] = skeleton.owner.find_children("*", "AnimationPlayer", true, false)
	var shared: Animation = (found[0] as AnimationPlayer).get_animation(&"walk")
	return PersonWalk.make(shared, skeleton, gait, limps)


func test_professions_walk_differently() -> void:
	var seen: Array[Dictionary] = []
	for field: String in FIELDS:
		var gait: Dictionary[String, float] = PersonGait.of({"field": field})
		assert_array(seen).not_contains([gait])
		seen.append(gait)


func test_a_soldier_is_more_upright_than_a_scientist() -> void:
	for index: int in 20:
		var look: Dictionary = AppearanceRules.roll_seeded("walk %d" % index, "military")
		var soldier: Dictionary[String, float] = PersonGait.of(look)
		look = AppearanceRules.roll_seeded("walk %d" % index, "science")
		var scientist: Dictionary[String, float] = PersonGait.of(look)
		assert_float(soldier["stride"]).is_greater(scientist["stride"])
		assert_float(soldier["arms"]).is_greater(scientist["arms"])


func test_a_person_always_walks_the_same_way() -> void:
	var record: Dictionary = AppearanceRules.roll_seeded("same", "office")
	assert_dict(PersonGait.of(record)).is_equal(PersonGait.of(record.duplicate(true)))


func test_a_longer_stride_covers_more_floor() -> void:
	var short: Dictionary[String, float] = PersonGait.PLAIN.duplicate()
	short["stride"] = 0.7
	assert_float(_walk(PersonGait.PLAIN).pace).is_greater(_walk(short).pace)
	assert_float(_walk(PersonGait.PLAIN).pace).is_greater(_walk(PersonGait.PLAIN, true).pace)


## The boots roll over the floor, so the points measured rise and sink a little even in the shared
## walk, which stands on it; nobody's own walk may go further.
func test_feet_stay_on_the_floor() -> void:
	for limps: bool in [false, true]:
		var plain: Vector2 = _foot_range(_walk(PersonGait.PLAIN, limps).animation)
		assert_float(plain.x).is_between(-0.02, 0.02)
		assert_float(plain.y).is_less(0.05)
		for field: String in FIELDS:
			var gait: Dictionary[String, float] = PersonGait.of({"field": field})
			gait["bounce"] = 0.0
			var own: Vector2 = _foot_range(_walk(gait, limps).animation)
			assert_vector(own).is_equal_approx(plain, Vector2.ONE * 0.005)


## Seen from behind, nobody walks with the legs apart: the ankles pass closer together than the
## hips' joints, and as close for every profession and build, limping or not.
func test_nobody_walks_with_the_legs_apart() -> void:
	var skeleton: Skeleton3D = _skeleton()
	var hips: float = 2.0 * skeleton.get_bone_global_rest(skeleton.find_bone("leg.L")).origin.x
	for limps: bool in [false, true]:
		for field: String in FIELDS:
			for build: String in ["slim", "broad"]:
				var gait: Dictionary[String, float] = PersonGait.of(
					{"field": field, "build": build}
				)
				var walk: Animation = _walk(gait, limps).animation
				for key: int in range(0, PersonWalk.KEYS, 4):
					_pose(skeleton, walk, key)
					assert_float(_ankles_apart(skeleton)).is_between(hips * 0.65, hips * 0.8)


func test_other_peoples_keep_their_own_stance() -> void:
	assert_float(PersonGait.of(AlienLook.roll("oru", "trader", "walk"))["feet"]).is_equal(0.0)


func _ankles_apart(skeleton: Skeleton3D) -> float:
	var left: Transform3D = skeleton.get_bone_global_pose(skeleton.find_bone("foot.L"))
	var right: Transform3D = skeleton.get_bone_global_pose(skeleton.find_bone("foot.R"))
	return left.origin.x - right.origin.x


## The lowest and the highest the lower foot is in [param walk].
func _foot_range(walk: Animation) -> Vector2:
	var out := Vector2(INF, -INF)
	for key: int in PersonWalk.KEYS:
		var low: float = _lowest_foot(walk, key)
		out = Vector2(minf(out.x, low), maxf(out.y, low))
	return out


func _soles() -> Array[Array]:
	var ball := Vector3(0.0, PersonWalk.TIP.y, 0.0)
	return [["foot.", PersonWalk.HEEL], ["toes.", PersonWalk.TIP], ["toes.", ball]]


## The height of the lower foot at [param key], as [PersonWalk] measures it.
func _lowest_foot(walk: Animation, key: int) -> float:
	var skeleton: Skeleton3D = _skeleton()
	_pose(skeleton, walk, key)
	var low: float = INF
	for side: String in ["L", "R"]:
		for part: Array in _soles():
			var bone_name: String = part[0]
			var spot: Vector3 = part[1]
			var pose: Transform3D = skeleton.get_bone_global_pose(
				skeleton.find_bone(bone_name + side)
			)
			low = minf(low, (pose * spot).y)
	return low


## Puts [param skeleton] in the pose of [param walk] at [param key].
func _pose(skeleton: Skeleton3D, walk: Animation, key: int) -> void:
	var time: float = walk.track_get_key_time(0, key)
	for track: int in walk.get_track_count():
		var bone: int = skeleton.find_bone(walk.track_get_path(track).get_concatenated_subnames())
		if walk.track_get_type(track) == Animation.TYPE_POSITION_3D:
			skeleton.set_bone_pose_position(bone, walk.position_track_interpolate(track, time))
		else:
			skeleton.set_bone_pose_rotation(bone, walk.rotation_track_interpolate(track, time))
