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

func _broadcast(id: String) -> Dictionary:
	var file := FileAccess.open("res://ContentDB.json", FileAccess.READ)
	var json := JSON.new()
	json.parse(file.get_as_text())
	for item in json.data.get("broadcasts", []):
		if item.get("id") == id:
			return item
	return {}

func _run() -> void:
	var state = root.get_node("GameState")
	state.reset_run()
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(4):
		await process_frame

	var presenter = main.get_node("SessionContainer/BroadcastPresenter")
	presenter.setup(_broadcast("adhom_01"))
	presenter.submit_verdict("holds")
	for _i in range(2):
		await process_frame
	expect(state.verdict_incorrect == 1, "A false HOLDS verdict enters calibration")

	presenter.submit_verdict("corrupted")
	for _i in range(2):
		await process_frame
	expect(state.verdict_correct == 1, "A correct CORRUPTED verdict enters calibration")
	var lens: Button = presenter.get_node("VerdictBar/LensBtn")
	lens.emit_signal("pressed")
	for _i in range(2):
		await process_frame
	expect(state.nudge_count == 2, "An explicit LENS request counts as learner-requested support alongside an incorrect verdict")
	var target_index: int = presenter.correct_chunk_indices[0]
	(presenter.chunks[target_index] as Button).emit_signal("pressed")
	for _i in range(2):
		await process_frame
	expect(state.point_correct == 1, "A correct POINT enters calibration")

	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("CALIBRATION FLOW CONTRACT PASSED")
		quit(0)
	else:
		print("CALIBRATION FLOW CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
