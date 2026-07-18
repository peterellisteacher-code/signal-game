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
	var presenter = load("res://scripts/BroadcastPresenter.gd").new()
	expect(presenter._shape_label_text("exchange") == "TWO VOICES • TRACE THE REASONING", "Exchange label does not reveal that an argument breaks before the verdict")
	expect(presenter._shape_label_text("sentence") == "ONE CLAIM • TEST ITS SUPPORT", "Sentence label does not reveal that a claim is unjustified before the verdict")
	expect(presenter._shape_label_text("chain") == "CHAIN OF REASONS • TEST THE LINKS", "Chain label does not reveal an overreach before the verdict")
	presenter.free()
	var scene_file := FileAccess.open("res://scenes/main.tscn", FileAccess.READ)
	var scene_text := scene_file.get_as_text()
	expect("Identify the premise or inference where the argument fails." in scene_text, "Title copy instructs the learner to locate the specific failing premise or inference")
	expect(not "corrupted by 12 broken arguments" in scene_text, "Title copy does not pre-announce that every broadcast is broken")
	expect(not "Restore reality" in scene_text, "Title copy avoids vague game-world metaphor in favour of logical terminology")
	if failures.is_empty():
		print("VERDICT NEUTRALITY CONTRACT PASSED")
		quit(0)
	else:
		print("VERDICT NEUTRALITY CONTRACT FAILED: %d failure(s)" % failures.size())
		quit(1)
