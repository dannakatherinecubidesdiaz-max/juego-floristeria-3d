extends Area3D
class_name Workbench

const MAX_INGREDIENTS: int = 3

@onready var slot_anchor: Node3D = $SlotAnchor
@onready var state_label: Label3D = $StateLabel

var stored_ingredients: Array[IngredientData] = []
var finished_product: Dictionary = {}
var game_manager: GameManager


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("workbench")
	game_manager = get_tree().get_first_node_in_group("game_manager") as GameManager
	_refresh_station()


func interact(player: PlayerController) -> String:
	if not finished_product.is_empty():
		if player.get_carried_ingredient_count() > 0:
			return "La mesa ya tiene un producto terminado. Entrega el producto o despeja tus manos con la papelera antes de recogerlo."
		if player.has_finished_product():
			return "Ya llevas otro producto terminado. Entrégalo o usa la papelera antes de recoger el de la mesa."
		if player.receive_product(finished_product):
			var product_name: String = str(finished_product.get("display_name", "producto"))
			finished_product.clear()
			_refresh_station()
			return "Guardaste %s en la mano." % product_name
		return "No se pudo recoger el producto de la mesa."

	if player.has_finished_product():
		return "Ya llevas un producto terminado. Entrégalo al cliente o usa la papelera antes de seguir preparando."

	var carried_count: int = player.get_carried_ingredient_count()
	if carried_count > 0:
		var free_slots := MAX_INGREDIENTS - stored_ingredients.size()
		if free_slots <= 0:
			return _get_recipe_feedback()
		var transfer_count: int = mini(carried_count, free_slots)
		var transferred: Array[IngredientData] = player.transfer_ingredients(transfer_count)
		if transferred.is_empty():
			return "No se pudieron depositar los ingredientes en la mesa."
		stored_ingredients.append_array(transferred)
		_refresh_station()
		if stored_ingredients.size() == MAX_INGREDIENTS and _can_craft_product():
			if player.get_carried_ingredient_count() > 0:
				return "La receta ya cumple el pedido, pero aún llevas ingredientes. Despeja la mano con la papelera y vuelve a interactuar para terminarla."
			_craft_product()
			return "¡Preparaste %s! Vuelve a interactuar para recogerlo." \
				% finished_product.get("display_name", "tu producto")
		return _get_recipe_feedback()

	if _can_craft_product():
		_craft_product()
		return "¡Preparaste %s! Vuelve a interactuar para recogerlo." \
			% finished_product.get("display_name", "tu producto")
	return _get_recipe_feedback()


func has_contents() -> bool:
	return not stored_ingredients.is_empty() or not finished_product.is_empty()


func get_contents_summary() -> String:
	if not finished_product.is_empty():
		var product_ingredients: PackedStringArray = finished_product.get(
			"ingredients", PackedStringArray()
		)
		var product_name: String = str(finished_product.get("display_name", "Producto terminado"))
		if product_ingredients.is_empty():
			return "Listo: %s" % product_name
		return "Listo: %s (%s)" % [product_name, " + ".join(product_ingredients)]
	if stored_ingredients.is_empty():
		return "Vacía (0/%d ingredientes)" % MAX_INGREDIENTS
	var names: PackedStringArray = []
	for ingredient in stored_ingredients:
		names.append(ingredient.display_name)
	return "%d/%d ingredientes: %s" % [
		stored_ingredients.size(), MAX_INGREDIENTS, " + ".join(names)
	]


func clear_contents() -> bool:
	var had_contents := has_contents()
	stored_ingredients.clear()
	finished_product.clear()
	_refresh_station()
	return had_contents


func _can_craft_product() -> bool:
	return stored_ingredients.size() >= 2 \
		and game_manager != null \
		and game_manager.get_order_product_error(_build_product()).is_empty()


func _get_recipe_feedback() -> String:
	if stored_ingredients.is_empty():
		return "La mesa está vacía. Recoge ingredientes de los estantes y deposítalos aquí."
	if game_manager == null:
		return "No se pudo consultar el pedido; no se fabricó el producto."

	var product_error := game_manager.get_order_product_error(_build_product())
	if _can_craft_product():
		return "La receta cumple el pedido (%d/%d ingredientes). Interactúa de nuevo para confirmar o añade otro ingrediente (máximo %d)." \
			% [stored_ingredients.size(), MAX_INGREDIENTS, MAX_INGREDIENTS]
	if stored_ingredients.size() < MAX_INGREDIENTS:
		return "%s La mesa tiene %d/%d ingredientes; añade los ingredientes indicados o continúa la mezcla." \
			% [product_error, stored_ingredients.size(), MAX_INGREDIENTS]
	return "%s La mesa está llena (%d/%d); vacíala en la papelera para empezar de nuevo." \
		% [product_error, MAX_INGREDIENTS, MAX_INGREDIENTS]


func _build_product() -> Dictionary:
	var product_tags: Array[String] = []
	var ingredient_names: PackedStringArray = []
	var mixed_color := Color(0.0, 0.0, 0.0, 0.0)
	var is_potion: bool = false
	for ingredient in stored_ingredients:
		mixed_color += ingredient.color
		ingredient_names.append(ingredient.display_name)
		is_potion = is_potion \
			or ingredient.category == "container" \
			or ingredient.tags.has("container") \
			or ingredient.tags.has("potion") \
			or ingredient.tags.has("perfume")
		for tag in ingredient.tags:
			if not product_tags.has(tag):
				product_tags.append(tag)
	mixed_color /= float(stored_ingredients.size())
	mixed_color.a = 1.0

	var product_kind := "potion" if is_potion else "bouquet"
	return {
		"display_name": "Perfume artesanal" if is_potion else "Ramo personalizado",
		"kind": product_kind,
		"tags": product_tags,
		"ingredient_count": stored_ingredients.size(),
		"ingredients": ingredient_names,
		"color": mixed_color
	}


func _craft_product() -> void:
	if not _can_craft_product():
		return
	finished_product = _build_product()
	stored_ingredients.clear()
	_refresh_station()


func _refresh_station() -> void:
	for child in slot_anchor.get_children():
		child.queue_free()

	if not finished_product.is_empty():
		var product_color: Color = finished_product.get("color", Color.WHITE)
		if finished_product.get("kind", "bouquet") == "potion":
			var bottle_mesh := CylinderMesh.new()
			bottle_mesh.top_radius = 0.17
			bottle_mesh.bottom_radius = 0.23
			bottle_mesh.height = 0.42
			_add_slot_mesh(bottle_mesh, product_color, Vector3.ZERO, true)

			var neck_mesh := CylinderMesh.new()
			neck_mesh.top_radius = 0.11
			neck_mesh.bottom_radius = 0.11
			neck_mesh.height = 0.13
			_add_slot_mesh(neck_mesh, product_color.lightened(0.18), Vector3(0.0, 0.27, 0.0))

			var stopper_mesh := BoxMesh.new()
			stopper_mesh.size = Vector3(0.24, 0.08, 0.24)
			_add_slot_mesh(stopper_mesh, Color(0.74, 0.48, 0.25), Vector3(0.0, 0.37, 0.0))
		else:
			var flower_offsets: Array[Vector3] = [
				Vector3(0.0, 0.12, 0.0),
				Vector3(-0.2, 0.04, 0.0),
				Vector3(0.2, 0.04, 0.0),
				Vector3(0.0, 0.04, -0.18),
				Vector3(0.0, 0.04, 0.18)
			]
			for index in range(flower_offsets.size()):
				var petal_color := product_color.lerp(
					Color(1.0, 0.84, 0.78), float(index) * 0.07
				)
				_add_slot_visual(petal_color, flower_offsets[index], 0.17)
			var stem_mesh := CylinderMesh.new()
			stem_mesh.top_radius = 0.025
			stem_mesh.bottom_radius = 0.035
			stem_mesh.height = 0.42
			_add_slot_mesh(stem_mesh, Color(0.28, 0.53, 0.31), Vector3(0.0, -0.2, 0.0))
		state_label.text = get_contents_summary()
		return

	if stored_ingredients.is_empty():
		state_label.text = "Mesa de trabajo\n0/%d ingredientes" % MAX_INGREDIENTS
		return

	for index in range(stored_ingredients.size()):
		var ingredient: IngredientData = stored_ingredients[index]
		_add_slot_visual(
			ingredient.color,
			Vector3(float(index) * 0.28 - 0.28, 0.0, 0.0),
			0.16
		)
	state_label.text = get_contents_summary()


func _add_slot_visual(tint: Color, local_position: Vector3, radius: float) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	_add_slot_mesh(sphere, tint, local_position)


func _add_slot_mesh(
	mesh: Mesh, tint: Color, local_position: Vector3, transparent: bool = false
) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	mesh_instance.position = local_position
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.58
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_instance.material_override = material
	slot_anchor.add_child(mesh_instance)
