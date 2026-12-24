## Tests for the size limit of the CommandQueue's log.
## Bible: technical-architecture.md#simulation-clock-and-commands
extends GdUnitTestSuite


## The log keeps only the newest MAX_LOG commands.
func test_log_drops_the_oldest_past_its_limit() -> void:
	var queue := CommandQueue.new()
	var state := ClassicStart.new_game(12345)
	for index: int in CommandQueue.MAX_LOG + 5:
		state.clock.tick = index
		queue.submit(SetFlagCommand.create(&"flag", index % 2 == 0), state)
	assert_int(queue.get_log().size()).is_equal(CommandQueue.MAX_LOG)
	assert_int(queue.get_log()[0]["tick"]).is_equal(5)
