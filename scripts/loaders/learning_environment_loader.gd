
# ==================================================
# Project: EduQuestVR
# Module: LearningEnvironmentLoader
# Description: Load and parse environment JSON files
# Version: Phase 4B
# ==================================================

class_name LearningEnvironmentLoader
extends RefCounted


# ==================================================
# Runtime state
# ==================================================

var last_error: String = ""

var last_loaded_path: String = ""


# ==================================================
# Load learning environment
# ==================================================

func load_environment(path: String) -> Dictionary:

	last_error = ""
	last_loaded_path = ""

	if path.strip_edges().is_empty():

		return fail("Environment file path is empty")

	if not FileAccess.file_exists(path):

		return fail("File not found: " + path)

	var file: FileAccess = FileAccess.open(
		path,
		FileAccess.READ
	)

	if file == null:

		return fail(
			"Cannot open file: " + path +
			" | Error: " +
			str(FileAccess.get_open_error())
		)

	var content: String = file.get_as_text()

	file.close()

	if content.strip_edges().is_empty():

		return fail("JSON file is empty: " + path)

	var parser: JSON = JSON.new()

	var parse_result: Error = parser.parse(content)

	if parse_result != OK:

		return fail(
			"JSON parse error in " + path +
			" | Line: " +
			str(parser.get_error_line()) +
			" | Message: " +
			parser.get_error_message()
		)

	if not parser.data is Dictionary:

		return fail(
			"JSON root must be a Dictionary: " + path
		)

	var data: Dictionary = parser.data

	if data.is_empty():

		return fail("JSON root object is empty")

	last_loaded_path = path

	print(
		"[EnvironmentLoader] Loaded: ",
		path
	)

	return data


# ==================================================
# Error handling
# ==================================================

func fail(message: String) -> Dictionary:

	last_error = message

	return {}


func has_error() -> bool:

	return not last_error.is_empty()


func get_last_error() -> String:

	return last_error


func get_last_loaded_path() -> String:

	return last_loaded_path
