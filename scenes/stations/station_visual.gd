
# ==================================================
# Project: EduQuestVR
# Module: StationVisual
# Description: State-dependent station appearance
# ==================================================

class_name StationVisual
extends Node


# ==================================================
# Visual configuration
# ==================================================

@export_group("State Colors")

@export var locked_color: Color = Color("#858B94")
@export var available_color: Color = Color("#258BC8")
@export var active_color: Color = Color("#E49A32")
@export var completed_color: Color = Color("#29966C")

@export_group("Material Settings")

@export_range(0.0, 2.0, 0.1)
var emission_energy: float = 0.25


# ==================================================
# Node references
# ==================================================

@onready var station_mesh: MeshInstance3D = \
	$"../MeshInstance3D"

@onready var station_label: Label3D = \
	$"../Label3D"

var station_material: StandardMaterial3D


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	initialize_material()


# ==================================================
# Create an independent material
# ==================================================

func initialize_material() -> void:

	var source_material: Material = \
		station_mesh.material_override

	if source_material == null:

		if station_mesh.mesh != null:

			if station_mesh.mesh.get_surface_count() > 0:

				source_material = \
					station_mesh.get_active_material(0)

	if source_material is StandardMaterial3D:

		station_material = \
			source_material.duplicate() as StandardMaterial3D

	else:

		station_material = StandardMaterial3D.new()

		station_material.metallic = 0.15
		station_material.roughness = 0.45

	# Every station receives its own material
	station_mesh.material_override = station_material


# ==================================================
# Update the station appearance
# ==================================================

func update_visual(
	state_name: String,
	station_title: String
) -> void:

	var state_color: Color = available_color

	match state_name:

		"LOCKED":
			state_color = locked_color

		"AVAILABLE":
			state_color = available_color

		"ACTIVE":
			state_color = active_color

		"COMPLETED":
			state_color = completed_color

		_:
			push_warning(
				"Unknown station state: " + state_name
			)

	# Update the material
	station_material.albedo_color = state_color

	station_material.emission_enabled = \
		state_name == "ACTIVE" or \
		state_name == "COMPLETED"

	station_material.emission = state_color

	station_material.emission_energy_multiplier = \
		emission_energy

	# Update the 3D label
	station_label.text = \
		station_title + "\n[" + state_name + "]"
