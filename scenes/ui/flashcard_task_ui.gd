
# ==================================================
# Project: EduQuestVR
# Module: FlashcardTaskUI
# Description: Reusable multiple-choice task interface
# Version: Phase 3D
# ==================================================

class_name FlashcardTaskUI
extends CanvasLayer


# ==================================================
# User action signals
# ==================================================

signal answer_submitted(answer_index: int)
signal next_requested
signal cancel_requested
signal finish_requested


# ==================================================
# Node references
# ==================================================

@onready var ui_root: Control = $UIRoot

@onready var title_label: Label = \
	$UIRoot/CenterContainer/MainPanel/ContentMargin/Content/TitleLabel

@onready var progress_label: Label = \
	$UIRoot/CenterContainer/MainPanel/ContentMargin/Content/ProgressLabel

@onready var progress_bar: ProgressBar = \
	$UIRoot/CenterContainer/MainPanel/ContentMargin/Content/ProgressBar

@onready var question_label: Label = \
	$UIRoot/CenterContainer/MainPanel/ContentMargin/Content/QuestionLabel

@onready var answers_container: VBoxContainer = \
	$UIRoot/CenterContainer/MainPanel/ContentMargin/Content/Answers

@onready var feedback_label: Label = \
	$UIRoot/CenterContainer/MainPanel/ContentMargin/Content/FeedbackLabel

@onready var cancel_button: Button = \
	$UIRoot/CenterContainer/MainPanel/ContentMargin/Content/ButtonRow/CancelButton

@onready var submit_button: Button = \
	$UIRoot/CenterContainer/MainPanel/ContentMargin/Content/ButtonRow/SubmitButton

@onready var next_button: Button = \
	$UIRoot/CenterContainer/MainPanel/ContentMargin/Content/ButtonRow/NextButton


# ==================================================
# Runtime state
# ==================================================

var answer_buttons: Array[Button] = []

var answer_group: ButtonGroup = ButtonGroup.new()

var selected_answer: int = -1

var summary_visible: bool = false


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	answer_buttons = [
		answers_container.get_node("AnswerA") as Button,
		answers_container.get_node("AnswerB") as Button,
		answers_container.get_node("AnswerC") as Button,
		answers_container.get_node("AnswerD") as Button
	]

	answer_group.allow_unpress = false

	for index in range(answer_buttons.size()):

		var button: Button = answer_buttons[index]

		button.toggle_mode = true
		button.button_group = answer_group

		button.pressed.connect(
			_on_answer_selected.bind(index)
		)

	submit_button.pressed.connect(_on_submit_pressed)
	next_button.pressed.connect(_on_next_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)

	close_task()

	print("[EduQuestVR] FlashcardTaskUI initialized")


# ==================================================
# Display question
# ==================================================

func show_question(
	task_title: String,
	question: Dictionary,
	question_number: int,
	question_count: int
) -> void:

	summary_visible = false

	selected_answer = -1

	title_label.text = task_title

	progress_label.text = "Question %d / %d" % [
		question_number,
		question_count
	]

	progress_bar.value = (
		float(question_number)
		/ float(question_count)
	) * 100.0

	question_label.text = str(question["question"])

	answers_container.show()

	var answers: Array = question["answers"]

	var letters: Array[String] = ["A", "B", "C", "D"]

	for index in range(answer_buttons.size()):

		var button: Button = answer_buttons[index]

		button.text = letters[index] + " - " + str(answers[index])

		button.disabled = false

		button.set_pressed_no_signal(false)

	feedback_label.text = "Select an answer."

	feedback_label.modulate = Color.WHITE

	cancel_button.show()

	submit_button.show()
	submit_button.disabled = true

	next_button.hide()
	next_button.disabled = false
	next_button.text = "Next Question"

	ui_root.show()


# ==================================================
# Answer selection
# ==================================================

func _on_answer_selected(index: int) -> void:

	if summary_visible:
		return

	if not ui_root.visible:
		return

	selected_answer = index

	submit_button.disabled = false


# ==================================================
# Submit answer
# ==================================================

func _on_submit_pressed() -> void:

	if selected_answer < 0:
		return

	if submit_button.disabled:
		return

	submit_button.disabled = true

	answer_submitted.emit(selected_answer)


# ==================================================
# Display feedback
# ==================================================

func show_feedback(
	result: Dictionary,
	is_last_question: bool
) -> void:

	if not bool(result.get("valid", false)):

		submit_button.disabled = selected_answer < 0

		return

	if bool(result.get("correct", false)):

		feedback_label.text = (
			"Correct! "
			+ str(result.get("explanation", ""))
		)

		feedback_label.modulate = Color("#50CF99")

		for button in answer_buttons:
			button.disabled = true

		submit_button.hide()

		if is_last_question:
			next_button.text = "Show Result"
		else:
			next_button.text = "Next Question"

		next_button.show()

	else:

		feedback_label.text = \
			"Incorrect answer. Please try again."

		feedback_label.modulate = Color("#FF7777")

		for button in answer_buttons:
			button.set_pressed_no_signal(false)

		selected_answer = -1

		submit_button.disabled = true


# ==================================================
# Display task summary
# ==================================================

func show_summary(result: Dictionary) -> void:

	summary_visible = true

	title_label.text = "Learning Task Completed"

	progress_label.text = "All questions solved"

	progress_bar.value = 100.0

	answers_container.hide()

	question_label.text = (
		"Correct answers: %d / %d\n"
		+ "First-attempt accuracy: %.0f%%\n"
		+ "Total attempts: %d\n"
		+ "Incorrect attempts: %d\n"
		+ "Duration: %.1f seconds"
	) % [
		int(result.get("correct_answers", 0)),
		int(result.get("question_count", 0)),
		float(result.get("first_try_accuracy", 0.0)),
		int(result.get("total_attempts", 0)),
		int(result.get("incorrect_answers", 0)),
		float(result.get("duration_seconds", 0.0))
	]

	feedback_label.text = \
		"Congratulations! You completed the learning task."

	feedback_label.modulate = Color("#50CF99")

	cancel_button.hide()
	submit_button.hide()

	next_button.text = "Return to Learning Lab"
	next_button.disabled = false
	next_button.show()

	ui_root.show()


# ==================================================
# Next or finish
# ==================================================

func _on_next_pressed() -> void:

	if summary_visible:

		finish_requested.emit()

	else:

		next_requested.emit()


# ==================================================
# Cancel
# ==================================================

func _on_cancel_pressed() -> void:

	cancel_requested.emit()


# ==================================================
# Escape key
# ==================================================

func _input(event: InputEvent) -> void:

	if not ui_root.visible:
		return

	if event is InputEventKey:

		if event.pressed and not event.echo:

			if event.keycode == KEY_ESCAPE:

				get_viewport().set_input_as_handled()

				if summary_visible:
					finish_requested.emit()
				else:
					cancel_requested.emit()


# ==================================================
# Close task interface
# ==================================================

func close_task() -> void:

	ui_root.hide()

	selected_answer = -1

	summary_visible = false


func is_task_visible() -> bool:

	return ui_root.visible
