extends RigidBody3D

signal impact_reported(speed)

var report_cooldown := 0.0
var bounded_area := Vector2(22.0, 22.0)
var initial_transform: Transform3D

func _ready() -> void:
	add_to_group("wind_props")
	initial_transform = global_transform
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

func reset_prop() -> void:
	global_transform = initial_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	report_cooldown = 0.0
	sleeping = false

func _physics_process(delta: float) -> void:
	report_cooldown = maxf(0.0, report_cooldown - delta)
	if abs(global_position.x) > bounded_area.x or abs(global_position.z) > bounded_area.y:
		global_position.x = clamp(global_position.x, -bounded_area.x, bounded_area.x)
		global_position.z = clamp(global_position.z, -bounded_area.y, bounded_area.y)
		linear_velocity *= 0.25
	if global_position.y < -4.0:
		global_position.y = 1.0
		linear_velocity = Vector3.ZERO

func _on_body_entered(body: Node) -> void:
	if report_cooldown > 0.0:
		return
	report_cooldown = 0.25
	var speed := linear_velocity.length()
	if body.has_method("resolve_debris_impact"):
		body.resolve_debris_impact(speed)
	impact_reported.emit(speed)
