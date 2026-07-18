extends Control
## Short prediction-and-feedback moments for cognitive biases.

signal done

var current_bias_name: String = ""
var bias_data: Dictionary = {}
var interactive_container: VBoxContainer = null
var choice_buttons: Array[Button] = []
var resolved: bool = false

@onready var vbox: VBoxContainer = $Panel2/VBox2
@onready var title_label: Label = $Panel2/VBox2/TitleLabel
@onready var desc_label: Label = $Panel2/VBox2/DescriptionLabel
@onready var scenario_label: Label = $Panel2/VBox2/ScenarioLabel
@onready var insight_label: Label = $Panel2/VBox2/InsightLabel
@onready var continue_btn: Button = $Panel2/VBox2/ContinueBtn


func _ready() -> void:
	visible = false
	continue_btn.pressed.connect(_on_continue)


func setup(data: Dictionary) -> void:
	bias_data = data
	current_bias_name = str(data.get("name", ""))
	resolved = false
	choice_buttons.clear()
	_clear_interactive()

	title_label.text = "⬡  CALIBRATE: " + current_bias_name.to_upper()
	desc_label.text = str(data.get("description", ""))
	insight_label.text = "Identify the bias present before the evidence is provided."
	insight_label.add_theme_color_override("font_color", Color(1.0, 0.76, 0.38, 0.9))
	continue_btn.text = "MAKE A JUDGEMENT FIRST"
	continue_btn.disabled = true

	match str(data.get("interlude_type", "")):
		"grid_fade": _render_confirmation_bias(data)
		"price_anchor": _render_anchoring(data)
		"risk_resize": _render_availability(data)
		"frame_flip": _render_framing(data)
		"halo_detach": _render_halo(data)
		"confidence_curve": _render_dunning_kruger(data)
		_: _render_fallback(data)
	_shuffle_choices()

	visible = true
	if GameState.settings.reduced_motion:
		modulate.a = 1.0
		_focus_first_choice()
		return
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3)
	_focus_first_choice()


func _clear_interactive() -> void:
	if interactive_container:
		interactive_container.queue_free()
		interactive_container = null
	scenario_label.text = ""


func _make_interactive_container() -> VBoxContainer:
	interactive_container = VBoxContainer.new()
	interactive_container.add_theme_constant_override("separation", 9)
	interactive_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(interactive_container)
	vbox.move_child(interactive_container, max(vbox.get_child_count() - 2, 0))
	return interactive_container


func _add_choice(text: String, is_calibrated: bool, explanation: String) -> Button:
	var button := Button.new()
	button.text = text
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	button.add_theme_stylebox_override("normal", _choice_style(Color(0.07, 0.10, 0.20, 0.94), Color(0.36, 0.72, 0.94, 0.62)))
	button.add_theme_stylebox_override("hover", _choice_style(Color(0.14, 0.25, 0.34, 0.98), Color(0.36, 0.91, 1.0, 1.0)))
	button.add_theme_stylebox_override("focus", _choice_style(Color(0.16, 0.22, 0.34, 0.98), Color(1.0, 0.76, 0.38, 1.0)))
	button.pressed.connect(_resolve_choice.bind(button, is_calibrated, explanation))
	interactive_container.add_child(button)
	choice_buttons.append(button)
	return button

func _shuffle_choices() -> void:
	# Fisher-Yates shuffle on the choice buttons to prevent position-learning exploits.
	# We must re-order the actual child nodes in the container so the visual order changes.
	var children: Array = []
	for child in interactive_container.get_children():
		if child is Button:
			children.append(child)
	if children.size() < 2:
		return
	# Detach and shuffle
	for child in children:
		interactive_container.remove_child(child)
	children.shuffle()
	for child in children:
		interactive_container.add_child(child)


func _choice_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _resolve_choice(selected: Button, is_calibrated: bool, explanation: String) -> void:
	if resolved:
		return
	resolved = true
	for button in choice_buttons:
		button.disabled = true
	selected.add_theme_stylebox_override("disabled", _choice_style(Color(0.15, 0.30, 0.31, 0.98), Color(0.44, 0.96, 0.76, 1.0)))
	insight_label.text = ("CALIBRATED. " if is_calibrated else "USEFUL MISMATCH. ") + explanation
	insight_label.add_theme_color_override("font_color", Color(0.44, 0.96, 0.76, 0.96))
	continue_btn.disabled = false
	continue_btn.text = "CONFIRM SELECTION — PROCEED"
	continue_btn.grab_focus()


func _render_confirmation_bias(data: Dictionary) -> void:
	scenario_label.text = str(data.get("scenario", ""))
	_make_interactive_container()
	_add_choice(
		"I would mostly notice the late examples, because they fit the story I already believe.",
		false,
		"Confirmation bias makes confirming examples feel more memorable. A fair judgement also checks the on-time examples."
	)
	_add_choice(
		"I would compare late and on-time examples before deciding what the pattern really is.",
		true,
		"Checking disconfirming evidence stops a familiar story from becoming a self-sealing belief."
	)


func _render_anchoring(data: Dictionary) -> void:
	var anchor := int(data.get("anchor_value", 300))
	var sale := int(data.get("sale_value", 150))
	var true_value := int(data.get("true_value", 80))
	scenario_label.text = "WAS $%d  →  NOW $%d" % [anchor, sale]
	_make_interactive_container()
	_add_choice(
		"It must be a good deal: $%d is much lower than $%d." % [sale, anchor],
		false,
		"The original price is an anchor. It makes the sale feel impressive even when the actual value is only about $%d." % true_value
	)
	_add_choice(
		"I need an independent value or comparison before I can judge the deal.",
		true,
		"A price only becomes meaningful when you compare it with relevant evidence, not just the first number shown."
	)


func _render_availability(data: Dictionary) -> void:
	var vivid: Dictionary = data.get("vivid_risk", {})
	var actual: Dictionary = data.get("actual_risk", {})
	scenario_label.text = str(data.get("scenario", "Which risk is actually more common?"))
	_make_interactive_container()
	_add_choice(
		str(vivid.get("name", "The vivid event")),
		false,
		"The vivid event is easier to picture, but the data here gives it about %d deaths a year; %s has about %d." % [int(vivid.get("deaths", 0)), str(actual.get("name", "the other event")), int(actual.get("deaths", 0))]
	)
	_add_choice(
		str(actual.get("name", "The less vivid event")),
		true,
		"The less memorable event is more common in this example. Vividness is not a reliable substitute for base-rate evidence."
	)


func _render_framing(data: Dictionary) -> void:
	scenario_label.text = "FRAME A: " + str(data.get("frame_a", "")) + "\n\nFRAME B: " + str(data.get("frame_b", ""))
	_make_interactive_container()
	_add_choice(
		"These statements describe different medical outcomes.",
		false,
		"The language changes the emotional response, but 90% survival and 10% mortality describe the same numerical outcome."
	)
	_add_choice(
		"These statements describe the same outcome, framed to feel different.",
		true,
		"Framing changes what feels salient. Translate both frames into the same numbers before deciding."
	)


func _render_halo(data: Dictionary) -> void:
	var positive := str(data.get("trait_positive", "famous"))
	var judged := str(data.get("trait_judged", "political opinions"))
	scenario_label.text = "A %s person endorses a candidate. Does this establish their %s?" % [positive.to_lower(), judged.to_lower()]
	_make_interactive_container()
	_add_choice(
		"Yes — success in one area makes their political judgement trustworthy.",
		false,
		"A positive impression can spill into unrelated judgements. Fame or attractiveness is not evidence about political claims."
	)
	_add_choice(
		"No — I would need evidence about the candidate or the political claim itself.",
		true,
		"The relevant evidence concerns the claim, not the celebrity's appealing trait."
	)


func _render_dunning_kruger(data: Dictionary) -> void:
	scenario_label.text = str(data.get("scenario", ""))
	_make_interactive_container()
	_add_choice(
		"After one lesson, confidence alone is enough to show I understand the skill.",
		false,
		"Early confidence can feel persuasive because you have not yet encountered the skill's complexity. Seek feedback and more evidence."
	)
	_add_choice(
		"I would treat my confidence as a hypothesis, then test it through practice and feedback.",
		true,
		"Calibration means comparing how confident you feel with what you can actually do and explain."
	)


func _render_fallback(data: Dictionary) -> void:
	scenario_label.text = str(data.get("scenario", ""))
	_make_interactive_container()
	_add_choice("I will pause and check what evidence would actually support this judgement.", true, "Pausing for relevant evidence is a useful first defence against a snap judgement.")
	_add_choice("I will trust the first feeling that comes to mind.", false, "Fast feelings can be informative, but they are not automatically evidence.")


func _focus_first_choice() -> void:
	if not choice_buttons.is_empty():
		choice_buttons[0].call_deferred("grab_focus")


func _on_continue() -> void:
	if not resolved:
		return
	if GameState.settings.reduced_motion:
		visible = false
		done.emit()
		return
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.finished.connect(_emit_done)


func _emit_done() -> void:
	visible = false
	done.emit()
