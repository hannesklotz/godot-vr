
# ==================================================
# Project: EduQuestVR
# Module: InteractionHUD
# Description: Displays contextual interaction hints
# ==================================================

class_name InteractionHUD
extends CanvasLayer

# Node references
@onready var hud_root: Control = $HUDRoot

@onready var crosshair: Label = \
	$HUDRoot/CrosshairContainer/Crosshair

@onready var interaction_panel: PanelContainer = \
	$HUDRoot/InteractionPanel

@onready var key_label: Label = \
	$HUDRoot/InteractionPanel/ContentMargin/ContentRow/KeyPanel/KeyLabel

@onready var object_name_label: Label = \
	$HUDRoot/InteractionPanel/ContentMargin/ContentRow/TextColumn/ObjectName

@onready var interaction_hint_label: Label = \
	$HUDRoot/InteractionPanel/ContentMargin/ContentRow/TextColumn/InteractionHint


# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	layer = 10

	show()
	hud_root.show()
	crosshair.show()

	# Prevent the HUD from blocking mouse input
	configure_mouse_filter(hud_root)

	# Hide the interaction panel initially
	hide_interaction()

	print("[EduQuestVR] InteractionHUD initialized")


# ==================================================
# Display interaction information
# ==================================================

func show_interaction(
	object_name: String,
	hint: String = "Press E to interact",
	key: String = "E"
) -> void:

	object_name_label.text = object_name
	interaction_hint_label.text = hint
	key_label.text = key

	interaction_panel.show()


# ==================================================
# Hide interaction information
# ==================================================

func hide_interaction() -> void:

	interaction_panel.hide()


# ==================================================
# Mouse input configuration
# ==================================================

func configure_mouse_filter(node: Node) -> void:

	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE

	for child in node.get_children():
		configure_mouse_filter(child)
