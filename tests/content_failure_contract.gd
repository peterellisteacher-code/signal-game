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
	var db = root.get_node("ContentDB")
	var original_broadcasts: Array = db.broadcasts.duplicate(true)
	db.broadcasts = []
	state.reset_run()
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(3):
		await process_frame
	main._on_start_pressed()
	for _i in range(4):
		await process_frame
	var presenter = main.get_node("SessionContainer/BroadcastPresenter")
	expect(state.current_screen == state.GameScreen.SESSION, "An unavailable archive keeps the learner on a recovery screen rather than showing a false completion summary")
	expect("ARCHIVE UNAVAILABLE" in presenter.scan_prompt.text, "The learner receives a clear recovery explanation when broadcast content is unavailable")
	expect(presenter.holds_btn.disabled and presenter.corrupted_btn.disabled, "Unavailable content cannot leave verdict controls active")
	db.broadcasts = original_broadcasts
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("CONTENT FAILURE CONTRACT PASSED")
		quit(0)
	else:
		print("CONTENT FAILURE CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
