extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		print("FAIL: " + message)
	else:
		print("PASS: " + message)

func _broadcast(id: String) -> Dictionary:
	var file := FileAccess.open("res://ContentDB.json", FileAccess.READ)
	var json := JSON.new()
	json.parse(file.get_as_text())
	for item in json.data.get("broadcasts", []):
		if item.get("id") == id:
			return item
	return {}

func _run() -> void:
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(4):
		await process_frame

	var presenter: Control = main.get_node("SessionContainer/BroadcastPresenter")
	var holds_button = presenter.get_node_or_null("VerdictBar/HoldsBtn")
	var corrupted_button = presenter.get_node_or_null("VerdictBar/CorruptedBtn")
	expect(holds_button is Button, "A HOLDS verdict button exists")
	expect(corrupted_button is Button, "A CORRUPTED verdict button exists")
	expect(presenter.has_method("submit_verdict"), "Presenter exposes submit_verdict")

	presenter.setup(_broadcast("clean_01"))
	for _i in range(3):
		await process_frame
	expect(presenter.get("awaiting_verdict") == true, "A clean broadcast starts in verdict mode")
	expect(presenter.chunks.size() == 1, "A clean broadcast renders one readable argument")
	if presenter.chunks.size() == 1:
		var chunk: Control = presenter.chunks[0]
		expect(chunk.size.y >= 52.0, "A rendered argument has a usable visual height")
		expect(chunk.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Clean argument text is not incorrectly clickable")

	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("INTERACTION CONTRACT PASSED")
		quit(0)
	else:
		print("INTERACTION CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
