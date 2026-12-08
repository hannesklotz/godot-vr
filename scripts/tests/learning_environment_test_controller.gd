
# ==================================================
# Project: EduQuestVR
# Module: LearningEnvironmentTestController
# Description: Automated environment validation tests
# Version: Phase 4B
# ==================================================

extends Node


# ==================================================
# Dependencies
# ==================================================

const LearningEnvironmentLoaderType = preload(
	"res://scripts/loaders/learning_environment_loader.gd"
)

const LearningEnvironmentValidatorType = preload(
	"res://scripts/validators/learning_environment_validator.gd"
)


# ==================================================
# Configuration
# ==================================================

@export_file("*.json")
var environment_file: String = \
	"res://data/environments/python_data_structures_001.json"

@export var run_negative_tests: bool = true

@export var print_validation_errors: bool = true


# ==================================================
# Runtime state
# ==================================================

var loader: LearningEnvironmentLoaderType = \
	LearningEnvironmentLoaderType.new()

var validator: LearningEnvironmentValidatorType = \
	LearningEnvironmentValidatorType.new()

var original_data: Dictionary = {}

var passed_tests: int = 0

var failed_tests: int = 0


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	run_tests()


# ==================================================
# Main test execution
# ==================================================

func run_tests() -> void:

	passed_tests = 0
	failed_tests = 0

	print("")
	print("==========================================")
	print("EDUQUESTVR - PHASE 4B AUTOMATED TESTS")
	print("==========================================")
	print("Environment: ", environment_file)

	run_loader_tests()

	if original_data.is_empty():

		print("TEST SUITE ABORTED: Environment unavailable")

		print_summary()

		return

	run_positive_tests()

	if not validator.validate(original_data):

		print("TEST SUITE ABORTED: Baseline is invalid")

		print_validation_details()

		print_summary()

		return

	if original_data["stations"].size() != 3 \
	or original_data["learning_objectives"].size() != 3:

		print("TEST SUITE ABORTED: Unexpected fixture size")

		print_summary()

		return

	if run_negative_tests:

		run_structural_tests()

		run_semantic_tests()

		run_task_reference_tests()

		run_recovery_tests()

	print_summary()


# ==================================================
# Test result reporting
# ==================================================

func assert_test(
	test_id: String,
	description: String,
	condition: bool
) -> void:

	if condition:

		passed_tests += 1

		print(
			"PASS [", test_id, "] ",
			description
		)

	else:

		failed_tests += 1

		print(
			"FAIL [", test_id, "] ",
			description
		)


func print_validation_details() -> void:

	if not print_validation_errors:
		return

	for message in validator.get_errors():

		print("    Validation: ", message)


func contains_error(expected: String) -> bool:

	for message in validator.get_errors():

		if message.contains(expected):

			return true

	return false


func expect_invalid(
	test_id: String,
	description: String,
	data: Dictionary,
	expected_error: String
) -> void:

	var valid: bool = validator.validate(data)

	var expected_found: bool = contains_error(
		expected_error
	)

	assert_test(
		test_id,
		description,
		not valid
		and validator.get_error_count() > 0
		and expected_found
	)

	print_validation_details()


func fresh_data() -> Dictionary:

	return original_data.duplicate(true)


# ==================================================
# Temporary loader fixtures
# ==================================================

func test_invalid_json_file(
	test_id: String,
	description: String,
	content: String,
	expected_error: String
) -> void:

	var path: String = (
		"user://eduquestvr_phase4b_" +
		str(Time.get_ticks_usec()) +
		"_" + test_id + ".json"
	)

	var file: FileAccess = FileAccess.open(
		path,
		FileAccess.WRITE
	)

	if file == null:

		assert_test(
			test_id,
			description + " - Cannot create fixture",
			false
		)

		return

	file.store_string(content)

	file.close()

	var data: Dictionary = loader.load_environment(path)

	var rejected: bool = (
		data.is_empty()
		and loader.has_error()
		and loader.get_last_error().contains(expected_error)
	)

	var cleanup_result: Error = DirAccess.remove_absolute(
		ProjectSettings.globalize_path(path)
	)

	assert_test(
		test_id,
		description,
		rejected and cleanup_result == OK
	)


# ==================================================
# Group A - Loader tests (5 tests)
# ==================================================

func run_loader_tests() -> void:

	print("")
	print("========== GROUP A: LOADER ==========")

	# A01 - Valid environment file

	original_data = loader.load_environment(
		environment_file
	)

	assert_test(
		"A01",
		Valid_file_description(),
		not original_data.is_empty()
		and not loader.has_error()
		and loader.get_last_loaded_path() == environment_file
	)

	# A02 - Empty path

	var data: Dictionary = loader.load_environment("")

	assert_test(
		"A02",
		"Empty file path rejected",
		data.is_empty()
		and loader.has_error()
		and loader.get_last_error().contains("path is empty")
	)

	# A03 - Missing file

	var missing_path: String = (
		"user://eduquestvr_missing_" +
		str(Time.get_ticks_usec()) +
		".json"
	)

	data = loader.load_environment(missing_path)

	assert_test(
		"A03",
		"Missing file rejected",
		data.is_empty()
		and loader.has_error()
		and loader.get_last_error().contains("File not found")
	)

	# A04 - Malformed JSON

	test_invalid_json_file(
		"A04",
		"Malformed JSON rejected",
		"{ invalid JSON",
		"JSON parse error"
	)

	# A05 - Invalid root type

	test_invalid_json_file(
		"A05",
		"JSON array root rejected",
		"[1, 2, 3]",
		"JSON root must be a Dictionary"
	)


func Valid_file_description() -> String:

	return "Valid environment JSON loaded"


# ==================================================
# Group B - Positive validation tests (5 tests)
# ==================================================

func run_positive_tests() -> void:

	print("")
	print("========== GROUP B: POSITIVE ==========")

	var valid: bool = validator.validate(original_data)

	assert_test(
		"B01",
		"Original environment is valid",
		valid
	)

	if not valid:

		print_validation_details()

	assert_test(
		"B02",
		"No validation errors",
		validator.get_error_count() == 0
	)

	assert_test(
		"B03",
		"Exactly three learning objectives",
		original_data.get("learning_objectives", []).size() == 3
	)

	assert_test(
		"B04",
		"Exactly three learning stations",
		original_data.get("stations", []).size() == 3
	)

	var result: Dictionary = \
		validator.get_validation_result()

	assert_test(
		"B05",
		"Structured validation result is correct",
		result.get("valid", false) == true
		and result.get("error_count", -1) == 0
		and result.get("errors", []).is_empty()
	)


# ==================================================
# Group C - Structural validation (15 tests)
# ==================================================

func run_structural_tests() -> void:

	print("")
	print("========== GROUP C: STRUCTURE ==========")

	var data: Dictionary

	# C01 - Schema version

	data = fresh_data()

	data["schema_version"] = "99.0"

	expect_invalid(
		"C01",
		"Unsupported schema version rejected",
		data,
		"Unsupported schema version"
	)

	# C02 - Missing metadata

	data = fresh_data()

	data.erase("metadata")

	expect_invalid(
		"C02",
		"Missing metadata rejected",
		data,
		"$.metadata: Required property missing"
	)

	# C03 - Unknown root property

	data = fresh_data()

	data["unknown_property"] = true

	expect_invalid(
		"C03",
		"Unknown root property rejected",
		data,
		"Unknown property"
	)

	# C04 - Invalid environment identifier

	data = fresh_data()

	data["metadata"]["environment_id"] = "INVALID ID"

	expect_invalid(
		"C04",
		"Invalid environment identifier rejected",
		data,
		"Invalid identifier"
	)

	# C05 - Invalid difficulty

	data = fresh_data()

	data["metadata"]["difficulty_level"] = 6

	expect_invalid(
		"C05",
		"Invalid difficulty rejected",
		data,
		"Expected integer between 1 and 5"
	)

	# C06 - Invalid duration

	data = fresh_data()

	data["metadata"]["estimated_duration"] = 0

	expect_invalid(
		"C06",
		"Invalid duration rejected",
		data,
		"Expected positive integer"
	)

	# C07 - Invalid language code

	data = fresh_data()

	data["metadata"]["language"] = "english"

	expect_invalid(
		"C07",
		"Invalid language code rejected",
		data,
		"Invalid language code"
	)

	# C08 - Invalid content version

	data = fresh_data()

	data["metadata"]["content_version"] = "invalid"

	expect_invalid(
		"C08",
		"Invalid content version rejected",
		data,
		"Expected version format X.Y.Z"
	)

	# C09 - Empty objectives

	data = fresh_data()

	data["learning_objectives"] = []

	expect_invalid(
		"C09",
		"Empty learning objectives rejected",
		data,
		"At least one objective required"
	)

	# C10 - Unsupported environment template

	data = fresh_data()

	data["environment"]["template_id"] = "unknown_template"

	expect_invalid(
		"C10",
		"Unsupported template rejected",
		data,
		"Unsupported environment template"
	)

	# C11 - Invalid player spawn

	data = fresh_data()

	data["environment"]["player_spawn"]["position"] = [
		0, 1
	]

	expect_invalid(
		"C11",
		"Invalid player spawn vector rejected",
		data,
		"Expected three finite numbers"
	)

	# C12 - Unsupported progression mode

	data = fresh_data()

	data["progression"]["mode"] = "unknown_mode"

	expect_invalid(
		"C12",
		"Unsupported progression mode rejected",
		data,
		"Unsupported progression mode"
	)

	# C13 - Empty station array

	data = fresh_data()

	data["stations"] = []

	expect_invalid(
		"C13",
		"Empty station array rejected",
		data,
		"At least one station required"
	)

	# C14 - Unsupported task type

	data = fresh_data()

	data["stations"][0]["task_type"] = "unknown_task"

	expect_invalid(
		"C14",
		"Unsupported task type rejected",
		data,
		"Unsupported task type"
	)

	# C15 - Invalid station state

	data = fresh_data()

	data["stations"][0]["initial_state"] = "COMPLETED"

	expect_invalid(
		"C15",
		"Invalid initial station state rejected",
		data,
		"Invalid initial station state"
	)


# ==================================================
# Group D - Semantic validation (7 tests)
# ==================================================

func run_semantic_tests() -> void:

	print("")
	print("========== GROUP D: SEMANTICS ==========")

	var data: Dictionary

	# D01 - Duplicate objective ID

	data = fresh_data()

	data["learning_objectives"][1]["objective_id"] = \
		data["learning_objectives"][0]["objective_id"]

	expect_invalid(
		"D01",
		"Duplicate objective ID rejected",
		data,
		"Duplicate objective ID"
	)

	# D02 - Duplicate station ID

	data = fresh_data()

	data["stations"][1]["station_id"] = \
		data["stations"][0]["station_id"]

	expect_invalid(
		"D02",
		"Duplicate station ID rejected",
		data,
		"Duplicate station ID"
	)

	# D03 - Unknown objective

	data = fresh_data()

	data["stations"][0]["learning_objective_ids"] = [
		"unknown_objective"
	]

	expect_invalid(
		"D03",
		"Unknown learning objective rejected",
		data,
		"Unknown objective"
	)

	# D04 - Unknown prerequisite

	data = fresh_data()

	data["stations"][1]["prerequisite_station_ids"] = [
		"unknown_station"
	]

	data["stations"][1]["initial_state"] = "LOCKED"

	expect_invalid(
		"D04",
		"Unknown prerequisite rejected",
		data,
		"Unknown prerequisite"
	)

	# D05 - Self dependency

	data = fresh_data()

	data["stations"][0]["prerequisite_station_ids"] = [
		data["stations"][0]["station_id"]
	]

	data["stations"][0]["initial_state"] = "LOCKED"

	expect_invalid(
		"D05",
		"Self dependency rejected",
		data,
		"Self dependency"
	)

	# D06 - Circular dependency

	data = fresh_data()

	var station_a: String = \
		data["stations"][0]["station_id"]

	var station_b: String = \
		data["stations"][1]["station_id"]

	data["stations"][0]["prerequisite_station_ids"] = [
		station_b
	]

	data["stations"][1]["prerequisite_station_ids"] = [
		station_a
	]

	data["stations"][0]["initial_state"] = "LOCKED"

	data["stations"][1]["initial_state"] = "LOCKED"

	expect_invalid(
		"D06",
		"Circular dependency rejected",
		data,
		"Circular dependency involving"
	)

	# D07 - Available dependent station

	data = fresh_data()

	data["stations"][1]["prerequisite_station_ids"] = [
		data["stations"][0]["station_id"]
	]

	data["stations"][1]["initial_state"] = "AVAILABLE"

	expect_invalid(
		"D07",
		"Available dependent station rejected",
		data,
		"Expected LOCKED based on prerequisites"
	)


# ==================================================
# Group E - Educational task references (4 tests)
# ==================================================

func run_task_reference_tests() -> void:

	print("")
	print("========== GROUP E: TASK FILES ==========")

	var data: Dictionary

	# E01 - Missing task file property

	data = fresh_data()

	data["stations"][0].erase("task_file")

	expect_invalid(
		"E01",
		"Missing task file property rejected",
		data,
		".task_file: Required property missing"
	)

	# E02 - Invalid task file path

	data = fresh_data()

	data["stations"][0]["task_file"] = \
		"res://invalid/task.txt"

	expect_invalid(
		"E02",
		"Invalid task file path rejected",
		data,
		"Invalid task file path"
	)

	# E03 - Nonexistent task file

	data = fresh_data()

	data["stations"][0]["task_file"] = (
		"res://data/tasks/nonexistent_phase4b_" +
		str(Time.get_ticks_usec()) +
		".json"
	)

	expect_invalid(
		"E03",
		"Nonexistent task file rejected",
		data,
		"File not found"
	)

	# E04 - Task station ID mismatch

	data = fresh_data()

	data["stations"][0]["task_file"] = \
		data["stations"][1]["task_file"]

	expect_invalid(
		"E04",
		"Task station ID mismatch rejected",
		data,
		"Task station ID mismatch"
	)


# ==================================================
# Group F - Recovery tests (4 tests)
# ==================================================

func run_recovery_tests() -> void:

	print("")
	print("========== GROUP F: RECOVERY ==========")

	# F01 - Loader recovers after failure

	loader.load_environment("")

	var recovered_data: Dictionary = \
		loader.load_environment(environment_file)

	assert_test(
		"F01",
		"Loader recovers after invalid path",
		not recovered_data.is_empty()
		and not loader.has_error()
		and loader.get_last_loaded_path() == environment_file
	)

	# F02 - Validator recovers after failure

	var invalid_data: Dictionary = fresh_data()

	invalid_data["schema_version"] = "invalid"

	var rejected: bool = not validator.validate(
		invalid_data
	)

	var recovered: bool = validator.validate(
		original_data
	)

	assert_test(
		"F02",
		"Validator recovers after invalid data",
		rejected and recovered
	)

	# F03 - Error state reset

	assert_test(
		"F03",
		"Previous validation errors cleared",
		validator.get_error_count() == 0
		and validator.get_errors().is_empty()
	)

	# F04 - Original data remains unchanged

	assert_test(
		"F04",
		"Original environment data remains unchanged",
		not recovered_data.is_empty()
		and original_data == recovered_data
	)


# ==================================================
# Final test summary
# ==================================================

func print_summary() -> void:

	var total: int = passed_tests + failed_tests

	var expected_total: int = 40 if run_negative_tests else 10

	var percentage: float = 0.0

	if total > 0:

		percentage = (
			float(passed_tests) /
			float(total)
		) * 100.0

	print("")
	print("==========================================")
	print("PHASE 4B TEST RESULTS")
	print("==========================================")
	print("Passed:   ", passed_tests)
	print("Failed:   ", failed_tests)
	print("Total:    ", total)
	print("Expected: ", expected_total)
	print("Success:  %.1f%%" % percentage)
	print("==========================================")

	if failed_tests == 0 and total == expected_total:

		print("ALL EXECUTED TESTS PASSED")

	else:

		print("TEST SUITE FAILED OR INCOMPLETE")

	print("==========================================")
