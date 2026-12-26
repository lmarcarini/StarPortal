class_name ShellLayout
extends RefCounted
## How the shell puts the views under the Ring overlay (interface-reference.md sections 1 and 4):
## every station, and the Office's Documents, Personnel and Finances folders, over the whole
## window, with no folder strip (the Office's folders open from the desk); the plain backdrop is
## behind all but the Gate, whose main key stands on the Ring in place of DIAL.
## Bible: docs/content/interface-reference.md sections 1 and 4

## Z index of everything the shell puts over the frame (pause menu, conversations, the
## game over and after-action screens, alerts, toasts): above the station and the frame,
## whose own layers stay below 100.
const OVERLAY_Z: int = 200


## Raises every child of [param shell] after [param frame] to [constant OVERLAY_Z].
static func raise_overlays(shell: Node, frame: Frame) -> void:
	for child: Node in shell.get_children():
		var item: CanvasItem = child as CanvasItem
		if item != null and child.get_index() > frame.get_index():
			item.z_index = maxi(item.z_index, OVERLAY_Z)


## Lays out [param switcher], [param backdrop] and [param frame] for the current station.
static func fit(switcher: ViewSwitcher, backdrop: Control, frame: Frame) -> void:
	var gate: bool = switcher.current_station() == &"gate"
	backdrop.visible = not gate
	frame.ring.show_dial_key(not gate)
	switcher.get_tab_bar().visible = false
	switcher.set_anchors_preset(Control.PRESET_TOP_LEFT)
	switcher.position = Vector2.ZERO
	switcher.size = frame.size


## What focus goes down to from the frame: the folder tabs, or the view when the station has
## no tab strip.
static func focus_below(switcher: ViewSwitcher) -> Control:
	var tabs: TabBar = switcher.get_tab_bar()
	if tabs.visible:
		return tabs
	var view: GameView = switcher.get_view(switcher.current_view_id())
	var focus: Control = null if view == null else view.get_default_focus()
	return tabs if focus == null else focus
