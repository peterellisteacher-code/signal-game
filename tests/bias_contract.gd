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

func _bias(id: String) -> Dictionary:
	var file := FileAccess.open("res://ContentDB.json", FileAccess.READ)
	var json := JSON.new()
	json.parse(file.get_as_text())
	for item in json.data.get("biases", []):
		if item.get("id") == id:
			return item
	return {}

func _run() -> void:
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _i in range(4):
		await process_frame
	var interlude = main.get_node("BiasInterludeContainer")
	interlude.setup(_bias("bias_anchoring"))
	for _i in range(2):
		await process_frame

	expect(interlude.continue_btn.disabled, "A bias interlude requires a judgement before Continue")
	expect(interlude.interactive_container != null, "A bias interlude creates an interaction container")
	var choices: Array[Button] = []
	if interlude.interactive_container:
		for child in interlude.interactive_container.get_children():
			if child is Button:
				choices.append(child)
	expect(choices.size() >= 2, "Anchoring gives the learner at least two meaningful choices")
	if not choices.is_empty():
		choices[0].emit_signal("pressed")
		await process_frame
		expect(not interlude.continue_btn.disabled, "A submitted judgement unlocks the explanation and Continue")

	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("BIAS CONTRACT PASSED")
		quit(0)
	else:
		print("BIAS CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
