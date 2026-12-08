
# ==================================================
# Project: EduQuestVR
# Module: LearningEnvironmentComprehensiveTest
# Description: Comprehensive automated generator tests
# Version: Phase 4D - Step 4.31
# ==================================================

extends Node


# ==================================================
# Dependencies
# ==================================================

const GeneratorType = preload(
	"res://scripts/generators/learning_environment_generator.gd"
)

const LoaderType = preload(
	"res://scripts/loaders/learning_environment_loader.gd"
)

const RegistryType = preload(
	"res://scripts/registries/environment_template_registry.gd"
)

const StationType = preload(
	"res://scenes/stations/learning_station.gd"
)

const EPSILON: float = 0.0001


# ==================================================
# Inspector configuration
# ==================================================

@export_file("*.json")
var environment_file: String = \
	"res://data/environments/python_data_structures_001.json"

@export var run_on_ready: bool = true
@export var debug_logging: bool = false
@export var run_negative_tests: bool = true
@export var print_expected_errors: bool = true


# ==================================================
# Runtime state
# ==================================================

var generator: GeneratorType = GeneratorType.new()
var loader: LoaderType = LoaderType.new()
var registry: RegistryType = RegistryType.new()

var reference_data: Dictionary = {}

var passed_tests: int = 0
var failed_tests: int = 0

var failed_test_ids: Array[String] = []
var owned_environments: Array[Node3D] = []


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	generator.debug_logging = debug_logging
	registry.debug_logging = debug_logging

	if run_on_ready:
		run_all_tests()


# ==================================================
# Main test execution
# ==================================================

func run_all_tests() -> void:

	release_all_environments()

	passed_tests = 0
	failed_tests = 0
	failed_test_ids.clear()

	print("")
	print("==========================================")
	print("EDUQUESTVR")
	print("COMPREHENSIVE ENVIRONMENT GENERATOR TESTS")
	print("==========================================")

	reference_data = loader.load_environment(
		environment_file
	)

	if reference_data.is_empty():

		push_error(
			"Cannot load reference environment: "
			+ loader.get_last_error()
		)

		print_summary()
		return

	test_template_registry()
	test_environment_generation()
	test_metadata_independence()
	test_station_configuration()
	test_spatial_transformations()
	test_multiple_instances()

	if run_negative_tests:
		test_invalid_configurations()

	test_cleanup_and_recovery()

	release_all_environments()

	print_summary()


# ==================================================
# Group A - Template registry
# Tests T01-T06
# ==================================================

func test_template_registry() -> void:

	print_group("A", "TEMPLATE REGISTRY")

	check(
		"T01",
		"Learning lab template registered",
		registry.has_template("learning_lab")
	)

	check(
		"T02",
		"Unknown template not registered",
		not registry.has_template("unknown_template")
	)

	var template_ids: Array[String] = \
		registry.get_template_ids()

	check(
		"T03",
		"Registered template IDs available",
		template_ids.has("learning_lab")
	)

	var template: PackedScene = \
		registry.get_template("learning_lab")

	check(
		"T04",
		"Registered template can be instantiated",
		template != null
		and template.can_instantiate()
	)

	var invalid_template: PackedScene = \
		registry.get_template("unknown_template")

	check(
		"T05",
		"Unsupported template rejected",
		invalid_template == null
		and registry.has_error()
	)

	template = registry.get_template("learning_lab")

	check(
		"T06",
		"Registry recovers after invalid request",
		template != null
		and not registry.has_error()
	)


# ==================================================
# Group B - Environment generation
# Tests T07-T14
# ==================================================

func test_environment_generation() -> void:

	print_group("B", "ENVIRONMENT GENERATION")

	var environment: Node3D = track_environment(
		generator.generate_from_file(environment_file)
	)

	check(
		"T07",
		"Environment generated from JSON file",
		is_instance_valid(environment)
	)

	check(
		"T08",
		"Successful generation clears errors",
		is_instance_valid(environment)
		and not generator.has_error()
	)

	check(
		"T09",
		"Generated environment has no parent",
		is_instance_valid(environment)
		and environment.get_parent() == null
	)

	check(
		"T10",
		"Generated environment outside SceneTree",
		is_instance_valid(environment)
		and not environment.is_inside_tree()
	)

	check(
		"T11",
		"Required template attachment points exist",
		is_instance_valid(
			generator.get_stations_container(environment)
		)
		and is_instance_valid(
			generator.get_player_spawn(environment)
		)
	)

	check(
		"T12",
		"Reference environment contains three stations",
		generator.get_generated_stations(
			environment
		).size() == 3
	)

	release_environment(environment)

	# Generate from an in-memory dictionary.

	environment = track_environment(
		generator.generate_from_data(
			reference_data.duplicate(true)
		)
	)

	check(
		"T13",
		"Environment generated from dictionary",
		is_instance_valid(environment)
		and not generator.has_error()
	)

	release_environment(environment)

	# Generate a valid environment with only one station.

	var reduced_data: Dictionary = \
		reference_data.duplicate(true)

	var reduced_stations: Array = reduced_data["stations"]

	reduced_stations.resize(1)

	environment = track_environment(
		generator.generate_from_data(reduced_data)
	)

	check(
		"T14",
		"Alternative single-station environment generated",
		is_instance_valid(environment)
		and generator.get_generated_stations(
			environment
		).size() == 1
	)

	release_environment(environment)


# ==================================================
# Group C - Metadata and data independence
# Tests T15-T22
# ==================================================

func test_metadata_independence() -> void:

	print_group("C", "METADATA AND DATA INDEPENDENCE")

	var input_data: Dictionary = \
		reference_data.duplicate(true)

	var original_data: Dictionary = \
		input_data.duplicate(true)

	var environment: Node3D = track_environment(
		generator.generate_from_data(input_data)
	)

	check(
		"T15",
		"Generation does not modify caller-owned data",
		is_instance_valid(environment)
		and input_data == original_data
	)

	check(
		"T16",
		"Correct environment root name",
		is_instance_valid(environment)
		and str(environment.name)
			== str(input_data["metadata"]["environment_id"])
	)

	var required_keys: Array[String] = [
		"environment_id",
		"template_id",
		"schema_version",
		"environment_metadata",
		"learning_objectives",
		"progression_config",
		"environment_config",
		"source_configuration"
	]

	var metadata_complete: bool = \
		is_instance_valid(environment)

	if metadata_complete:

		for key in required_keys:

			if not environment.has_meta(key):
				metadata_complete = false

	check(
		"T17",
		"All eight required metadata entries exist",
		metadata_complete
	)

	var metadata: Dictionary = \
		generator.get_environment_metadata(environment)

	check(
		"T18",
		"Generated educational metadata matches source",
		is_instance_valid(environment)
		and metadata == original_data["metadata"]
	)

	check(
		"T19",
		"Learning objectives preserved",
		is_instance_valid(environment)
		and environment.get_meta(
			"learning_objectives", []
		) == original_data["learning_objectives"]
	)

	check(
		"T20",
		"Complete source configuration preserved",
		is_instance_valid(environment)
		and environment.get_meta(
			"source_configuration", {}
		) == original_data
	)

	# Modify caller-owned input after generation.

	input_data["metadata"]["title"] = "Modified input"

	var current_metadata: Dictionary = \
		generator.get_environment_metadata(environment)

	check(
		"T21",
		"Caller mutations do not affect environment",
		is_instance_valid(environment)
		and current_metadata.get("title", "")
			== original_data["metadata"]["title"]
	)

	# Modify dictionary returned by the getter.

	metadata["title"] = "Modified getter result"

	current_metadata = \
		generator.get_environment_metadata(environment)

	check(
		"T22",
		"Metadata getter returns independent copy",
		is_instance_valid(environment)
		and current_metadata.get("title", "")
			== original_data["metadata"]["title"]
	)

	release_environment(environment)


# ==================================================
# Group D - Station assembly and configuration
# Tests T23-T30
# ==================================================

func test_station_configuration() -> void:

	print_group("D", "STATION CONFIGURATION")

	var environment: Node3D = track_environment(
		generator.generate_from_data(reference_data)
	)

	var stations: Array[StationType] = \
		generator.get_generated_stations(environment)

	var source_stations: Array = \
		reference_data["stations"]

	var correct_count: bool = (
		is_instance_valid(environment)
		and stations.size() == source_stations.size()
	)

	var identity_valid: bool = correct_count
	var metadata_valid: bool = correct_count
	var tasks_valid: bool = correct_count
	var prerequisites_valid: bool = correct_count
	var objectives_valid: bool = correct_count
	var detached_valid: bool = correct_count

	var objective_map: Dictionary = {}

	for objective in reference_data["learning_objectives"]:

		objective_map[objective["objective_id"]] = \
			objective["description"]

	if correct_count:

		for index in range(stations.size()):

			var station: StationType = stations[index]
			var source: Dictionary = source_stations[index]

			identity_valid = (
				identity_valid
				and station.object_id == source["station_id"]
				and str(station.name) == source["station_id"]
			)

			metadata_valid = (
				metadata_valid
				and station.station_title
					== source["station_title"]
				and station.station_description
					== source["station_description"]
				and station.difficulty_level
					== int(source["difficulty_level"])
				and station.estimated_duration
					== int(source["estimated_duration"])
			)

			tasks_valid = (
				tasks_valid
				and station.task_type == source["task_type"]
				and station.get_task_file()
					== source["task_file"]
				and station.has_task_file()
			)

			var expected_prerequisites: Array[String] = []

			for prerequisite in source["prerequisite_station_ids"]:
				expected_prerequisites.append(str(prerequisite))

			prerequisites_valid = (
				prerequisites_valid
				and station.get_prerequisite_ids()
					== expected_prerequisites
			)

			var expected_objectives: PackedStringArray = []

			for objective_id in source["learning_objective_ids"]:

				expected_objectives.append(
					str(objective_map[objective_id])
				)

			objectives_valid = (
				objectives_valid
				and station.learning_objective
					== "\n".join(expected_objectives)
			)

			detached_valid = (
				detached_valid
				and not station.is_inside_tree()
				and station.get_parent()
					== generator.get_stations_container(environment)
			)

	check(
		"T23",
		"Correct number of generated stations",
		correct_count
	)

	check(
		"T24",
		"Station identities correctly configured",
		identity_valid
	)

	check(
		"T25",
		"Station educational metadata preserved",
		metadata_valid
	)

	check(
		"T26",
		"Station task configuration preserved",
		tasks_valid
	)

	check(
		"T27",
		"Station prerequisites preserved",
		prerequisites_valid
	)

	check(
		"T28",
		"Learning objective descriptions resolved",
		objectives_valid
	)

	check(
		"T29",
		"Stations remain detached before insertion",
		detached_valid
	)

	# Enter SceneTree to initialize station state machines.

	var states_valid: bool = false

	if correct_count:

		add_child(environment)

		states_valid = (
			stations.size() == 3
			and stations[0].is_node_ready()
			and stations[1].is_node_ready()
			and stations[2].is_node_ready()
			and stations[0].is_available()
			and stations[1].is_locked()
			and stations[2].is_locked()
		)

	check(
		"T30",
		"Runtime station states initialized correctly",
		states_valid
	)

	release_environment(environment)


# ==================================================
# Group E - Spatial transformations and geometry
# Tests T31-T40
# ==================================================

func test_spatial_transformations() -> void:

	print_group("E", "SPATIAL TRANSFORMATIONS AND GEOMETRY")

	var modified_data: Dictionary = \
		reference_data.duplicate(true)

	modified_data["stations"][0]["transform"]["position"] = \
		[-6.0, 0.0, -2.0]

	modified_data["stations"][0]["transform"]["rotation_degrees"] = \
		[0.0, 45.0, 0.0]

	modified_data["stations"][1]["transform"]["position"] = \
		[1.0, 0.0, -3.0]

	modified_data["stations"][2]["transform"]["position"] = \
		[5.0, 0.0, -1.0]

	modified_data["environment"]["player_spawn"]["position"] = \
		[2.0, 0.0, 7.0]

	modified_data["environment"]["player_spawn"]["rotation_degrees"] = \
		[0.0, 90.0, 0.0]

	var environment: Node3D = track_environment(
		generator.generate_from_data(modified_data)
	)

	var stations: Array[StationType] = \
		generator.get_generated_stations(environment)

	var spawn: Marker3D = \
		generator.get_player_spawn(environment)

	check(
		"T31",
		"Alternative spatial configuration accepted",
		is_instance_valid(environment)
		and stations.size() == 3
	)

	check(
		"T32",
		"Alternative station position applied",
		stations.size() == 3
		and stations[0].position.is_equal_approx(
			Vector3(-6, 0, -2)
		)
	)

	check(
		"T33",
		"Alternative station rotation applied",
		stations.size() == 3
		and stations[0].rotation_degrees.is_equal_approx(
			Vector3(0, 45, 0)
		)
	)

	check(
		"T34",
		"All alternative station positions applied",
		stations.size() == 3
		and stations[1].position.is_equal_approx(
			Vector3(1, 0, -3)
		)
		and stations[2].position.is_equal_approx(
			Vector3(5, 0, -1)
		)
	)

	check(
		"T35",
		"Alternative player spawn position applied",
		is_instance_valid(spawn)
		and spawn.position.is_equal_approx(
			Vector3(2, 0, 7)
		)
	)

	check(
		"T36",
		"Alternative player spawn rotation applied",
		is_instance_valid(spawn)
		and spawn.rotation_degrees.is_equal_approx(
			Vector3(0, 90, 0)
		)
	)

	# Enter SceneTree for world-space geometry tests.

	var floor_valid: bool = false
	var mesh_alignment_valid: bool = false
	var collision_alignment_valid: bool = false
	var geometry_consistency_valid: bool = false

	if is_instance_valid(environment):

		add_child(environment)

		var floor_collision: CollisionShape3D = \
			environment.get_node_or_null(
				"Floor/CollisionShape3D"
			) as CollisionShape3D

		if floor_collision != null \
		and floor_collision.shape is BoxShape3D:

			var floor_shape: BoxShape3D = \
				floor_collision.shape as BoxShape3D

			var floor_box: AABB = AABB(
				-floor_shape.size * 0.5,
				floor_shape.size
			)

			var floor_bounds: Vector2 = \
				get_vertical_bounds(
					floor_box,
					floor_collision.global_transform
				)

			var floor_top: float = floor_bounds.y

			floor_valid = (
				absf(floor_top) < EPSILON
				and not floor_collision.disabled
			)

			mesh_alignment_valid = stations.size() == 3
			collision_alignment_valid = stations.size() == 3
			geometry_consistency_valid = stations.size() == 3

			for station in stations:

				var mesh_node: MeshInstance3D = \
					station.get_node_or_null(
						"MeshInstance3D"
					) as MeshInstance3D

				var collision_node: CollisionShape3D = \
					station.get_node_or_null(
						"CollisionShape3D"
					) as CollisionShape3D

				if mesh_node == null \
				or mesh_node.mesh == null \
				or collision_node == null \
				or not collision_node.shape is BoxShape3D:

					mesh_alignment_valid = false
					collision_alignment_valid = false
					geometry_consistency_valid = false
					continue

				var mesh_bounds: Vector2 = \
					get_vertical_bounds(
						mesh_node.mesh.get_aabb(),
						mesh_node.global_transform
					)

				var collision_shape: BoxShape3D = \
					collision_node.shape as BoxShape3D

				var collision_box: AABB = AABB(
					-collision_shape.size * 0.5,
					collision_shape.size
				)

				var collision_bounds: Vector2 = \
					get_vertical_bounds(
						collision_box,
						collision_node.global_transform
					)

				mesh_alignment_valid = (
					mesh_alignment_valid
					and absf(mesh_bounds.x - floor_top)
						< EPSILON
				)

				collision_alignment_valid = (
					collision_alignment_valid
					and absf(collision_bounds.x - floor_top)
						< EPSILON
					and not collision_node.disabled
				)

				geometry_consistency_valid = (
					geometry_consistency_valid
					and mesh_bounds.is_equal_approx(
						collision_bounds
					)
					and mesh_node.global_transform.is_equal_approx(
						collision_node.global_transform
					)
					and mesh_node.mesh.get_aabb().is_equal_approx(
						collision_box
					)
				)

				print(
					"[Geometry] ", station.object_id,
					" | Floor top: ", floor_top,
					" | Mesh bounds: ", mesh_bounds,
					" | Collision bounds: ", collision_bounds
				)

	check(
		"T37",
		"Floor upper boundary is Y = 0",
		floor_valid
	)

	check(
		"T38",
		"All station meshes aligned with floor",
		mesh_alignment_valid
	)

	check(
		"T39",
		"All station collisions aligned with floor",
		collision_alignment_valid
	)

	check(
		"T40",
		"Visual and collision geometry are consistent",
		geometry_consistency_valid
	)

	release_environment(environment)


# ==================================================
# Group F - Multiple environment instances
# Tests T41-T46
# ==================================================

func test_multiple_instances() -> void:

	print_group("F", "MULTIPLE ENVIRONMENT INSTANCES")

	var environment_a: Node3D = track_environment(
		generator.generate_from_data(reference_data)
	)

	var environment_b: Node3D = track_environment(
		generator.generate_from_data(reference_data)
	)

	var both_valid: bool = (
		is_instance_valid(environment_a)
		and is_instance_valid(environment_b)
	)

	check(
		"T41",
		"Two environments generated independently",
		both_valid
	)

	check(
		"T42",
		"Environment roots are distinct instances",
		both_valid
		and environment_a != environment_b
	)

	var stations_a: Array[StationType] = \
		generator.get_generated_stations(environment_a)

	var stations_b: Array[StationType] = \
		generator.get_generated_stations(environment_b)

	var independent_stations: bool = (
		stations_a.size() == 3
		and stations_b.size() == 3
	)

	if independent_stations:

		for index in range(3):

			if stations_a[index] == stations_b[index]:
				independent_stations = false

	check(
		"T43",
		"Station instances are independent",
		independent_stations
	)

	var transform_independent: bool = false

	if independent_stations:

		var original_position: Vector3 = \
			stations_b[0].position

		stations_a[0].position += Vector3(1, 0, 0)

		transform_independent = (
			stations_b[0].position.is_equal_approx(
				original_position
			)
		)

	check(
		"T44",
		"Station transformations are independent",
		transform_independent
	)

	var metadata_independent: bool = false

	if both_valid:

		var metadata_a: Dictionary = \
			environment_a.get_meta("environment_metadata")

		var metadata_b: Dictionary = \
			environment_b.get_meta("environment_metadata")

		var original_title: String = \
			str(metadata_b["title"])

		metadata_a["title"] = "Environment A modified"

		metadata_independent = (
			metadata_b["title"] == original_title
		)

	check(
		"T45",
		"Environment metadata instances are independent",
		metadata_independent
	)

	release_environment(environment_a)

	check(
		"T46",
		"Releasing one environment preserves the other",
		not is_instance_valid(environment_a)
		and is_instance_valid(environment_b)
		and generator.get_generated_stations(
			environment_b
		).size() == 3
	)

	release_environment(environment_b)


# ==================================================
# Group G - Invalid configurations
# Tests T47-T54
# ==================================================

func test_invalid_configurations() -> void:

	print_group("G", "INVALID CONFIGURATIONS")

	# T47: Nonexistent JSON file.

	var result: Node3D = generator.generate_from_file(
		"res://data/environments/__missing_test_file__.json"
	)

	check_rejection(
		"T47",
		"Missing environment file rejected",
		result
	)

	# T48: Empty dictionary.

	result = generator.generate_from_data({})

	check_rejection(
		"T48",
		"Empty environment dictionary rejected",
		result
	)

	# T49: Unsupported schema version.

	var invalid_data: Dictionary = \
		reference_data.duplicate(true)

	invalid_data["schema_version"] = "999.0"

	reject_configuration(
		"T49",
		"Unsupported schema version rejected",
		invalid_data
	)

	# T50: Unsupported environment template.

	invalid_data = reference_data.duplicate(true)

	invalid_data["environment"]["template_id"] = \
		"unknown_template"

	reject_configuration(
		"T50",
		"Unsupported environment template rejected",
		invalid_data
	)

	# T51: Missing station configuration.

	invalid_data = reference_data.duplicate(true)

	invalid_data["stations"] = []

	reject_configuration(
		"T51",
		"Empty station configuration rejected",
		invalid_data
	)

	# T52: Duplicate station ID.

	invalid_data = reference_data.duplicate(true)

	invalid_data["stations"][1]["station_id"] = \
		invalid_data["stations"][0]["station_id"]

	reject_configuration(
		"T52",
		"Duplicate station identifier rejected",
		invalid_data
	)

	# T53: Unknown prerequisite.

	invalid_data = reference_data.duplicate(true)

	invalid_data["stations"][1]["prerequisite_station_ids"] = \
		["unknown_station"]

	reject_configuration(
		"T53",
		"Unknown prerequisite rejected",
		invalid_data
	)

	# T54: Invalid spatial vector.

	invalid_data = reference_data.duplicate(true)

	invalid_data["stations"][0]["transform"]["position"] = \
		[1.0, 2.0]

	reject_configuration(
		"T54",
		"Invalid spatial vector rejected",
		invalid_data
	)


# ==================================================
# Group H - Cleanup and recovery
# Tests T55-T60
# ==================================================

func test_cleanup_and_recovery() -> void:

	print_group("H", "CLEANUP AND RECOVERY")

	# T55: Template without required attachment points.

	var incomplete_template: Node3D = Node3D.new()

	var accepted: bool = \
		generator.validate_template_interface(
			incomplete_template
		)

	check(
		"T55",
		"Incomplete template interface rejected",
		not accepted
		and generator.has_error()
	)

	incomplete_template.free()

	# T56: Template with nonempty station container.

	var template: PackedScene = \
		registry.get_template("learning_lab")

	var populated_template: Node3D = null

	if template != null:
		populated_template = template.instantiate() as Node3D

	var populated_rejected: bool = false

	if is_instance_valid(populated_template):

		var container: Node3D = \
			generator.get_stations_container(
				populated_template
			)

		if container != null:

			container.add_child(Node3D.new())

			populated_rejected = (
				not generator.validate_template_interface(
					populated_template
				)
				and generator.has_error()
			)

	check(
		"T56",
		"Nonempty template station container rejected",
		populated_rejected
	)

	if is_instance_valid(populated_template):
		populated_template.free()

	# T57: Explicit rollback helper test.
	# Simulate a partially assembled environment.

	var partial_environment: Node3D = Node3D.new()
	var partial_child: Node3D = Node3D.new()

	partial_environment.add_child(partial_child)

	var rollback_result: Node3D = generator.fail(
		"Simulated assembly failure",
		partial_environment
	)

	check(
		"T57",
		"Rollback releases partial environment and children",
		rollback_result == null
		and not is_instance_valid(partial_environment)
		and not is_instance_valid(partial_child)
		and generator.has_error()
	)

	# T58: Recovery after simulated failure.

	var environment: Node3D = track_environment(
		generator.generate_from_data(reference_data)
	)

	check(
		"T58",
		"Generator recovers after rollback",
		is_instance_valid(environment)
		and not generator.has_error()
	)

	release_environment(environment)

	# T59: Repeated generation and release.

	var lifecycle_valid: bool = true

	for index in range(5):

		var generated: Node3D = track_environment(
			generator.generate_from_data(reference_data)
		)

		if not is_instance_valid(generated):

			lifecycle_valid = false
			continue

		if generator.get_generated_stations(
			generated
		).size() != 3:

			lifecycle_valid = false

		release_environment(generated)

		if is_instance_valid(generated):
			lifecycle_valid = false

	check(
		"T59",
		"Five generation and release cycles completed",
		lifecycle_valid
	)

	# T60: Final test-owned node cleanup.

	release_all_environments()

	check(
		"T60",
		"No test-owned environment nodes remain",
		owned_environments.is_empty()
		and get_child_count() == 0
	)


# ==================================================
# Geometry utility
# ==================================================

func get_vertical_bounds(
	local_bounds: AABB,
	world_transform: Transform3D
) -> Vector2:

	var minimum_y: float = INF
	var maximum_y: float = -INF

	# Transform all eight corners into world space.

	for x in range(2):

		for y in range(2):

			for z in range(2):

				var corner: Vector3 = \
					local_bounds.position + Vector3(
						local_bounds.size.x * x,
						local_bounds.size.y * y,
						local_bounds.size.z * z
					)

				var world_corner: Vector3 = \
					world_transform * corner

				minimum_y = minf(
					minimum_y,
					world_corner.y
				)

				maximum_y = maxf(
					maximum_y,
					world_corner.y
				)

	return Vector2(minimum_y, maximum_y)


# ==================================================
# Negative test utilities
# ==================================================

func reject_configuration(
	test_id: String,
	description: String,
	data: Dictionary
) -> void:

	var result: Node3D = \
		generator.generate_from_data(data)

	check_rejection(
		test_id,
		description,
		result
	)


func check_rejection(
	test_id: String,
	description: String,
	result: Node3D
) -> void:

	var rejected: bool = (
		result == null
		and generator.has_error()
		and not generator.get_last_error().is_empty()
	)

	check(test_id, description, rejected)

	if print_expected_errors:

		print(
			"[Expected rejection] ",
			generator.get_last_error()
		)

	# Prevent leaks if invalid input was accepted.

	if is_instance_valid(result):
		result.free()


# ==================================================
# Environment ownership and cleanup
# ==================================================

func track_environment(
	environment: Node3D
) -> Node3D:

	if is_instance_valid(environment):

		owned_environments.append(environment)

	return environment


func release_environment(
	environment: Node3D
) -> void:

	if not is_instance_valid(environment):
		return

	owned_environments.erase(environment)

	environment.free()


func release_all_environments() -> void:

	for environment in owned_environments:

		if is_instance_valid(environment):
			environment.free()

	owned_environments.clear()


func _exit_tree() -> void:

	release_all_environments()


# ==================================================
# Test assertions
# ==================================================

func check(
	test_id: String,
	description: String,
	condition: bool
) -> void:

	if condition:

		passed_tests += 1

		print(
			"[PASS] ",
			test_id,
			" - ",
			description
		)

	else:

		failed_tests += 1
		failed_test_ids.append(test_id)

		print(
			"[FAIL] ",
			test_id,
			" - ",
			description
		)


func print_group(
	group_id: String,
	description: String
) -> void:

	print("")
	print("------------------------------------------")
	print("GROUP ", group_id, " - ", description)
	print("------------------------------------------")


# ==================================================
# Test summary
# ==================================================

func print_summary() -> void:

	var expected_tests: int = 60

	if not run_negative_tests:
		expected_tests = 52

	var executed_tests: int = \
		passed_tests + failed_tests

	print("")
	print("==========================================")
	print("COMPREHENSIVE GENERATOR TEST SUMMARY")
	print("==========================================")

	print("Expected tests: ", expected_tests)
	print("Executed tests: ", executed_tests)
	print("Passed: ", passed_tests)
	print("Failed: ", failed_tests)

	if failed_tests > 0:

		print(
			"Failed test IDs: ",
			failed_test_ids
		)

	if passed_tests == expected_tests \
	and failed_tests == 0:

		print(
			"RESULT: ALL ",
			expected_tests,
			" TESTS PASSED"
		)

	else:

		print("RESULT: TESTS FAILED OR INCOMPLETE")

	print("==========================================")
