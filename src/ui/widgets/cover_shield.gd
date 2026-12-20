class_name CoverShield
extends Node
## Keeps the mouse off what a full screen cover hides (owner playtest 2026-12-17). Godot picks
## the control under the pointer by tree order, not by z_index, so a cover raised over its
## siblings with z_index (the portal view, the alien panel, the team report) let the keys drawn
## under it take hovers and clicks: the console's main key under the portal console, the
## destination rack under the mission sheet, the frame's station keys under all of them.
## Added to a view, it turns the mouse off ([member Control.mouse_behavior_recursive]) on every
## sibling drawn at or below the top cover that is shown, and back on once it goes.
## [method covered] tells the frame whether any cover is up anywhere.

## Screens in this group cover the station whole (the same group the wire hides under).
const GROUP: StringName = Wire.COVER_GROUP


func _process(_delta: float) -> void:
	var parent: Control = get_parent() as Control
	if parent != null:
		apply(parent)


## The shown cover among [param parent]'s children that is drawn highest, or null.
static func top_cover(parent: Node) -> Control:
	var top: Control = null
	for child: Node in parent.get_children():
		var item: Control = child as Control
		if item == null or not item.visible or not item.is_in_group(GROUP):
			continue
		if top == null or item.z_index >= top.z_index:
			top = item
	return top


## Turns the mouse off on [param parent]'s children drawn at or below its top cover, and on
## for the rest. The top cover itself always gets the mouse back: a cover turned off while a
## higher one was up (the portal view under the alien panel during a dial) takes the pointer
## once it is on top (owner playtest 2026-12-19).
static func apply(parent: Node) -> void:
	var cover: Control = top_cover(parent)
	for child: Node in parent.get_children():
		var item: Control = child as Control
		if item == null:
			continue
		var off: bool = cover != null and item != cover and item.z_index <= cover.z_index
		var want: Control.MouseBehaviorRecursive = (
			Control.MOUSE_BEHAVIOR_DISABLED if off else Control.MOUSE_BEHAVIOR_INHERITED
		)
		if item.mouse_behavior_recursive != want:
			item.mouse_behavior_recursive = want


## True when a cover in [param tree] other than [param except] is shown.
static func covered(tree: SceneTree, except: Node = null) -> bool:
	if tree == null:
		return false
	for node: Node in tree.get_nodes_in_group(GROUP):
		var screen: CanvasItem = node as CanvasItem
		if node != except and screen != null and screen.is_visible_in_tree():
			return true
	return false
