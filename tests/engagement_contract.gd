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

	# --- Test 1: Choices are shuffled so the correct answer is not always in the same position ---
	# The exploit: for 6/7 bias types, the calibrated choice is always added second.
	# A student who always clicks the second button gets 6/7 without thinking.
	# We verify that across multiple setups, the calibrated choice is not always at index 1.
	var second_count := 0
	for bias_id in ["bias_confirmation", "bias_anchoring", "bias_availability", "bias_framing", "bias_halo", "bias_dunning_kruger"]:
		interlude.setup(_bias(bias_id))
		for _i in range(3):
			await process_frame
		var choices: Array[Button] = []
		for child in interlude.interactive_container.get_children():
			if child is Button:
				choices.append(child)
		# Find which position has the calibrated answer by pressing each and checking feedback
		for idx in range(choices.size()):
			# Reset by re-setting up
			interlude.setup(_bias(bias_id))
			for _i in range(2):
				await process_frame
			var fresh_choices: Array[Button] = []
			for child in interlude.interactive_container.get_children():
				if child is Button:
					fresh_choices.append(child)
			if idx < fresh_choices.size():
				fresh_choices[idx].emit_signal("pressed")
				await process_frame
				var fb: String = interlude.insight_label.text
				if "CALIBRATED" in fb:
					if idx == 1:
						second_count += 1
					break
	expect(second_count < 6, "Calibrated choice is not always the second option (no blind pattern exploit)")

	# --- Test 2: Feedback includes specific reasoning, not just "correct"/"incorrect" ---
	interlude.setup(_bias("bias_confirmation"))
	for _i in range(3):
		await process_frame
	var choices: Array[Button] = []
	for child in interlude.interactive_container.get_children():
		if child is Button:
			choices.append(child)
	if not choices.is_empty():
		# Press the first choice and check feedback is substantive
		choices[0].emit_signal("pressed")
		await process_frame
		var feedback: String = interlude.insight_label.text
		expect(feedback.length() > 40, "Bias feedback provides substantive explanation, not just a label")
		expect("bias" in feedback.to_lower() or "evidence" in feedback.to_lower() or "check" in feedback.to_lower() or "compare" in feedback.to_lower(), "Bias feedback names the mechanism or the corrective move")

	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("ENGAGEMENT CONTRACT PASSED")
		quit(0)
	else:
		print("ENGAGEMENT CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
