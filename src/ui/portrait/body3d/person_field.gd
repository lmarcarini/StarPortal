class_name PersonField
extends RefCounted
## What a team does out on a world, for the 3D people: the movements of
## tools/people/build_field.py and the things that go with them ([PersonFieldProps]). Whoever plays
## one of [constant MOVES] holds its camera, tablet or rifle; the thing follows a bone of its own,
## so the hands stay on it. Only the staff's own bodies have these movements.
## Bible: docs/content/location-record.md section 4 (A team in the picture)

const PHOTO: StringName = &"photo"
const SCAN: StringName = &"scan"
const GUARD: StringName = &"guard"
const TABLET: StringName = &"tablet"
const NOTES: StringName = &"notes"
const LOOK: StringName = &"look"
const GREET: StringName = &"greet"
const RADIO: StringName = &"radio"
const SCOPE: StringName = &"scope"
const LAPTOP: StringName = &"laptop"
const SAMPLE: StringName = &"sample"
const BRUSH: StringName = &"brush"
const KIT: StringName = &"kit"
const MOVES: Array[StringName] = [
	PHOTO, SCAN, GUARD, TABLET, NOTES, LOOK, GREET, RADIO, SCOPE, LAPTOP, SAMPLE, BRUSH, KIT
]
## The library the movements are in, and the bones of what the hands hold.
const LIBRARY: StringName = &"field"
const BONES: Array[StringName] = [&"prop", &"tool"]
const _HIPS: StringName = &"hips"
const _PATH: String = "res://art/3d/people/field_%s.glb"

static var _libraries: Dictionary[String, AnimationLibrary] = {}


## True when [param pose] is one of these movements.
static func has(pose: StringName) -> bool:
	return pose in MOVES


## The name [param pose] has in a player that learned it.
static func named(pose: StringName) -> StringName:
	return StringName("%s/%s" % [LIBRARY, pose])


## Teaches [param player], the player of the body of [param sex] with [param skeleton], the
## movements; once is enough.
static func teach(player: AnimationPlayer, skeleton: Skeleton3D, sex: String) -> void:
	if player.has_animation_library(LIBRARY):
		return
	for bone: StringName in BONES:
		if skeleton.find_bone(bone) < 0:
			skeleton.set_bone_parent(skeleton.add_bone(bone), skeleton.find_bone(_HIPS))
	player.add_animation_library(LIBRARY, _library(sex))


## The things [param pose] needs, on [param skeleton]; null when it needs none.
static func equip(skeleton: Skeleton3D, pose: StringName) -> Node3D:
	var things: Dictionary[StringName, Node3D] = PersonFieldProps.of(pose)
	if things.is_empty():
		return null
	var root := Node3D.new()
	root.name = "Things"
	skeleton.add_child(root)
	for place: StringName in things:
		if not BONES.has(place):
			root.add_child(things[place])
			continue
		var held := BoneAttachment3D.new()
		held.name = "Held_%s" % place
		held.set_use_external_skeleton(true)
		root.add_child(held)
		held.set_external_skeleton(held.get_path_to(skeleton))
		held.bone_name = place
		held.add_child(things[place])
	return root


static func _library(sex: String) -> AnimationLibrary:
	if _libraries.has(sex):
		return _libraries[sex]
	var model: Node = (load(_PATH % sex) as PackedScene).instantiate()
	var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var library: AnimationLibrary = player.get_animation_library(&"")
	for pose: StringName in library.get_animation_list():
		library.get_animation(pose).loop_mode = Animation.LOOP_LINEAR
	model.free()
	_libraries[sex] = library
	return library
