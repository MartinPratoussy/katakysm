extends "res://scripts/destructible_building.gd"

var archetype := "Apartment"
var storeys := 3
var entrance_position := Vector3.ZERO
var stairs_connected := false

func configure_archetype(size: Vector3, archetype_name: String, seed_value: int = 0) -> void:
	archetype = archetype_name
	var requested_storeys := roundi(size.y / 3.0)
	if requested_storeys >= 2 and requested_storeys <= 10:
		storeys = requested_storeys
	else:
		storeys = 2 + absi(seed_value) % 9
	entrance_position = Vector3(0.0, 1.1, size.z * 0.5)
	stairs_connected = false
	configure(size, false)

func build_staged_house() -> void:
	for child in get_children():
		child.queue_free()
	wall_colliders.clear()
	chunks.clear()
	var floor_height := 3.0
	var total_height := floor_height * storeys
	house_size = Vector3(house_size.x, total_height, house_size.z)

	var door_width := minf(1.8, house_size.x * 0.28)
	var front_z := house_size.z * 0.5
	var wall_thickness := 0.18

	var stair_x := -house_size.x * 0.25
	var stair_opening_width := 1.9
	var stair_opening_depth := 4.2
	for floor_index in range(storeys + 1):
		var y := floor_index * floor_height
		if floor_index == 0:
			add_floor_piece("Floor%d" % floor_index, Vector3(house_size.x, 0.16, house_size.z), Vector3(0.0, y, 0.0))
		else:
			var front_depth := house_size.z * 0.5 - stair_opening_depth * 0.5
			var left_width := stair_x - stair_opening_width * 0.5 + house_size.x * 0.5
			var right_width := house_size.x * 0.5 - stair_x - stair_opening_width * 0.5
			add_floor_piece("Floor%dFront" % floor_index, Vector3(house_size.x, 0.16, front_depth), Vector3(0.0, y, -house_size.z * 0.5 + front_depth * 0.5))
			add_floor_piece("Floor%dBack" % floor_index, Vector3(house_size.x, 0.16, front_depth), Vector3(0.0, y, house_size.z * 0.5 - front_depth * 0.5))
			add_floor_piece("Floor%dLeft" % floor_index, Vector3(left_width, 0.16, stair_opening_depth), Vector3(-house_size.x * 0.5 + left_width * 0.5, y, 0.0))
			add_floor_piece("Floor%dRight" % floor_index, Vector3(right_width, 0.16, stair_opening_depth), Vector3(house_size.x * 0.5 - right_width * 0.5, y, 0.0))

	var wall_specs := [
		[Vector3(0.0, total_height * 0.5, -house_size.z * 0.5), Vector3(house_size.x, total_height, wall_thickness)],
		[Vector3(-house_size.x * 0.5, total_height * 0.5, 0.0), Vector3(wall_thickness, total_height, house_size.z)],
		[Vector3(house_size.x * 0.5, total_height * 0.5, 0.0), Vector3(wall_thickness, total_height, house_size.z)],
	]
	for i in range(storeys):
		var wall_y := i * floor_height + 1.5
		var side_wall_width := (house_size.x - door_width) * 0.5
		wall_specs.append([Vector3(-house_size.x * 0.5 + side_wall_width * 0.5, wall_y, front_z), Vector3(side_wall_width, 2.6, wall_thickness)])
		wall_specs.append([Vector3(house_size.x * 0.5 - side_wall_width * 0.5, wall_y, front_z), Vector3(side_wall_width, 2.6, wall_thickness)])
	for i in range(wall_specs.size()):
		var spec: Array = wall_specs[i]
		var wall := MeshInstance3D.new()
		wall.name = "Wall%d" % i
		var wall_mesh := BoxMesh.new()
		wall_mesh.size = spec[1]
		wall.mesh = wall_mesh
		var wall_mat := StandardMaterial3D.new()
		var facade_color := Color(0.62, 0.52, 0.39)
		match archetype:
			"Shopfront":
				facade_color = Color(0.74, 0.39, 0.22)
			"Apartment":
				facade_color = Color(0.43, 0.56, 0.64)
			"Mixed Use":
				facade_color = Color(0.35, 0.59, 0.60)
			"Traditional":
				facade_color = Color(0.72, 0.50, 0.34)
			"Modern":
				facade_color = Color(0.34, 0.43, 0.50)
			"Residential":
				facade_color = Color(0.62, 0.56, 0.43)
			"Commercial":
				facade_color = Color(0.68, 0.29, 0.22)
			"Office":
				facade_color = Color(0.38, 0.52, 0.61)
			"School / Clinic":
				facade_color = Color(0.66, 0.62, 0.45)
			"Civic":
				facade_color = Color(0.58, 0.50, 0.42)
		wall_mat.albedo_color = facade_color.lightened(0.08) if i % 2 == 0 else facade_color.darkened(0.08)
		wall.material_override = wall_mat
		wall.position = spec[0]
		add_child(wall)
		var wall_collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = spec[1]
		wall_collider.shape = shape
		wall_collider.position = spec[0]
		add_child(wall_collider)
		wall_colliders.append(wall_collider)

	add_facade_details(door_width, front_z)
	var stair_flights := 0
	for floor_index in range(storeys):
		for step in range(4):
			var tread := MeshInstance3D.new()
			tread.name = "Stair%dTread%d" % [floor_index, step]
			var tread_mesh := BoxMesh.new()
			tread_mesh.size = Vector3(stair_opening_width * 0.82, 0.12, 0.34)
			tread.mesh = tread_mesh
			var tread_mat := StandardMaterial3D.new()
			tread_mat.albedo_color = Color(0.26, 0.24, 0.22)
			tread.material_override = tread_mat
			tread.position = Vector3(stair_x, floor_index * floor_height + (step + 0.5) * floor_height / 12.0, -stair_opening_depth * 0.5 + 0.3 + step * 0.3)
			add_child(tread)
		var ramp := StaticBody3D.new()
		ramp.name = "StairRamp%d" % floor_index
		ramp.position = Vector3(stair_x, floor_index * floor_height + floor_height * 0.5, 0.0)
		ramp.rotation.x = -atan2(floor_height, 3.6)
		var ramp_collider := CollisionShape3D.new()
		var ramp_shape := BoxShape3D.new()
		ramp_shape.size = Vector3(stair_opening_width * 0.82, 0.12, sqrt(floor_height * floor_height + 3.6 * 3.6))
		ramp_collider.shape = ramp_shape
		ramp.add_child(ramp_collider)
		add_child(ramp)
		stair_flights += 1
	stairs_connected = stair_flights == storeys

	var roof := MeshInstance3D.new()
	roof.name = "Roof"
	var roof_size := Vector3(house_size.x + 0.5, 0.28, house_size.z + 0.5)
	if archetype in ["Traditional", "Residential", "Older Home"]:
		var roof_mesh := PrismMesh.new()
		roof_mesh.size = Vector3(house_size.x + 1.2, 2.2, house_size.z + 0.8)
		roof.mesh = roof_mesh
		roof.position = Vector3(0.0, total_height + 1.0, 0.0)
		roof.rotation.z = 0.0
	else:
		var roof_mesh := BoxMesh.new()
		roof_mesh.size = roof_size
		roof.mesh = roof_mesh
		roof.position = Vector3(0.0, total_height + 0.14, 0.0)
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.42, 0.18, 0.14) if archetype in ["Traditional", "Residential", "Older Home"] else Color(0.18, 0.22, 0.24)
	roof.material_override = roof_mat
	add_child(roof)
	var roof_collider := CollisionShape3D.new()
	var roof_shape := BoxShape3D.new()
	roof_shape.size = roof_size
	roof_collider.shape = roof_shape
	roof_collider.position = roof.position
	add_child(roof_collider)
	wall_colliders.append(roof_collider)

func add_facade_details(door_width: float, front_z: float) -> void:
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.95, 0.72, 0.36)
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.18, 0.64, 0.82)
	glass_material.emission_enabled = true
	glass_material.emission = Color(0.04, 0.12, 0.18)
	for floor_index in range(storeys):
		var window_y := floor_index * 3.0 + 1.75
		for side_value in [-1.0, 1.0]:
			var side: float = side_value
			var front_x: float = side * maxf(door_width * 0.5 + 0.9, house_size.x * 0.31)
			add_facade_window(
				"FrontWindow%d_%d" % [floor_index, int(side)],
				Vector3(front_x, window_y, front_z + 0.12),
				Vector3(1.2, 1.35, 0.08),
				frame_material,
				glass_material
			)
			add_facade_window(
				"SideWindow%d_%d" % [floor_index, int(side)],
				Vector3(side * (house_size.x * 0.5 + 0.12), window_y, 0.0),
				Vector3(0.08, 1.35, 1.2),
				frame_material,
				glass_material
			)

	var storefront_name := Label3D.new()
	storefront_name.name = "FacadeSign"
	storefront_name.text = archetype.to_upper()
	storefront_name.position = Vector3(0.0, 3.05, front_z + 0.2)
	storefront_name.font_size = 24
	storefront_name.modulate = Color(1.0, 0.83, 0.45)
	add_child(storefront_name)

	if archetype in ["Shopfront", "Mixed Use"]:
		var awning := MeshInstance3D.new()
		awning.name = "ShopAwning"
		var awning_mesh := BoxMesh.new()
		awning_mesh.size = Vector3(house_size.x * 0.48, 0.18, 0.9)
		awning.mesh = awning_mesh
		var awning_material := StandardMaterial3D.new()
		awning_material.albedo_color = Color(0.82, 0.24, 0.18) if archetype == "Shopfront" else Color(0.22, 0.62, 0.72)
		awning.material_override = awning_material
		awning.position = Vector3(0.0, 2.45, front_z + 0.5)
		add_child(awning)
	if archetype in ["Traditional", "Residential", "Apartment", "Office", "Mixed Use"]:
		for floor_index in range(1, storeys):
			if floor_index % 2 == 0:
				continue
			var balcony := MeshInstance3D.new()
			balcony.name = "Balcony%d" % floor_index
			var balcony_mesh := BoxMesh.new()
			balcony_mesh.size = Vector3(minf(house_size.x * 0.38, 4.0), 0.14, 1.1)
			balcony.mesh = balcony_mesh
			var balcony_mat := StandardMaterial3D.new()
			balcony_mat.albedo_color = Color(0.30, 0.34, 0.36)
			balcony.material_override = balcony_mat
			balcony.position = Vector3(house_size.x * 0.22, floor_index * 3.0 + 0.15, front_z + 0.7)
			add_child(balcony)

func add_facade_window(
	window_name: String,
	window_position: Vector3,
	window_size: Vector3,
	frame_material: StandardMaterial3D,
	glass_material: StandardMaterial3D
) -> void:
	var frame := MeshInstance3D.new()
	frame.name = "%sFrame" % window_name
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = window_size
	frame.mesh = frame_mesh
	frame.material_override = frame_material
	frame.position = window_position
	add_child(frame)

	var glass := MeshInstance3D.new()
	glass.name = "%sGlass" % window_name
	var glass_mesh := BoxMesh.new()
	glass_mesh.size = Vector3(window_size.x * 0.72, window_size.y * 0.72, window_size.z * 1.15)
	glass.mesh = glass_mesh
	glass.material_override = glass_material
	glass.position = window_position + Vector3(0.0, 0.0, window_size.z * 0.65)
	add_child(glass)

func add_floor_piece(piece_name: String, size: Vector3, piece_position: Vector3) -> void:
	var slab := MeshInstance3D.new()
	slab.name = piece_name
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = size
	slab.mesh = slab_mesh
	var slab_mat := StandardMaterial3D.new()
	slab_mat.albedo_color = Color(0.34, 0.32, 0.29)
	slab.material_override = slab_mat
	slab.position = piece_position
	add_child(slab)
	var slab_collider := CollisionShape3D.new()
	var slab_shape := BoxShape3D.new()
	slab_shape.size = size
	slab_collider.shape = slab_shape
	slab_collider.position = piece_position
	add_child(slab_collider)
	wall_colliders.append(slab_collider)

func get_shelter_exposure(world_position: Vector3) -> float:
	if has_collapsed:
		return 1.0
	var local := world_position - global_position
	if abs(local.x) > house_size.x * 0.48 or abs(local.z) > house_size.z * 0.48:
		return 1.0
	if local.y < 0.0 or local.y > house_size.y:
		return 1.0
	var height_fraction := clampf(local.y / maxf(house_size.y, 1.0), 0.0, 1.0)
	var damage_factor := clampf(structural_damage / 100.0, 0.0, 0.8)
	return 0.28 + height_fraction * 0.18 + damage_factor * 0.35
