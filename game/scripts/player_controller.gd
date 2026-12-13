extends CharacterBody3D

signal health_changed(value)
signal defeated
signal landed(height_drop)

const GRAVITY := 24.0
const WALK_SPEED := 7.0
const SPRINT_SPEED := 10.0
const JUMP_VELOCITY := 8.0

var health: float = 100.0
var mouse_sensitivity := 0.002
var camera: Camera3D
var head: Node3D
var highest_y: float = 0.0
var was_on_floor := true
var shelter_exposure_factor := 1.0
var play_active := true

func _ready() -> void:
	head = Node3D.new()
	head.name = "Head"
	add_child(head)
	camera = Camera3D.new()
	camera.current = true
	camera.position.y = 0.7
	head.add_child(camera)

	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	body_shape.shape = capsule
	body_shape.position.y = 0.9
	add_child(body_shape)
	highest_y = global_position.y

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		handle_mouse_motion(event.relative, Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)

func handle_mouse_motion(relative: Vector2, mouse_captured: bool) -> void:
	if not mouse_captured:
		return
	rotate_y(-relative.x * mouse_sensitivity)
	head.rotate_x(-relative.y * mouse_sensitivity)
	head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89.0), deg_to_rad(89.0))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if not play_active:
		velocity = Vector3.ZERO
		return

	var on_floor := is_on_floor()
	if on_floor:
		if not was_on_floor:
			var fall_distance := maxf(0.0, highest_y - global_position.y)
			resolve_fall(fall_distance)
		highest_y = global_position.y
	else:
		highest_y = maxf(highest_y, global_position.y)
	was_on_floor = on_floor

	var input_dir := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED
	var target := direction * speed

	velocity.x = move_toward(velocity.x, target.x, 14.0 * delta)
	velocity.z = move_toward(velocity.z, target.z, 14.0 * delta)
	if not on_floor:
		velocity.y -= GRAVITY * delta
	elif Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = JUMP_VELOCITY

	move_and_slide()

func set_wind(wind_vector: Vector3, delta: float) -> void:
	if not play_active:
		return
	velocity += wind_vector * shelter_exposure_factor * 0.035 * delta
	if wind_vector.length() > 9.0 and shelter_exposure_factor > 0.45:
		velocity.y += 2.2 * shelter_exposure_factor * delta

func set_shelter_exposure(exposure: float) -> void:
	shelter_exposure_factor = clamp(exposure, 0.0, 1.0)

func reset_run(spawn_position: Vector3) -> void:
	if is_inside_tree():
		global_position = spawn_position
	else:
		position = spawn_position
	velocity = Vector3.ZERO
	health = 100.0
	highest_y = spawn_position.y
	was_on_floor = true
	shelter_exposure_factor = 1.0
	play_active = true
	health_changed.emit(health)

static func fall_damage(fall_distance: float) -> float:
	if fall_distance <= 3.0:
		return 0.0
	return 10.0 * ceil(fall_distance - 3.0)

static func debris_damage(speed: float) -> float:
	if speed <= 8.0:
		return 0.0
	return 15.0

func resolve_fall(fall_distance: float) -> void:
	if not play_active:
		return
	var damage := fall_damage(fall_distance)
	if damage > 0.0:
		apply_damage(damage)
	emit_signal("landed", fall_distance)

func resolve_debris_impact(speed: float) -> void:
	if not play_active:
		return
	var damage := debris_damage(speed)
	if damage > 0.0:
		apply_damage(damage)

func apply_damage(amount: float) -> void:
	if not play_active:
		return
	health = clamp(health - amount, 0.0, 100.0)
	health_changed.emit(health)
	if health <= 0.0:
		play_active = false
		velocity = Vector3.ZERO
		defeated.emit()

func clamp_health(value: float) -> float:
	return clamp(value, 0.0, 100.0)
