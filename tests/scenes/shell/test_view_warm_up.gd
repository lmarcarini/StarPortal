## Tests for the shell's warm-up: the portal console it draws has everything on it lit, and a
## run without a renderer skips it.
## Bible: docs/bible/technical-architecture.md#signals-and-scenes
extends GdUnitTestSuite


func test_the_console_has_everything_lit() -> void:
	var console: PortalConsole = PortalConsole.new()
	add_child(console)
	ViewWarmUp.light_console(console)
	assert_bool(console.gauge.visible).is_true()
	assert_float(console.gauge.get_wildness()).is_equal(1.0)
	assert_bool(console.comms.fitted).is_true()
	assert_bool(console.wormhole).is_true()
	assert_bool(console.get_model().visible).is_true()
	console.free()


func test_without_a_renderer_nothing_is_added() -> void:
	var shell: Node = auto_free(Node.new())
	ViewWarmUp.attach(shell, null, null)
	assert_int(shell.get_child_count()).is_equal(0)
