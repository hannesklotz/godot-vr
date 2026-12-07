
# ==================================================
# Project: EduQuestVR
# Module: LearningTask
# Description: Generic educational task abstraction
# Version: Phase 3D
# ==================================================

class_name LearningTask
extends RefCounted


# ==================================================
# Task states
# ==================================================

enum TaskState {
	NOT_STARTED,
	IN_PROGRESS,
	COMPLETED,
	CANCELLED
}


# ==================================================
# Task metadata
# ==================================================

var task_id: String = ""
var station_id: String = ""
var task_type: String = ""
var title: String = ""
var description: String = ""
var learning_objective: String = ""

var difficulty_level: int = 1
var estimated_duration: int = 5


# ==================================================
# Runtime information
# ==================================================

var current_state: TaskState = TaskState.NOT_STARTED

var total_attempts: int = 0

var started_at_ms: int = 0
var finished_at_ms: int = 0


# ==================================================
# Load metadata
# ==================================================

func load_data(data: Dictionary) -> bool:

	task_id = str(data.get("task_id", ""))
	station_id = str(data.get("station_id", ""))
	task_type = str(data.get("task_type", ""))
	title = str(data.get("title", ""))
	description = str(data.get("description", ""))
	learning_objective = str(
		data.get("learning_objective", "")
	)

	difficulty_level = int(
		data.get("difficulty_level", 1)
	)

	estimated_duration = int(
		data.get("estimated_duration", 5)
	)

	if task_id.is_empty() or station_id.is_empty():

		push_error("[LearningTask] Invalid task metadata")

		return false

	return true


# ==================================================
# Start task
# ==================================================

func start_task() -> bool:

	if current_state != TaskState.NOT_STARTED:
		return false

	total_attempts = 0

	started_at_ms = Time.get_ticks_msec()
	finished_at_ms = 0

	current_state = TaskState.IN_PROGRESS

	print("[LearningTask] Started: ", task_id)

	return true


# ==================================================
# Complete task
# ==================================================

func complete_task() -> bool:

	if current_state != TaskState.IN_PROGRESS:
		return false

	finished_at_ms = Time.get_ticks_msec()

	current_state = TaskState.COMPLETED

	print("[LearningTask] Completed: ", task_id)

	return true


# ==================================================
# Cancel task
# ==================================================

func cancel_task() -> bool:

	if current_state != TaskState.IN_PROGRESS:
		return false

	finished_at_ms = Time.get_ticks_msec()

	current_state = TaskState.CANCELLED

	print("[LearningTask] Cancelled: ", task_id)

	return true


# ==================================================
# State information
# ==================================================

func is_in_progress() -> bool:

	return current_state == TaskState.IN_PROGRESS


func is_completed() -> bool:

	return current_state == TaskState.COMPLETED


func get_state_name() -> String:

	return TaskState.keys()[current_state]


# ==================================================
# Duration
# ==================================================

func get_duration_seconds() -> float:

	if current_state == TaskState.NOT_STARTED:
		return 0.0

	var end_time: int = finished_at_ms

	if current_state == TaskState.IN_PROGRESS:
		end_time = Time.get_ticks_msec()

	return float(end_time - started_at_ms) / 1000.0


# ==================================================
# Assessment information
# ==================================================

func get_result() -> Dictionary:

	return {
		"task_id": task_id,
		"station_id": station_id,
		"task_type": task_type,
		"state": get_state_name(),
		"total_attempts": total_attempts,
		"duration_seconds": get_duration_seconds()
	}
