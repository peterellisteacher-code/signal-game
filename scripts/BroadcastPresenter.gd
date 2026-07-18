extends Control
## Argument evaluator: judge validity first, then identify the specific flaw.

signal verdict_resolved(is_clean: bool)
signal verdict_incorrect(chosen: String, expected: String)
signal point_phase_started
signal pointed_correctly(fallacy_name: String)
signal pointed_incorrectly
signal request_nudge(tier: int)
signal lens_requested
signal broadcast_failed(item_id: String, reason: String)

var current_data: Dictionary = {}
var current_id: String = ""
var current_reveal: Dictionary = {}
var current_status: String = "fallacious"
var nudge_tier: int = 0
var chunks: Array[Control] = []
var correct_chunk_indices: Array[int] = []
var awaiting_verdict: bool = true
var pointing_enabled: bool = false
var is_input_locked: bool = false

@onready var panel_container: VBoxContainer = $PanelContainer
@onready var shape_label: Label = $ShapeLabel
@onready var scan_prompt: Label = $ScanPrompt
@onready var hint_label: Label = $HintLabel
@onready var verdict_bar: HBoxContainer = $VerdictBar
@onready var holds_btn: Button = $VerdictBar/HoldsBtn
@onready var corrupted_btn: Button = $VerdictBar/CorruptedBtn
@onready var lens_btn: Button = $VerdictBar/LensBtn


func _ready() -> void:
	holds_btn.pressed.connect(submit_verdict.bind("holds"))
	corrupted_btn.pressed.connect(submit_verdict.bind("corrupted"))
	lens_btn.pressed.connect(_on_lens_pressed)


func setup(data: Dictionary) -> void:
	current_data = data
	current_id = str(data.get("id", ""))
	current_reveal = data.get("reveal", {})
	current_status = str(data.get("reasoning_status", "fallacious"))
	nudge_tier = 0
	awaiting_verdict = true
	pointing_enabled = false
	is_input_locked = false
	correct_chunk_indices.clear()
	hint_label.visible = false
	_clear_panels()

	if current_status != "clean" and current_status != "fallacious":
		_emit_broadcast_failed_deferred("Unknown reasoning_status")
		return

	var shape := str(data.get("shape", "exchange"))
	shape_label.text = _shape_label_text(shape)
	scan_prompt.text = "SCAN THE ARGUMENT: does the conclusion follow from the premises, or is the reasoning fallacious?"
	_set_verdict_controls(true)

	if current_status == "clean":
		_show_clean_broadcast(data)
		return

	var panels: Array = data.get("panels", [])
	match shape:
		"exchange":
			_create_exchange_panels(panels, int(data.get("break_target", -1)))
		"sentence", "chain":
			_create_text_with_break_zone(panels, data.get("break_zone", []))
		_:
			_emit_broadcast_failed_deferred("Unknown broadcast shape")


func submit_verdict(choice: String) -> void:
	if not awaiting_verdict or is_input_locked:
		return
	var expected := "holds" if current_status == "clean" else "corrupted"
	if choice != expected:
		nudge_tier += 1
		verdict_incorrect.emit(choice, expected)
		request_nudge.emit(nudge_tier)
		return

	awaiting_verdict = false
	_set_verdict_controls(false)
	if current_status == "clean":
		is_input_locked = true
		scan_prompt.text = "VALID ARGUMENT. The conclusion follows from the premises offered."
		verdict_resolved.emit(true)
		return

	pointing_enabled = true
	scan_prompt.text = "FALLACY DETECTED. Identify the specific premise or inference where the argument fails."
	_set_chunks_enabled(true)
	point_phase_started.emit()
	verdict_resolved.emit(false)
	_focus_first_chunk()


func unlock_input() -> void:
	is_input_locked = false


func show_archive_unavailable() -> void:
	current_data.clear()
	current_id = ""
	current_reveal.clear()
	awaiting_verdict = false
	pointing_enabled = false
	is_input_locked = true
	correct_chunk_indices.clear()
	_clear_panels()
	shape_label.text = "SIGNAL ARCHIVE"
	scan_prompt.text = "ARCHIVE UNAVAILABLE"
	hint_label.text = "No arguments could be loaded. Restart SIGNAL; if this continues, tell your teacher."
	hint_label.visible = true
	holds_btn.disabled = true
	corrupted_btn.disabled = true
	lens_btn.disabled = true
	verdict_bar.visible = false


func _show_clean_broadcast(data: Dictionary) -> void:
	var panels: Array = data.get("panels", [])
	if panels.is_empty():
		_emit_broadcast_failed_deferred("Clean broadcast has no argument text")
		return
	var text := str(panels[0].get("text", ""))
	if text.strip_edges().is_empty():
		_emit_broadcast_failed_deferred("Clean broadcast has empty argument text")
		return
	var readonly := _make_readonly_argument(text)
	panel_container.add_child(readonly)
	chunks.append(readonly)


func _create_exchange_panels(panels: Array, target_idx: int) -> void:
	if panels.size() < 2 or target_idx < 0 or target_idx >= panels.size():
		_emit_broadcast_failed_deferred("Exchange broadcast has no valid target panel")
		return
	correct_chunk_indices = [target_idx]
	# Exchange: side-by-side speaker panels to communicate dialogue structure
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in range(panels.size()):
		var chunk := _make_exchange_button(panels[i], i)
		row.add_child(chunk)
		chunks.append(chunk)
	panel_container.add_child(row)
	_set_chunks_enabled(false)


func _create_text_with_break_zone(panels: Array, raw_zone: Variant) -> void:
	if panels.is_empty():
		_emit_broadcast_failed_deferred("Text broadcast has no argument text")
		return
	var text := str(panels[0].get("text", ""))
	if not (raw_zone is Array) or raw_zone.size() != 2:
		_emit_broadcast_failed_deferred("Text broadcast has no break_zone")
		return
	var start := int(raw_zone[0])
	var end := int(raw_zone[1])
	if start < 0 or end > text.length() or start >= end:
		_emit_broadcast_failed_deferred("Invalid break_zone")
		return
	if not _is_word_boundary(text, start) or not _is_word_boundary(text, end):
		_emit_broadcast_failed_deferred("break_zone splits a word")
		return

	var segments: Array[String] = []
	if start > 0:
		segments.append(text.substr(0, start))
	var target_idx := segments.size()
	segments.append(text.substr(start, end - start))
	if end < text.length():
		var trailing := text.substr(end)
		# Merge tiny punctuation-only trailing fragments into the target
		# so a lone "." never becomes a separate clickable distractor
		if trailing.strip_edges().length() <= 12 and _is_punctuation_only(trailing):
			segments[target_idx] += trailing
		else:
			segments.append(trailing)
	if segments.size() < 2:
		_emit_broadcast_failed_deferred("break_zone leaves no meaningful alternative")
		return

	correct_chunk_indices = [target_idx]
	var shape := str(current_data.get("shape", "sentence"))
	var is_chain := shape == "chain"

	# Chain: add visible link indicators between steps to communicate sequential reasoning
	if is_chain:
		var chain_container := VBoxContainer.new()
		chain_container.add_theme_constant_override("separation", 8)
		chain_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for i in range(segments.size()):
			var chunk := _make_text_button(segments[i], i)
			chain_container.add_child(chunk)
			chunks.append(chunk)
			if i < segments.size() - 1:
				var link := Label.new()
				link.text = "  ↓  then  ↓  "
				link.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				link.add_theme_font_size_override("font_size", 13)
				link.add_theme_color_override("font_color", Color(1.0, 0.76, 0.38, 0.55))
				link.mouse_filter = Control.MOUSE_FILTER_IGNORE
				chain_container.add_child(link)
		panel_container.add_child(chain_container)
	else:
		# Sentence: compact clause buttons stacked vertically
		for i in range(segments.size()):
			var chunk := _make_text_button(segments[i], i)
			panel_container.add_child(chunk)
			chunks.append(chunk)
	_set_chunks_enabled(false)


func _is_word_boundary(text: String, index: int) -> bool:
	if index <= 0 or index >= text.length():
		return true
	return not _is_word_char(text.substr(index - 1, 1)) or not _is_word_char(text.substr(index, 1))


func _is_word_char(character: String) -> bool:
	return character.is_valid_identifier() or character == "'"


func _is_punctuation_only(text: String) -> bool:
	for i in range(text.length()):
		var c := text.substr(i, 1)
		if c != " " and c != "." and c != "," and c != "!" and c != "?" and c != ";" and c != ":" and c != "'" and c != "\"":
			return false
	return true


func _make_readonly_argument(text: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 96)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.20, 0.33, 0.48, 0.92), Color(0.34, 0.78, 0.94, 0.72), 2))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 21)
	label.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	margin.add_child(label)
	panel.add_child(margin)
	return panel


func _make_exchange_button(panel_data: Dictionary, idx: int) -> Button:
	var speaker := str(panel_data.get("speaker", "hex"))
	var glyph := _speaker_glyph(speaker)
	var button := Button.new()
	button.text = glyph + "  " + str(panel_data.get("text", ""))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(0, 86)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	_apply_chunk_styles(button, _speaker_color(speaker))
	button.pressed.connect(_on_chunk_pressed.bind(idx))
	button.tooltip_text = "Select this argument"
	# Speaker identity as a distinct visual element (readable by tests and screen readers)
	var speaker_label := Label.new()
	speaker_label.name = "speaker_label"
	speaker_label.text = glyph
	speaker_label.add_theme_font_size_override("font_size", 24)
	speaker_label.add_theme_color_override("font_color", _speaker_color(speaker))
	speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speaker_label.set_meta("speaker", speaker)
	button.add_child(speaker_label)
	speaker_label.position = Vector2(12, 8)
	return button


func _make_text_button(text: String, idx: int) -> Button:
	var button := Button.new()
	button.text = text.strip_edges()
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(0, 66)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	_apply_chunk_styles(button, Color(0.35, 0.70, 0.92))
	button.pressed.connect(_on_chunk_pressed.bind(idx))
	button.tooltip_text = "Select this reasoning segment"
	return button


func _apply_chunk_styles(button: Button, accent: Color) -> void:
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.055, 0.075, 0.16, 0.94), Color(accent.r, accent.g, accent.b, 0.62), 2))
	button.add_theme_stylebox_override("hover", _panel_style(Color(accent.r, accent.g, accent.b, 0.19), Color(accent.r, accent.g, accent.b, 1.0), 2))
	button.add_theme_stylebox_override("focus", _panel_style(Color(0.13, 0.22, 0.34, 0.98), Color(1.0, 0.82, 0.36, 1.0), 3))
	button.add_theme_stylebox_override("disabled", _panel_style(Color(0.055, 0.075, 0.16, 0.82), Color(0.40, 0.48, 0.62, 0.36), 1))


func _panel_style(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.border_width_left = border_width
	style.border_width_right = border_width
	style.border_width_top = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 13
	style.content_margin_bottom = 13
	return style


func _set_verdict_controls(enabled: bool) -> void:
	verdict_bar.visible = true
	holds_btn.visible = enabled
	corrupted_btn.visible = enabled
	lens_btn.visible = not enabled and current_status == "fallacious" and pointing_enabled
	holds_btn.disabled = not enabled
	corrupted_btn.disabled = not enabled
	lens_btn.disabled = not lens_btn.visible
	if enabled:
		holds_btn.grab_focus()


func _set_chunks_enabled(enabled: bool) -> void:
	for chunk in chunks:
		if chunk is Button:
			chunk.disabled = not enabled
			chunk.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE


func _focus_first_chunk() -> void:
	for chunk in chunks:
		if chunk is Button:
			chunk.call_deferred("grab_focus")
			return


func _on_chunk_pressed(idx: int) -> void:
	if awaiting_verdict or not pointing_enabled or is_input_locked:
		return
	is_input_locked = true
	if correct_chunk_indices.has(idx):
		pointed_correctly.emit(str(current_reveal.get("name", "Broken reasoning")))
		return
	pointed_incorrectly.emit()
	nudge_tier += 1
	request_nudge.emit(nudge_tier)
	is_input_locked = false


func _on_lens_pressed() -> void:
	if awaiting_verdict or not pointing_enabled or is_input_locked:
		return
	nudge_tier += 1
	lens_requested.emit()
	request_nudge.emit(nudge_tier)


func show_nudge(tier: int) -> void:
	var hints: Array = current_data.get("hints", [])
	var wrong_feedback := str(current_data.get("wrong_feedback", ""))
	hint_label.visible = true
	hint_label.modulate.a = 1.0

	if awaiting_verdict:
		if current_status == "clean":
			hint_label.text = "A sound argument can still sound ordinary. Ask whether the reason actually supports its conclusion."
		else:
			hint_label.text = "Confidence is not support. Look for the moment where the conclusion outruns the evidence."
		_pulse_verdict_buttons()
		return

	if tier == 1:
		hint_label.text = wrong_feedback if not wrong_feedback.is_empty() else "That segment may be debatable, but it is not the exact inference that breaks this argument."
		_pulse_correct_chunks()
	elif tier == 2:
		hint_label.text = str(hints[0]) if not hints.is_empty() else "Compare the evidence offered with the conclusion drawn. What extra step is being assumed?"
	elif tier >= 3:
		hint_label.text = str(hints[1]) if hints.size() > 1 else "The fracture is highlighted. Read that part as a claim: does it actually follow?"
		_highlight_correct_chunks()


func _pulse_verdict_buttons() -> void:
	if GameState.settings.reduced_motion:
		return
	for button in [holds_btn, corrupted_btn]:
		var tween := create_tween()
		tween.tween_property(button, "modulate", Color(1.0, 0.88, 0.60, 1.0), 0.12)
		tween.tween_property(button, "modulate", Color.WHITE, 0.30)


func _pulse_correct_chunks() -> void:
	if GameState.settings.reduced_motion:
		return
	for index in correct_chunk_indices:
		if index >= 0 and index < chunks.size() and chunks[index] is Button:
			var chunk := chunks[index] as Button
			var tween := create_tween()
			tween.tween_property(chunk, "modulate", Color(1.0, 0.88, 0.60, 1.0), 0.16)
			tween.tween_property(chunk, "modulate", Color.WHITE, 0.40)


func _highlight_correct_chunks() -> void:
	for index in correct_chunk_indices:
		if index >= 0 and index < chunks.size() and chunks[index] is Button:
			var chunk := chunks[index] as Button
			chunk.add_theme_stylebox_override("normal", _panel_style(Color(0.12, 0.30, 0.30, 0.98), Color(0.44, 0.96, 0.76, 1.0), 3))
			chunk.add_theme_color_override("font_color", Color(1.0, 1.0, 0.92))


func _clear_panels() -> void:
	for child in panel_container.get_children():
		child.queue_free()
	chunks.clear()


func _emit_broadcast_failed_deferred(reason: String) -> void:
	call_deferred("_emit_broadcast_failed", reason)


func _emit_broadcast_failed(reason: String) -> void:
	broadcast_failed.emit(current_id, reason)


func _speaker_color(speaker: String) -> Color:
	match speaker:
		"hex": return Color(0.20, 0.60, 0.80)  # Steel blue — analytical precision
		"tri": return Color(0.80, 0.53, 0.20)  # Amber — assertion and challenge
		_: return Color(0.20, 0.80, 0.60)  # Teal — synthesis and framing


func _speaker_glyph(speaker: String) -> String:
	match speaker:
		"hex": return "◇"
		"tri": return "△"
		_: return "○"


func _shape_label_text(shape: String) -> String:
	match shape:
		"exchange": return "TWO VOICES • TRACE THE REASONING"
		"sentence": return "ONE CLAIM • TEST ITS SUPPORT"
		"chain": return "CHAIN OF REASONS • TEST THE LINKS"
	return "ARGUMENT SCAN"
