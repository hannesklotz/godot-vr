
# ==================================================
# Project: EduQuestVR
# Module: EnvironmentTemplateRegistry
# Description: Trusted environment template registry
# Version: Phase 4D - Step 4.25
# ==================================================

class_name EnvironmentTemplateRegistry
extends RefCounted


# ==================================================
# Registered environment templates
# ==================================================

const LEARNING_LAB_TEMPLATE: PackedScene = preload(
	"res://scenes/environment/templates/learning_lab_template.tscn"
)

const TEMPLATES: Dictionary = {
	"learning_lab": LEARNING_LAB_TEMPLATE
}


# ==================================================
# Runtime configuration
# ==================================================

var last_error: String = ""

var debug_logging: bool = true


# ==================================================
# Template availability
# ==================================================

func has_template(template_id: String) -> bool:

	return TEMPLATES.has(template_id)


# ==================================================
# Resolve environment template
# ==================================================

func get_template(template_id: String) -> PackedScene:

	last_error = ""

	if template_id.strip_edges().is_empty():

		return fail("Template ID must not be empty")

	if not has_template(template_id):

		return fail(
			"Unsupported environment template: " +
			template_id
		)

	var template: PackedScene = TEMPLATES[template_id]

	if template == null:

		return fail(
			"Template resource is invalid: " +
			template_id
		)

	if not template.can_instantiate():

		return fail(
			"Template cannot be instantiated: " +
			template_id
		)

	if debug_logging:

		print(
			"[TemplateRegistry] Resolved: ",
			template_id
		)

	return template


# ==================================================
# Registered template identifiers
# ==================================================

func get_template_ids() -> Array[String]:

	var template_ids: Array[String] = []

	for template_id in TEMPLATES.keys():

		template_ids.append(str(template_id))

	template_ids.sort()

	return template_ids


# ==================================================
# Error handling
# ==================================================

func fail(message: String) -> PackedScene:

	last_error = message

	if debug_logging:

		print(
			"[TemplateRegistry] ERROR: ",
			last_error
		)

	return null


func has_error() -> bool:

	return not last_error.is_empty()


func get_last_error() -> String:

	return last_error
