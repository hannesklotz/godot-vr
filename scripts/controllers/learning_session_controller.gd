
# ==================================================
# Project: EduQuestVR
# Module: LearningSessionController
# Description: Coordinates educational sessions
# Version: Phase 3D
# ==================================================

class_name LearningSessionController
extends Node


# ==================================================
# Script dependencies
# ==================================================

const DesktopPlayerType = preload(
	"res://scenes/core/desktop_player.gd"
)

const LearningStationUIType = preload(
	"res://scenes/ui/learning_station_ui.gd"
)


# ==================================================
# Configuration
# ==================================================

@export var player: DesktopPlayerType
@export var learning_ui: LearningStationUIType
@export var stations_container: Node3D


# ==================================================
# Session signals
# ==================================================

signal session_started(station: LearningStation)
signal session_ended(station: LearningStation)
signal task_requested(station: LearningStation)


# ==================================================
# Runtime state
# ==================================================

var registered_stations: Array[LearningStation] = []
var active_station: LearningStation = null


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	if player == null:

		push_error("[LearningSession] Player not assigned")
		return

	if learning_ui == null:

		push_error("[LearningSession] UI not assigned")
		return

	if stations_container == null:

		push_error("[LearningSession] Container not assigned")
		return

	learning_ui.cancel_requested.connect(
		_on_cancel_requested
	)

	learning_ui.continue_requested.connect(
		_on_continue_requested
	)

	register_stations()

	print("[LearningSession] Controller initialized")


# ==================================================
# Register all existing stations
# ==================================================

func register_stations() -> void:

	for child in stations_container.get_children():

		if child is LearningStation:

			register_station(child as LearningStation)

	print(
		"[LearningSession] Registered stations: ",
		registered_stations.size()
	)


# ==================================================
# Register individual station
# ==================================================

func register_station(station: LearningStation) -> void:

	if not is_instance_valid(station):
		return

	if registered_stations.has(station):
		return

	registered_stations.append(station)

	station.station_activated.connect(
		_on_station_activated
	)

	station.station_cancelled.connect(
		_on_station_cancelled
	)

	station.station_completed.connect(
		_on_station_completed
	)

	station.station_reset.connect(
		_on_station_reset
	)

	print(
		"[LearningSession] Registered: ",
		station.object_id
	)


# ==================================================
# Handle station activation
# ==================================================

func _on_station_activated(
	station: LearningStation
) -> void:

	if is_instance_valid(active_station):

		if active_station != station:

			print("[LearningSession] Session already active")

			station.cancel_station()

		return

	active_station = station

	player.set_controls_enabled(false)

	learning_ui.open_station(station)

	print(
		"[LearningSession] Session started: ",
		station.object_id
	)

	session_started.emit(station)


# ==================================================
# Handle cancellation requested by UI
# ==================================================

func _on_cancel_requested() -> void:

	if not is_instance_valid(active_station):
		return

	active_station.cancel_station()


# ==================================================
# Handle task request
# Updated for Phase 3D
# ==================================================

func _on_continue_requested(
	station: LearningStation
) -> void:

	# Verify that a learning session exists
	if not is_instance_valid(active_station):
		return

	# Verify that the requested station is active
	if station != active_station:
		return

	# Verify the station state
	if not station.is_active():
		return

	print(
		"[LearningSession] Task requested: ",
		station.object_id,
		" | Type: ",
		station.task_type
	)

	# Notify the LearningTaskController
	task_requested.emit(station)


# ==================================================
# Handle state machine events
# ==================================================

func _on_station_cancelled(
	station: LearningStation
) -> void:

	if station == active_station:

		end_session()


func _on_station_completed(
	station: LearningStation
) -> void:

	if station == active_station:

		end_session()


func _on_station_reset(
	station: LearningStation
) -> void:

	if station == active_station:

		end_session()


# ==================================================
# End current learning session
# ==================================================

func end_session() -> void:

	if not is_instance_valid(active_station):
		return

	var previous_station: LearningStation = active_station

	active_station = null

	learning_ui.close_station()

	player.set_controls_enabled(true)

	print(
		"[LearningSession] Session ended: ",
		previous_station.object_id
	)

	session_ended.emit(previous_station)


# ==================================================
# Session information
# ==================================================

func has_active_session() -> bool:

	return is_instance_valid(active_station)


func get_active_station() -> LearningStation:

	return active_station
