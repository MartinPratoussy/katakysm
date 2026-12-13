extends StaticBody3D

const WindProp := preload("res://scripts/wind_prop.gd")
const COLLAPSE_WIND_THRESHOLD := 24.0

var house_size := Vector3(5.0, 3.5, 5.0)
var has_collapsed := false
var designated_collapse := false
var chunks: Array = []
var wall_colliders: Array = []

func configure(size: Vector3, can_collapse: bool = false) -> void:
	house_size = size
	designated_collapse = can_collapse
	build_staged_house()

func reset_building() -> void:
	for chunk in chunks:
		if is_instance_valid(chunk):
			chunk.queue_free()
	chunks.clear()
	for child in get_children():
		child.free()
	wall_colliders.clear()
	has_collapsed = false
	build_staged_house()

func build_staged_house() -> void:
	for child in get_children():
		child.queue_free()

	var door_width := minf(1.4, house_size.x * 0.5)
	var door_height := minf(2.2, house_size.y * 0.75)
	var side_width := (house_size.x - door_width) * 0.5
	var front_z := house_size.z * 0.5
	var wall_specs := [
		[Vector3(0.0, house_size.y * 0.5, -house_size.z * 0.5), Vector3(house_size.x, house_size.y, 0.18)],
		[Vector3(-house_size.x * 0.5, house_size.y * 0.5, 0.0), Vector3(0.18, house_size.y, house_size.z)],
		[Vector3(house_size.x * 0.5, house_size.y * 0.5, 0.0), Vector3(0.18, house_size.y, house_size.z)],
		[Vector3(-(door_width + side_width) * 0.5, house_size.y * 0.5, front_z), Vector3(side_width, house_size.y, 0.18)],
		[Vector3((door_width + side_width) * 0.5, house_size.y * 0.5, front_z), Vector3(side_width, house_size.y, 0.18)],
		[Vector3(0.0, door_height + (house_size.y - door_height) * 0.5, front_z), Vector3(door_width, house_size.y - door_height, 0.18)],
	]
	for i in range(wall_specs.size()):
		var spec: Array = wall_specs[i]
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.name = "WallChunk%d" % i
		var box := BoxMesh.new()
		box.size = spec[1]
		mesh_instance.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.42, 0.40, 0.36)
		mesh_instance.material_override = mat
		mesh_instance.position = spec[0]
		add_child(mesh_instance)

		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = spec[1]
		collider.shape = shape
		collider.position = spec[0]
		add_child(collider)
		wall_colliders.append(collider)

	var roof := MeshInstance3D.new()
	roof.name = "RoofChunk"
	var roof_box := BoxMesh.new()
	roof_box.size = Vector3(house_size.x + 0.4, 0.25, house_size.z + 0.4)
	roof.mesh = roof_box
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.25, 0.22, 0.19)
	roof.material_override = roof_mat
	roof.position = Vector3(0.0, house_size.y, 0.0)
	add_child(roof)

	var roof_collider := CollisionShape3D.new()
	var roof_shape := BoxShape3D.new()
	roof_shape.size = roof_box.size
	roof_collider.shape = roof_shape
	roof_collider.position = roof.position
	add_child(roof_collider)

func evaluate_collapse(phase_name: String, difficulty: String, wind_strength: float) -> void:
	if has_collapsed:
		return
	if not designated_collapse:
		return
	if difficulty == "Hard" and phase_name == "PEAK" and wind_strength >= COLLAPSE_WIND_THRESHOLD:
		collapse()

func collapse() -> void:
	if has_collapsed:
		return
	has_collapsed = true
	var building_origin := position
	if is_inside_tree():
		building_origin = global_position
	for child in get_children():
		if child is CollisionShape3D:
			child.disabled = true
		if child is MeshInstance3D:
			var chunk_size := Vector3.ONE
			if child.mesh is BoxMesh:
				chunk_size = child.mesh.size
			spawn_chunk(child.position + building_origin, chunk_size)
			child.queue_free()

func spawn_chunk(world_position: Vector3, size: Vector3) -> void:
	if chunks.size() >= 6:
		return
	var chunk := WindProp.new()
	chunk.name = "DetachedChunk"
	chunk.mass = 2.0
	chunk.linear_damp = 0.15

	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.34, 0.30)
	mesh_instance.material_override = mat
	chunk.add_child(mesh_instance)

	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	chunk.add_child(collider)
	chunks.append(chunk)
	var parent := get_parent()
	if parent == null:
		return
	parent.add_child(chunk)
	if chunk.is_inside_tree():
		chunk.global_position = world_position
	else:
		chunk.position = world_position
	chunk.apply_central_impulse(Vector3(randf_range(-8.0, 8.0), randf_range(3.0, 7.0), randf_range(-8.0, 8.0)))

func provides_shelter(position: Vector3) -> bool:
	if has_collapsed:
		return false
	var local := position - global_position
	return abs(local.x) < house_size.x * 0.48 and abs(local.z) < house_size.z * 0.48 and local.y < house_size.y
