
# ==================================================
# Project: EduQuestVR
# Module: StationTestController
# Description: Temporary state machine test controller
# ==================================================

extends Node


# ==================================================
# Test configuration
# ==================================================

@export var testing_enabled: bool = true

@export var stations_container: Node3D

var stations: Array[LearningStation] = []

var selected_index: int = 0


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	if not testing_enabled:

		set_process_unhandled_key_input(false)

		return

	if stations_container == null:

		push_error(
			"[StationTest] Stations container not assigned"
		)

		set_process_unhandled_key_input(false)

		return

	register_stations()

	if stations.is_empty():

		push_warning(
			"[StationTest] No learning stations found"
		)

		return

	print("")
	print("[StationTest] Test controller initialized")

	print_test_controls()

	select_station(0)

	print_all_states()


# ==================================================
# Register learning stations
# ==================================================

func register_stations() -> void:

	stations.clear()

	for child in stations_container.get_children():

		if child is LearningStation:

			stations.append(child as LearningStation)

	print(
		"[StationTest] Registered stations: ",
		stations.size()
	)


# ==================================================
# Keyboard input
# ==================================================

func _unhandled_key_input(event: InputEvent) -> void:

	if not testing_enabled:

		return

	if not event is InputEventKey:

		return

	if not event.pressed or event.echo:

		return

	if stations.is_empty():

		return

	match event.keycode:

		KEY_F1, KEY_1:

			select_station(0)

		KEY_F2, KEY_2:

			select_station(1)

		KEY_F3, KEY_3:

			select_station(2)

		KEY_F4, KEY_U:

			test_unlock()

		KEY_F5, KEY_I:

			test_start()

		KEY_F6, KEY_O:

			test_complete()

		KEY_F7, KEY_P:

			test_cancel()

		KEY_F9, KEY_R:

			test_reset()

		KEY_F10, KEY_T:

			print_all_states()

		_:

			return

	get_viewport().set_input_as_handled()


# ==================================================
# Station selection
# ==================================================

func select_station(index: int) -> void:

	if index < 0 or index >= stations.size():

		print("[StationTest] Invalid station index")

		return

	selected_index = index

	var station: LearningStation = \
		stations[selected_index]

	print(
		"[StationTest] Selected: ",
		station.object_id,
		" | ",
		station.station_title,
		" | ",
		station.get_state_name()
	)


func get_selected_station() -> LearningStation:

	return stations[selected_index]


# ==================================================
# Test state transitions
# ==================================================

func test_unlock() -> void:

	var station = get_selected_station()

	var result: bool = station.unlock()

	print_test_result("UNLOCK", result)


func test_start() -> void:

	var station = get_selected_station()

	var result: bool = station.start_station()

	print_test_result("START", result)


func test_complete() -> void:

	var station = get_selected_station()

	var result: bool = station.complete_station()

	print_test_result("COMPLETE", result)


func test_cancel() -> void:

	var station = get_selected_station()

	var result: bool = station.cancel_station()

	print_test_result("CANCEL", result)


func test_reset() -> void:

	var station = get_selected_station()

	station.reset_station()

	print_test_result("RESET", true)


# ==================================================
# Output test result
# ==================================================

func print_test_result(
	operation: String,
	result: bool
) -> void:

	var result_text: String = "REJECTED"

	if result:

		result_text = "SUCCESS"

	print(
		"[StationTest] ",
		operation,
		" | ",
		result_text,
		" | Current state: ",
		get_selected_station().get_state_name()
	)


# ==================================================
# Print all station states
# ==================================================

func print_all_states() -> void:

	print("")
	print("========== STATION STATES ==========")

	for station in stations:

		print(
			station.object_id,
			" | ",
			station.station_title,
			" | ",
			station.get_state_name()
		)

	print("====================================")
	print("")


# ==================================================
# Print keyboard controls
# ==================================================

func print_test_controls() -> void:

	print("[StationTest] 1 / F1: Select station 1")
	print("[StationTest] 2 / F2: Select station 2")
	print("[StationTest] 3 / F3: Select station 3")

	print("[StationTest] U / F4: Unlock")
	print("[StationTest] I / F5: Start")
	print("[StationTest] O / F6: Complete")
	print("[StationTest] P / F7: Cancel")

	print("[StationTest] R / F9: Reset")
	print("[StationTest] T / F10: Print states")
