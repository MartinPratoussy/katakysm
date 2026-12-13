extends Node3D

signal phase_changed(name)
signal event_won
signal event_defeated
signal wind_shift_warning(direction)
signal wind_shifted(direction)

enum Phase { CALM, FORMING, DANGEROUS, EXTREME, COMPLETE }

const PRESETS := {
	"Easy": {"duration": 300.0, "wind": 0.75},
	"Normal": {"duration": 300.0, "wind": 1.0},
	"Hard": {"duration": 300.0, "wind": 1.35},
}

const TORNADO_RADIUS := 13.0
const STRONG_WIND_RADIUS := 7.0
const MAX_WIND_VECTOR_MULTIPLIER := 1.45
const WIND_COVER_SAMPLE_DISTANCE := 12.0

var preset_name := "Normal"
var duration := 300.0
var wind_multiplier := 1.0
var elapsed := 0.0
var current_phase := Phase.CALM
var phase_name := "CALM"
var active := false
var victory := false
var moving_radius := 205.0
var tornado_center := Vector3.ZERO
var player: Node3D
var props: Array = []
var buildings: Array = []
var wind_direction := Vector2(1.0, 0.0)
var pending_wind_direction := Vector2(1.0, 0.0)
var next_shift_time := 18.0
var shift_warning_active := false
var weak_pursuit_offset := Vector3(8.0, 0.0, 6.0)
var last_known_player_position := Vector3.ZERO

func configure(name: String) -> void:
	preset_name = name if PRESETS.has(name) else "Normal"
	if not PRESETS.has(name):
		push_warning("Unknown tornado preset '%s'; using Normal." % name)
	duration = PRESETS[preset_name]["duration"]
	wind_multiplier = PRESETS[preset_name]["wind"]
	elapsed = 0.0
	current_phase = Phase.CALM
	phase_name = "CALM"
	active = true
	victory = false
	tornado_center = Vector3.ZERO
	wind_direction = Vector2(1.0, 0.0)
	pending_wind_direction = wind_direction
	next_shift_time = 18.0
	shift_warning_active = false
	last_known_player_position = Vector3.ZERO
	if is_inside_tree():
		global_position = tornado_center
	else:
		position = tornado_center
	phase_changed.emit(phase_name)

func start() -> void:
	active = true

func stop() -> void:
	active = false

func _process(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	if elapsed >= duration:
		current_phase = Phase.COMPLETE
		phase_name = "COMPLETE"
		active = false
		victory = true
		phase_changed.emit(phase_name)
		event_won.emit()
		return

	var next_phase := get_phase_at(elapsed, duration)
	if next_phase != phase_name:
		phase_name = next_phase
		current_phase = phase_from_name(next_phase)
		phase_changed.emit(phase_name)

	if elapsed >= next_shift_time:
		if not shift_warning_active:
			var warning_angle := randf_range(0.0, TAU)
			pending_wind_direction = Vector2(cos(warning_angle), sin(warning_angle)).normalized()
			wind_shift_warning.emit(pending_wind_direction)
			shift_warning_active = true
			next_shift_time += 5.0
		else:
			wind_direction = pending_wind_direction
			wind_shifted.emit(wind_direction)
			shift_warning_active = false
			next_shift_time += randf_range(20.0, 28.0)

	if is_instance_valid(player):
		if can_track_player_directly():
			last_known_player_position = player.global_position
		var target := last_known_player_position + weak_pursuit_offset
		target.y = 0.0
		tornado_center = tornado_center.move_toward(target, 0.35 * delta)
	else:
		var angle := elapsed * 0.16
		tornado_center = Vector3(cos(angle) * moving_radius * 0.55, 0.0, sin(angle) * moving_radius * 0.55)
	global_position = tornado_center

	for building in buildings:
		if is_instance_valid(building):
			var local_wind_strength := get_wind_at(building.global_position).length()
			building.evaluate_collapse(phase_name, preset_name, local_wind_strength, delta)

func can_track_player_directly() -> bool:
	if not is_inside_tree() or not is_instance_valid(player):
		return false
	var query := PhysicsRayQueryParameters3D.create(tornado_center + Vector3.UP * 2.0, player.global_position + Vector3.UP)
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	return result.is_empty() or result.get("collider") == player

func _physics_process(_delta: float) -> void:
	if not active:
		return
	for prop in get_tree().get_nodes_in_group("wind_props"):
		if is_instance_valid(prop):
			apply_wind_to_prop(prop)

func phase_progress() -> float:
	if elapsed < 60.0:
		return clamp(elapsed / 60.0, 0.0, 1.0) * 0.18
	if elapsed < 150.0:
		return 0.18 + (elapsed - 60.0) / 90.0 * 0.32
	if elapsed < 240.0:
		return 0.50 + (elapsed - 150.0) / 90.0 * 0.32
	return 0.82 + clamp((elapsed - 240.0) / 60.0, 0.0, 1.0) * 0.18

func get_wind_strength() -> float:
	var force_cap: float = 36.0 * phase_progress() * wind_multiplier
	return force_cap

func get_wind_at(position: Vector3) -> Vector3:
	if not active:
		return Vector3.ZERO
	var offset := position - tornado_center
	var distance := Vector2(offset.x, offset.z).length()
	var radius := TORNADO_RADIUS
	var distance_factor: float = clampf(1.0 - distance / radius, 0.0, 1.0)
	if distance_factor <= 0.0:
		return Vector3.ZERO
	var tangent := Vector3(wind_direction.y, 0.0, -wind_direction.x).normalized()
	var inward := -Vector3(offset.x, 0.0, offset.z).normalized()
	if offset.length_squared() < 0.01:
		inward = Vector3(wind_direction.x, 0.0, wind_direction.y)
	var lift := 1.0 if distance < STRONG_WIND_RADIUS else 0.55
	var strength := get_wind_strength()
	var directional := Vector3(wind_direction.x, 0.0, wind_direction.y)
	var wind := directional * strength * 0.58 + tangent * strength * 0.24 + inward * strength * 0.18 + Vector3.UP * strength * lift * 1.25
	var cover_factor := get_upwind_cover_factor(position)
	wind.x *= cover_factor
	wind.z *= cover_factor
	wind = wind.limit_length(strength * MAX_WIND_VECTOR_MULTIPLIER)
	return wind * distance_factor

func get_upwind_cover_factor(position: Vector3) -> float:
	if not is_inside_tree():
		return 1.0
	var upwind := Vector3(wind_direction.x, 0.0, wind_direction.y).normalized()
	if upwind.length_squared() < 0.01:
		return 1.0
	var target := position + Vector3.UP * 2.0
	var origin := target - upwind * WIND_COVER_SAMPLE_DISTANCE
	var query := PhysicsRayQueryParameters3D.create(origin, target)
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if buildings.has(result.get("collider")):
		return 0.55
	return 1.0

func apply_wind_to_prop(prop: RigidBody3D) -> void:
	var wind := get_wind_at(prop.global_position)
	prop.apply_central_force(wind * prop.mass)

func get_phase_at(time: float, test_duration: float) -> String:
	if time >= test_duration:
		return "COMPLETE"
	if time < 60.0:
		return "CALM"
	if time < 150.0:
		return "FORMING"
	if time < 240.0:
		return "DANGEROUS"
	return "EXTREME"

func phase_from_name(name: String) -> Phase:
	match name:
		"CALM":
			return Phase.CALM
		"FORMING":
			return Phase.FORMING
		"DANGEROUS":
			return Phase.DANGEROUS
		"EXTREME":
			return Phase.EXTREME
		_:
			return Phase.COMPLETE
