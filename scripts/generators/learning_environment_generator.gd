
# ==================================================
# Project: EduQuestVR
# Module: LearningEnvironmentGenerator
# Description: JSON-driven environment generation
# Version: Phase 4D - Steps 4.26-4.29
# ==================================================

class_name LearningEnvironmentGenerator
extends RefCounted


# ==================================================
# Dependencies
# ==================================================

const LoaderType = preload(
	"res://scripts/loaders/learning_environment_loader.gd"
)

const ValidatorType = preload(
	"res://scripts/validators/learning_environment_validator.gd"
)

const RegistryType = preload(
	"res://scripts/registries/environment_template_registry.gd"
)

const FactoryType = preload(
	"res://scripts/factories/learning_station_factory.gd"
)

const StationType = preload(
	"res://scenes/stations/learning_station.gd"
)


# ==================================================
# Template interface
# ==================================================

const STATIONS_CONTAINER_PATH: NodePath = \
	^"LearningStations"

const PLAYER_SPAWN_PATH: NodePath = \
	^"PlayerSpawn"


# ==================================================
# Runtime configuration
# ==================================================

var debug_logging: bool = true

var last_error: String = ""

var loader: LoaderType = LoaderType.new()

var validator: ValidatorType = ValidatorType.new()

var registry: RegistryType = RegistryType.new()

var station_factory: FactoryType = FactoryType.new()


# ==================================================
# Generate environment from JSON file
# ==================================================

func generate_from_file(
	environment_file: String
) -> Node3D:

	last_error = ""

	log_message(
		"Loading environment: " + environment_file
	)

	var environment_data: Dictionary = \
		loader.load_environment(environment_file)

	if environment_data.is_empty():

		return fail(
			"Environment loading failed: " +
			loader.get_last_error()
		)

	return generate_from_data(environment_data)


# ==================================================
# Generate environment from dictionary
# ==================================================

func generate_from_data(
	environment_data: Dictionary
) -> Node3D:

	last_error = ""

	registry.debug_logging = debug_logging
	station_factory.debug_logging = debug_logging

	# Preserve independence from caller-owned data.
	var data: Dictionary = \
		environment_data.duplicate(true)

	# Validate complete configuration.
	if not validator.validate(data):

		return fail(
			"Environment validation failed: " +
			"; ".join(validator.get_errors())
		)

	var metadata: Dictionary = data["metadata"]

	var environment_config: Dictionary = \
		data["environment"]

	var environment_id: String = \
		str(metadata["environment_id"])

	var template_id: String = \
		str(environment_config["template_id"])

	log_message(
		"Generating environment: " +
		environment_id
	)

	# Resolve registered template.
	var template: PackedScene = \
		registry.get_template(template_id)

	if template == null:

		return fail(
			"Template resolution failed: " +
			registry.get_last_error()
		)

	# Instantiate detached environment.
	var instance: Node = template.instantiate()

	if instance == null:

		return fail(
			"Environment template instantiation failed"
		)

	if not instance is Node3D:

		instance.free()

		return fail(
			"Environment template root must be Node3D"
		)

	var environment: Node3D = instance as Node3D

	# Validate required template attachment points.
	if not validate_template_interface(environment):

		var error_message: String = last_error

		return fail(error_message, environment)

	# Assign environment identity and metadata.
	configure_environment_metadata(
		environment,
		data
	)

	# Generate all educational stations.
	if not assemble_stations(
		environment,
		data["stations"],
		validator.objectives_by_id
	):

		var error_message: String = last_error

		return fail(error_message, environment)

	# Configure player spawn marker.
	configure_player_spawn(
		environment,
		environment_config["player_spawn"]
	)

	# Verify final generated structure.
	if not verify_generated_environment(
		environment,
		data["stations"].size()
	):

		var error_message: String = last_error

		return fail(error_message, environment)

	log_message(
		"Environment generated successfully: " +
		environment_id
	)

	log_message(
		"Generated stations: " +
		str(data["stations"].size())
	)

	return environment


# ==================================================
# Validate environment template interface
# ==================================================

func validate_template_interface(
	environment: Node3D
) -> bool:

	if not is_instance_valid(environment):

		return set_error(
			"Environment root is invalid"
		)

	if environment.get_parent() != null:

		return set_error(
			"Environment root must be unparented"
		)

	if environment.is_inside_tree():

		return set_error(
			"Environment must not be inside scene tree"
		)

	var stations_container: Node3D = \
		get_stations_container(environment)

	if stations_container == null:

		return set_error(
			"Template requires a LearningStations Node3D"
		)

	if stations_container.get_child_count() != 0:

		return set_error(
			"Template LearningStations container " +
			"must be empty"
		)

	var player_spawn: Marker3D = \
		get_player_spawn(environment)

	if player_spawn == null:

		return set_error(
			"Template requires a PlayerSpawn Marker3D"
		)

	return true


# ==================================================
# Configure environment metadata
# ==================================================

func configure_environment_metadata(
	environment: Node3D,
	data: Dictionary
) -> void:

	var metadata: Dictionary = data["metadata"]

	var environment_config: Dictionary = \
		data["environment"]

	var environment_id: String = \
		str(metadata["environment_id"])

	environment.name = environment_id

	environment.set_meta(
		"environment_id",
		environment_id
	)

	environment.set_meta(
		"template_id",
		str(environment_config["template_id"])
	)

	environment.set_meta(
		"schema_version",
		str(data["schema_version"])
	)

	environment.set_meta(
		"environment_metadata",
		metadata.duplicate(true)
	)

	environment.set_meta(
		"learning_objectives",
		data["learning_objectives"].duplicate(true)
	)

	environment.set_meta(
		"progression_config",
		data["progression"].duplicate(true)
	)

	environment.set_meta(
		"environment_config",
		environment_config.duplicate(true)
	)

	environment.set_meta(
		"source_configuration",
		data.duplicate(true)
	)


# ==================================================
# Assemble learning stations
# ==================================================

func assemble_stations(
	environment: Node3D,
	station_configurations: Array,
	objectives_by_id: Dictionary
) -> bool:

	var stations_container: Node3D = \
		get_stations_container(environment)

	if stations_container == null:

		return set_error(
			"Cannot assemble stations: " +
			"LearningStations container missing"
		)

	for station_data in station_configurations:

		var station: StationType = \
			station_factory.create_station(
				station_data,
				objectives_by_id
			)

		if not is_instance_valid(station):

			return set_error(
				"Station generation failed for " +
				str(station_data["station_id"]) +
				": " +
				station_factory.get_last_error()
			)

		# Factory returns a detached station.
		# Environment is also detached from SceneTree.
		stations_container.add_child(station)

		log_message(
			"Station assembled: " +
			station.object_id
		)

	return true


# ==================================================
# Configure player spawn marker
# ==================================================

func configure_player_spawn(
	environment: Node3D,
	spawn_config: Dictionary
) -> void:

	var player_spawn: Marker3D = \
		get_player_spawn(environment)

	player_spawn.position = array_to_vector3(
		spawn_config["position"]
	)

	player_spawn.rotation_degrees = array_to_vector3(
		spawn_config["rotation_degrees"]
	)

	log_message(
		"Player spawn configured: " +
		str(player_spawn.position)
	)


# ==================================================
# Verify generated environment
# ==================================================

func verify_generated_environment(
	environment: Node3D,
	expected_station_count: int
) -> bool:

	if environment.get_parent() != null:

		return set_error(
			"Generated environment must be unparented"
		)

	if environment.is_inside_tree():

		return set_error(
			"Generated environment entered SceneTree " +
			"prematurely"
		)

	var stations_container: Node3D = \
		get_stations_container(environment)

	if stations_container == null:

		return set_error(
			"Generated stations container is missing"
		)

	if stations_container.get_child_count() != \
		expected_station_count:

		return set_error(
			"Generated station count mismatch"
		)

	for child in stations_container.get_children():

		if not child is StationType:

			return set_error(
				"Unexpected node in LearningStations"
			)

		if child.is_inside_tree():

			return set_error(
				"Station entered SceneTree prematurely"
			)

	if get_player_spawn(environment) == null:

		return set_error(
			"Generated player spawn is missing"
		)

	return true


# ==================================================
# Environment access methods
# ==================================================

func get_stations_container(
	environment: Node3D
) -> Node3D:

	if not is_instance_valid(environment):

		return null

	return environment.get_node_or_null(
		STATIONS_CONTAINER_PATH
	) as Node3D


func get_player_spawn(
	environment: Node3D
) -> Marker3D:

	if not is_instance_valid(environment):

		return null

	return environment.get_node_or_null(
		PLAYER_SPAWN_PATH
	) as Marker3D


func get_generated_stations(
	environment: Node3D
) -> Array[StationType]:

	var stations: Array[StationType] = []

	var stations_container: Node3D = \
		get_stations_container(environment)

	if stations_container == null:

		return stations

	for child in stations_container.get_children():

		if child is StationType:

			stations.append(child as StationType)

	return stations


func get_environment_id(
	environment: Node3D
) -> String:

	if not is_instance_valid(environment):

		return ""

	return str(
		environment.get_meta(
			"environment_id",
			""
		)
	)


func get_environment_metadata(
	environment: Node3D
) -> Dictionary:

	if not is_instance_valid(environment):

		return {}

	var metadata: Dictionary = \
		environment.get_meta(
			"environment_metadata",
			{}
		)

	return metadata.duplicate(true)


# ==================================================
# Utility methods
# ==================================================

func array_to_vector3(values: Array) -> Vector3:

	return Vector3(
		float(values[0]),
		float(values[1]),
		float(values[2])
	)


# ==================================================
# Error handling and rollback
# ==================================================

func set_error(message: String) -> bool:

	last_error = message

	return false


func fail(
	message: String,
	partial_environment: Node3D = null
) -> Node3D:

	last_error = message

	# Release the detached environment and all
	# successfully assembled child stations.
	if is_instance_valid(partial_environment):

		partial_environment.free()

	if debug_logging:

		print(
			"[EnvironmentGenerator] ERROR: ",
			last_error
		)

	return null


func has_error() -> bool:

	return not last_error.is_empty()


func get_last_error() -> String:

	return last_error


# ==================================================
# Debug logging
# ==================================================

func log_message(message: String) -> void:

	if debug_logging:

		print(
			"[EnvironmentGenerator] ",
			message
		)
