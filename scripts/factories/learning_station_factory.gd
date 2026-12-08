
# ==================================================
# Project: EduQuestVR
# Module: LearningStationFactory
# Description: Data-driven learning station creation
# Version: Phase 4C
# ==================================================

class_name LearningStationFactory
extends RefCounted


# ==================================================
# Dependencies
# ==================================================

const LearningStationType = preload(
	"res://scenes/stations/learning_station.gd"
)

const LearningEnvironmentValidatorType = preload(
	"res://scripts/validators/learning_environment_validator.gd"
)

const LEARNING_STATION_SCENE: PackedScene = preload(
	"res://scenes/stations/learning_station.tscn"
)


# ==================================================
# Runtime state
# ==================================================

var last_error: String = ""

var debug_logging: bool = true


# ==================================================
# Public factory interface
# ==================================================

func create_station(
	station_data: Dictionary,
	objectives_by_id: Dictionary
) -> LearningStationType:

	last_error = ""

	# Validate station configuration before instantiation.
	if not validate_station_input(
		station_data,
		objectives_by_id
	):

		return null

	# Create an independent instance of the reusable scene.
	var instance: Node = LEARNING_STATION_SCENE.instantiate()

	if instance == null:

		return fail(
			"Cannot instantiate learning station scene"
		)

	# Verify that the scene root has the expected type.
	if not instance is LearningStationType:

		instance.free()

		return fail(
			"Invalid learning station scene root type"
		)

	var station: LearningStationType = \
		instance as LearningStationType

	# Configure all properties before entering the scene tree.
	configure_identity(
		station,
		station_data
	)

	configure_metadata(
		station,
		station_data,
		objectives_by_id
	)

	configure_task(
		station,
		station_data
	)

	configure_progression(
		station,
		station_data
	)

	configure_transform(
		station,
		station_data
	)

	if debug_logging:

		print(
			"[StationFactory] Created: ",
			station.object_id,
			" | Title: ",
			station.station_title,
			" | Initial state: ",
			station_data["initial_state"],
			" | Position: ",
			station.position
		)

	# The caller is responsible for adding the station
	# to the scene tree or freeing the unparented node.
	return station


# ==================================================
# Defensive input validation
# ==================================================

func validate_station_input(
	station_data: Dictionary,
	objectives_by_id: Dictionary
) -> bool:

	# Reuse the existing structural validation rules.
	var validator: LearningEnvironmentValidatorType = \
		LearningEnvironmentValidatorType.new()

	validator.validate_station(
		station_data,
		"$.station"
	)

	if validator.get_error_count() > 0:

		set_error(
			"Invalid station configuration: " +
			"; ".join(validator.get_errors())
		)

		return false

	# Validate referenced learning objectives.
	for objective_id in station_data["learning_objective_ids"]:

		if not objectives_by_id.has(objective_id):

			set_error(
				"Unknown learning objective: " +
				str(objective_id)
			)

			return false

		var objective: Variant = \
			objectives_by_id[objective_id]

		if not objective is Dictionary:

			set_error(
				"Invalid learning objective data: " +
				str(objective_id)
			)

			return false

		if objective.get("objective_id") != objective_id:

			set_error(
				"Learning objective ID mismatch: " +
				str(objective_id)
			)

			return false

		if not validator.is_non_empty_string(
			objective.get("description")
		):

			set_error(
				"Invalid learning objective description: " +
				str(objective_id)
			)

			return false

	# Reject self dependencies.
	var station_id: String = station_data["station_id"]

	if station_data["prerequisite_station_ids"].has(
		station_id
	):

		set_error(
			"Station cannot depend on itself: " +
			station_id
		)

		return false

	# Verify the referenced educational task.
	validator.validate_task_file(station_data)

	if validator.get_error_count() > 0:

		set_error(
			"Invalid educational task: " +
			"; ".join(validator.get_errors())
		)

		return false

	return true


# ==================================================
# Configure station identity
# ==================================================

func configure_identity(
	station: LearningStationType,
	station_data: Dictionary
) -> void:

	station.object_id = station_data["station_id"]

	# Use the unique station ID as the scene node name.
	station.name = station.object_id

	station.display_name = station_data["station_title"]

	station.interaction_hint = "Press E to interact"

	station.interaction_enabled = true


# ==================================================
# Configure educational metadata
# ==================================================

func configure_metadata(
	station: LearningStationType,
	station_data: Dictionary,
	objectives_by_id: Dictionary
) -> void:

	station.station_title = \
		station_data["station_title"]

	station.station_description = \
		station_data["station_description"]

	var objective_descriptions: PackedStringArray = \
		PackedStringArray()

	var objective_ids: Array[String] = []

	for objective_id in station_data["learning_objective_ids"]:

		var objective: Dictionary = \
			objectives_by_id[objective_id]

		objective_descriptions.append(
			objective["description"]
		)

		objective_ids.append(
			str(objective_id)
		)

	# Existing station UI expects a textual learning objective.
	station.learning_objective = \
		"\n".join(objective_descriptions)

	# Preserve original objective IDs for future analytics.
	station.set_meta(
		"learning_objective_ids",
		objective_ids
	)

	station.difficulty_level = int(
		station_data["difficulty_level"]
	)

	station.estimated_duration = int(
		station_data["estimated_duration"]
	)


# ==================================================
# Configure educational task
# ==================================================

func configure_task(
	station: LearningStationType,
	station_data: Dictionary
) -> void:

	station.task_type = station_data["task_type"]

	station.task_file = station_data["task_file"]


# ==================================================
# Configure state and prerequisites
# ==================================================

func configure_progression(
	station: LearningStationType,
	station_data: Dictionary
) -> void:

	match station_data["initial_state"]:

		"LOCKED":

			station.initial_state = \
				LearningStationType.StationState.LOCKED

		"AVAILABLE":

			station.initial_state = \
				LearningStationType.StationState.AVAILABLE

	# Convert the JSON array into a typed GDScript array.
	var prerequisite_ids: Array[String] = []

	for prerequisite_id in station_data["prerequisite_station_ids"]:

		prerequisite_ids.append(
			str(prerequisite_id)
		)

	station.prerequisite_station_ids = prerequisite_ids


# ==================================================
# Configure spatial transformation
# ==================================================

func configure_transform(
	station: LearningStationType,
	station_data: Dictionary
) -> void:

	var transform_data: Dictionary = \
		station_data["transform"]

	station.position = array_to_vector3(
		transform_data["position"]
	)

	station.rotation_degrees = array_to_vector3(
		transform_data["rotation_degrees"]
	)


func array_to_vector3(values: Array) -> Vector3:

	return Vector3(
		float(values[0]),
		float(values[1]),
		float(values[2])
	)


# ==================================================
# Error management
# ==================================================

func set_error(message: String) -> void:

	last_error = message

	if debug_logging:

		print(
			"[StationFactory] Error: ",
			message
		)


func fail(message: String) -> LearningStationType:

	set_error(message)

	return null


func has_error() -> bool:

	return not last_error.is_empty()


func get_last_error() -> String:

	return last_error
