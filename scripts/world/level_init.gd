extends Node3D


func _ready() -> void:
	_load_house_model()
	await get_tree().process_frame
	await get_tree().process_frame

	var game_mgr: Node = get_node_or_null("/root/GameManager")
	if game_mgr and game_mgr.has_method("start_game"):
		game_mgr.start_game()
	else:
		push_warning("[Level] GameManager autoload not found!")


func _load_house_model() -> void:
	var house_spawn: Node3D = find_child("HouseSpawn", true, false) as Node3D
	if not house_spawn:
		return

	var house_paths: Array[String] = [
		"res://assets/Abandoned_House/Models/Abandoned_House.glb",
		"res://assets/Abandoned_House/Models/Abandoned_House.dae",
		"res://assets/Abandoned_House/Models/Abandoned_House.fbx",
	]

	for path: String in house_paths:
		if not ResourceLoader.exists(path):
			continue
		var house_scene: PackedScene = load(path) as PackedScene
		if house_scene:
			var house: Node = house_scene.instantiate()
			house_spawn.add_child(house)
			print("[Level] Loaded house model: ", path)
			_auto_generate_collisions(house)
			return

	push_warning("[Level] Could not load house model — using fallback floor")
	_create_fallback_floor(house_spawn)


func _auto_generate_collisions(root: Node) -> void:
	for child: Node in root.get_children():
		if child is MeshInstance3D:
			var static_body := StaticBody3D.new()
			child.add_child(static_body)
			var col_shape := CollisionShape3D.new()
			var trimesh := ConcavePolygonShape3D.new()
			trimesh.set_faces(child.mesh.get_faces())
			col_shape.shape = trimesh
			static_body.add_child(col_shape)
			child.set_owner(root)
		_auto_generate_collisions(child)


func _create_fallback_floor(parent: Node3D) -> void:
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	floor.mesh.size = Vector2(30, 30)
	floor.name = "Floor"
	parent.add_child(floor)

	var static_body := StaticBody3D.new()
	floor.add_child(static_body)
	var col_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 0.1, 30)
	col_shape.shape = box
	col_shape.position = Vector3(0, -0.05, 0)
	static_body.add_child(col_shape)
