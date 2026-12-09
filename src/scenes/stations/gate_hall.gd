extends Node3D
## The Gate hall (M5-02): built from the MegaKit and simple boxes. KitTint tints the kit's
## clean sci-fi materials toward the industrial palette (darker, warmer, worn), once per
## material so pieces still batch. The hall's own
## materials (materials/*.tres) carry the CC0 PBR maps in art/3d/textures/.
## Bible: docs/content/interface-reference.md section 7

## Nodes in this group get the tint.
const KIT_GROUP: StringName = &"kit"

var _tinted: Dictionary[Material, Material] = {}


func _ready() -> void:
	for node: Node in get_tree().get_nodes_in_group(KIT_GROUP):
		if is_ancestor_of(node):
			for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
				KitTint.tint_instance(mesh as MeshInstance3D, _tinted)
