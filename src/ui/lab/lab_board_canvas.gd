class_name LabBoardCanvas
extends Control
## What scrolls on the Lab's board: the cards and, under them, the thread from each project to
## what it opened (red out of a done one, else pale).
## Bible: docs/content/interface-reference.md section 9

## Edges as [from id, to id].
var edges: Array[Array] = []
## The board's tiles by project id.
var tiles: Dictionary[StringName, LabTile] = {}


func _init() -> void:
	name = "Canvas"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	for edge: Array in edges:
		var from: LabTile = tiles.get(edge[0])
		var to: LabTile = tiles.get(edge[1])
		if from == null or to == null:
			continue
		var a: Vector2 = from.position + LabTile.OUT
		var b: Vector2 = to.position + LabTile.IN
		var done: bool = from.get_status() == LabText.Status.DONE
		LabCork.thread(self, a, b, Color8(190, 40, 30) if done else Color8(150, 128, 98))
