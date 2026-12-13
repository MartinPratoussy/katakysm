extends Node3D

signal phase_changed(name)
signal event_won
signal event_defeated

enum Phase { FORMING, PEAK, DISSIPATION, COMPLETE }

const PRESETS := {
	"Easy": {"duration": 60.0, "wind": 0.75},
	"Normal": {"duration": 90.0, "wind": 1.0},
	"Hard": {"duration": 120.0, "wind": 1.35},
}

const TORNADO_RADIUS := 13.0
const STRONG_WIND_RADIUS := 7.0
const MAX_WIND_VECTOR_MULTIPLIER := 1.45

var preset_name := "Normal"
var duration := 90.0
var wind_multiplier := 1.0
var elapsed := 0.0
var current_phase := Phase.FORMING
var phase_name := "FORMING"
var active := false
var victory := false
var moving_radius := 205.0
var tornado_center := Vector3.ZERO
var player: Node3D
var props: Array = []
var buildings: Array = []

func configure(name: String) -> void:
	preset_name = name if PRESETS.has(name) else "Normal"
	if not PRESETS.has(name):
		push_warning("Unknown tornado preset '%s'; using Normal." % name)
	duration = PRESETS[preset_name]["duration"]
	wind_multiplier = PRESETS[preset_name]["wind"]
	elapsed = 0.0
	current_phase = Phase.FORMING
	phase_name = "FORMING"
	active = true
	victory = false
	tornado_center = Vector3.ZERO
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

	var forming_end := duration / 6.0
	var peak_end := duration * 5.0 / 6.0
	if elapsed < forming_end:
		current_phase = Phase.FORMING
		phase_name = "FORMING"
	elif elapsed < peak_end:
		if current_phase != Phase.PEAK:
			phase_name = "PEAK"
			current_phase = Phase.PEAK
			phase_changed.emit(phase_name)
	else:
		if current_phase != Phase.DISSIPATION:
			phase_name = "DISSIPATION"
			current_phase = Phase.DISSIPATION
			phase_changed.emit(phase_name)

	var phase_fraction := phase_progress()
	var angle := elapsed * 0.16
	tornado_center = Vector3(cos(angle) * moving_radius * 0.55, 0.0, sin(angle) * moving_radius * 0.55)
	global_position = tornado_center

	for building in buildings:
		if is_instance_valid(building):
			building.evaluate_collapse(phase_name, preset_name, get_wind_strength())

func _physics_process(_delta: float) -> void:
	if not active:
		return
	for prop in get_tree().get_nodes_in_group("wind_props"):
		if is_instance_valid(prop):
			apply_wind_to_prop(prop)

func phase_progress() -> float:
	var forming_end := duration / 6.0
	var peak_end := duration * 5.0 / 6.0
	if elapsed < forming_end:
		return clamp(elapsed / forming_end, 0.0, 1.0) * 0.45
	if elapsed < peak_end:
		return 0.45 + (elapsed - forming_end) / (peak_end - forming_end) * 0.55
	return 1.0 - clamp((elapsed - peak_end) / (duration - peak_end), 0.0, 1.0) * 0.7

func get_wind_strength() -> float:
	var force_cap: float = 22.0 * phase_progress() * wind_multiplier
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
	var tangent := Vector3(-offset.z, 0.0, offset.x).normalized()
	if offset.length_squared() < 0.01:
		tangent = Vector3.RIGHT
	var inward := -Vector3(offset.x, 0.0, offset.z).normalized()
	var lift := 1.0 if distance < STRONG_WIND_RADIUS else 0.55
	var strength := get_wind_strength()
	var wind := tangent * strength * 0.82 + inward * strength * 0.28 + Vector3.UP * strength * lift * 1.25
	wind = wind.limit_length(strength * MAX_WIND_VECTOR_MULTIPLIER)
	return wind * distance_factor

func apply_wind_to_prop(prop: RigidBody3D) -> void:
	var wind := get_wind_at(prop.global_position)
	prop.apply_central_force(wind * prop.mass)

func get_phase_at(time: float, test_duration: float) -> String:
	var forming_end := test_duration / 6.0
	var peak_end := test_duration * 5.0 / 6.0
	if time >= test_duration:
		return "COMPLETE"
	if time < forming_end:
		return "FORMING"
	if time < peak_end:
		return "PEAK"
	return "DISSIPATION"
