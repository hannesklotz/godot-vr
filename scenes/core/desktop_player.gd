
# ==================================================
# Project: EduQuestVR
# Module: DesktopPlayer
# Description: First-person desktop controller
# ==================================================

class_name DesktopPlayer
extends CharacterBody3D

# Player configuration
@export var movement_speed: float = 4.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.002

# Node references
@onready var head: Node3D = $Head

@onready var interaction_ray: RayCast3D = \
	$Head/Camera3D/InteractionRay

@onready var interaction_hud: InteractionHUD = \
	$InteractionHUD

# Physics configuration
var gravity: float = ProjectSettings.get_setting(
	"physics/3d/default_gravity"
)

var controls_enabled: bool = true

# ==================================================
# Initialization
# ==================================================

func _ready() -> void:

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Prevent the raycast from detecting the player
	interaction_ray.add_exception(self)

	print("[EduQuestVR] DesktopPlayer initialized")


# ==================================================
# Mouse input and camera rotation
# ==================================================

func _unhandled_input(event: InputEvent) -> void:

	if not controls_enabled:
		return

	# Release mouse cursor
	if event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Capture mouse cursor
	if event is InputEventMouseButton:

		if event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Camera rotation
	if event is InputEventMouseMotion:

		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:

			# Horizontal rotation
			rotate_y(
				-event.relative.x * mouse_sensitivity
			)

			# Vertical rotation
			head.rotate_x(
				-event.relative.y * mouse_sensitivity
			)

			# Limit vertical rotation
			head.rotation.x = clamp(
				head.rotation.x,
				deg_to_rad(-85),
				deg_to_rad(85)
			)


# ==================================================
# Player movement and physics
# ==================================================

func _physics_process(delta: float) -> void:

	if not controls_enabled:

		velocity.x = 0.0
		velocity.z = 0.0

		if not is_on_floor():
			velocity.y -= gravity * delta

		move_and_slide()

		return

	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Jumping
	if Input.is_action_just_pressed("jump"):

		if is_on_floor():
			velocity.y = jump_velocity

	# Keyboard input
	var input_dir = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward"
	)

	# Calculate movement direction
	var direction = (
		transform.basis *
		Vector3(input_dir.x, 0, input_dir.y)
	).normalized()

	# Horizontal movement
	velocity.x = direction.x * movement_speed
	velocity.z = direction.z * movement_speed

	# Apply movement and collision detection
	move_and_slide()

	# Update the raycast after movement
	interaction_ray.force_raycast_update()

	# Activate the currently targeted object
	if Input.is_action_just_pressed("interact"):

		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			try_interact()

	# Update the interaction HUD
	update_interaction_hud()


# ==================================================
# Interactive object detection
# ==================================================

func get_interactive_object() -> InteractiveObject:

	if not interaction_ray.is_colliding():
		return null

	var collider = interaction_ray.get_collider()

	if collider is InteractiveObject:

		var target = collider as InteractiveObject

		if target.interaction_enabled:
			return target

	return null


# ==================================================
# Interactive object activation
# ==================================================

func try_interact() -> void:

	var target = get_interactive_object()

	if target == null:
		return

	print("[EduQuestVR] Target detected: ", target.object_id)

	target.interact()


# ==================================================
# Interaction HUD
# ==================================================

func update_interaction_hud() -> void:

	var target = get_interactive_object()

	if target == null:

		interaction_hud.hide_interaction()

		return

	interaction_hud.show_interaction(
		target.display_name,
		target.interaction_hint,
		"E"
	)

# ==================================================
# Learning session control
# ==================================================

func set_controls_enabled(enabled: bool) -> void:

	controls_enabled = enabled
	if is_instance_valid(interaction_hud):
		interaction_hud.visible = enabled

	if enabled:

		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	else:

		velocity.x = 0.0
		velocity.z = 0.0

		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

		interaction_hud.hide_interaction()

	print(
		"[DesktopPlayer] Controls enabled: ",
		controls_enabled
	)


func are_controls_enabled() -> bool:

	return controls_enabled
