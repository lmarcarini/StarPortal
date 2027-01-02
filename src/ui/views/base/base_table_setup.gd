class_name BaseTableSetup
extends RefCounted
## Sets the Base view up as the full-screen base under the Ring overlay: adds the shade over the
## picture, the tray's tabs and the line from the room card to its room, hides what the overlay
## does not show (the room camera, the old staff list, the power switch: the room card's POWER key
## drives it), and lays every part on its region.
## Bible: docs/content/interface-reference.md sections 4 and 8


## Sets [param view] up with [param card] and [param modes].
static func ready(view: BaseView, card: RoomCard, modes: BaseModeKeys) -> void:
	var shade: BaseShade = BaseShade.new()
	view.add_child(shade)
	view.move_child(shade, view.get_node(^"%Glass").get_index() + 1)
	view.add_child(modes)
	view.add_child(StaffDragLine.new())
	var leader: RoomLeader = RoomLeader.new()
	view.add_child(leader)
	view.move_child(leader, shade.get_index() + 1)
	var host: BaseView3DHost = BaseView3DHost.attach(view)
	leader.bind(card, view.get_plan(), host)
	(view.get_node(^"%LevelTabs") as LevelTabs).move_to_front()
	card.z_index = 1
	modes.bind(view.get_sub_tabs())
	view.room_camera.visible = false
	view.get_staff_slots().visible = false
	view.get_plan().tray.enabled = false
	view.get_plan().tray.visible = false
	view.get_plan().staff_layer.visible = false
	card.power_pressed.connect(view.get_power().room_switch.toggle_requested.emit)
	var tabs: BaseViewTabs = view.get_node(^"Tabs") as BaseViewTabs
	card.unassign_pressed.connect(tabs.unassign)
	card.assign_pressed.connect(tabs.assign)
	leader.tray_grid = _add_grid(view, tabs, modes)
	leader.staff_card = _add_staff_card(view, tabs, modes)
	host.staff_card = leader.staff_card
	view.resized.connect(place.bind(view, modes))
	place(view, modes)


## The plate and the key that open the Build and Staff trays as grids, under the tray.
static func _add_grid(view: BaseView, tabs: BaseViewTabs, modes: BaseModeKeys) -> TrayGrid:
	var tray: Control = view.get_node(^"%Tray") as Control
	var grid: TrayGrid = tabs.tray_grid
	view.add_child(grid)
	view.move_child(grid, tray.get_index())
	view.add_child(grid.key)
	grid.add_flow(BaseSubTabs.BUILD, view.get_palette().flow)
	grid.add_flow(BaseSubTabs.STAFF, tabs.staff_tab.flow)
	grid.bind(view.get_sub_tabs(), tray, modes)
	return grid


## The chosen person's card, over the tray's tabs.
static func _add_staff_card(view: BaseView, tabs: BaseViewTabs, modes: BaseModeKeys) -> StaffCard:
	var card := StaffCard.new()
	card.bind(view.get_plan().staff_layer, tabs.staff_tab, modes)
	card.closed.connect(tabs.let_go)
	view.add_child(card)
	return card


## Puts every part of [param view] on its region.
static func place(view: BaseView, modes: BaseModeKeys) -> void:
	var regions: Dictionary[Control, StringName] = {
		view.get_node(^"%LevelTabs") as Control: &"base_levels",
		view.get_node(^"%Glass") as Control: &"base_glass",
		view.get_node(^"%Tray") as Control: &"base_console_tray",
		modes: &"base_console_modes",
	}
	for control: Control in regions:
		BaseLayout.place(control, regions[control], view.size.x)


## "$2.5M" or "$600k" for [param amount_k] thousand dollars.
static func short_money(amount_k: int) -> String:
	if absi(amount_k) >= 1000:
		return "$%sM" % String.num(amount_k / 1000.0, 1).trim_suffix(".0")
	return "$%dk" % amount_k
