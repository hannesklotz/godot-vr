
# ==================================================
# Project: EduQuestVR
# Module: LearningStation
# Description: Reusable educational learning station
# Version: 0.3.0
# ==================================================

class_name LearningStation
extends InteractiveObject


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


# ==================================================
# Node references
# ==================================================

@onready var station_label: Label3D = $Label3D


# ==================================================
# Signals
# ==================================================

signal station_activated(station: LearningStation)


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	# Synchronize the inherited display name
	display_name = station_title

	# Execute initialization of InteractiveObject
	super._ready()

	# Update the visible 3D station label
	update_station_label()

	print("[EduQuestVR] Learning station initialized: ",
		object_id
	)


# ==================================================
# Station interaction
# ==================================================

func interact() -> void:

	# Check whether interaction is enabled
	if not interaction_enabled:
		return

	# Execute inherited interaction behaviour
	super.interact()

	# Output educational information
	print_station_information()

	# Notify other components
	station_activated.emit(self)


# ==================================================
# Update the 3D label
# ==================================================

func update_station_label() -> void:

	station_label.text = station_title


# ==================================================
# Return structured educational metadata
# ==================================================

func get_station_data() -> Dictionary:

	return {
		"station_id": object_id,
		"title": station_title,
		"description": station_description,
		"learning_objective": learning_objective,
		"task_type": task_type,
		"difficulty_level": difficulty_level,
		"estimated_duration": estimated_duration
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
		estimated_duration, " minutes"
	)

	print("======================================")
	print("")
