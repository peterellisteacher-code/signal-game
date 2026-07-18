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
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(4):
		await process_frame

	var presenter: Control = main.get_node("SessionContainer/BroadcastPresenter")

	# --- EXCHANGE shape: two speaker panels, distinct visual identity ---
	presenter.setup(_broadcast("adhom_01"))
	for _i in range(6):
		await process_frame
	expect(presenter.chunks.size() == 2, "Exchange renders two speaker panels")
	if presenter.chunks.size() == 2:
		# Exchange panels should be horizontally side-by-side, not stacked vertically
		# (side-by-side communicates dialogue exchange; vertical stacking reads as one text)
		var row: HBoxContainer = null
		for child in presenter.panel_container.get_children():
			if child is HBoxContainer:
				row = child
				break
		expect(row != null, "Exchange uses a horizontal container for side-by-side speaker panels")
		# Speaker labels should be visually prominent (not just prefix text)
		var has_speaker_label := false
		for chunk in presenter.chunks:
			if chunk.get_node_or_null("speaker_label") != null:
				has_speaker_label = true
				break
		expect(has_speaker_label, "Exchange panels expose speaker identity as a distinct visual element")

	# --- SENTENCE shape: single argument, clause-level segmentation ---
	presenter.setup(_broadcast("equiv_01"))
	for _i in range(3):
		await process_frame
	expect(presenter.chunks.size() >= 2, "Sentence argument segments into at least two clickable clauses")
	if presenter.chunks.size() >= 2:
		var chunk: Control = presenter.chunks[0]
		# Sentence segments should be compact, not full-height panels
		expect(chunk.size.y < 100.0, "Sentence segments are compact clause buttons, not full argument panels")
		# The shape label should communicate the analytical mode
		expect("CLAIM" in presenter.shape_label.text or "SUPPORT" in presenter.shape_label.text, "Sentence shape label communicates the analytical task")

	# --- CHAIN shape: linked sequence with visible connection ---
	presenter.setup(_broadcast("slope_01"))
	for _i in range(3):
		await process_frame
	expect(presenter.chunks.size() >= 3, "Chain argument renders at least three linked steps")
	if presenter.chunks.size() >= 3:
		# Chain should show visual connectors between steps (arrows, lines, or numbered links)
		# Check that the presenter has a chain-link visual element
		var has_link_visual := false
		# Look inside nested containers for link labels
		var to_check: Array = presenter.panel_container.get_children()
		while not to_check.is_empty():
			var node = to_check.pop_back()
			if node is Label and ("↓" in node.text or "→" in node.text or "then" in node.text.to_lower()):
				has_link_visual = true
				break
			if node is Container:
				to_check.append_array(node.get_children())
		expect(has_link_visual, "Chain shape includes visible link indicators between reasoning steps")

	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("SHAPE DIVERSITY CONTRACT PASSED")
		quit(0)
	else:
		print("SHAPE DIVERSITY CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
