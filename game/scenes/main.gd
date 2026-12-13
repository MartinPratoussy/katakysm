extends Node3D

const PlayerController := preload("res://scripts/player_controller.gd")
const TornadoController := preload("res://scripts/tornado_controller.gd")
const DestructibleBuilding := preload("res://scripts/destructible_building.gd")
const WindProp := preload("res://scripts/wind_prop.gd")
const ObjectiveResource := preload("res://scripts/objective_resource.gd")
const ObjectiveSequence := preload("res://scripts/objective_sequence.gd")
const Interactable := preload("res://scripts/interactable.gd")

var player: CharacterBody3D
var tornado: Node3D
var buildings: Array = []
var props: Array = []
var hud: Control
var health_label: Label
var phase_label: Label
var time_label: Label
var outcome_label: Label
var start_panel: Control
var objective_label: Label
var interaction_label: Label
var current_preset := "Normal"
var running := false
var objective_sequence: ObjectiveSequence
var objective_interactables: Array[Interactable] = []

func _ready() -> void:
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
	var ground := StaticBody3D.new()
	ground.name = "VillageGround"
	var ground_mesh_instance := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(260.0, 260.0)
	ground_mesh_instance.mesh = ground_mesh
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.24, 0.34, 0.24)
	ground_mesh_instance.material_override = ground_mat
	ground.add_child(ground_mesh_instance)
	var ground_shape := CollisionShape3D.new()
	var ground_collision_box := BoxShape3D.new()
	ground_collision_box.size = Vector3(260.0, 0.2, 260.0)
	ground_shape.shape = ground_collision_box
	ground_shape.position.y = -0.1
	ground.add_child(ground_shape)
	add_child(ground)

	var road := MeshInstance3D.new()
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(260.0, 0.03, 12.0)
	road.mesh = road_mesh
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.18, 0.18, 0.17)
	road.material_override = road_mat
	road.position.y = 0.02
	add_child(road)

	var vertical_road := MeshInstance3D.new()
	var vertical_road_mesh := BoxMesh.new()
	vertical_road_mesh.size = Vector3(12.0, 0.03, 260.0)
	vertical_road.mesh = vertical_road_mesh
	vertical_road.material_override = road_mat
	vertical_road.position.y = 0.021
	add_child(vertical_road)

	create_village_square()
	create_district_roads(road_mat)

	var building_positions := [
		[Vector3(-72.0, 0.0, -58.0), Vector3(20.0, 7.0, 14.0), false, "SchoolClinic"],
		[Vector3(76.0, 0.0, -58.0), Vector3(13.0, 9.0, 13.0), false, "RadioRadarStation"],
		[Vector3(72.0, 0.0, 68.0), Vector3(16.0, 5.5, 12.0), false, "ReinforcedBunker"],
		[Vector3(-78.0, 0.0, 64.0), Vector3(16.0, 6.0, 12.0), false, "FireStation"],
		[Vector3(-112.0, 0.0, 0.0), Vector3(14.0, 6.0, 10.0), false, "IndustrialShed"],
		[Vector3(112.0, 0.0, 2.0), Vector3(14.0, 5.5, 10.0), true, "GasStation"],
		[Vector3(-76.0, 0.0, 112.0), Vector3(12.0, 5.0, 10.0), false, "ResidentialNorthWest"],
		[Vector3(-38.0, 0.0, 112.0), Vector3(12.0, 5.0, 10.0), false, "ResidentialNorth"],
		[Vector3(38.0, 0.0, 112.0), Vector3(12.0, 5.0, 10.0), false, "ResidentialNorthEast"],
		[Vector3(76.0, 0.0, 112.0), Vector3(12.0, 5.0, 10.0), false, "ResidentialEast"],
		[Vector3(-112.0, 0.0, -48.0), Vector3(12.0, 5.0, 10.0), false, "ResidentialWest1"],
		[Vector3(-112.0, 0.0, -82.0), Vector3(12.0, 5.0, 10.0), false, "ResidentialWest2"],
		[Vector3(112.0, 0.0, -48.0), Vector3(12.0, 5.0, 10.0), false, "ResidentialEast1"],
		[Vector3(112.0, 0.0, -82.0), Vector3(12.0, 5.0, 10.0), false, "ResidentialEast2"],
		[Vector3(-38.0, 0.0, -112.0), Vector3(14.0, 7.0, 12.0), false, "PublicHall"],
		[Vector3(38.0, 0.0, -112.0), Vector3(12.0, 5.0, 10.0), false, "WaterTowerBase"],
	]
	for data in building_positions:
		var building := DestructibleBuilding.new()
		building.name = data[3]
		building.position = data[0]
		building.configure(data[1], data[2])
		buildings.append(building)
		add_child(building)

	create_water_tower(Vector3(38.0, 0.0, -112.0))

	for i in range(14):
		var prop := WindProp.new()
		prop.name = "LooseProp%d" % i
		prop.mass = 0.8 + (i % 3) * 0.4
		prop.linear_damp = 0.05
		prop.angular_damp = 0.08
		prop.position = Vector3(randf_range(-118.0, 118.0), 0.55, randf_range(-118.0, 118.0))
		var prop_mesh_instance := MeshInstance3D.new()
		var prop_box := BoxMesh.new()
		prop_box.size = Vector3(0.8, 0.5, 0.8)
		prop_mesh_instance.mesh = prop_box
		var prop_mat := StandardMaterial3D.new()
		prop_mat.albedo_color = Color(0.55, 0.28, 0.12) if i % 2 == 0 else Color(0.22, 0.48, 0.65)
		prop_mesh_instance.material_override = prop_mat
		prop.add_child(prop_mesh_instance)
		var prop_collider := CollisionShape3D.new()
		var prop_shape := BoxShape3D.new()
		prop_shape.size = prop_box.size
		prop_collider.shape = prop_shape
		prop.add_child(prop_collider)
		props.append(prop)
		add_child(prop)

func create_village_square() -> void:
	var square := MeshInstance3D.new()
	square.name = "VillageSquare"
	var square_mesh := BoxMesh.new()
	square_mesh.size = Vector3(40.0, 0.04, 40.0)
	square.mesh = square_mesh
	var square_material := StandardMaterial3D.new()
	square_material.albedo_color = Color(0.31, 0.32, 0.30)
	square.material_override = square_material
	square.position.y = 0.025
	add_child(square)

func create_district_roads(road_material: StandardMaterial3D) -> void:
	for position in [Vector3(-58.0, 0.022, 0.0), Vector3(58.0, 0.022, 0.0)]:
		var lane := MeshInstance3D.new()
		var lane_mesh := BoxMesh.new()
		lane_mesh.size = Vector3(8.0, 0.03, 220.0)
		lane.mesh = lane_mesh
		lane.material_override = road_material
		lane.position = position
		add_child(lane)

	for position in [Vector3(0.0, 0.022, -58.0), Vector3(0.0, 0.022, 58.0)]:
		var lane := MeshInstance3D.new()
		var lane_mesh := BoxMesh.new()
		lane_mesh.size = Vector3(220.0, 0.03, 8.0)
		lane.mesh = lane_mesh
		lane.material_override = road_material
		lane.position = position
		add_child(lane)

func create_water_tower(base_position: Vector3) -> void:
	var tower := MeshInstance3D.new()
	tower.name = "WaterTower"
	var tower_mesh := CylinderMesh.new()
	tower_mesh.top_radius = 2.8
	tower_mesh.bottom_radius = 2.8
	tower_mesh.height = 11.0
	tower.mesh = tower_mesh
	var tower_material := StandardMaterial3D.new()
	tower_material.albedo_color = Color(0.25, 0.31, 0.34)
	tower.material_override = tower_material
	tower.position = base_position + Vector3(0.0, 5.5, 0.0)
	add_child(tower)

func setup_player() -> void:
	player = PlayerController.new()
	player.name = "Player"
	player.position = Vector3(0.0, 1.0, 100.0)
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
	for building in buildings:
		building.reset_building()
	for prop in props:
		prop.reset_prop()
	for interactable in get_tree().get_nodes_in_group("interactables"):
		if is_instance_valid(interactable) and interactable.has_method("reset_interaction"):
			interactable.reset_interaction()
	player.reset_run(Vector3(0.0, 1.0, 100.0))
	running = true
	objective_sequence.reset_sequence()
	objective_sequence.set_run_active(true)
	if objective_sequence.objectives.size() > 0:
		objective_sequence.start()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	tornado.configure(preset_name)
	_on_phase_changed("FORMING")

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
	var school := create_objective_marker("SchoolMarker", "school", "SCHOOL / CLINIC", Vector3(-72.0, 1.0, -58.0), true)
	var radio := create_objective_marker("RadioMarker", "radio", "EMERGENCY RADIO", Vector3(76.0, 1.0, -58.0), false)
	var bunker := create_objective_marker("BunkerMarker", "bunker", "REINFORCED BUNKER", Vector3(72.0, 1.0, 68.0), true)
	var evacuation := create_objective_marker("EvacuationMarker", "evacuation", "EVACUATION ASSEMBLY", Vector3(0.0, 1.0, -112.0), true)
	objective_interactables = [school, radio, bunker, evacuation]
	for marker in objective_interactables:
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
	if Input.is_action_just_pressed("ui_cancel") and outcome_label.text != "":
		show_start_again()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if running and mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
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
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and running:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if not running:
		return
	var exposure: float = 1.0
	for building in buildings:
		if building.provides_shelter(player.global_position):
			exposure = 0.25
			break
	player.set_shelter_exposure(exposure)
	var wind: Vector3 = tornado.get_wind_at(player.global_position)
	player.set_wind(wind, delta)

func _on_phase_changed(phase: String) -> void:
	phase_label.text = "Phase: %s  |  Wind: %.2fx" % [phase, tornado.wind_multiplier]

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
