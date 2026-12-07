
# ==================================================
# Project: EduQuestVR
# Module: LearningStation
# Description: Educational station with state machine
# Version: Phase 3B
# ==================================================

class_name LearningStation
extends InteractiveObject


# ==================================================
# Station states
# ==================================================

enum StationState {
	LOCKED,
	AVAILABLE,
	ACTIVE,
	COMPLETED
}


# ==================================================
# Educational metadata
# ==================================================

@export_group("Learning Station")

@export var station_title: String = "Learning Station"

@export_multiline var station_description: String = \
	"Description of the learning station."

@export_multiline var learning_objective: String = \
	"Define the learning objective here."


# ==================================================
# Task configuration
# ==================================================

@export_group("Learning Task")

@export_enum(
	"flashcard",
	"explore",
	"classification",
	"simulation"
)
var task_type: String = "flashcard"

@export_range(1, 5, 1)
var difficulty_level: int = 1

@export_range(1, 60, 1)
var estimated_duration: int = 5

@export_file("*.json")
var task_file: String = ""

# ==================================================
# State configuration
# ==================================================

@export_group("Station State")

@export var initial_state: StationState = \
	StationState.AVAILABLE

@export_group("Station Progression")

@export var prerequisite_station_ids: Array[String] = []

var _current_state: StationState = \
	StationState.LOCKED

var _available_hint: String


# ==================================================
# Node references
# ==================================================

@onready var station_visual: StationVisual = \
	$StationVisual


# ==================================================
# Lifecycle signals
# ==================================================

signal station_activated(station: LearningStation)

signal station_unlocked(station: LearningStation)

signal station_completed(station: LearningStation)

signal station_cancelled(station: LearningStation)

signal station_reset(station: LearningStation)

signal state_changed(
	station: LearningStation,
	previous_state: StationState,
	new_state: StationState
)


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	# Synchronize inherited display name
	display_name = station_title

	# Preserve the configured interaction hint
	_available_hint = interaction_hint

	# Execute base-class initialization
	super._ready()

	# Initialize station state
	_current_state = initial_state

	# Synchronize HUD and visual appearance
	update_station_presentation()

	print(
		"[EduQuestVR] Learning station initialized: ",
		object_id,
		" | State: ",
		get_state_name()
	)


# ==================================================
# State information
# ==================================================

func get_current_state() -> StationState:

	return _current_state


func get_state_name() -> String:

	return StationState.keys()[_current_state]


func is_locked() -> bool:

	return _current_state == StationState.LOCKED


func is_available() -> bool:

	return _current_state == StationState.AVAILABLE


func is_active() -> bool:

	return _current_state == StationState.ACTIVE


func is_completed() -> bool:

	return _current_state == StationState.COMPLETED


# ==================================================
# Validate state transitions
# ==================================================

func is_valid_transition(
	new_state: StationState
) -> bool:

	match _current_state:

		StationState.LOCKED:

			return new_state == StationState.AVAILABLE

		StationState.AVAILABLE:

			return new_state == StationState.ACTIVE

		StationState.ACTIVE:

			return (
				new_state == StationState.COMPLETED
				or
				new_state == StationState.AVAILABLE
			)

		StationState.COMPLETED:

			return false

	return false


# ==================================================
# Internal state transition
# ==================================================

func _change_state(
	new_state: StationState
) -> bool:

	if not is_valid_transition(new_state):

		print(
			"[EduQuestVR] Invalid transition rejected: ",
			object_id,
			" | ",
			get_state_name(),
			" -> ",
			StationState.keys()[new_state]
		)

		return false

	var previous_state: StationState = _current_state

	_current_state = new_state

	update_station_presentation()

	print(
		"[EduQuestVR] State changed: ",
		object_id,
		" | ",
		StationState.keys()[previous_state],
		" -> ",
		get_state_name()
	)

	state_changed.emit(
		self,
		previous_state,
		_current_state
	)

	return true


# ==================================================
# Unlock station
# ==================================================

func unlock() -> bool:

	if not _change_state(StationState.AVAILABLE):

		return false

	station_unlocked.emit(self)

	return true


# ==================================================
# Start station
# ==================================================

func start_station() -> bool:

	if not interaction_enabled:

		return false

	if not _change_state(StationState.ACTIVE):

		return false

	print_station_information()

	station_activated.emit(self)

	return true


# ==================================================
# Complete station
# ==================================================

func complete_station() -> bool:

	if not _change_state(StationState.COMPLETED):

		return false

	print(
		"[EduQuestVR] Station completed: ",
		object_id
	)

	station_completed.emit(self)

	return true


# ==================================================
# Cancel station
# ==================================================

func cancel_station() -> bool:

	if not _change_state(StationState.AVAILABLE):

		return false

	print(
		"[EduQuestVR] Station cancelled: ",
		object_id
	)

	station_cancelled.emit(self)

	return true


# ==================================================
# Administrative reset
# ==================================================

func reset_station() -> void:

	var previous_state: StationState = _current_state

	_current_state = initial_state

	update_station_presentation()

	print(
		"[EduQuestVR] Station reset: ",
		object_id,
		" | State: ",
		get_state_name()
	)

	if previous_state != _current_state:

		state_changed.emit(
			self,
			previous_state,
			_current_state
		)

	station_reset.emit(self)


# ==================================================
# Player interaction
# ==================================================

func interact() -> void:

	if not interaction_enabled:

		return

	match _current_state:

		StationState.LOCKED:

			print(
				"[EduQuestVR] Station is locked: ",
				object_id
			)

		StationState.AVAILABLE:

			# Preserve inherited interaction behaviour
			super.interact()

			start_station()

		StationState.ACTIVE:

			print(
				"[EduQuestVR] Station already active: ",
				object_id
			)

		StationState.COMPLETED:

			print(
				"[EduQuestVR] Station already completed: ",
				object_id
			)


# ==================================================
# Synchronize HUD and visual appearance
# ==================================================

func update_station_presentation() -> void:

	display_name = station_title

	match _current_state:

		StationState.LOCKED:

			interaction_hint = \
				"Complete the prerequisite station first"

		StationState.AVAILABLE:

			interaction_hint = _available_hint

		StationState.ACTIVE:

			interaction_hint = \
				"Learning task in progress"

		StationState.COMPLETED:

			interaction_hint = \
				"Learning station completed"

	station_visual.update_visual(
		get_state_name(),
		station_title
	)


# ==================================================
# Structured educational metadata
# ==================================================

func get_station_data() -> Dictionary:

	return {
		"station_id": object_id,
		"title": station_title,
		"description": station_description,
		"learning_objective": learning_objective,
		"task_type": task_type,
		"task_file": task_file,
		"difficulty_level": difficulty_level,
		"estimated_duration": estimated_duration,
		"prerequisites": get_prerequisite_ids(),
		"state": get_state_name()
	}


# ==================================================
# Output station information
# ==================================================

func print_station_information() -> void:

	print("")
	print("========== LEARNING STATION ==========")

	print("Station ID: ", object_id)
	print("Title: ", station_title)
	print("Description: ", station_description)
	print("Learning objective: ", learning_objective)
	print("Task type: ", task_type)
	print("Difficulty: ", difficulty_level)
	print("Estimated duration: ",
		estimated_duration, " minutes")
	print("Current state: ", get_state_name())

	print("======================================")
	print("")


# ==================================================
# Station progression
# ==================================================

func get_prerequisite_ids() -> Array[String]:

	return prerequisite_station_ids.duplicate()


func has_prerequisites() -> bool:

	return not prerequisite_station_ids.is_empty()


func requires_station(station_id: String) -> bool:

	return prerequisite_station_ids.has(station_id)
	
# ==================================================
# Learning task file configuration
# ==================================================

func get_task_file() -> String:

	return task_file


func has_task_file() -> bool:

	return (
		not task_file.is_empty()
		and FileAccess.file_exists(task_file)
	)
