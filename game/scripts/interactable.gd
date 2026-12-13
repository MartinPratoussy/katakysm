extends Area3D
class_name Interactable

signal interaction_available(target_id: String)
signal interaction_completed(target_id: String)

@export var target_id: String = ""
@export var reaches_on_entry: bool = false
@export var interaction_enabled: bool = true

var completed: bool = false
var bodies_in_range: Dictionary = {}

func _ready() -> void:
	add_to_group("interactables")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if not interaction_enabled or completed or target_id == "":
		return
	bodies_in_range[body.get_instance_id()] = body
	interaction_available.emit(target_id)
	if reaches_on_entry:
		complete()

func _on_body_exited(body: Node3D) -> void:
	bodies_in_range.erase(body.get_instance_id())

func interact() -> void:
	if not interaction_enabled or completed or target_id == "":
		return
	complete()

func complete() -> void:
	if completed or not interaction_enabled:
		return
	completed = true
	interaction_completed.emit(target_id)

func reset_interaction() -> void:
	completed = false
	bodies_in_range.clear()
	interaction_enabled = true
