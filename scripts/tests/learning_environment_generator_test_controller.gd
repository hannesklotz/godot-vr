
# ==================================================
# Project: EduQuestVR
# Module: LearningEnvironmentGeneratorTestController
# Description: Isolated environment generation test
# Version: Phase 4D - Step 4.30
# ==================================================

extends Node3D


# ==================================================
# Dependencies
# ==================================================

const GeneratorType = preload(
	"res://scripts/generators/learning_environment_generator.gd"
)

const StationType = preload(
	"res://scenes/stations/learning_station.gd"
)


# ==================================================
# Inspector configuration
# ==================================================

@export_file("*.json")
var environment_file: String = \
	"res://data/environments/python_data_structures_001.json"

@export var environment_container: Node3D

@export var overview_camera: Camera3D

@export var spawn_camera: Camera3D

@export var generate_on_ready: bool = true

@export var debug_logging: bool = true

@export var show_spawn_indicator: bool = true

@export var camera_eye_height: float = 1.65


# ==================================================
# Runtime state
# ==================================================

var generator: GeneratorType = GeneratorType.new()

var generated_environment: Node3D = null

var spawn_indicator: Node3D = null

var passed_tests: int = 0

var failed_tests: int = 0

var generation_count: int = 0

# Runtime diagnostic counters.
var diagnostic_passed: int = 0
var diagnostic_failed: int = 0
var diagnostics_running: bool = false


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	generator.debug_logging = debug_logging

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	print("")
	print("==========================================")
	print("EDUQUESTVR - ENVIRONMENT GENERATOR TEST")
	print("==========================================")

	if not validate_test_configuration():

		return

	configure_overview_camera()

	overview_camera.make_current()

	print_controls()

	if generate_on_ready:

		generate_environment()


# ==================================================
# Validate test scene configuration
# ==================================================

func validate_test_configuration() -> bool:

	if not is_instance_valid(environment_container):

		push_error(
			"[GeneratorTest] Environment Container missing"
		)

		return false

	if not is_instance_valid(overview_camera):

		push_error(
			"[GeneratorTest] Overview Camera missing"
		)

		return false

	if not is_instance_valid(spawn_camera):

		push_error(
			"[GeneratorTest] Spawn Camera missing"
		)

		return false

	if environment_container.get_child_count() != 0:

		push_error(
			"[GeneratorTest] Environment Container must be empty"
		)

		return false

	return true


# ==================================================
# Generate environment
# ==================================================

func generate_environment() -> void:

	print("")
	print("------------------------------------------")
	print("GENERATING LEARNING ENVIRONMENT")
	print("------------------------------------------")

	passed_tests = 0
	failed_tests = 0

	# Release any previously generated environment.
	remove_environment()

	# Generate complete detached environment.
	var environment: Node3D = \
		generator.generate_from_file(
			environment_file
		)

	# T01: Environment successfully generated.
	check(
		"T01",
		"Environment generated successfully",
		is_instance_valid(environment)
	)

	if not is_instance_valid(environment):

		print(
			"[GeneratorTest] Generation failed: ",
			generator.get_last_error()
		)

		print_summary()

		return

	generated_environment = environment

	generation_count += 1

	# T02: Generator has no error.
	check(
		"T02",
		"Generator reports no error",
		not generator.has_error()
	)

	# T03: Root is unparented.
	check(
		"T03",
		"Generated environment is unparented",
		environment.get_parent() == null
	)

	# T04: Environment is outside SceneTree.
	check(
		"T04",
		"Environment is outside SceneTree",
		not environment.is_inside_tree()
	)

	# Execute remaining detached tests.
	test_detached_environment(environment)

	# Insert complete environment into SceneTree.
	environment_container.add_child(environment)

	# Execute runtime tests.
	test_runtime_environment(environment)

	# Configure visual test cameras.
	configure_spawn_camera()

	overview_camera.make_current()

	# Add optional test-only spawn visualization.
	if show_spawn_indicator:

		create_spawn_indicator()

	print_environment_information()

	print_summary()


# ==================================================
# Detached environment tests
# ==================================================

func test_detached_environment(
	environment: Node3D
) -> void:

	var stations_container: Node3D = \
		generator.get_stations_container(
			environment
		)

	var stations: Array[StationType] = \
		generator.get_generated_stations(
			environment
		)

	var player_spawn: Marker3D = \
		generator.get_player_spawn(
			environment
		)

	# T05: Environment ID.
	check(
		"T05",
		"Correct environment identifier",
		generator.get_environment_id(environment)
			== "python_data_structures_001"
	)

	# T06: Correct environment metadata.
	var metadata: Dictionary = \
		generator.get_environment_metadata(
			environment
		)

	check(
		"T06",
		"Correct educational environment title",
		metadata.get("title", "")
			== "Python Data Structures"
	)

	# T07: Correct template.
	check(
		"T07",
		"Correct environment template",
		environment.get_meta("template_id", "")
			== "learning_lab"
	)

	# T08: Physical floor and collision exist.
	var floor_node: StaticBody3D = \
		environment.get_node_or_null(
			"Floor"
		) as StaticBody3D

	var floor_valid: bool = false

	if floor_node != null:

		var collision: CollisionShape3D = \
			floor_node.get_node_or_null(
				"CollisionShape3D"
			) as CollisionShape3D

		floor_valid = (
			collision != null
			and collision.shape is BoxShape3D
			and not collision.disabled
		)

	check(
		"T08",
		"Physical floor and collision exist",
		floor_valid
	)

	# T09: Lighting and environment exist.
	check(
		"T09",
		"Lighting and WorldEnvironment exist",
		environment.get_node_or_null(
			"DirectionalLight3D"
		) is DirectionalLight3D
		and environment.get_node_or_null(
			"WorldEnvironment"
		) is WorldEnvironment
	)

	# T10: Stations container exists.
	check(
		"T10",
		"LearningStations container exists",
		is_instance_valid(stations_container)
	)

	# T11: Exactly three stations generated.
	check(
		"T11",
		"Exactly three learning stations generated",
		stations.size() == 3
		and stations_container != null
		and stations_container.get_child_count() == 3
	)

	# T12: Stations are outside SceneTree.
	var all_detached: bool = stations.size() == 3

	for station in stations:

		if station.is_inside_tree():

			all_detached = false

	check(
		"T12",
		"All stations remain outside SceneTree",
		all_detached
	)

	# T13: Correct station identifiers.
	var station_ids: Array[String] = []

	for station in stations:

		station_ids.append(station.object_id)

	check(
		"T13",
		"Correct learning station identifiers",
		station_ids == [
			"learning_001",
			"learning_002",
			"learning_003"
		]
	)

	# T14: Correct station positions.
	var positions_valid: bool = false

	if stations.size() == 3:

		positions_valid = (
			stations[0].position.is_equal_approx(
				Vector3(-4, 0, 0)
			)
			and stations[1].position.is_equal_approx(
				Vector3(0, 0, 0)
			)
			and stations[2].position.is_equal_approx(
				Vector3(4, 0, 0)
			)
		)

	check(
		"T14",
		"Correct JSON-defined station positions",
		positions_valid
	)

	# T15: Player spawn marker exists.
	check(
		"T15",
		"PlayerSpawn Marker3D exists",
		is_instance_valid(player_spawn)
	)

	# T16: Correct spawn position and rotation.
	var spawn_valid: bool = false

	if player_spawn != null:

		spawn_valid = (
			player_spawn.position.is_equal_approx(
				Vector3(0, 0, 5)
			)
			and player_spawn.rotation_degrees.is_equal_approx(
				Vector3.ZERO
			)
		)

	check(
		"T16",
		"Correct player spawn transformation",
		spawn_valid
	)


# ==================================================
# Runtime environment tests
# ==================================================

func test_runtime_environment(
	environment: Node3D
) -> void:

	var stations: Array[StationType] = \
		generator.get_generated_stations(
			environment
		)

	# T17: Environment inside SceneTree.
	check(
		"T17",
		"Environment inserted into SceneTree",
		environment.is_inside_tree()
		and environment.get_parent()
			== environment_container
	)

	# T18: All stations initialized.
	var all_initialized: bool = stations.size() == 3

	for station in stations:

		if not station.is_inside_tree():

			all_initialized = false

		if not station.is_node_ready():

			all_initialized = false

	check(
		"T18",
		"All learning stations initialized",
		all_initialized
	)

	# T19: Correct runtime station states.
	var states_valid: bool = false

	if stations.size() == 3:

		states_valid = (
			stations[0].is_available()
			and stations[1].is_locked()
			and stations[2].is_locked()
		)

	check(
		"T19",
		"Correct initial runtime station states",
		states_valid
	)

	# T20: All task files available.
	var task_files_valid: bool = stations.size() == 3

	for station in stations:

		if not station.has_task_file():

			task_files_valid = false

	check(
		"T20",
		"All educational task files available",
		task_files_valid
	)


# ==================================================
# Overview camera
# ==================================================

func configure_overview_camera() -> void:

	overview_camera.global_position = \
		Vector3(0, 10, 14)

	overview_camera.look_at(
		Vector3(0, 0, 0),
		Vector3.UP
	)


# ==================================================
# Spawn camera
# ==================================================

func configure_spawn_camera() -> void:

	if not is_instance_valid(generated_environment):

		return

	var player_spawn: Marker3D = \
		generator.get_player_spawn(
			generated_environment
		)

	if player_spawn == null:

		return

	var spawn_transform: Transform3D = \
		player_spawn.global_transform

	# Use the marker's orientation and position.
	spawn_camera.global_transform = spawn_transform

	# Position camera at learner eye height.
	spawn_camera.global_position += \
		spawn_transform.basis.y.normalized() \
		* camera_eye_height


# ==================================================
# Spawn indicator
# ==================================================

func create_spawn_indicator() -> void:

	remove_spawn_indicator()

	if not is_instance_valid(generated_environment):

		return

	var player_spawn: Marker3D = \
		generator.get_player_spawn(
			generated_environment
		)

	if player_spawn == null:

		return

	spawn_indicator = Node3D.new()

	spawn_indicator.name = "SpawnIndicator"

	add_child(spawn_indicator)

	spawn_indicator.global_transform = \
		player_spawn.global_transform

	# Orange material for spawn visualization.
	var material: StandardMaterial3D = \
		StandardMaterial3D.new()

	material.albedo_color = Color(
		1.0, 0.55, 0.05
	)

	material.shading_mode = \
		BaseMaterial3D.SHADING_MODE_UNSHADED

	# Circular floor marker.
	var marker_mesh: CylinderMesh = \
		CylinderMesh.new()

	marker_mesh.top_radius = 0.35
	marker_mesh.bottom_radius = 0.35
	marker_mesh.height = 0.04

	var marker_instance: MeshInstance3D = \
		MeshInstance3D.new()

	marker_instance.mesh = marker_mesh
	marker_instance.material_override = material
	marker_instance.position.y = 0.025

	spawn_indicator.add_child(marker_instance)

	# Forward direction indicator (-Z).
	var direction_mesh: BoxMesh = BoxMesh.new()

	direction_mesh.size = Vector3(
		0.10, 0.04, 0.9
	)

	var direction_instance: MeshInstance3D = \
		MeshInstance3D.new()

	direction_instance.mesh = direction_mesh
	direction_instance.material_override = material

	direction_instance.position = \
		Vector3(0, 0.025, -0.65)

	spawn_indicator.add_child(direction_instance)

	# Floating label.
	var spawn_label: Label3D = Label3D.new()

	spawn_label.text = "PLAYER SPAWN"
	spawn_label.font_size = 48
	spawn_label.pixel_size = 0.005
	spawn_label.modulate = Color(
		1.0, 0.65, 0.1
	)

	spawn_label.billboard = \
		BaseMaterial3D.BILLBOARD_ENABLED

	spawn_label.position = Vector3(
		0, 0.55, 0
	)

	spawn_indicator.add_child(spawn_label)


# ==================================================
# Remove spawn indicator
# ==================================================

func remove_spawn_indicator() -> void:

	if is_instance_valid(spawn_indicator):

		spawn_indicator.free()

	spawn_indicator = null


# ==================================================
# Remove generated environment
# ==================================================

func remove_environment() -> void:

	remove_spawn_indicator()

	if is_instance_valid(overview_camera):

		overview_camera.make_current()

	if is_instance_valid(generated_environment):

		var environment_id: String = \
			generator.get_environment_id(
				generated_environment
			)

		generated_environment.free()

		print(
			"[GeneratorTest] Environment released: ",
			environment_id
		)

	generated_environment = null


# ==================================================
# Keyboard test controls
# ==================================================

func _unhandled_key_input(
	event: InputEvent
) -> void:

	if not event is InputEventKey:

		return

	var key_event: InputEventKey = \
		event as InputEventKey

	if not key_event.pressed:

		return

	if key_event.echo:

		return

	match key_event.keycode:

		KEY_1:

			overview_camera.make_current()

			print(
				"[GeneratorTest] Overview camera"
			)

		KEY_2:

			if is_instance_valid(generated_environment):

				spawn_camera.make_current()

				print(
					"[GeneratorTest] Spawn camera"
				)

		KEY_R:

			generate_environment()

		KEY_DELETE:

			remove_environment()

			print(
				"[GeneratorTest] Remaining environments: ",
				environment_container.get_child_count()
			)

		KEY_P:

			print_environment_information()

		KEY_M:

			show_spawn_indicator = \
				not show_spawn_indicator

			if show_spawn_indicator:

				create_spawn_indicator()

			else:

				remove_spawn_indicator()

		KEY_H:

			print_controls()
		
		KEY_T:

			run_runtime_diagnostics()
		_:

			return

	get_viewport().set_input_as_handled()


# ==================================================
# Print environment information
# ==================================================

func print_environment_information() -> void:

	if not is_instance_valid(generated_environment):

		print(
			"[GeneratorTest] No generated environment"
		)

		return

	var metadata: Dictionary = \
		generator.get_environment_metadata(
			generated_environment
		)

	var stations: Array[StationType] = \
		generator.get_generated_stations(
			generated_environment
		)

	var player_spawn: Marker3D = \
		generator.get_player_spawn(
			generated_environment
		)

	print("")
	print("==========================================")
	print("GENERATED ENVIRONMENT INFORMATION")
	print("==========================================")

	print(
		"Environment ID: ",
		generator.get_environment_id(
			generated_environment
		)
	)

	print("Title: ", metadata.get("title", ""))
	print("Domain: ", metadata.get("domain", ""))
	print("Topic: ", metadata.get("topic", ""))
	print("Language: ", metadata.get("language", ""))
	print("Difficulty: ", metadata.get("difficulty_level", 0))
	print("Duration: ", metadata.get("estimated_duration", 0))
	print("Generation count: ", generation_count)
	print("Station count: ", stations.size())
	print(
		"Template: ",
		generated_environment.get_meta(
			"template_id", ""
		)
	)

	print(
		"Schema version: ",
		generated_environment.get_meta(
			"schema_version", ""
		)
	)

	var objectives: Array = \
		generated_environment.get_meta(
			"learning_objectives", []
		)

	print("Learning objectives: ", objectives.size())

	var progression: Dictionary = \
		generated_environment.get_meta(
			"progression_config", {}
		)

	print(
		"Progression mode: ",
		progression.get("mode", "")
	)

	print(
		"Runtime environment count: ",
		environment_container.get_child_count()
	)

	print(
		"Spawn indicator count: ",
		count_spawn_indicators()
	)

	if player_spawn != null:

		print("Spawn position: ", player_spawn.position)

		print(
			"Spawn rotation: ",
			player_spawn.rotation_degrees
		)

	for station in stations:

		print("------------------------------------------")

		print("Station ID: ", station.object_id)
		print("Title: ", station.station_title)
		print("State: ", station.get_state_name())
		print("Position: ", station.position)
		print("Rotation: ", station.rotation_degrees)
		print("Task type: ", station.task_type)
		print("Task file: ", station.get_task_file())
		print("Prerequisites: ", station.get_prerequisite_ids())
		print("Objective: ", station.learning_objective)

	print("==========================================")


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

		print(
			"[FAIL] ",
			test_id,
			" - ",
			description
		)


# ==================================================
# Test summary
# ==================================================

func print_summary() -> void:

	print("")
	print("==========================================")
	print("ENVIRONMENT GENERATOR SMOKE TEST SUMMARY")
	print("==========================================")

	print("Expected tests: 20")
	print("Executed tests: ", passed_tests + failed_tests)
	print("Passed: ", passed_tests)
	print("Failed: ", failed_tests)

	if passed_tests == 20 and failed_tests == 0:

		print("RESULT: ALL 20 TESTS PASSED")

	else:

		print("RESULT: TESTS FAILED OR INCOMPLETE")

	print("==========================================")


# ==================================================
# Print keyboard controls
# ==================================================

func print_controls() -> void:

	print("")
	print("==========================================")
	print("ENVIRONMENT GENERATOR TEST CONTROLS")
	print("==========================================")

	print("1      - Overview camera")
	print("2      - Player spawn camera")
	print("R      - Regenerate environment")
	print("DELETE - Remove environment")
	print("P      - Print environment information")
	print("M      - Toggle spawn indicator")
	print("H      - Show keyboard controls")
	print("T      - Run automated runtime diagnostics")

	print("==========================================")

# ==================================================
# Phase 4D - Automated runtime diagnostics
# ==================================================

func run_runtime_diagnostics() -> void:

	if diagnostics_running:
		return

	diagnostics_running = true

	diagnostic_passed = 0
	diagnostic_failed = 0

	print("")
	print("==========================================")
	print("EDUQUESTVR - RUNTIME DIAGNOSTICS")
	print("==========================================")

	# Establish a deterministic initial configuration.
	show_spawn_indicator = true

	generate_environment()

	if not is_instance_valid(generated_environment):

		diagnostic_check(
			"D00",
			"Diagnostic environment available",
			false
		)

		print_diagnostic_summary()

		diagnostics_running = false
		return

	test_spawn_indicator()
	test_runtime_structure()
	test_environment_regeneration()
	test_environment_removal()

	print_diagnostic_summary()

	diagnostics_running = false


# ==================================================
# Group A - Spawn indicator
# ==================================================

func test_spawn_indicator() -> void:

	print("")
	print("GROUP A - SPAWN INDICATOR")
	print("------------------------------------------")

	var player_spawn: Marker3D = \
		generator.get_player_spawn(
			generated_environment
		)

	# D01: Indicator exists.
	diagnostic_check(
		"D01",
		"Spawn indicator exists",
		is_instance_valid(spawn_indicator)
	)

	# D02: Indicator is inside SceneTree.
	diagnostic_check(
		"D02",
		"Spawn indicator is inside SceneTree",
		is_instance_valid(spawn_indicator)
		and spawn_indicator.is_inside_tree()
	)

	# D03: Correct global position.
	diagnostic_check(
		"D03",
		"Correct spawn indicator position",
		is_instance_valid(spawn_indicator)
		and is_instance_valid(player_spawn)
		and spawn_indicator.global_position.is_equal_approx(
			player_spawn.global_position
		)
	)

	# D04: Correct global orientation.
	diagnostic_check(
		"D04",
		"Correct spawn indicator orientation",
		is_instance_valid(spawn_indicator)
		and is_instance_valid(player_spawn)
		and spawn_indicator.global_basis.is_equal_approx(
			player_spawn.global_basis
		)
	)

	# D05: Correct visual components and direction.
	var geometry_valid: bool = false

	if is_instance_valid(spawn_indicator):

		if spawn_indicator.get_child_count() == 3:

			var marker: MeshInstance3D = \
				spawn_indicator.get_child(0) \
				as MeshInstance3D

			var direction: MeshInstance3D = \
				spawn_indicator.get_child(1) \
				as MeshInstance3D

			var label: Label3D = \
				spawn_indicator.get_child(2) \
				as Label3D

			if marker != null \
			and direction != null \
			and label != null:

				var material: StandardMaterial3D = \
					marker.material_override \
					as StandardMaterial3D

				geometry_valid = (
					marker.mesh is CylinderMesh
					and direction.mesh is BoxMesh
					and direction.position.is_equal_approx(
						Vector3(0, 0.025, -0.65)
					)
					and label.text == "PLAYER SPAWN"
					and material != null
					and material.albedo_color.is_equal_approx(
						Color(1.0, 0.55, 0.05)
					)
					and direction.material_override == material
				)

	diagnostic_check(
		"D05",
		"Correct orange geometry and negative Z direction",
		geometry_valid
	)

	# D06: Remove indicator.
	var old_indicator: Node3D = spawn_indicator

	show_spawn_indicator = false
	remove_spawn_indicator()

	diagnostic_check(
		"D06",
		"Spawn indicator removed successfully",
		spawn_indicator == null
		and not is_instance_valid(old_indicator)
	)

	# D07: Restore indicator.
	show_spawn_indicator = true
	create_spawn_indicator()

	diagnostic_check(
		"D07",
		"Spawn indicator restored successfully",
		is_instance_valid(spawn_indicator)
		and spawn_indicator.is_inside_tree()
		and spawn_indicator.is_visible_in_tree()
	)


# ==================================================
# Group B - Runtime structure and metadata
# ==================================================

func test_runtime_structure() -> void:

	print("")
	print("GROUP B - RUNTIME STRUCTURE")
	print("------------------------------------------")

	# D08: Exactly one generated environment.
	diagnostic_check(
		"D08",
		"Exactly one generated environment",
		environment_container.get_child_count() == 1
		and is_instance_valid(generated_environment)
		and generated_environment.get_parent()
			== environment_container
	)

	var required_metadata: Array[String] = [
		"environment_id",
		"template_id",
		"schema_version",
		"environment_metadata",
		"learning_objectives",
		"progression_config",
		"environment_config",
		"source_configuration"
	]

	# D09: All required metadata entries exist.
	var metadata_valid: bool = true

	for key in required_metadata:

		if not generated_environment.has_meta(key):

			metadata_valid = false

			print("Missing metadata: ", key)

	diagnostic_check(
		"D09",
		"All eight required metadata entries exist",
		metadata_valid
	)

	# D10: Metadata content.
	var metadata: Dictionary = \
		generator.get_environment_metadata(
			generated_environment
		)

	var objectives: Array = \
		generated_environment.get_meta(
			"learning_objectives", []
		)

	var progression: Dictionary = \
		generated_environment.get_meta(
			"progression_config", {}
		)

	var environment_config: Dictionary = \
		generated_environment.get_meta(
			"environment_config", {}
		)

	var source_configuration: Dictionary = \
		generated_environment.get_meta(
			"source_configuration", {}
		)

	diagnostic_check(
		"D10",
		"Correct environment metadata content",
		metadata.get("title", "")
			== "Python Data Structures"
		and metadata.get("domain", "")
			== "Computer Science"
		and generated_environment.get_meta(
			"schema_version", ""
		) == "1.0"
		and generated_environment.get_meta(
			"template_id", ""
		) == "learning_lab"
		and objectives.size() == 3
		and progression.get("mode", "")
			== "prerequisite_based"
		and environment_config.get("layout_mode", "")
			== "manual"
		and not source_configuration.is_empty()
	)

	# D11: Exactly three learning stations.
	var stations_container: Node3D = \
		generator.get_stations_container(
			generated_environment
		)

	diagnostic_check(
		"D11",
		"Exactly three runtime learning stations",
		is_instance_valid(stations_container)
		and stations_container.get_child_count() == 3
		and generator.get_generated_stations(
			generated_environment
		).size() == 3
	)

	# D12: Correct runtime spawn camera.
	var player_spawn: Marker3D = \
		generator.get_player_spawn(
			generated_environment
		)

	var camera_valid: bool = false

	if is_instance_valid(player_spawn):

		var expected_position: Vector3 = \
			player_spawn.global_position \
			+ player_spawn.global_basis.y.normalized() \
			* camera_eye_height

		camera_valid = (
			spawn_camera.global_position.is_equal_approx(
				expected_position
			)
			and spawn_camera.global_basis.is_equal_approx(
				player_spawn.global_basis
			)
		)

	diagnostic_check(
		"D12",
		"Correct spawn camera transformation",
		camera_valid
	)


# ==================================================
# Group C - Repeated environment generation
# ==================================================

func test_environment_regeneration() -> void:

	print("")
	print("GROUP C - ENVIRONMENT REGENERATION")
	print("------------------------------------------")

	var initial_generation_count: int = generation_count

	for index in range(3):

		var previous_environment: Node3D = \
			generated_environment

		var previous_indicator: Node3D = \
			spawn_indicator

		generate_environment()

		var test_number: int = 13 + index * 2

		# D13, D15, D17: Generation and smoke tests.
		diagnostic_check(
			"D%02d" % test_number,
			"Regeneration %d: all 20 smoke tests passed"
				% (index + 1),
			is_instance_valid(generated_environment)
			and passed_tests == 20
			and failed_tests == 0
			and generation_count
				== initial_generation_count + index + 1
		)

		# D14, D16, D18: Previous instances released.
		diagnostic_check(
			"D%02d" % (test_number + 1),
			"Regeneration %d: previous instances released"
				% (index + 1),
			not is_instance_valid(previous_environment)
			and not is_instance_valid(previous_indicator)
			and environment_container.get_child_count() == 1
			and count_spawn_indicators() == 1
			and is_instance_valid(spawn_indicator)
		)


# ==================================================
# Group D - Removal and recovery
# ==================================================

func test_environment_removal() -> void:

	print("")
	print("GROUP D - REMOVAL AND RECOVERY")
	print("------------------------------------------")

	var previous_environment: Node3D = \
		generated_environment

	var previous_indicator: Node3D = \
		spawn_indicator

	# Remove current environment.
	remove_environment()

	# D19: Environment released.
	diagnostic_check(
		"D19",
		"Generated environment released",
		generated_environment == null
		and not is_instance_valid(previous_environment)
	)

	# D20: Container empty.
	diagnostic_check(
		"D20",
		"Generated environment container is empty",
		environment_container.get_child_count() == 0
	)

	# D21: Indicator released.
	diagnostic_check(
		"D21",
		"Spawn indicator released",
		spawn_indicator == null
		and not is_instance_valid(previous_indicator)
		and count_spawn_indicators() == 0
	)

	# D22: Overview camera remains available.
	diagnostic_check(
		"D22",
		"Overview camera restored after removal",
		is_instance_valid(overview_camera)
		and overview_camera.is_current()
	)

	# D23: Repeated removal.
	remove_environment()

	diagnostic_check(
		"D23",
		"Repeated removal leaves clean runtime state",
		generated_environment == null
		and spawn_indicator == null
		and environment_container.get_child_count() == 0
	)

	# D24: Recovery.
	generate_environment()

	diagnostic_check(
		"D24",
		"Environment generation recovers after removal",
		is_instance_valid(generated_environment)
		and passed_tests == 20
		and failed_tests == 0
		and not generator.has_error()
	)

	# D25: Final runtime integrity.
	diagnostic_check(
		"D25",
		"Final environment and indicator integrity",
		is_instance_valid(generated_environment)
		and environment_container.get_child_count() == 1
		and generator.get_generated_stations(
			generated_environment
		).size() == 3
		and is_instance_valid(spawn_indicator)
		and count_spawn_indicators() == 1
	)


# ==================================================
# Diagnostic utility methods
# ==================================================

func count_spawn_indicators() -> int:

	var count: int = 0

	for child in get_children():

		if child.name == "SpawnIndicator":

			count += 1

	return count


func diagnostic_check(
	test_id: String,
	description: String,
	condition: bool
) -> void:

	if condition:

		diagnostic_passed += 1

		print(
			"[DIAGNOSTIC PASS] ",
			test_id,
			" - ",
			description
		)

	else:

		diagnostic_failed += 1

		print(
			"[DIAGNOSTIC FAIL] ",
			test_id,
			" - ",
			description
		)


func print_diagnostic_summary() -> void:

	print("")
	print("==========================================")
	print("RUNTIME DIAGNOSTIC TEST SUMMARY")
	print("==========================================")

	print("Expected tests: 25")

	print(
		"Executed tests: ",
		diagnostic_passed + diagnostic_failed
	)

	print("Passed: ", diagnostic_passed)
	print("Failed: ", diagnostic_failed)

	if diagnostic_passed == 25 \
	and diagnostic_failed == 0:

		print("RESULT: ALL 25 DIAGNOSTICS PASSED")

	else:

		print("RESULT: DIAGNOSTICS FAILED OR INCOMPLETE")

	print("==========================================")
