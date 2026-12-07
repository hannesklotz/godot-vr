
# ==================================================
# Project: EduQuestVR
# Module: FlashcardTask
# Description: Multiple-choice learning task
# Version: Phase 3D
# ==================================================

class_name FlashcardTask
extends LearningTask


# ==================================================
# Question data
# ==================================================

var questions: Array[Dictionary] = []

var current_question_index: int = 0

var correct_answers: int = 0
var incorrect_answers: int = 0
var first_try_correct: int = 0

var current_question_attempts: int = 0

var current_question_solved: bool = false


# ==================================================
# Load and validate task data
# ==================================================

func load_data(data: Dictionary) -> bool:

	questions.clear()

	if not super.load_data(data):
		return false

	if task_type != "flashcard":
		push_error("[FlashcardTask] Invalid task type")
		return false

	var raw_questions: Variant = data.get("questions", [])

	if not raw_questions is Array:
		return false

	if raw_questions.is_empty():
		push_error("[FlashcardTask] No questions available")
		return false

	for item in raw_questions:

		if not item is Dictionary:
			return false

		var question: Dictionary = item

		if not validate_question(question):
			questions.clear()
			return false

		questions.append(question)

	return true


# ==================================================
# Validate individual question
# ==================================================

func validate_question(question: Dictionary) -> bool:

	if str(question.get("question", "")).strip_edges().is_empty():
		return false

	var answers: Variant = question.get("answers", [])

	if not answers is Array:
		return false

	if answers.size() != 4:
		return false

	for answer in answers:

		if not answer is String:
			return false

		if answer.strip_edges().is_empty():
			return false

	var correct: Variant = question.get("correct_answer", -1)

	if not (correct is int or correct is float):
		return false

	if float(correct) != floor(float(correct)):
		return false

	var correct_index: int = int(correct)

	if correct_index < 0 or correct_index >= answers.size():
		return false

	return true


# ==================================================
# Start flashcard task
# ==================================================

func start_task() -> bool:

	if questions.is_empty():
		return false

	if not super.start_task():
		return false

	current_question_index = 0

	correct_answers = 0
	incorrect_answers = 0
	first_try_correct = 0

	current_question_attempts = 0
	current_question_solved = false

	return true


# ==================================================
# Question information
# ==================================================

func get_question_count() -> int:

	return questions.size()


func get_question_number() -> int:

	return current_question_index + 1


func get_current_question() -> Dictionary:

	if current_question_index < 0:
		return {}

	if current_question_index >= questions.size():
		return {}

	return questions[current_question_index]


# ==================================================
# Validate submitted answer
# ==================================================

func submit_answer(answer_index: int) -> Dictionary:

	if not is_in_progress():
		return {"valid": false}

	if current_question_solved:
		return {"valid": false}

	var question: Dictionary = get_current_question()

	if question.is_empty():
		return {"valid": false}

	var answers: Array = question["answers"]

	if answer_index < 0 or answer_index >= answers.size():
		return {"valid": false}

	total_attempts += 1
	current_question_attempts += 1

	var correct_index: int = int(
		question["correct_answer"]
	)

	var is_correct: bool = answer_index == correct_index

	if is_correct:

		correct_answers += 1

		current_question_solved = true

		if current_question_attempts == 1:
			first_try_correct += 1

	else:

		incorrect_answers += 1

	print(
		"[FlashcardTask] Question ",
		get_question_number(),
		" | Correct: ",
		is_correct,
		" | Attempts: ",
		current_question_attempts
	)

	return {
		"valid": true,
		"correct": is_correct,
		"selected_answer": answer_index,
		"attempts": current_question_attempts,
		"explanation": str(
			question.get("explanation", "")
		)
	}


# ==================================================
# Continue to next question
# ==================================================

func next_question() -> bool:

	if not is_in_progress():
		return false

	if not current_question_solved:
		return false

	if current_question_index + 1 >= questions.size():

		return complete_task()

	current_question_index += 1

	current_question_attempts = 0
	current_question_solved = false

	return true


# ==================================================
# Completion protection
# ==================================================

func complete_task() -> bool:

	if questions.is_empty():
		return false

	if correct_answers != questions.size():
		return false

	return super.complete_task()


# ==================================================
# Assessment
# ==================================================

func get_first_try_accuracy() -> float:

	if questions.is_empty():
		return 0.0

	return (
		float(first_try_correct)
		/ float(questions.size())
	) * 100.0


func get_result() -> Dictionary:

	var result: Dictionary = super.get_result()

	result["question_count"] = questions.size()
	result["correct_answers"] = correct_answers
	result["incorrect_answers"] = incorrect_answers
	result["first_try_correct"] = first_try_correct

	result["first_try_accuracy"] = \
		get_first_try_accuracy()

	return result
