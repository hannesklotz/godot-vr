
# ==================================================
# Project: EduQuestVR
# Module: LearningProgressUI
# Description: Overall learning progress visualization
# Version: Phase 3E
# ==================================================

class_name LearningProgressUI
extends CanvasLayer


# ==================================================
# Configuration
# ==================================================

@export var progression_controller: LearningProgressionController

@export var session_controller: LearningSessionController


@export_group("State Colors")

@export var locked_color: Color = Color("#A0A8B3")

@export var available_color: Color = Color("#90CAF9")

@export var active_color: Color = Color("#E49A32")

@export var completed_color: Color = Color("#48D5A1")


# ==================================================
# Node references
# ==================================================

@onready var ui_root: Control = \
	$UIRoot

@onready var progress_label: Label = \
	$UIRoot/MarginContainer/ProgressPanel/ContentMargin/Content/ProgressLabel

@onready var progress_bar: ProgressBar = \
	$UIRoot/MarginContainer/ProgressPanel/ContentMargin/Content/ProgressBar

@onready var station_list: VBoxContainer = \
	$UIRoot/MarginContainer/ProgressPanel/ContentMargin/Content/StationList

@onready var completion_label: Label = \
	$UIRoot/MarginContainer/ProgressPanel/ContentMargin/Content/CompletionLabel


# ==================================================
# Runtime state
# ==================================================

var station_labels: Dictionary = {}

var initialized: bool = false


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	ui_root.hide()

	completion_label.hide()

	if progression_controller == null:

		push_error(
			"[LearningProgressUI] Progression controller missing"
		)

		return

	if session_controller == null:

		push_error(
			"[LearningProgressUI] Session controller missing"
		)

		return

	# Connect progression signals.

	progression_controller.progression_initialized.connect(
		_initialize_station_list
	)

	progression_controller.progress_changed.connect(
		_on_progress_changed
	)

	progression_controller.environment_completed.connect(
		_on_environment_completed
	)

	# Connect session lifecycle signals.

	session_controller.session_started.connect(
		_on_session_started
	)

	session_controller.session_ended.connect(
		_on_session_ended
	)

	# Support both possible initialization orders.

	if progression_controller.configuration_valid:

		_initialize_station_list()

	print("[LearningProgressUI] UI ready")


# ==================================================
# Generate dynamic station labels
# ==================================================

func _initialize_station_list() -> void:

	if initialized:
		return

	if not progression_controller.configuration_valid:
		return

	# Remove any previous UI elements.

	for child in station_list.get_children():

		station_list.remove_child(child)

		child.queue_free()

	station_labels.clear()

	# Generate one label for each registered station.

	for station in progression_controller.registered_stations:

		var station_label: Label = Label.new()

		station_label.name = \
			"StationLabel_" + station.object_id

		station_label.add_theme_font_size_override(
			"font_size",
			14
		)

		station_label.mouse_filter = \
			Control.MOUSE_FILTER_IGNORE

		station_label.autowrap_mode = \
			TextServer.AUTOWRAP_WORD_SMART

		station_list.add_child(station_label)

		station_labels[station.object_id] = station_label

		# Listen for individual station state changes.

		if not station.state_changed.is_connected(
			_on_station_state_changed
		):

			station.state_changed.connect(
				_on_station_state_changed
			)

	initialized = true

	refresh_ui()

	update_visibility()

	print(
		"[LearningProgressUI] Station labels created: ",
		station_labels.size()
	)

	print("[LearningProgressUI] Initialized successfully")


# ==================================================
# Refresh complete UI
# ==================================================

func refresh_ui() -> void:

	if not initialized:
		return

	update_progress_display(
		progression_controller.get_completed_stations(),
		progression_controller.get_total_stations(),
		progression_controller.get_progress_percentage()
	)

	for station in progression_controller.registered_stations:

		update_station_label(station)

	update_completion_display()


# ==================================================
# Update overall progress
# ==================================================

func update_progress_display(
	completed: int,
	total: int,
	percentage: float
) -> void:

	progress_label.text = \
		"%d / %d stations completed (%.1f%%)" % [
			completed,
			total,
			percentage
		]

	progress_bar.value = clampf(
		percentage,
		0.0,
		100.0
	)


# ==================================================
# Update individual station appearance
# ==================================================

func update_station_label(
	station: LearningStation
) -> void:

	if not is_instance_valid(station):
		return

	if not station_labels.has(station.object_id):
		return

	var station_label: Label = \
		station_labels[station.object_id] as Label

	if not is_instance_valid(station_label):
		return

	var state_name: String = station.get_state_name()

	var state_color: Color = locked_color

	match state_name:

		"LOCKED":
			state_color = locked_color

		"AVAILABLE":
			state_color = available_color

		"ACTIVE":
			state_color = active_color

		"COMPLETED":
			state_color = completed_color

	station_label.text = \
		station.station_title + ": " + state_name

	station_label.add_theme_color_override(
		"font_color",
		state_color
	)


# ==================================================
# Update environment completion message
# ==================================================

func update_completion_display() -> void:

	completion_label.text = \
		"Learning environment completed!"

	completion_label.visible = \
		progression_controller.is_environment_completed()


# ==================================================
# Update panel visibility
# ==================================================

func update_visibility() -> void:

	if not initialized:

		ui_root.hide()

		return

	ui_root.visible = \
		not session_controller.has_active_session()


# ==================================================
# Handle individual station state changes
# ==================================================

func _on_station_state_changed(
	station: LearningStation,
	_previous_state: int,
	_new_state: int
) -> void:

	if not initialized:
		return

	update_station_label(station)


# ==================================================
# Handle overall progress changes
# ==================================================

func _on_progress_changed(
	completed: int,
	total: int,
	percentage: float
) -> void:

	if not initialized:
		return

	update_progress_display(
		completed,
		total,
		percentage
	)

	for station in progression_controller.registered_stations:

		update_station_label(station)

	update_completion_display()

	print(
		"[LearningProgressUI] Progress updated: %d / %d | %.1f%%"
		% [completed, total, percentage]
	)


# ==================================================
# Handle environment completion
# ==================================================

func _on_environment_completed() -> void:

	if not initialized:
		return

	update_completion_display()

	print(
		"[LearningProgressUI] Environment completion displayed"
	)


# ==================================================
# Hide UI during learning sessions
# ==================================================

func _on_session_started(
	_station: LearningStation
) -> void:

	ui_root.hide()

	print("[LearningProgressUI] Hidden during session")


# ==================================================
# Restore UI after learning sessions
# ==================================================

func _on_session_ended(
	_station: LearningStation
) -> void:

	if not initialized:
		return

	refresh_ui()

	update_visibility()

	print("[LearningProgressUI] Restored after session")
