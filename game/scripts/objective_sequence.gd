extends Node
class_name ObjectiveSequence

signal objective_started(objective_id: String, title: String, prompt: String)
signal objective_completed(objective_id: String)
signal objective_failed_or_blocked(objective_id: String, reason: String)
signal objective_sequence_completed

enum State { INACTIVE, ACTIVE, COMPLETED, BLOCKED }

var objectives: Array[ObjectiveResource] = []
var active_index: int = -1
var state: State = State.INACTIVE
var run_active: bool = false
var registered_targets: Dictionary = {}

func configure(new_objectives: Array[ObjectiveResource]) -> void:
	reset_state()
	objectives = new_objectives.duplicate()
	registered_targets.clear()

func set_run_active(active: bool) -> void:
	run_active = active
	if not run_active and state == State.ACTIVE:
		state = State.INACTIVE

func register_target(target_id: String) -> void:
	if target_id != "":
		registered_targets[target_id] = true

func unregister_target(target_id: String) -> void:
	registered_targets.erase(target_id)

func start() -> void:
	if not run_active:
		return
	if state == State.ACTIVE:
		return
	if objectives.is_empty():
		state = State.INACTIVE
		push_warning("Objective sequence started with no objectives.")
		return
	active_index = -1
	state = State.INACTIVE
	advance()

func advance() -> void:
	if not run_active:
		return
	active_index += 1
	if active_index >= objectives.size():
		active_index = objectives.size() - 1
		state = State.COMPLETED
		objective_sequence_completed.emit()
		return

	var objective := objectives[active_index]
	if objective == null or objective.objective_id == "" or objective.target_id == "":
		state = State.BLOCKED
		var blocked_id := objective.objective_id if objective != null else ""
		objective_failed_or_blocked.emit(blocked_id, "Invalid objective definition")
		push_error("Objective definition is missing an objective_id or target_id.")
		return

	if not registered_targets.has(objective.target_id):
		state = State.BLOCKED
		objective_failed_or_blocked.emit(objective.objective_id, "Target unavailable")
		push_warning("Required objective target unavailable: %s" % objective.target_id)
		return

	state = State.ACTIVE
	objective_started.emit(objective.objective_id, objective.title, objective.prompt)

func complete_objective(target_id: String) -> void:
	if not run_active or state != State.ACTIVE or active_index < 0:
		return
	var objective := objectives[active_index]
	if objective.target_id != target_id:
		return
	state = State.INACTIVE
	objective_completed.emit(objective.objective_id)
	advance()

func reset_sequence() -> void:
	active_index = -1
	state = State.INACTIVE

func reset_run() -> void:
	reset_sequence()

func reset_state() -> void:
	active_index = -1
	state = State.INACTIVE

func get_active_objective() -> ObjectiveResource:
	if state != State.ACTIVE or active_index < 0 or active_index >= objectives.size():
		return null
	return objectives[active_index]
