
# ==================================================
# Project: EduQuestVR
# Module: LearningProgressionController
# Description: Prerequisite-based station progression
# Version: Phase 3E
# ==================================================

class_name LearningProgressionController
extends Node


# ==================================================
# Configuration
# ==================================================

@export var stations_container: Node3D

@export var debug_logging: bool = true


# ==================================================
# Progression signals
# ==================================================

signal progression_initialized

signal station_unlocked(station: LearningStation)

signal progress_changed(
	completed: int,
	total: int,
	percentage: float
)

signal environment_completed


# ==================================================
# Runtime state
# ==================================================

var registered_stations: Array[LearningStation] = []

var stations_by_id: Dictionary = {}

var configuration_valid: bool = false

var environment_completion_emitted: bool = false


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	if stations_container == null:

		push_error(
			"[LearningProgression] Stations container not assigned"
		)

		return

	initialize_progression()


func initialize_progression() -> void:

	if configuration_valid:
		return

	registered_stations.clear()
	stations_by_id.clear()

	if not register_stations():
		return

	if not validate_prerequisites():
		return

	configuration_valid = true

	connect_station_signals()

	log_message(
		"Registered stations: " +
		str(registered_stations.size())
	)

	evaluate_unlocks()

	update_progress()

	progression_initialized.emit()

	log_message("Controller initialized")


# ==================================================
# Station registration
# ==================================================

func register_stations() -> bool:

	for child in stations_container.get_children():

		if not child is LearningStation:
			continue

		var station: LearningStation = \
			child as LearningStation

		var station_id: String = station.object_id

		if station_id.strip_edges().is_empty():

			push_error(
				"[LearningProgression] Empty station ID"
			)

			return false

		if stations_by_id.has(station_id):

			push_error(
				"[LearningProgression] Duplicate station ID: " +
				station_id
			)

			return false

		registered_stations.append(station)

		stations_by_id[station_id] = station

		log_message("Registered: " + station_id)

	if registered_stations.is_empty():

		push_error(
			"[LearningProgression] No learning stations found"
		)

		return false

	return true


# ==================================================
# Validate prerequisite configuration
# ==================================================

func validate_prerequisites() -> bool:

	for station in registered_stations:

		var seen: Dictionary = {}

		for prerequisite_id in station.get_prerequisite_ids():

			if prerequisite_id == station.object_id:

				push_error(
					"[LearningProgression] Self dependency: " +
					station.object_id
				)

				return false

			if not stations_by_id.has(prerequisite_id):

				push_error(
					"[LearningProgression] Unknown prerequisite: " +
					prerequisite_id
				)

				return false

			if seen.has(prerequisite_id):

				push_error(
					"[LearningProgression] Duplicate prerequisite: " +
					prerequisite_id
				)

				return false

			seen[prerequisite_id] = true

		# Fresh dependent stations must start locked.
		if station.has_prerequisites():

			if not station.is_locked():

				push_error(
					"[LearningProgression] Dependent station must start LOCKED: " +
					station.object_id
				)

				return false

	# Detect circular dependencies.
	var visiting: Dictionary = {}
	var visited: Dictionary = {}

	for station in registered_stations:

		if has_dependency_cycle(
			station.object_id,
			visiting,
			visited
		):

			push_error(
				"[LearningProgression] Circular dependency detected"
			)

			return false

	log_message("Prerequisite configuration valid")

	return true


# ==================================================
# Circular dependency detection
# ==================================================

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

	var station: LearningStation = \
		stations_by_id[station_id]

	for prerequisite_id in station.get_prerequisite_ids():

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
# Connect lifecycle signals
# ==================================================

func connect_station_signals() -> void:

	for station in registered_stations:

		if not station.station_completed.is_connected(
			_on_station_completed
		):

			station.station_completed.connect(
				_on_station_completed
			)

		if not station.station_reset.is_connected(
			_on_station_reset
		):

			station.station_reset.connect(
				_on_station_reset
			)


# ==================================================
# Station lookup
# ==================================================

func get_station(station_id: String) -> LearningStation:

	return stations_by_id.get(station_id) as LearningStation


# ==================================================
# Check educational prerequisites
# ==================================================

func prerequisites_satisfied(
	station: LearningStation
) -> bool:

	for prerequisite_id in station.get_prerequisite_ids():

		var prerequisite: LearningStation = \
			get_station(prerequisite_id)

		if not is_instance_valid(prerequisite):
			return false

		if not prerequisite.is_completed():
			return false

	return true


# ==================================================
# Evaluate automatic unlocking
# ==================================================

func evaluate_unlocks() -> void:

	if not configuration_valid:
		return

	for station in registered_stations:

		if not station.is_locked():
			continue

		if not prerequisites_satisfied(station):
			continue

		if station.unlock():

			log_message(
				"Automatically unlocked: " +
				station.object_id +
				" | " +
				station.station_title
			)

			station_unlocked.emit(station)


# ==================================================
# Handle successful station completion
# ==================================================

func _on_station_completed(
	station: LearningStation
) -> void:

	log_message(
		"Station completed: " + station.object_id
	)

	evaluate_unlocks()

	update_progress()


# ==================================================
# Handle administrative reset
# ==================================================

func _on_station_reset(
	_station: LearningStation
) -> void:

	update_progress()


# ==================================================
# Progress calculation
# ==================================================

func get_total_stations() -> int:

	return registered_stations.size()


func get_completed_stations() -> int:

	var completed: int = 0

	for station in registered_stations:

		if station.is_completed():

			completed += 1

	return completed


func get_progress_percentage() -> float:

	var total: int = get_total_stations()

	if total == 0:
		return 0.0

	return (
		float(get_completed_stations()) /
		float(total)
	) * 100.0


func is_environment_completed() -> bool:

	return (
		configuration_valid
		and get_total_stations() > 0
		and get_completed_stations() == get_total_stations()
	)


# ==================================================
# Publish progress
# ==================================================

func update_progress() -> void:

	if not configuration_valid:
		return

	var completed: int = get_completed_stations()

	var total: int = get_total_stations()

	var percentage: float = get_progress_percentage()

	log_message(
		"Progress: %d / %d | %.1f%%" %
		[completed, total, percentage]
	)

	progress_changed.emit(
		completed,
		total,
		percentage
	)

	if is_environment_completed():

		if not environment_completion_emitted:

			environment_completion_emitted = true

			log_message(
				"LEARNING ENVIRONMENT COMPLETED"
			)

			environment_completed.emit()

	else:

		environment_completion_emitted = false


# ==================================================
# Structured progression information
# ==================================================

func get_progress_data() -> Dictionary:

	return {
		"completed_stations": get_completed_stations(),
		"total_stations": get_total_stations(),
		"percentage": get_progress_percentage(),
		"environment_completed": is_environment_completed()
	}


# ==================================================
# Debug logging
# ==================================================

func log_message(message: String) -> void:

	if debug_logging:

		print("[LearningProgression] ", message)
