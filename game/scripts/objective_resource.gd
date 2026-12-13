extends Resource
class_name ObjectiveResource

enum ObjectiveType { REACH, INTERACT }

@export var objective_id: String = ""
@export var objective_type: ObjectiveType = ObjectiveType.INTERACT
@export var title: String = ""
@export var prompt: String = ""
@export var target_id: String = ""
@export var optional: bool = false
