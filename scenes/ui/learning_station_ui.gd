
# ==================================================
# Project: EduQuestVR
# Module: LearningStationUI
# Description: Reusable educational interface
# Version: Phase 3C
# ==================================================

class_name LearningStationUI
extends CanvasLayer


# Signals

signal cancel_requested
signal continue_requested(station: LearningStation)


# Node references

@onready var ui_root: Control = $UIRoot

@onready var content: VBoxContainer = \
	$UIRoot/CenterContainer/MainPanel/ContentMargin/ContentColumn

@onready var station_title: Label = \
	content.get_node("StationTitle")

@onready var station_state: Label = \
	content.get_node("StationState")

@onready var station_metadata: Label = \
	content.get_node("StationMetadata")

@onready var description_heading: Label = \
	content.get_node("DescriptionHeading")

@onready var description_text: Label = \
	content.get_node("DescriptionText")

@onready var objective_heading: Label = \
	content.get_node("ObjectiveHeading")

@onready var objective_text: Label = \
	content.get_node("ObjectiveText")

@onready var task_placeholder: Label = \
	content.get_node("TaskPlaceholder")

@onready var close_button: Button = \
	content.get_node("HeaderRow/CloseButton")

@onready var cancel_button: Button = \
	content.get_node("ButtonRow/CancelButton")

@onready var continue_button: Button = \
	content.get_node("ButtonRow/ContinueButton")


# Runtime state

var current_station: LearningStation = null
var task_view_active: bool = false


# Initialization

func _ready() -> void:

	close_button.pressed.connect(_on_cancel_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)
	continue_button.pressed.connect(_on_continue_pressed)

	close_station()

	print("[EduQuestVR] LearningStationUI initialized")


# Open learning interface

func open_station(station: LearningStation) -> void:

	if not is_instance_valid(station):
		return

	current_station = station

	station_title.text = station.station_title
	station_state.text = station.get_state_name()

	station_metadata.text = "%s | Level %d/5 | %d min" % [
		str(station.task_type).capitalize(),
		station.difficulty_level,
		station.estimated_duration
	]

	description_text.text = station.station_description
	objective_text.text = station.learning_objective

	show_overview()

	ui_root.show()

	print("[LearningUI] Opened: ", station.object_id)


# Close learning interface

func close_station() -> void:

	ui_root.hide()

	current_station = null
	task_view_active = false


func is_open() -> bool:

	return ui_root.visible


# Display educational overview

func show_overview() -> void:

	task_view_active = false

	description_heading.show()
	description_text.show()

	objective_heading.show()
	objective_text.show()

	task_placeholder.hide()

	continue_button.text = "Continue to task"


# Display temporary learning task

func show_task_placeholder() -> void:

	task_view_active = true

	description_heading.hide()
	description_text.hide()

	objective_heading.hide()
	objective_text.hide()

	task_placeholder.text = \
		"Learning task\n\n" + \
		"The educational task will be implemented " + \
		"in Phase 3D."

	task_placeholder.show()

	continue_button.text = "Back to overview"


# Button callbacks

func _on_cancel_pressed() -> void:

	if is_open():
		cancel_requested.emit()


func _on_continue_pressed() -> void:

	if not is_instance_valid(current_station):
		return

	if task_view_active:

		show_overview()

	else:

		show_task_placeholder()

		continue_requested.emit(current_station)


# Escape key handling

func _input(event: InputEvent) -> void:

	if not is_open():
		return

	if event.is_action_pressed("release_mouse"):

		get_viewport().set_input_as_handled()

		cancel_requested.emit()
