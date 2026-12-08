
# ==================================================
# Project: EduQuestVR
# Module: LearningStationVisualTestController
# Description: Visual factory regression testing
# Version: Phase 4C - Step 4.21
# ==================================================

extends Node3D


# ==================================================
# Dependencies
# ==================================================

const LoaderType = preload(
	"res://scripts/loaders/learning_environment_loader.gd"
)

const ValidatorType = preload(
	"res://scripts/validators/learning_environment_validator.gd"
)

const FactoryType = preload(
	"res://scripts/factories/learning_station_factory.gd"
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

@export var stations_container: Node3D


# ==================================================
# Runtime state
# ==================================================

var loader: LoaderType = LoaderType.new()

var validator: ValidatorType = ValidatorType.new()

var factory: FactoryType = FactoryType.new()

var stations: Array[StationType] = []

var initialized: bool = false


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	print("")
	print("==========================================")
	print("EDUQUESTVR - VISUAL REGRESSION TEST")
	print("==========================================")

	if not initialize_stations():

		print("VISUAL TEST INITIALIZATION FAILED")

		return

	initialized = true

	print_controls()

	print_station_states()


# ==================================================
# Generate stations
# ==================================================

func initialize_stations() -> bool:

	if not is_instance_valid(stations_container):

		print("ERROR: Stations container missing")

		return false

	if stations_container.get_child_count() != 0:

		print("ERROR: Stations container must be empty")

		return false

	var data: Dictionary = \
		loader.load_environment(environment_file)

	if data.is_empty():

		print(loader.get_last_error())

		return false

	if not validator.validate(data):

		for error_message in validator.get_errors():

			print(error_message)

		return false

	var configurations: Array = data["stations"]

	if configurations.size() != 3:

		print("ERROR: Expected exactly three stations")

		return false

	for configuration in configurations:

		var station: StationType = \
			factory.create_station(
				configuration,
				validator.objectives_by_id
			)

		if not is_instance_valid(station):

			print(factory.get_last_error())

			cleanup_stations()

			return false

		stations.append(station)

	# Insert only after successful creation of all stations.
	for station in stations:

		stations_container.add_child(station)

	print("Three learning stations generated successfully")

	return true


# ==================================================
# Keyboard input
# ==================================================

func _unhandled_key_input(event: InputEvent) -> void:

	if not initialized:

		return

	if not event is InputEventKey:

		return

	if not event.pressed or event.echo:

		return

	match event.keycode:

		KEY_1:

			advance_station(stations[0])

		KEY_2:

			advance_station(stations[1])

		KEY_3:

			advance_station(stations[2])

		KEY_R:

			reset_all_stations()

		KEY_P:

			print_station_states()

		_:

			return

	get_viewport().set_input_as_handled()


# ==================================================
# Advance one station independently
# ==================================================

func advance_station(station: StationType) -> void:

	if station.is_locked():

		station.unlock()

	elif station.is_available():

		station.start_station()

	elif station.is_active():

		station.complete_station()

	elif station.is_completed():

		station.reset_station()

	print_station_states()


# ==================================================
# Reset stations
# ==================================================

func reset_all_stations() -> void:

	for station in stations:

		station.reset_station()

	print("")
	print("All stations reset")

	print_station_states()


# ==================================================
# Cleanup
# ==================================================

func cleanup_stations() -> void:

	for station in stations:

		if is_instance_valid(station):

			station.free()

	stations.clear()


# ==================================================
# Debug output
# ==================================================

func print_controls() -> void:

	print("")
	print("VISUAL TEST CONTROLS")
	print("------------------------------------------")
	print("1 - Advance Python Lists")
	print("2 - Advance Python Tuples")
	print("3 - Advance Python Dictionaries")
	print("R - Reset all stations")
	print("P - Print current states")
	print("------------------------------------------")


func print_station_states() -> void:

	print("")
	print("CURRENT STATION STATES")
	print("------------------------------------------")

	for station in stations:

		print(
			station.object_id,
			" | ",
			station.station_title,
			" | ",
			station.get_state_name()
		)

	print("------------------------------------------")
