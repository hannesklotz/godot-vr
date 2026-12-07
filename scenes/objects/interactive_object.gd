
# ==================================================
# Project: EduQuestVR
# Module: InteractiveObject
# Description: Reusable interactive 3D object
# ==================================================

class_name InteractiveObject
extends StaticBody3D

# Object configuration
@export var object_id: String = "object_001"
@export var display_name: String = "Interactive Cube"
@export var interaction_hint: String = "Press E to interact"
@export var interaction_enabled: bool = true

# Interaction signal
signal interacted(object_id: String)


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	print("[EduQuestVR] Object initialized: ", object_id)


# ==================================================
# Object interaction
# ==================================================

func interact() -> void:

	if not interaction_enabled:
		return

	print("[EduQuestVR] Interaction activated: ", object_id)
	print("[EduQuestVR] Object name: ", display_name)

	interacted.emit(object_id)
