extends CharacterBody3D
class_name PlayerController

const MOVE_SPEED: float = 4.2
const ACCELERATION: float = 18.0

@onready var interaction_ray: RayCast3D = $InteractionRay
@onready var camera_rig: Node3D = $CameraRig
@onready var shop_camera: Camera3D = $CameraRig/Camera3D
@onready var hand_anchor: Node3D = $HandAnchor

var game_manager: GameManager
var _cam_target: Vector3 = Vector3.ZERO


func _ready() -> void:
	_ensure_input_actions()
	game_manager = get_tree().get_first_node_in_group("game_manager") as GameManager
	camera_rig.top_level = true
	_cam_target = global_position + Vector3(0.0, 0.75, 0.0)
	camera_rig.global_position = global_position + Vector3(0.0, 7.2, 8.5)
	camera_rig.look_at(_cam_target, Vector3.UP)
	shop_camera.make_current()
	refresh_hand_visual()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("interact"):
		_try_interact()


func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input_vector.x, 0.0, input_vector.y)
	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	velocity.x = move_toward(velocity.x, direction.x * MOVE_SPEED, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, direction.z * MOVE_SPEED, ACCELERATION * delta)
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0

	if direction.length_squared() > 0.01:
		var target_yaw := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-10.0 * delta))
	move_and_slide()
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	var desired_target := global_position + Vector3(0.0, 0.75, 0.0)
	var desired_position := global_position + Vector3(0.0, 7.2, 8.5)
	var t := 1.0 - exp(-6.0 * delta)
	_cam_target = _cam_target.lerp(desired_target, t)
	camera_rig.global_position = camera_rig.global_position.lerp(desired_position, t)
	var look_dir := _cam_target - camera_rig.global_position
	if look_dir.length_squared() > 0.001:
		camera_rig.look_at(_cam_target, Vector3.UP)


func can_receive_ingredient() -> bool:
	return get_ingredient_pickup_block_reason().is_empty()


func get_ingredient_pickup_block_reason() -> String:
	if game_manager == null:
		return "No se pudo acceder al inventario."
	return game_manager.get_ingredient_pickup_block_reason()


func receive_ingredient(ingredient: IngredientData) -> bool:
	if game_manager == null or not game_manager.add_ingredient(ingredient):
		return false
	refresh_hand_visual()
	return true


func get_carried_ingredient_count() -> int:
	if game_manager == null:
		return 0
	return game_manager.carried_ingredients.size()


func transfer_ingredients(max_count: int) -> Array[IngredientData]:
	if game_manager == null:
		return []
	var transferred := game_manager.take_ingredients(max_count)
	refresh_hand_visual()
	return transferred


func has_finished_product() -> bool:
	return game_manager != null and not game_manager.finished_product.is_empty()


func receive_product(product: Dictionary) -> bool:
	if game_manager == null or not game_manager.set_finished_product(product):
		return false
	refresh_hand_visual()
	return true


func take_finished_product() -> Dictionary:
	if game_manager == null:
		return {}
	var product := game_manager.take_finished_product()
	refresh_hand_visual()
	return product


func clear_finished_product() -> void:
	if game_manager == null:
		return
	game_manager.take_finished_product()
	refresh_hand_visual()


func clear_inventory() -> bool:
	if game_manager == null:
		return false
	var changed := game_manager.clear_carried_inventory()
	refresh_hand_visual()
	return changed


func refresh_hand_visual() -> void:
	for child in hand_anchor.get_children():
		child.queue_free()
	if game_manager == null:
		return

	var held_text: String
	if not game_manager.finished_product.is_empty():
		var product: Dictionary = game_manager.finished_product
		var product_color: Color = product.get("color", Color.WHITE)
		var visual_kind: String = str(product.get("visual_kind", product.get("kind", "potion")))
		if visual_kind == "bouquet":
			_add_hand_bouquet(product_color)
		else:
			_add_hand_potion(product_color)
		var product_ingredients: PackedStringArray = product.get(
			"ingredients", PackedStringArray()
		)
		held_text = str(product.get("display_name", "Producto listo"))
		if not product_ingredients.is_empty():
			held_text += "\n" + " + ".join(product_ingredients)
	else:
		var ingredient_names: PackedStringArray = []
		for index in range(game_manager.carried_ingredients.size()):
			var ingredient: IngredientData = game_manager.carried_ingredients[index]
			_add_hand_sphere(
				Vector3(float(index) * 0.2 - 0.2, 0.0, 0.0), 0.12, ingredient.color
			)
			ingredient_names.append(ingredient.display_name)
		held_text = "Mano vacía" if ingredient_names.is_empty() else " + ".join(ingredient_names)
	_add_hand_label(held_text)


func _add_hand_mesh(mesh: Mesh, tint: Color, local_position: Vector3, local_scale: Vector3 = Vector3.ONE, transparent: bool = false, roughness: float = 0.62) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	mesh_instance.position = local_position
	mesh_instance.scale = local_scale
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = roughness
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_instance.material_override = material
	hand_anchor.add_child(mesh_instance)


func _add_hand_bouquet(tint: Color) -> void:
	# Small bouquet (with ribbon) for held finished product
	for i in range(3):
		var stem := CylinderMesh.new()
		stem.top_radius = 0.008
		stem.bottom_radius = 0.012
		stem.height = 0.22
		_add_hand_mesh(stem, Color(0.28, 0.52, 0.3), Vector3((i - 1) * 0.03, -0.06, 0), Vector3.ONE, false, 0.9)
	var offsets = [Vector3(-0.05, 0.06, 0.0), Vector3(0.0, 0.1, -0.01), Vector3(0.05, 0.06, 0.01)]
	for i in range(offsets.size()):
		var petal := SphereMesh.new()
		petal.radius = 0.045
		petal.height = 0.09
		_add_hand_mesh(petal, tint.lerp(Color(1.0, 0.88, 0.84), i * 0.08), offsets[i], Vector3(1.0, 0.75, 1.0))
	var wrap := CylinderMesh.new()
	wrap.top_radius = 0.07
	wrap.bottom_radius = 0.035
	wrap.height = 0.12
	_add_hand_mesh(wrap, Color(0.92, 0.84, 0.68, 0.95), Vector3(0, -0.1, 0), Vector3.ONE, true, 0.75)
	var knot := SphereMesh.new()
	knot.radius = 0.02
	knot.height = 0.04
	_add_hand_mesh(knot, Color(0.96, 0.78, 0.22), Vector3(0, -0.06, 0.045))
	for side in [-1.0, 1.0]:
		var tail := BoxMesh.new()
		tail.size = Vector3(0.03, 0.07, 0.01)
		_add_hand_mesh(tail, Color(0.96, 0.78, 0.22), Vector3(side * 0.02, -0.1, 0.045))


func _add_hand_potion(tint: Color) -> void:
	# Small perfume/potion bottle (no flowers) for held finished product
	var body := CylinderMesh.new()
	body.top_radius = 0.08
	body.bottom_radius = 0.11
	body.height = 0.18
	_add_hand_mesh(body, Color(0.86, 0.93, 0.98, 0.45), Vector3(0, -0.01, 0), Vector3.ONE, true, 0.12)
	var liquid := CylinderMesh.new()
	liquid.top_radius = 0.065
	liquid.bottom_radius = 0.095
	liquid.height = 0.11
	var c := tint
	c.a = 0.88
	_add_hand_mesh(liquid, c, Vector3(0, -0.03, 0), Vector3.ONE, true, 0.2)
	var neck := CylinderMesh.new()
	neck.top_radius = 0.035
	neck.bottom_radius = 0.045
	neck.height = 0.07
	_add_hand_mesh(neck, Color(0.9, 0.95, 0.99, 0.75), Vector3(0, 0.11, 0), Vector3.ONE, true, 0.1)
	var cork := CylinderMesh.new()
	cork.top_radius = 0.038
	cork.bottom_radius = 0.04
	cork.height = 0.04
	_add_hand_mesh(cork, Color(0.62, 0.43, 0.28), Vector3(0, 0.16, 0), Vector3.ONE, false, 0.85)


func _add_hand_sphere(local_position: Vector3, radius: float, tint: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	mesh_instance.mesh = sphere
	mesh_instance.position = local_position
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.62
	mesh_instance.material_override = material
	hand_anchor.add_child(mesh_instance)


func _add_hand_label(label_text: String) -> void:
	var hand_label := Label3D.new()
	hand_label.text = label_text
	hand_label.position = Vector3(0.0, 0.38, 0.0)
	hand_label.scale = Vector3.ONE
	hand_label.pixel_size = 0.0035
	hand_label.font_size = 30
	hand_label.outline_size = 3
	hand_label.outline_modulate = Color(0.05, 0.03, 0.02, 1.0)
	hand_label.modulate = Color(1.0, 0.98, 0.95, 1.0)
	hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hand_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hand_label.fixed_size = false
	hand_anchor.add_child(hand_label)


func _try_interact() -> void:
	if game_manager == null:
		return
	interaction_ray.force_raycast_update()
	var collider: Object = interaction_ray.get_collider()
	if collider is Node:
		var target: Node = collider as Node
		if target.is_in_group("interactable") and target.has_method("interact"):
			var message: String = str(target.call("interact", self))
			game_manager.set_status(message)
			return
		game_manager.set_status("Acércate a una estación y pulsa E para interactuar.")
	else:
		game_manager.set_status("Acércate a una estación y pulsa E para interactuar.")


func _ensure_input_actions() -> void:
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("move_forward", [KEY_W, KEY_UP])
	_add_key_action("move_back", [KEY_S, KEY_DOWN])
	_add_key_action("interact", [KEY_E])
	var click_action := InputEventMouseButton.new()
	click_action.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.has_action("interact"):
		InputMap.add_action("interact")
	if not InputMap.action_has_event("interact", click_action):
		InputMap.action_add_event("interact", click_action)


func _add_key_action(action_name: StringName, key_codes: Array[Key]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key_code: Key in key_codes:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = key_code
		if not InputMap.action_has_event(action_name, key_event):
			InputMap.action_add_event(action_name, key_event)
