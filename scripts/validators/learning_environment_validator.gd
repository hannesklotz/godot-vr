# ==================================================
# Project: EduQuestVR
# Module: LearningEnvironmentValidator
# Description: Structural and semantic validation
# Version: Phase 4B
# ==================================================

class_name LearningEnvironmentValidator
extends RefCounted


# ==================================================
# Dependencies
# ==================================================

const LearningEnvironmentLoaderType = preload(
	"res://scripts/loaders/learning_environment_loader.gd"
)


# ==================================================
# Configuration
# ==================================================

const SUPPORTED_SCHEMA_VERSION: String = "1.0"

const SUPPORTED_TEMPLATES: Array[String] = [
	"learning_lab"
]

const SUPPORTED_TASK_TYPES: Array[String] = [
	"flashcard"
]


# ==================================================
# Runtime state
# ==================================================

var errors: Array[String] = []

var objectives_by_id: Dictionary = {}

var stations_by_id: Dictionary = {}


# ==================================================
# Main validation entry point
# ==================================================

func validate(data: Dictionary) -> bool:

	errors.clear()

	objectives_by_id.clear()
	stations_by_id.clear()

	validate_structure(data)

	# Semantic validation requires valid structure.
	if not errors.is_empty():
		return false

	validate_semantics(data)

	return errors.is_empty()


# ==================================================
# Error management
# ==================================================

func add_error(path: String, message: String) -> void:

	errors.append(path + ": " + message)


func get_errors() -> Array[String]:

	return errors.duplicate()


func get_error_count() -> int:

	return errors.size()


func get_validation_result() -> Dictionary:

	return {
		"valid": errors.is_empty(),
		"error_count": errors.size(),
		"errors": errors.duplicate()
	}


# ==================================================
# Generic validation helpers
# ==================================================

func check_fields(
	data: Dictionary,
	required: Array,
	path: String
) -> void:

	for key in required:

		if not data.has(key):

			add_error(
				path + "." + str(key),
				"Required property missing"
			)

	for key in data.keys():

		if not required.has(key):

			add_error(
				path + "." + str(key),
				"Unknown property"
			)


func is_non_empty_string(value: Variant) -> bool:

	return (
		value is String
		and not value.strip_edges().is_empty()
	)


func matches_pattern(
	value: Variant,
	pattern: String
) -> bool:

	if not value is String:
		return false

	var regex: RegEx = RegEx.new()

	if regex.compile(pattern) != OK:
		return false

	return regex.search(value) != null


func is_identifier(value: Variant) -> bool:

	if not value is String:
		return false

	if value.length() > 128:
		return false

	return matches_pattern(
		value,
		"^[a-z][a-z0-9_]*$"
	)


func is_integer_number(value: Variant) -> bool:

	if value is int:
		return true

	if value is float:

		return (
			is_finite(value)
			and value == floor(value)
		)

	return false


func is_valid_difficulty(value: Variant) -> bool:

	return (
		is_integer_number(value)
		and value >= 1
		and value <= 5
	)


func is_valid_duration(value: Variant) -> bool:

	return (
		is_integer_number(value)
		and value >= 1
	)


func is_valid_vector3(value: Variant) -> bool:

	if not value is Array:
		return false

	if value.size() != 3:
		return false

	for component in value:

		if not (
			component is int
			or component is float
		):

			return false

		if not is_finite(float(component)):
			return false

	return true


func check_string(
	data: Dictionary,
	key: String,
	path: String
) -> void:

	if not is_non_empty_string(data.get(key)):

		add_error(
			path + "." + key,
			"Expected non-empty string"
		)


func check_identifier(
	data: Dictionary,
	key: String,
	path: String
) -> void:

	if not is_identifier(data.get(key)):

		add_error(
			path + "." + key,
			"Invalid identifier"
		)


func check_difficulty_and_duration(
	data: Dictionary,
	path: String
) -> void:

	if not is_valid_difficulty(
		data.get("difficulty_level")
	):

		add_error(
			path + ".difficulty_level",
			"Expected integer between 1 and 5"
		)

	if not is_valid_duration(
		data.get("estimated_duration")
	):

		add_error(
			path + ".estimated_duration",
			"Expected positive integer"
		)


func validate_identifier_array(
	value: Variant,
	path: String,
	allow_empty: bool
) -> void:

	if not value is Array:

		add_error(path, "Expected Array")

		return

	if not allow_empty and value.is_empty():

		add_error(path, "Array must not be empty")

	var seen: Dictionary = {}

	for index in range(value.size()):

		var item: Variant = value[index]

		var item_path: String = (
			path + "[" + str(index) + "]"
		)

		if not is_identifier(item):

			add_error(
				item_path,
				"Invalid identifier"
			)

			continue

		if seen.has(item):

			add_error(
				item_path,
				"Duplicate identifier: " + str(item)
			)

		seen[item] = true


# ==================================================
# Level 1: Root structure
# ==================================================

func validate_structure(data: Dictionary) -> void:

	check_fields(
		data,
		[
			"schema_version",
			"metadata",
			"learning_objectives",
			"environment",
			"progression",
			"stations"
		],
		"$"
	)

	if data.get("schema_version") != SUPPORTED_SCHEMA_VERSION:

		add_error(
			"$.schema_version",
			"Unsupported schema version"
		)

	validate_metadata(data.get("metadata"))

	validate_objectives(
		data.get("learning_objectives")
	)

	validate_environment(
		data.get("environment")
	)

	validate_progression(
		data.get("progression")
	)

	validate_stations(data.get("stations"))


# ==================================================
# Level 2: Metadata
# ==================================================

func validate_metadata(value: Variant) -> void:

	var path: String = "$.metadata"

	if not value is Dictionary:

		add_error(path, "Expected Dictionary")

		return

	var data: Dictionary = value

	check_fields(
		data,
		[
			"environment_id",
			"title",
			"description",
			"domain",
			"topic",
			"language",
			"target_audience",
			"difficulty_level",
			"estimated_duration",
			"content_version"
		],
		path
	)

	check_identifier(
		data,
		"environment_id",
		path
	)

	for key in [
		"title",
		"description",
		"domain",
		"topic",
		"target_audience"
	]:

		check_string(data, key, path)

	if not matches_pattern(
		data.get("language"),
		"^[a-z]{2}(-[A-Z]{2})?$"
	):

		add_error(
			path + ".language",
			"Invalid language code"
		)

	if not matches_pattern(
		data.get("content_version"),
		"^[0-9]+\\.[0-9]+\\.[0-9]+$"
	):

		add_error(
			path + ".content_version",
			"Expected version format X.Y.Z"
		)

	check_difficulty_and_duration(data, path)


# ==================================================
# Level 2: Learning objectives
# ==================================================

func validate_objectives(value: Variant) -> void:

	var path: String = "$.learning_objectives"

	if not value is Array:

		add_error(path, "Expected Array")

		return

	if value.is_empty():

		add_error(path, "At least one objective required")

	for index in range(value.size()):

		var item: Variant = value[index]

		var item_path: String = (
			path + "[" + str(index) + "]"
		)

		if not item is Dictionary:

			add_error(
				item_path,
				"Expected Dictionary"
			)

			continue

		check_fields(
			item,
			[
				"objective_id",
				"description"
			],
			item_path
		)

		check_identifier(
			item,
			"objective_id",
			item_path
		)

		check_string(
			item,
			"description",
			item_path
		)


# ==================================================
# Level 2: Spatial configuration
# ==================================================

func validate_transform(
	value: Variant,
	path: String
) -> void:

	if not value is Dictionary:

		add_error(path, "Expected Dictionary")

		return

	check_fields(
		value,
		[
			"position",
			"rotation_degrees"
		],
		path
	)

	for key in [
		"position",
		"rotation_degrees"
	]:

		if not is_valid_vector3(value.get(key)):

			add_error(
				path + "." + key,
				"Expected three finite numbers"
			)


func validate_environment(value: Variant) -> void:

	var path: String = "$.environment"

	if not value is Dictionary:

		add_error(path, "Expected Dictionary")

		return

	check_fields(
		value,
		[
			"template_id",
			"layout_mode",
			"player_spawn"
		],
		path
	)

	check_identifier(
		value,
		"template_id",
		path
	)

	if not SUPPORTED_TEMPLATES.has(
		value.get("template_id")
	):

		add_error(
			path + ".template_id",
			"Unsupported environment template"
		)

	if value.get("layout_mode") != "manual":

		add_error(
			path + ".layout_mode",
			"Unsupported layout mode"
		)

	validate_transform(
		value.get("player_spawn"),
		path + ".player_spawn"
	)


# ==================================================
# Level 2: Progression configuration
# ==================================================

func validate_progression(value: Variant) -> void:

	var path: String = "$.progression"

	if not value is Dictionary:

		add_error(path, "Expected Dictionary")

		return

	check_fields(
		value,
		[
			"mode",
			"completion_policy"
		],
		path
	)

	if value.get("mode") != "prerequisite_based":

		add_error(
			path + ".mode",
			"Unsupported progression mode"
		)

	if value.get("completion_policy") != "all_stations":

		add_error(
			path + ".completion_policy",
			"Unsupported completion policy"
		)


# ==================================================
# Level 2: Learning stations
# ==================================================

func validate_stations(value: Variant) -> void:

	var path: String = "$.stations"

	if not value is Array:

		add_error(path, "Expected Array")

		return

	if value.is_empty():

		add_error(
			path,
			"At least one station required"
		)

	for index in range(value.size()):

		var item: Variant = value[index]

		var item_path: String = (
			path + "[" + str(index) + "]"
		)

		if not item is Dictionary:

			add_error(
				item_path,
				"Expected Dictionary"
			)

			continue

		validate_station(item, item_path)


func validate_station(
	station: Dictionary,
	path: String
) -> void:

	check_fields(
		station,
		[
			"station_id",
			"station_title",
			"station_description",
			"learning_objective_ids",
			"task_type",
			"task_file",
			"difficulty_level",
			"estimated_duration",
			"initial_state",
			"prerequisite_station_ids",
			"transform"
		],
		path
	)

	check_identifier(
		station,
		"station_id",
		path
	)

	check_string(
		station,
		"station_title",
		path
	)

	check_string(
		station,
		"station_description",
		path
	)

	check_difficulty_and_duration(
		station,
		path
	)

	validate_identifier_array(
		station.get("learning_objective_ids"),
		path + ".learning_objective_ids",
		false
	)

	validate_identifier_array(
		station.get("prerequisite_station_ids"),
		path + ".prerequisite_station_ids",
		true
	)

	if not SUPPORTED_TASK_TYPES.has(
		station.get("task_type")
	):

		add_error(
			path + ".task_type",
			"Unsupported task type"
		)

	if not matches_pattern(
		station.get("task_file"),
		"^res://data/tasks/[a-z][a-z0-9_]*\\.json$"
	):

		add_error(
			path + ".task_file",
			"Invalid task file path"
		)

	var state: Variant = station.get(
		"initial_state"
	)

	if state not in ["LOCKED", "AVAILABLE"]:

		add_error(
			path + ".initial_state",
			"Invalid initial station state"
		)

	var prerequisites: Variant = station.get(
		"prerequisite_station_ids"
	)

	if prerequisites is Array:

		var expected_state: String = "AVAILABLE"

		if not prerequisites.is_empty():

			expected_state = "LOCKED"

		if state != expected_state:

			add_error(
				path + ".initial_state",
				"Expected " + expected_state +
				" based on prerequisites"
			)

	validate_transform(
		station.get("transform"),
		path + ".transform"
	)


# ==================================================
# Level 3: Semantic validation
# ==================================================

func validate_semantics(data: Dictionary) -> void:

	build_objective_index(
		data["learning_objectives"]
	)

	build_station_index(
		data["stations"]
	)

	validate_references(data["stations"])

	# Dependency traversal requires valid references.
	if errors.is_empty():

		validate_dependency_graph()

	# Validate educational tasks independently.
	for station in data["stations"]:

		validate_task_file(station)


func build_objective_index(objectives: Array) -> void:

	for objective in objectives:

		var objective_id: String = (
			objective["objective_id"]
		)

		if objectives_by_id.has(objective_id):

			add_error(
				"$.learning_objectives",
				"Duplicate objective ID: " +
				objective_id
			)

			continue

		objectives_by_id[objective_id] = objective


func build_station_index(stations: Array) -> void:

	for station in stations:

		var station_id: String = station["station_id"]

		if stations_by_id.has(station_id):

			add_error(
				"$.stations",
				"Duplicate station ID: " +
				station_id
			)

			continue

		stations_by_id[station_id] = station


func validate_references(stations: Array) -> void:

	for station in stations:

		var station_id: String = station["station_id"]

		var path: String = (
			"$.stations[" + station_id + "]"
		)

		for objective_id in station["learning_objective_ids"]:

			if not objectives_by_id.has(objective_id):

				add_error(
					path + ".learning_objective_ids",
					"Unknown objective: " +
					str(objective_id)
				)

		for prerequisite_id in station["prerequisite_station_ids"]:

			if prerequisite_id == station_id:

				add_error(
					path + ".prerequisite_station_ids",
					"Self dependency"
				)

			elif not stations_by_id.has(prerequisite_id):

				add_error(
					path + ".prerequisite_station_ids",
					"Unknown prerequisite: " +
					str(prerequisite_id)
				)


# ==================================================
# Level 4: Circular dependency detection
# ==================================================

func validate_dependency_graph() -> void:

	var visiting: Dictionary = {}

	var visited: Dictionary = {}

	for station_id in stations_by_id.keys():

		if has_dependency_cycle(
			station_id,
			visiting,
			visited
		):

			add_error(
				"$.stations",
				"Circular dependency involving: " +
				str(station_id)
			)

			return


func has_dependency_cycle(
	station_id: String,
	visiting: Dictionary,
	visited: Dictionary
) -> bool:

	if visiting.has(station_id):
		return true

	if visited.has(station_id):
		return false

	visiting[station_id] = true

	var station: Dictionary = (
		stations_by_id[station_id]
	)

	for prerequisite_id in station["prerequisite_station_ids"]:

		if has_dependency_cycle(
			prerequisite_id,
			visiting,
			visited
		):

			return true

	visiting.erase(station_id)

	visited[station_id] = true

	return false



# ==================================================
# Level 5: Educational task validation
# ==================================================

func validate_task_file(station: Dictionary) -> void:

	var station_id: String = station["station_id"]

	var task_file: String = station["task_file"]

	var path: String = (
		"$.stations[" +
		station_id +
		"].task_file"
	)

	var loader: LearningEnvironmentLoaderType = \
		LearningEnvironmentLoaderType.new()

	var task_data: Dictionary = \
		loader.load_environment(task_file)

	if loader.has_error():

		add_error(
			path,
			loader.get_last_error()
		)

		return

	if task_data.get("schema_version") != "1.0":

		add_error(
			path,
			"Unsupported task schema version"
		)

	if not is_identifier(task_data.get("task_id")):

		add_error(
			path,
			"Missing or invalid task ID"
		)

	if task_data.get("station_id") != station_id:

		add_error(
			path,
			"Task station ID mismatch"
		)

	if task_data.get("task_type") != station["task_type"]:

		add_error(
			path,
			"Task type mismatch"
		)

	# Reuse the existing educational task validator.
	var task: FlashcardTask = FlashcardTask.new()

	if not task.load_data(task_data):

		add_error(
			path,
			"Invalid flashcard task data"
		)

	# No task is started during validation.
