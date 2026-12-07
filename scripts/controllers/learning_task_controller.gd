
# ==================================================
# Project: EduQuestVR
# Module: LearningTaskController
# Description: Station-specific task orchestration
# Version: Phase 3E
# ==================================================

class_name LearningTaskController
extends Node


# ==================================================
# Configuration
# ==================================================

@export var session_controller: LearningSessionController

@export var flashcard_ui: FlashcardTaskUI


# ==================================================
# Signals
# ==================================================

signal task_started(task_id: String)

signal task_completed(result: Dictionary)

signal task_cancelled(task_id: String)


# ==================================================
# Runtime state
# ==================================================

var active_task: FlashcardTask = null

var active_station: LearningStation = null


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	if session_controller == null:

		push_error("[LearningTask] Session controller missing")

		return

	if flashcard_ui == null:

		push_error("[LearningTask] Flashcard UI missing")

		return

	session_controller.task_requested.connect(
		_on_task_requested
	)

	session_controller.session_ended.connect(
		_on_session_ended
	)

	flashcard_ui.answer_submitted.connect(
		_on_answer_submitted
	)

	flashcard_ui.next_requested.connect(
		_on_next_requested
	)

	flashcard_ui.cancel_requested.connect(
		_on_cancel_requested
	)

	flashcard_ui.finish_requested.connect(
		_on_finish_requested
	)

	print("[LearningTaskController] Initialized")


# ==================================================
# Load JSON task data
# ==================================================

func load_task_file(path: String) -> Dictionary:

	if path.strip_edges().is_empty():

		push_error("[LearningTask] Task file path is empty")

		return {}

	if not FileAccess.file_exists(path):

		push_error("[LearningTask] File not found: " + path)

		return {}

	var file: FileAccess = FileAccess.open(
		path,
		FileAccess.READ
	)

	if file == null:

		push_error("[LearningTask] Cannot open task file: " + path)

		return {}

	var content: String = file.get_as_text()

	file.close()

	var json: JSON = JSON.new()

	var error: Error = json.parse(content)

	if error != OK:

		push_error(
			"[LearningTask] JSON error in " +
			path +
			" | Line: " +
			str(json.get_error_line()) +
			" | " +
			json.get_error_message()
		)

		return {}

	if not json.data is Dictionary:

		push_error("[LearningTask] Invalid JSON structure")

		return {}

	return json.data


# ==================================================
# Start requested learning task
# ==================================================

func _on_task_requested(station: LearningStation) -> void:

	if active_task != null:

		print("[LearningTask] Task already active")

		return

	if not is_instance_valid(station):

		return

	if not station.is_active():

		return

	if session_controller.get_active_station() != station:

		return

	# Phase 3E: Obtain task file from active station

	var selected_task_file: String = station.get_task_file()
	
	if not station.has_task_file():

		push_error(
			"[LearningTask] Missing task file for station: " +
			station.object_id +
			" | Path: " +
			selected_task_file
		)

		station.cancel_station()

		return

	print(
		"[LearningTask] Loading task for: ",
		station.object_id,
		" | File: ",
		selected_task_file
	)

	var data: Dictionary = load_task_file(
		selected_task_file
	)

	if data.is_empty():

		station.cancel_station()

		return

	# Validate station assignment

	if str(data.get("station_id", "")) != station.object_id:

		push_warning(
			"[LearningTask] Task station ID mismatch: " +
			station.object_id
		)

		station.cancel_station()

		return

	# Validate task type

	if station.task_type != "flashcard":

		push_warning("[LearningTask] Unsupported task type")

		station.cancel_station()

		return

	if str(data.get("task_type", "")) != station.task_type:

		push_warning("[LearningTask] JSON task type mismatch")

		station.cancel_station()

		return

	# Create task instance

	var task: FlashcardTask = FlashcardTask.new()

	if not task.load_data(data):

		push_error("[LearningTask] Invalid task data")

		station.cancel_station()

		return

	if not task.start_task():

		station.cancel_station()

		return

	active_task = task

	active_station = station

	session_controller.learning_ui.close_station()

	display_current_question()

	task_started.emit(active_task.task_id)

	print(
		"[LearningTaskController] Task started: ",
		active_task.task_id
	)


# ==================================================
# Display current question
# ==================================================

func display_current_question() -> void:

	if active_task == null:
		return

	flashcard_ui.show_question(
		active_task.title,
		active_task.get_current_question(),
		active_task.get_question_number(),
		active_task.get_question_count()
	)


# ==================================================
# Process submitted answer
# ==================================================

func _on_answer_submitted(answer_index: int) -> void:

	if active_task == null:
		return

	var result: Dictionary = \
		active_task.submit_answer(answer_index)

	var is_last_question: bool = (
		active_task.get_question_number()
		== active_task.get_question_count()
	)

	flashcard_ui.show_feedback(
		result,
		is_last_question
	)


# ==================================================
# Continue learning task
# ==================================================

func _on_next_requested() -> void:

	if active_task == null:
		return

	if not active_task.next_question():
		return

	if active_task.is_completed():

		flashcard_ui.show_summary(
			active_task.get_result()
		)

	else:

		display_current_question()


# ==================================================
# Complete learning session
# ==================================================

func _on_finish_requested() -> void:

	if active_task == null:
		return

	if not active_task.is_completed():
		return

	if not is_instance_valid(active_station):
		return

	var result: Dictionary = active_task.get_result()

	var station: LearningStation = active_station

	# Clear task references before station signals execute

	active_task = null
	active_station = null

	flashcard_ui.close_task()

	if not station.complete_station():

		push_error("[LearningTask] Station completion failed")

		if station.is_active():
			station.cancel_station()

		return

	task_completed.emit(result)

	print("[LearningTaskController] Task result: ", result)


# ==================================================
# Cancel learning task
# ==================================================

func _on_cancel_requested() -> void:

	if active_task == null:
		return

	var station: LearningStation = active_station

	var cancelled_task_id: String = active_task.task_id

	active_task.cancel_task()

	active_task = null
	active_station = null

	flashcard_ui.close_task()

	if is_instance_valid(station) and station.is_active():

		station.cancel_station()

	task_cancelled.emit(cancelled_task_id)

	print(
		"[LearningTaskController] Task cancelled: ",
		cancelled_task_id
	)


# ==================================================
# External session termination
# ==================================================

func _on_session_ended(station: LearningStation) -> void:

	if active_station != station:
		return

	if active_task != null:

		if active_task.is_in_progress():
			active_task.cancel_task()

	active_task = null
	active_station = null

	flashcard_ui.close_task()
