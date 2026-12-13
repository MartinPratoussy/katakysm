extends Node3D

const PlayerController := preload("res://scripts/player_controller.gd")
const TornadoController := preload("res://scripts/tornado_controller.gd")
const ObjectiveResource := preload("res://scripts/objective_resource.gd")
const ObjectiveSequence := preload("res://scripts/objective_sequence.gd")
const Interactable := preload("res://scripts/interactable.gd")
const TownDistrictGenerator := preload("res://scripts/town_district_generator.gd")

var player: CharacterBody3D
var tornado: Node3D
var buildings: Array = []
var props: Array = []
var hud: Control
var health_label: Label
var phase_label: Label
var time_label: Label
var wind_warning_label: Label
var outcome_label: Label
var start_panel: Control
var objective_label: Label
var interaction_label: Label
var current_preset := "Normal"
var running := false
var objective_sequence: ObjectiveSequence
var objective_interactables: Array[Interactable] = []
var district_generator: TownDistrictGenerator
var district_layout: Dictionary = {}
var wind_notice_remaining := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	setup_environment()
	setup_world()
	setup_player()
	setup_tornado()
	setup_hud()
	setup_objectives()
	setup_objective_markers()

func setup_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.38, 0.46, 0.51)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.7, 0.75, 0.78)
	environment.ambient_light_energy = 0.55
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.light_energy = 1.2
	add_child(sun)

func setup_world() -> void:
	district_generator = TownDistrictGenerator.new()
	district_generator.name = "TownDistrictGenerator"
	add_child(district_generator)
	district_layout = district_generator.generate()
	if not district_layout.get("valid", false):
		push_error("Cannot activate an invalid procedural district")
		return
	buildings = district_generator.generated_buildings
	props = district_generator.generated_props

func setup_player() -> void:
	player = PlayerController.new()
	player.name = "Player"
	player.position = district_generator.spawn_position
	player.play_active = false
	add_child(player)

func setup_tornado() -> void:
	tornado = TornadoController.new()
	tornado.name = "Tornado"
	tornado.player = player
	tornado.props = props
	tornado.buildings = buildings
	add_child(tornado)

	var stem := MeshInstance3D.new()
	stem.name = "TornadoVisual"
	var cone := CylinderMesh.new()
	cone.top_radius = 1.2
	cone.bottom_radius = 5.5
	cone.height = 12.0
	cone.radial_segments = 24
	stem.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.34, 0.33, 0.31, 0.78)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stem.material_override = mat
	stem.position.y = 6.0
	tornado.add_child(stem)

	tornado.event_won.connect(_on_event_won)
	tornado.phase_changed.connect(_on_phase_changed)
	tornado.wind_shift_warning.connect(_on_wind_shift_warning)
	tornado.wind_shifted.connect(_on_wind_shifted)
	player.health_changed.connect(_on_health_changed)
	player.defeated.connect(_on_defeated)

func setup_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(hud)

	var margin := MarginContainer.new()
	margin.position = Vector2(18.0, 18.0)
	margin.size = Vector2(420.0, 180.0)
	hud.add_child(margin)
	var hud_box := VBoxContainer.new()
	margin.add_child(hud_box)

	health_label = Label.new()
	health_label.text = "Health: 100"
	hud_box.add_child(health_label)
	phase_label = Label.new()
	phase_label.text = "Event: Select difficulty"
	hud_box.add_child(phase_label)
	time_label = Label.new()
	time_label.text = "Time: --"
	hud_box.add_child(time_label)
	wind_warning_label = Label.new()
	wind_warning_label.text = ""
	wind_warning_label.add_theme_font_size_override("font_size", 20)
	wind_warning_label.modulate = Color(1.0, 0.72, 0.18)
	hud_box.add_child(wind_warning_label)
	objective_label = Label.new()
	objective_label.text = "Objective: Event not started"
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_box.add_child(objective_label)

	interaction_label = Label.new()
	interaction_label.text = ""
	interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interaction_label.position = Vector2(-240.0, -110.0)
	interaction_label.size = Vector2(480.0, 32.0)
	hud.add_child(interaction_label)

	outcome_label = Label.new()
	outcome_label.add_theme_font_size_override("font_size", 32)
	outcome_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outcome_label.set_anchors_preset(Control.PRESET_CENTER)
	outcome_label.position = Vector2(-260.0, -70.0)
	outcome_label.size = Vector2(520.0, 140.0)
	hud.add_child(outcome_label)

	start_panel = Control.new()
	start_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(start_panel)
	var center := VBoxContainer.new()
	center.position = Vector2(520.0, 250.0)
	center.size = Vector2(240.0, 220.0)
	start_panel.add_child(center)
	var title := Label.new()
	title.text = "VILLAGE TORNADO"
	title.add_theme_font_size_override("font_size", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)
	for preset_name in ["Easy", "Normal", "Hard"]:
		var button := Button.new()
		button.text = preset_name
		button.pressed.connect(func(): start_event(preset_name))
		center.add_child(button)
	var help := Label.new()
	help.text = "WASD move  |  Mouse look  |  Space jump\nE interact  |  Esc release cursor\nShelter inside the buildings."
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(help)

func start_event(preset_name: String) -> void:
	current_preset = preset_name
	start_panel.visible = false
	outcome_label.text = ""
	wind_warning_label.text = ""
	wind_notice_remaining = 0.0
	district_layout = district_generator.generate()
	if not district_layout.get("valid", false):
		start_panel.visible = true
		outcome_label.text = "DISTRICT GENERATION FAILED"
		running = false
		player.play_active = false
		tornado.stop()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	buildings = district_generator.generated_buildings
	props = district_generator.generated_props
	tornado.buildings = buildings
	tornado.props = props
	for building in buildings:
		building.reset_building()
	for prop in props:
		prop.reset_prop()
	for interactable in get_tree().get_nodes_in_group("interactables"):
		if is_instance_valid(interactable) and interactable.has_method("reset_interaction"):
			interactable.reset_interaction()
	if objective_interactables.is_empty():
		setup_objective_markers()
	sync_objective_markers()
	player.reset_run(district_generator.spawn_position)
	player.play_active = true
	running = true
	objective_sequence.reset_sequence()
	objective_sequence.set_run_active(true)
	if objective_sequence.objectives.size() > 0:
		objective_sequence.start()
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	tornado.configure(preset_name)
	_on_phase_changed(tornado.phase_name)

func sync_objective_markers() -> void:
	var positions: Dictionary = district_generator.key_positions
	for marker in objective_interactables:
		if not is_instance_valid(marker):
			continue
		if positions.has(marker.target_id):
			marker.position = positions[marker.target_id]

func setup_objectives() -> void:
	objective_sequence = ObjectiveSequence.new()
	objective_sequence.name = "ObjectiveSequence"
	add_child(objective_sequence)

	var school := ObjectiveResource.new()
	school.objective_id = "reach_school"
	school.objective_type = ObjectiveResource.ObjectiveType.REACH
	school.title = "Reach the school/clinic"
	school.prompt = "Cross the village and reach the marked medical building."
	school.target_id = "school"

	var bunker := ObjectiveResource.new()
	bunker.objective_id = "reach_bunker"
	bunker.objective_type = ObjectiveResource.ObjectiveType.REACH
	bunker.title = "Reach the reinforced bunker"
	bunker.prompt = "Enter the marked bunker before the storm intensifies."
	bunker.target_id = "bunker"

	var radio := ObjectiveResource.new()
	radio.objective_id = "activate_radio"
	radio.objective_type = ObjectiveResource.ObjectiveType.INTERACT
	radio.title = "Activate the emergency radio"
	radio.prompt = "Move close to the radio and press E."
	radio.target_id = "radio"

	var evac := ObjectiveResource.new()
	evac.objective_id = "reach_evacuation"
	evac.objective_type = ObjectiveResource.ObjectiveType.REACH
	evac.title = "Reach the evacuation lane"
	evac.prompt = "Move to the marked evacuation point and shelter there."
	evac.target_id = "evacuation"

	objective_sequence.configure([school, radio, bunker, evac])
	objective_sequence.register_target("school")
	objective_sequence.register_target("bunker")
	objective_sequence.register_target("radio")
	objective_sequence.register_target("evacuation")
	objective_sequence.objective_started.connect(_on_objective_started)
	objective_sequence.objective_completed.connect(_on_objective_completed)
	objective_sequence.objective_sequence_completed.connect(_on_objectives_completed)
	objective_sequence.objective_failed_or_blocked.connect(_on_objective_blocked)

func setup_objective_markers() -> void:
	var positions: Dictionary = district_generator.key_positions
	for target_id in ["school", "radio", "bunker", "evacuation"]:
		if not positions.has(target_id):
			push_warning("Objective markers cannot be placed until a valid district is generated.")
			return
	var school := create_objective_marker("SchoolMarker", "school", "SCHOOL / CLINIC", positions["school"], true)
	var radio := create_objective_marker("RadioMarker", "radio", "EMERGENCY RADIO", positions["radio"], false)
	var bunker := create_objective_marker("BunkerMarker", "bunker", "REINFORCED BUNKER", positions["bunker"], true)
	var evacuation := create_objective_marker("EvacuationMarker", "evacuation", "EVACUATION ASSEMBLY", positions["evacuation"], true)
	objective_interactables = [school, radio, bunker, evacuation]
	for marker in objective_interactables:
		marker.interaction_enabled = false
		marker.interaction_completed.connect(_on_marker_completed)

func create_objective_marker(marker_name: String, target_id: String, label_text: String, marker_position: Vector3, reaches_on_entry: bool) -> Interactable:
	var marker := Interactable.new()
	marker.name = marker_name
	marker.target_id = target_id
	marker.reaches_on_entry = reaches_on_entry
	marker.position = marker_position

	var mesh_instance := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.8
	cylinder.bottom_radius = 0.8
	cylinder.height = 1.6
	mesh_instance.mesh = cylinder
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.15, 0.75, 0.95)
	material.emission_enabled = true
	material.emission = Color(0.05, 0.35, 0.55)
	marker.add_child(mesh_instance)

	var collider := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.2
	collider.shape = sphere
	marker.add_child(collider)

	var label := Label3D.new()
	label.text = label_text
	label.position = Vector3(0.0, 1.8, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.8, 1.0, 1.0)
	marker.add_child(label)

	add_child(marker)
	return marker

func _process(delta: float) -> void:
	if running:
		_on_health_changed(player.health)
		time_label.text = "Time: %.1f / %.0f" % [tornado.elapsed, tornado.duration]
		phase_label.text = "Phase: %s  |  Wind: %.2fx" % [tornado.phase_name, tornado.wind_multiplier]
		update_interaction_prompt()
	if wind_notice_remaining > 0.0:
		wind_notice_remaining = maxf(0.0, wind_notice_remaining - delta)
		if wind_notice_remaining == 0.0:
			wind_warning_label.text = ""
	if Input.is_action_just_pressed("ui_cancel") and outcome_label.text != "":
		show_start_again()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if running and mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			set_cursor_captured(true)
		return
	if not running or not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or not key_event.physical_keycode == KEY_E:
		return
	for marker in objective_interactables:
		if not is_instance_valid(marker) or marker.completed or marker.target_id == "":
			continue
		if marker.target_id == "radio" and marker.bodies_in_range.has(player.get_instance_id()):
			marker.interact()
			return

func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_MOUSE_ENTER) and running:
		set_cursor_captured(true)

func set_cursor_captured(captured: bool) -> void:
	if captured and running:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	elif not captured:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	if not running:
		return
	var exposure: float = 1.0
	for building in buildings:
		if building.provides_shelter(player.global_position):
			exposure = 0.25
			if building.has_method("get_shelter_exposure"):
				exposure = building.get_shelter_exposure(player.global_position)
			break
	player.set_shelter_exposure(exposure)
	var wind: Vector3 = tornado.get_wind_at(player.global_position)
	player.set_wind(wind, delta)

func _on_phase_changed(phase: String) -> void:
	phase_label.text = "Phase: %s  |  Wind: %.2fx" % [phase, tornado.wind_multiplier]

func _on_wind_shift_warning(direction: Vector2) -> void:
	wind_warning_label.text = "WIND SHIFT IN 5s: %s" % compass_direction(direction)
	wind_notice_remaining = 5.0

func _on_wind_shifted(direction: Vector2) -> void:
	wind_warning_label.text = "WIND SHIFTED: %s" % compass_direction(direction)
	wind_notice_remaining = 3.0

func compass_direction(direction: Vector2) -> String:
	var directions := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
	var index := int(round(direction.angle() / (TAU / directions.size()))) % directions.size()
	return directions[index]

func _on_objective_started(objective_id: String, title: String, prompt: String) -> void:
	objective_label.text = "Objective: %s\n%s" % [title, prompt]
	var active := objective_sequence.get_active_objective()
	if active == null:
		return
	for marker in objective_interactables:
		if not is_instance_valid(marker):
			continue
		marker.interaction_enabled = marker.target_id == active.target_id
		if marker.interaction_enabled and marker.reaches_on_entry:
			if marker.bodies_in_range.has(player.get_instance_id()):
				marker.complete()

func _on_objective_completed(objective_id: String) -> void:
	objective_label.text = "Objective complete: %s" % objective_id

func _on_objectives_completed() -> void:
	objective_label.text = "Objectives complete — survive until the tornado dissipates."

func _on_objective_blocked(objective_id: String, reason: String) -> void:
	objective_label.text = "Objective blocked: %s" % reason

func _on_marker_completed(target_id: String) -> void:
	objective_sequence.complete_objective(target_id)

func update_interaction_prompt() -> void:
	var active := objective_sequence.get_active_objective()
	if active == null:
		interaction_label.text = ""
		return
	for marker in objective_interactables:
		if not is_instance_valid(marker) or marker.completed or marker.target_id != active.target_id:
			continue
		if marker.target_id == "radio" and marker.bodies_in_range.has(player.get_instance_id()):
			interaction_label.text = "Press E to activate the emergency radio"
			return
		if marker.target_id != "radio":
			interaction_label.text = "Move to the marked objective"
			return
	interaction_label.text = ""

func _on_health_changed(value: float) -> void:
	health_label.text = "Health: %d" % int(round(value))

func _on_event_won() -> void:
	if not running:
		return
	running = false
	objective_sequence.set_run_active(false)
	player.play_active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	outcome_label.text = "SURVIVED\nPress Esc for difficulty menu"

func _on_defeated() -> void:
	if not running:
		return
	running = false
	objective_sequence.set_run_active(false)
	tornado.stop()
	player.play_active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	outcome_label.text = "DEFEAT\nPress Esc for difficulty menu"

func show_start_again() -> void:
	start_panel.visible = true
	outcome_label.text = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
