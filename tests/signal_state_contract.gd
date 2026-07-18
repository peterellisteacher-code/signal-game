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
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(4):
		await process_frame
	var field = main.get_node("SessionContainer/SignalField")
	main._show_screen(state.GameScreen.SESSION)
	await process_frame
	expect(is_equal_approx(field.corruption_amount, 0.72), "Starting a broadcast restores a corrupted signal field")
	main._on_verdict_resolved(false)
	expect(is_equal_approx(field.corruption_amount, 0.52), "Detecting a break stabilises the signal before POINT")
	main._on_point_phase_started()
	expect(is_equal_approx(field.corruption_amount, 0.82), "POINT begins with a focused high-corruption scan")
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("SIGNAL STATE CONTRACT PASSED")
		quit(0)
	else:
		print("SIGNAL STATE CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
