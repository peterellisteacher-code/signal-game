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
	var game_state = root.get_node_or_null("GameState")
	expect(game_state != null, "Game state autoload is available")
	if game_state == null:
		quit(1)
		return
	game_state.reset_run()
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(4):
		await process_frame

	var presenter = main.get_node("SessionContainer/BroadcastPresenter")
	presenter.setup(_broadcast("clean_01"))
	presenter.submit_verdict("holds")
	for _i in range(3):
		await process_frame

	expect(game_state.current_broadcast == 1, "A correct HOLDS verdict completes a clean broadcast")
	expect(game_state.seen_item_ids.has("clean_01"), "A resolved clean broadcast leaves the pool")

	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("VERDICT FLOW CONTRACT PASSED")
		quit(0)
	else:
		print("VERDICT FLOW CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
