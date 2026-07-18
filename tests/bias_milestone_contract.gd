extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func expect(condition: bool, message: String) -> void:
	if condition:
		print("PASS: " + message)
	else:
		failures.append(message)
		print("FAIL: " + message)

func _run() -> void:
	var state = root.get_node("GameState")
	state.reset_run()
	state.current_broadcast = state.broadcasts_between_biases
	state.clarity = 0
	expect(not state.should_show_bias_interlude(), "Skipped or quarantined broadcasts alone do not trigger a bias lesson")
	state.clarity = state.broadcasts_between_biases
	expect(state.should_show_bias_interlude(), "A bias lesson follows completed reasoning work")
	state.consume_bias_milestone()
	expect(not state.should_show_bias_interlude(), "Each completed-work milestone produces only one bias lesson")
	if failures.is_empty():
		print("BIAS MILESTONE CONTRACT PASSED")
		quit(0)
	else:
		print("BIAS MILESTONE CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
