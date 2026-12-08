
# ==================================================
# Project: EduQuestVR
# Module: LearningStationFactoryTestController
# Description: Automated factory validation tests
# Version: Phase 4C - Step 4.20
# ==================================================

extends Node3D


# ==================================================
# Dependencies
# ==================================================

const LearningEnvironmentLoaderType = preload(
	"res://scripts/loaders/learning_environment_loader.gd"
)

const LearningEnvironmentValidatorType = preload(
	"res://scripts/validators/learning_environment_validator.gd"
)

const LearningStationFactoryType = preload(
	"res://scripts/factories/learning_station_factory.gd"
)

const LearningStationType = preload(
	"res://scenes/stations/learning_station.gd"
)


# ==================================================
# Inspector configuration
# ==================================================

@export_file("*.json")
var environment_file: String = \
	"res://data/environments/python_data_structures_001.json"

@export var stations_container: Node3D

@export var debug_logging: bool = true

@export var run_negative_tests: bool = true

@export var print_factory_errors: bool = true


# ==================================================
# Runtime objects
# ==================================================

var loader: LearningEnvironmentLoaderType = \
	LearningEnvironmentLoaderType.new()

var validator: LearningEnvironmentValidatorType = \
	LearningEnvironmentValidatorType.new()

var factory: LearningStationFactoryType = \
	LearningStationFactoryType.new()


# ==================================================
# Test data
# ==================================================

var environment_data: Dictionary = {}

var original_data: Dictionary = {}

var objectives_by_id: Dictionary = {}

var station_data_list: Array = []

var generated_stations: Array[LearningStationType] = []

var all_created_stations: Array[LearningStationType] = []

var lists: LearningStationType

var tuples: LearningStationType

var dictionaries: LearningStationType


# ==================================================
# Test counters
# ==================================================

var passed_tests: int = 0

var failed_tests: int = 0

var group_passed: int = 0

var group_failed: int = 0

var group_results: Dictionary = {}


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	run_tests()


# ==================================================
# Main test execution
# ==================================================

func run_tests() -> void:

	print("")
	print("==========================================")
	print("EDUQUESTVR - PHASE 4C FACTORY TESTS")
	print("==========================================")

	factory.debug_logging = debug_logging

	if not prepare_test_data():

		print("TEST SUITE ABORTED: Invalid test setup")

		return

	run_group_a()

	if generated_stations.size() != 3:

		print("TEST SUITE ABORTED: Station creation failed")

		print_summary()

		return

	run_group_b()
	run_group_c()
	run_group_d()
	run_group_e()
	run_group_f()

	if run_negative_tests:

		run_group_g()

	print_summary()


# ==================================================
# Prepare test configuration
# ==================================================

func prepare_test_data() -> bool:

	if not is_instance_valid(stations_container):

		print("SETUP ERROR: Stations container missing")

		return false

	if stations_container.get_child_count() != 0:

		print("SETUP ERROR: Container must be empty")

		return false

	environment_data = loader.load_environment(
		environment_file
	)

	if environment_data.is_empty():

		print(loader.get_last_error())

		return false

	if not validator.validate(environment_data):

		for error_message in validator.get_errors():

			print(error_message)

		return false

	original_data = environment_data.duplicate(true)

	objectives_by_id = \
		validator.objectives_by_id.duplicate(true)

	station_data_list = environment_data["stations"]

	if station_data_list.size() != 3:

		print("SETUP ERROR: Expected exactly three stations")

		return false

	var expected_ids: Array[String] = [
		"learning_001",
		"learning_002",
		"learning_003"
	]

	for i in range(expected_ids.size()):

		var station_data: Dictionary = station_data_list[i]

		if station_data["station_id"] != expected_ids[i]:

			print("SETUP ERROR: Unexpected station ID or order")

			return false

	print("SETUP SUCCESSFUL")

	return true


# ==================================================
# Create and track a test station
# ==================================================

func create_test_station(
	data: Dictionary
) -> LearningStationType:

	var station: LearningStationType = \
		factory.create_station(
			data,
			objectives_by_id
		)

	if is_instance_valid(station):

		all_created_stations.append(station)

	return station


# ==================================================
# GROUP A
# Factory initialization and instantiation
# ==================================================

func run_group_a() -> void:

	begin_group(
		"A",
		"Factory initialization and instantiation"
	)

	check(
		"A01",
		"Factory initialized successfully",
		is_instance_valid(factory)
	)

	check(
		"A02",
		"Factory initially has no error",
		not factory.has_error()
	)

	for i in range(station_data_list.size()):

		var station_data: Dictionary = station_data_list[i]

		var station: LearningStationType = \
			create_test_station(station_data)

		check(
			"A0" + str(i + 3),
			station_data["station_title"] +
			" station instantiated",
			is_instance_valid(station)
		)

		if is_instance_valid(station):

			generated_stations.append(station)

		else:

			print(factory.get_last_error())

	if generated_stations.size() == 3:

		lists = generated_stations[0]
		tuples = generated_stations[1]
		dictionaries = generated_stations[2]

	end_group("A")


# ==================================================
# GROUP B
# Educational metadata mapping
# ==================================================

func run_group_b() -> void:

	begin_group(
		"B",
		"Educational metadata mapping"
	)

	check(
		"B01",
		"All object IDs mapped correctly",
		property_matches_all(
			"object_id",
			"station_id"
		)
	)

	var names_correct: bool = true

	for i in range(generated_stations.size()):

		if str(generated_stations[i].name) != \
			station_data_list[i]["station_id"]:

			names_correct = false

	check(
		"B02",
		"All node names mapped correctly",
		names_correct
	)

	check(
		"B03",
		"All station titles mapped correctly",
		property_matches_all(
			"station_title",
			"station_title"
		)
	)

	check(
		"B04",
		"All station descriptions mapped correctly",
		property_matches_all(
			"station_description",
			"station_description"
		)
	)

	check(
		"B05",
		"All inherited display names mapped correctly",
		property_matches_all(
			"display_name",
			"station_title"
		)
	)

	var descriptions_correct: bool = true

	var objective_ids_correct: bool = true

	for i in range(generated_stations.size()):

		var station: LearningStationType = \
			generated_stations[i]

		var data: Dictionary = station_data_list[i]

		var expected_ids: Array = \
			data["learning_objective_ids"]

		var descriptions: PackedStringArray = \
			PackedStringArray()

		for objective_id in expected_ids:

			var objective: Dictionary = \
				objectives_by_id[objective_id]

			descriptions.append(
				objective["description"]
			)

		if station.learning_objective != \
			"\n".join(descriptions):

			descriptions_correct = false

		if not station.has_meta("learning_objective_ids"):

			objective_ids_correct = false

		else:

			var actual_ids: Array = \
				station.get_meta("learning_objective_ids")

			if not arrays_match(actual_ids, expected_ids):

				objective_ids_correct = false

	check(
		"B06",
		"All learning objective descriptions resolved",
		descriptions_correct
	)

	check(
		"B07",
		"Original learning objective IDs preserved",
		objective_ids_correct
	)

	check(
		"B08",
		"All difficulty levels mapped correctly",
		lists.difficulty_level == 2
		and tuples.difficulty_level == 2
		and dictionaries.difficulty_level == 3
	)

	check(
		"B09",
		"All estimated durations mapped correctly",
		lists.estimated_duration == 5
		and tuples.estimated_duration == 5
		and dictionaries.estimated_duration == 5
	)

	# Test multiple learning objectives.

	var modified_data: Dictionary = \
		station_data_list[0].duplicate(true)

	modified_data["learning_objective_ids"] = [
		"objective_001",
		"objective_002"
	]

	var multi_station: LearningStationType = \
		create_test_station(modified_data)

	var expected_description: String = \
		objectives_by_id["objective_001"]["description"] + \
		"\n" + \
		objectives_by_id["objective_002"]["description"]

	var multiple_correct: bool = false

	if is_instance_valid(multi_station):

		multiple_correct = (
			multi_station.learning_objective ==
				expected_description
			and multi_station.has_meta(
				"learning_objective_ids"
			)
		)

		if multiple_correct:

			var actual_ids: Array = \
				multi_station.get_meta(
					"learning_objective_ids"
				)

			multiple_correct = arrays_match(
				actual_ids,
				modified_data["learning_objective_ids"]
			)

	check(
		"B10",
		"Multiple learning objectives resolved correctly",
		multiple_correct
	)

	release_test_station(multi_station)

	end_group("B")


# ==================================================
# GROUP C
# Educational task configuration
# ==================================================

func run_group_c() -> void:

	begin_group(
		"C",
		"Educational task configuration"
	)

	check(
		"C01",
		"All task types mapped correctly",
		property_matches_all(
			"task_type",
			"task_type"
		)
	)

	check(
		"C02",
		"Python Lists task file mapped correctly",
		lists.get_task_file() ==
			"res://data/tasks/python_lists_001.json"
	)

	check(
		"C03",
		"Python Tuples task file mapped correctly",
		tuples.get_task_file() ==
			"res://data/tasks/python_tuples_001.json"
	)

	check(
		"C04",
		"Python Dictionaries task file mapped correctly",
		dictionaries.get_task_file() ==
			"res://data/tasks/python_dictionaries_001.json"
	)

	check(
		"C05",
		"All referenced task files exist",
		lists.has_task_file()
		and tuples.has_task_file()
		and dictionaries.has_task_file()
	)

	end_group("C")


# ==================================================
# GROUP D
# State and prerequisite mapping
# ==================================================

func run_group_d() -> void:

	begin_group(
		"D",
		"State and prerequisite mapping"
	)

	check(
		"D01",
		"Lists initial state is AVAILABLE",
		lists.initial_state ==
			LearningStationType.StationState.AVAILABLE
	)

	check(
		"D02",
		"Tuples initial state is LOCKED",
		tuples.initial_state ==
			LearningStationType.StationState.LOCKED
	)

	check(
		"D03",
		"Dictionaries initial state is LOCKED",
		dictionaries.initial_state ==
			LearningStationType.StationState.LOCKED
	)

	check(
		"D04",
		"Lists prerequisite array is empty",
		lists.get_prerequisite_ids().is_empty()
	)

	check(
		"D05",
		"Tuples prerequisite is learning_001",
		arrays_match(
			tuples.get_prerequisite_ids(),
			["learning_001"]
		)
	)

	check(
		"D06",
		"Dictionaries prerequisite is learning_002",
		arrays_match(
			dictionaries.get_prerequisite_ids(),
			["learning_002"]
		)
	)

	# Verify runtime initialization using temporary instances.

	var runtime_states_correct: bool = true

	for station_data in station_data_list:

		var station: LearningStationType = \
			create_test_station(station_data)

		if not is_instance_valid(station):

			runtime_states_correct = false

			continue

		stations_container.add_child(station)

		if station.get_state_name() != \
			station_data["initial_state"]:

			runtime_states_correct = false

		release_test_station(station)

	check(
		"D07",
		"Runtime states initialized correctly",
		runtime_states_correct
	)

	# Verify state transitions on a temporary station.

	var transition_station: LearningStationType = \
		create_test_station(station_data_list[1])

	var transitions_correct: bool = false

	if is_instance_valid(transition_station):

		stations_container.add_child(transition_station)

		transitions_correct = (
			transition_station.is_locked()
			and not transition_station.start_station()
			and transition_station.unlock()
			and transition_station.is_available()
			and transition_station.start_station()
			and transition_station.is_active()
			and transition_station.cancel_station()
			and transition_station.is_available()
			and transition_station.start_station()
			and transition_station.complete_station()
			and transition_station.is_completed()
			and not transition_station.start_station()
		)

		transition_station.reset_station()

		transitions_correct = (
			transitions_correct
			and transition_station.is_locked()
		)

	check(
		"D08",
		"Existing state machine transitions work",
		transitions_correct
	)

	release_test_station(transition_station)

	end_group("D")


# ==================================================
# GROUP E
# Spatial transformation
# ==================================================

func run_group_e() -> void:

	begin_group(
		"E",
		"Spatial transformation"
	)

	check(
		"E01",
		"Lists position is correct",
		lists.position.is_equal_approx(
			Vector3(-4, 0, 0)
		)
	)

	check(
		"E02",
		"Tuples position is correct",
		tuples.position.is_equal_approx(
			Vector3(0, 0, 0)
		)
	)

	check(
		"E03",
		"Dictionaries position is correct",
		dictionaries.position.is_equal_approx(
			Vector3(4, 0, 0)
		)
	)

	check(
		"E04",
		"All default rotations are correct",
		lists.rotation_degrees.is_equal_approx(Vector3.ZERO)
		and tuples.rotation_degrees.is_equal_approx(Vector3.ZERO)
		and dictionaries.rotation_degrees.is_equal_approx(Vector3.ZERO)
	)

	var modified_data: Dictionary = \
		station_data_list[0].duplicate(true)

	modified_data["transform"]["position"] = [
		2.5,
		1.25,
		-3.75
	]

	modified_data["transform"]["rotation_degrees"] = [
		15.0,
		45.0,
		-10.0
	]

	var transformed_station: LearningStationType = \
		create_test_station(modified_data)

	var position_correct: bool = false

	var rotation_correct: bool = false

	if is_instance_valid(transformed_station):

		position_correct = \
			transformed_station.position.is_equal_approx(
				Vector3(2.5, 1.25, -3.75)
			)

		rotation_correct = \
			transformed_station.rotation_degrees.is_equal_approx(
				Vector3(15, 45, -10)
			)

	check(
		"E05",
		"Non-default position mapped correctly",
		position_correct
	)

	check(
		"E06",
		"Non-zero rotation mapped correctly",
		rotation_correct
	)

	release_test_station(transformed_station)

	end_group("E")


# ==================================================
# GROUP F
# Object lifecycle and instance independence
# ==================================================

func run_group_f() -> void:

	begin_group(
		"F",
		"Object lifecycle and instance independence"
	)

	var all_unparented: bool = true

	for station in generated_stations:

		if station.get_parent() != null \
		or station.is_inside_tree():

			all_unparented = false

	check(
		"F01",
		"Factory returns unparented instances",
		all_unparented
	)

	# Add the three primary stations to the scene tree.

	for station in generated_stations:

		if station.get_parent() == null:

			stations_container.add_child(station)

	var all_inside_tree: bool = true

	for station in generated_stations:

		if not station.is_inside_tree() \
		or not station.is_node_ready() \
		or station.get_parent() != stations_container:

			all_inside_tree = false

	check(
		"F02",
		"Stations enter scene tree successfully",
		all_inside_tree
	)

	check(
		"F03",
		"Three stations exist in runtime container",
		stations_container.get_child_count() == 3
	)

	# Create two instances from the same configuration.

	var first: LearningStationType = \
		create_test_station(station_data_list[1])

	var second: LearningStationType = \
		create_test_station(station_data_list[1])

	var both_valid: bool = (
		is_instance_valid(first)
		and is_instance_valid(second)
	)

	var distinct_instances: bool = false

	var independent_metadata: bool = false

	var independent_states: bool = false

	if both_valid:

		distinct_instances = (
			first.get_instance_id() !=
				second.get_instance_id()
			and first.get_instance_id() !=
				tuples.get_instance_id()
			and second.get_instance_id() !=
				tuples.get_instance_id()
		)

		# Modify only the first instance.

		first.station_title = "Modified Test Station"

		first.prerequisite_station_ids.append(
			"temporary_test_dependency"
		)

		var first_ids: Array = first.get_meta(
			"learning_objective_ids"
		)

		first_ids.append("temporary_test_objective")

		var second_ids: Array = second.get_meta(
			"learning_objective_ids"
		)

		var original_ids: Array = tuples.get_meta(
			"learning_objective_ids"
		)

		independent_metadata = (
			second.station_title == "Python Tuples"
			and tuples.station_title == "Python Tuples"
			and arrays_match(
				second.get_prerequisite_ids(),
				["learning_001"]
			)
			and arrays_match(
				tuples.get_prerequisite_ids(),
				["learning_001"]
			)
			and arrays_match(
				second_ids,
				["objective_002"]
			)
			and arrays_match(
				original_ids,
				["objective_002"]
			)
		)

		# Use unique temporary node names.

		first.name = "IndependenceTestFirst"

		second.name = "IndependenceTestSecond"

		stations_container.add_child(first)

		stations_container.add_child(second)

		independent_states = (
			first.is_locked()
			and second.is_locked()
			and tuples.is_locked()
			and first.unlock()
			and first.start_station()
			and first.is_active()
			and second.is_locked()
			and tuples.is_locked()
		)

	check(
		"F04",
		"Repeated creation produces distinct instances",
		distinct_instances
	)

	check(
		"F05",
		"Instance metadata and prerequisites are independent",
		independent_metadata
	)

	check(
		"F06",
		"Runtime state changes remain instance-specific",
		independent_states
	)

	release_test_station(first)

	release_test_station(second)

	end_group("F")


# ==================================================
# GROUP G
# Invalid input and error recovery
# ==================================================

func run_group_g() -> void:

	begin_group(
		"G",
		"Invalid input and error recovery"
	)

	# G01 - Empty configuration

	expect_rejected(
		"G01",
		"Empty station configuration rejected",
		{}
	)

	# G02 - Missing station ID

	var missing_id: Dictionary = \
		station_data_list[0].duplicate(true)

	missing_id.erase("station_id")

	expect_rejected(
		"G02",
		"Missing station ID rejected",
		missing_id
	)

	# G03 - Unknown learning objective

	var unknown_objective: Dictionary = \
		station_data_list[0].duplicate(true)

	unknown_objective["learning_objective_ids"] = [
		"unknown_objective"
	]

	expect_rejected(
		"G03",
		"Unknown learning objective rejected",
		unknown_objective
	)

	# G04 - Invalid initial state

	var invalid_state: Dictionary = \
		station_data_list[0].duplicate(true)

	invalid_state["initial_state"] = "COMPLETED"

	expect_rejected(
		"G04",
		"Invalid initial state rejected",
		invalid_state
	)

	# G05 - Unsupported task type

	var invalid_task_type: Dictionary = \
		station_data_list[0].duplicate(true)

	invalid_task_type["task_type"] = "unknown_task"

	expect_rejected(
		"G05",
		"Unsupported task type rejected",
		invalid_task_type
	)

	# G06 - Invalid spatial vector

	var invalid_vector: Dictionary = \
		station_data_list[0].duplicate(true)

	invalid_vector["transform"]["position"] = [
		1.0,
		2.0
	]

	expect_rejected(
		"G06",
		"Invalid spatial vector rejected",
		invalid_vector
	)

	# G07 - Self dependency

	var self_dependency: Dictionary = \
		station_data_list[1].duplicate(true)

	self_dependency["prerequisite_station_ids"] = [
		"learning_002"
	]

	expect_rejected(
		"G07",
		"Self-dependency rejected",
		self_dependency
	)

	# G08 - Missing educational task file

	var missing_task: Dictionary = \
		station_data_list[0].duplicate(true)

	missing_task["task_file"] = \
		"res://data/tasks/nonexistent_factory_test.json"

	expect_rejected(
		"G08",
		"Missing educational task file rejected",
		missing_task
	)

	# G09 - Error recovery

	var had_error: bool = factory.has_error()

	var recovered_station: LearningStationType = \
		create_test_station(station_data_list[0])

	check(
		"G09",
		"Error state cleared after successful creation",
		had_error
		and is_instance_valid(recovered_station)
		and not factory.has_error()
		and factory.get_last_error().is_empty()
	)

	release_test_station(recovered_station)

	# G10 - Original configuration remains unchanged

	var reloaded_data: Dictionary = \
		loader.load_environment(environment_file)

	check(
		"G10",
		"Original environment configuration remains unchanged",
		environment_data == original_data
		and reloaded_data == original_data
	)

	end_group("G")


# ==================================================
# Property comparison
# ==================================================

func property_matches_all(
	property_name: String,
	json_key: String
) -> bool:

	for i in range(generated_stations.size()):

		var station: LearningStationType = \
			generated_stations[i]

		var data: Dictionary = station_data_list[i]

		if station.get(property_name) != data[json_key]:

			return false

	return true


# ==================================================
# Array comparison
# ==================================================

func arrays_match(
	first: Array,
	second: Array
) -> bool:

	if first.size() != second.size():

		return false

	for i in range(first.size()):

		if first[i] != second[i]:

			return false

	return true


# ==================================================
# Negative test helper
# ==================================================

func expect_rejected(
	test_id: String,
	description: String,
	data: Dictionary
) -> void:

	var station: LearningStationType = \
		create_test_station(data)

	var rejected: bool = (
		station == null
		and factory.has_error()
		and not factory.get_last_error().is_empty()
	)

	check(
		test_id,
		description,
		rejected
	)

	if print_factory_errors:

		print(
			"  Factory error: ",
			factory.get_last_error()
		)

	release_test_station(station)


# ==================================================
# Group reporting
# ==================================================

func begin_group(
	group_id: String,
	description: String
) -> void:

	group_passed = 0

	group_failed = 0

	print("")
	print("------------------------------------------")
	print("GROUP ", group_id, " - ", description)
	print("------------------------------------------")


func end_group(group_id: String) -> void:

	var total: int = group_passed + group_failed

	group_results[group_id] = {
		"passed": group_passed,
		"failed": group_failed,
		"total": total
	}

	print(
		"GROUP ",
		group_id,
		" RESULT: ",
		group_passed,
		"/",
		total,
		" passed"
	)


# ==================================================
# Individual test reporting
# ==================================================

func check(
	test_id: String,
	description: String,
	condition: bool
) -> void:

	if condition:

		passed_tests += 1

		group_passed += 1

		print(
			"PASS [",
			test_id,
			"] ",
			description
		)

	else:

		failed_tests += 1

		group_failed += 1

		print(
			"FAIL [",
			test_id,
			"] ",
			description
		)


# ==================================================
# Release temporary test stations
# ==================================================

func release_test_station(
	station: LearningStationType
) -> void:

	if not is_instance_valid(station):

		return

	all_created_stations.erase(station)

	station.free()


# ==================================================
# Cleanup remaining unparented instances
# ==================================================

func _exit_tree() -> void:

	for station in all_created_stations:

		if is_instance_valid(station):

			if station.get_parent() == null:

				station.free()

	all_created_stations.clear()

	generated_stations.clear()


# ==================================================
# Final test summary
# ==================================================

func print_summary() -> void:

	var expected: int = 50 if run_negative_tests else 40

	var total: int = passed_tests + failed_tests

	var success_rate: float = 0.0

	if total > 0:

		success_rate = \
			float(passed_tests) / float(total) * 100.0

	print("")
	print("==========================================")
	print("PHASE 4C FACTORY TEST RESULTS")
	print("==========================================")

	for group_id in group_results:

		var result: Dictionary = group_results[group_id]

		print(
			"Group ",
			group_id,
			": ",
			result["passed"],
			"/",
			result["total"],
			" passed"
		)

	print("------------------------------------------")
	print("Passed:       ", passed_tests)
	print("Failed:       ", failed_tests)
	print("Executed:     ", total)
	print("Expected:     ", expected)
	print("Success rate: ", "%.1f" % success_rate, "%")
	print("------------------------------------------")

	if passed_tests == expected \
	and failed_tests == 0 \
	and total == expected:

		print("ALL FACTORY TESTS PASSED")

	else:

		print("FACTORY TEST SUITE FAILED OR INCOMPLETE")

	print("==========================================")
