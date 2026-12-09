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
	add_to_group("potion_cauldron")
	game_manager = get_tree().get_first_node_in_group("game_manager") as GameManager
	if game_manager != null:
		game_manager.state_changed.connect(_refresh_station_label)
	_refresh_station()


func interact(player: PlayerController) -> String:
	if not finished_product.is_empty():
		if player.get_carried_ingredient_count() > 0:
			return "%s ya tiene un producto terminado. Entrega el producto o despeja tus manos con la papelera antes de recogerlo." \
				% _get_station_subject()
		if player.has_finished_product():
			return "Ya llevas otro producto terminado. Entrégalo o usa la papelera antes de recoger el de la estación."
		if player.receive_product(finished_product):
			var product_name: String = str(finished_product.get("display_name", "producto"))
			finished_product.clear()
			_refresh_station()
			return "Guardaste %s en la mano." % product_name
		return "No se pudo recoger el producto de la estación."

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
			return "No se pudieron depositar los ingredientes en %s." \
				% _get_station_subject().to_lower()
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
	var station_subject := _get_station_subject()
	if stored_ingredients.is_empty():
		var empty_feedback := "%s está vacía." % station_subject
		if station_subject == "El caldero":
			empty_feedback = "El caldero está vacío."
		return "%s Recoge ingredientes de los estantes y deposítalos aquí." % empty_feedback
	if game_manager == null:
		return "No se pudo consultar el pedido; no se fabricó el producto."

	var product_error := game_manager.get_order_product_error(_build_product())
	if _can_craft_product():
		return "La receta cumple el pedido (%d/%d ingredientes). Interactúa de nuevo para confirmar o añade otro ingrediente (máximo %d)." \
			% [stored_ingredients.size(), MAX_INGREDIENTS, MAX_INGREDIENTS]
	if stored_ingredients.size() < MAX_INGREDIENTS:
		return "%s %s tiene %d/%d ingredientes; añade los ingredientes indicados o continúa la mezcla." \
			% [product_error, station_subject, stored_ingredients.size(), MAX_INGREDIENTS]
	var full_feedback := "%s está llena" % station_subject
	if station_subject == "El caldero":
		full_feedback = "El caldero está lleno"
	return "%s %s (%d/%d); despeja sus ingredientes con la papelera para empezar de nuevo." \
		% [product_error, full_feedback, MAX_INGREDIENTS, MAX_INGREDIENTS]


func get_station_title() -> String:
	if game_manager == null:
		return "Estación de elaboración"
	match str(game_manager.current_order.get("required_kind", "")):
		"potion":
			return "Caldero de pociones"
		"perfume":
			return "Mesa de perfumes"
		_:
			return "Mesa de ramos"


func _get_station_subject() -> String:
	match get_station_title():
		"Caldero de pociones":
			return "El caldero"
		"Mesa de perfumes":
			return "La estación de perfumes"
		_:
			return "La mesa"


func _build_product() -> Dictionary:
	var product_tags: Array[String] = []
	var ingredient_names: PackedStringArray = []
	var mixed_color := Color(0.0, 0.0, 0.0, 0.0)
	var has_container: bool = false
	var has_ribbon: bool = false
	for ingredient in stored_ingredients:
		mixed_color += ingredient.color
		ingredient_names.append(ingredient.display_name)
		has_container = has_container \
			or ingredient.category == "container" \
			or ingredient.tags.has("container")
		has_ribbon = has_ribbon \
			or str(ingredient.id) == "lazo_dorado" \
			or ingredient.category == "accessory" \
			or ingredient.tags.has("decorative_ribbon")
		for tag in ingredient.tags:
			if not product_tags.has(tag):
				product_tags.append(tag)
	mixed_color /= float(maxi(1, stored_ingredients.size()))
	mixed_color.a = 1.0

	# El frasco habilita los productos embotellados; el pedido distingue perfume de poción.
	var gameplay_kind := "bouquet"
	if has_container:
		gameplay_kind = "perfume" if game_manager != null \
			and str(game_manager.current_order.get("required_kind", "")) == "perfume" \
			else "potion"
	var visual_kind := gameplay_kind
	var display_name := "Ramo personalizado"
	match gameplay_kind:
		"potion":
			display_name = "Poción artesanal"
		"perfume":
			display_name = "Perfume artesanal"
	return {
		"display_name": display_name,
		"kind": gameplay_kind,
		"visual_kind": visual_kind,
		"has_ribbon": has_ribbon,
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
		var visual_kind: String = str(finished_product.get("visual_kind", finished_product.get("kind", "bouquet")))
		if visual_kind == "bouquet":
			_build_bouquet_visual(product_color)
		else:
			_build_bottle_visual(product_color)
	elif not stored_ingredients.is_empty():
		var is_bottled_product_order := (
			game_manager != null
			and str(game_manager.current_order.get("required_kind", "")) in ["potion", "perfume"]
		)
		if is_bottled_product_order:
			_build_bottle_preview()
		else:
			_build_bouquet_preview()
	_refresh_station_label()


func _refresh_station_label() -> void:
	if finished_product.is_empty() and stored_ingredients.is_empty():
		state_label.text = "%s\n0/%d ingredientes" % [get_station_title(), MAX_INGREDIENTS]
	else:
		state_label.text = "%s\n%s" % [get_station_title(), get_contents_summary()]


func _build_bouquet_preview() -> void:
	# Show a bouquet-in-progress for bouquet orders.
	var flower_ingredients: Array[IngredientData] = []
	for ingredient in stored_ingredients:
		if ingredient.category != "accessory":
			flower_ingredients.append(ingredient)

	var offsets: Array[Vector3] = [
		Vector3(-0.16, 0.14, 0.03),
		Vector3(0.0, 0.2, -0.02),
		Vector3(0.16, 0.14, 0.04),
		Vector3(-0.05, 0.1, -0.1),
		Vector3(0.08, 0.08, 0.1)
	]
	var fallback_colors: Array[Color] = [
		Color(0.95, 0.6, 0.7),
		Color(0.8, 0.72, 0.95),
		Color(0.98, 0.78, 0.3)
	]
	var bloom_count := maxi(1, flower_ingredients.size())
	for i in range(mini(bloom_count, offsets.size())):
		var tint := fallback_colors[i % fallback_colors.size()]
		if i < flower_ingredients.size():
			tint = flower_ingredients[i].color
		_add_flower_bloom(tint, offsets[i], 0.095)

	# Stems and leaves
	for i in range(3):
		var stem := CylinderMesh.new()
		stem.top_radius = 0.012
		stem.bottom_radius = 0.016
		stem.height = 0.42
		var sx := float(i - 1) * 0.055
		_add_slot_mesh(stem, Color(0.28, 0.52, 0.3), Vector3(sx, -0.08, 0.0), false, Vector3.ONE, 0.9)
	_add_leaf_cluster(Vector3(-0.14, -0.02, 0.02))
	_add_leaf_cluster(Vector3(0.14, -0.03, -0.02))

	# Wrap
	var wrapping_mesh := CylinderMesh.new()
	wrapping_mesh.top_radius = 0.18
	wrapping_mesh.bottom_radius = 0.08
	wrapping_mesh.height = 0.26
	_add_slot_mesh(wrapping_mesh, Color(0.9, 0.82, 0.66, 0.95), Vector3(0, -0.18, 0), true, Vector3.ONE, 0.75)
	var wrap_band := TorusMesh.new()
	wrap_band.inner_radius = 0.03
	wrap_band.outer_radius = 0.12
	_add_slot_mesh(wrap_band, Color(0.8, 0.66, 0.42), Vector3(0, -0.1, 0), false, Vector3(1.0, 0.8, 1.0), 0.7)

	# Ribbon
	_add_ribbon_knot(Color(0.95, 0.77, 0.2), Vector3(0, -0.05, 0.12))


func _build_bottle_preview() -> void:
	# Show a bottle-in-progress for potion and perfume orders.
	var mix_color := _mix_stored_color()
	var has_container := false
	for ingredient in stored_ingredients:
		if ingredient.category == "container" or ingredient.tags.has("container"):
			has_container = true
			break

	var bottle_tint := Color(0.86, 0.93, 0.98, 0.55)
	var liquid_tint := mix_color
	liquid_tint.a = 0.85
	# Bottle body
	var body := CylinderMesh.new()
	body.top_radius = 0.16
	body.bottom_radius = 0.21
	body.height = 0.34
	_add_slot_mesh(body, bottle_tint, Vector3(0, -0.02, 0), true, Vector3.ONE, 0.12)
	# Liquid
	var liquid := CylinderMesh.new()
	liquid.top_radius = 0.135
	liquid.bottom_radius = 0.18
	liquid.height = 0.2
	_add_slot_mesh(liquid, liquid_tint, Vector3(0, -0.06, 0), true, Vector3.ONE, 0.2)
	# Neck/cork only when container is present (or keep subtle neck for readability)
	var neck := CylinderMesh.new()
	neck.top_radius = 0.07
	neck.bottom_radius = 0.09
	neck.height = 0.12
	_add_slot_mesh(neck, Color(0.88, 0.94, 0.98, 0.7), Vector3(0, 0.2, 0), true, Vector3.ONE, 0.1)
	if has_container:
		var cork := CylinderMesh.new()
		cork.top_radius = 0.075
		cork.bottom_radius = 0.08
		cork.height = 0.07
		_add_slot_mesh(cork, Color(0.62, 0.43, 0.28), Vector3(0, 0.3, 0), false, Vector3.ONE, 0.85)
	else:
		# open rim hint
		var rim := TorusMesh.new()
		rim.inner_radius = 0.02
		rim.outer_radius = 0.08
		_add_slot_mesh(rim, Color(0.9, 0.95, 1.0, 0.8), Vector3(0, 0.26, 0), true, Vector3.ONE, 0.15)
	# shine
	var shine := BoxMesh.new()
	shine.size = Vector3(0.03, 0.16, 0.02)
	_add_slot_mesh(shine, Color(1, 1, 1, 0.55), Vector3(-0.08, 0.0, 0.13), true, Vector3.ONE, 0.05)


func _build_bouquet_visual(product_color: Color) -> void:
	# Finished bouquet (flowers/stems/wrap + visible bow)
	var offsets: Array[Vector3] = [
		Vector3(-0.18, 0.16, 0.04),
		Vector3(0.0, 0.22, -0.02),
		Vector3(0.18, 0.16, 0.03),
		Vector3(-0.06, 0.1, -0.1),
		Vector3(0.08, 0.1, 0.11)
	]
	for i in range(offsets.size()):
		var petal_color := product_color.lerp(Color(1.0, 0.86, 0.8), float(i) * 0.08)
		_add_flower_bloom(petal_color, offsets[i], 0.1)
	# stems
	for i in range(4):
		var stem := CylinderMesh.new()
		stem.top_radius = 0.012
		stem.bottom_radius = 0.017
		stem.height = 0.46
		var sx := float(i - 1) * 0.05 - 0.02
		_add_slot_mesh(stem, Color(0.26, 0.5, 0.3), Vector3(sx, -0.1, float((i % 2) - 0.5) * 0.03), false, Vector3.ONE, 0.9)
	_add_leaf_cluster(Vector3(-0.16, -0.02, 0.03))
	_add_leaf_cluster(Vector3(0.15, -0.04, -0.03))
	# wrap
	var wrapping_mesh := CylinderMesh.new()
	wrapping_mesh.top_radius = 0.2
	wrapping_mesh.bottom_radius = 0.09
	wrapping_mesh.height = 0.28
	_add_slot_mesh(wrapping_mesh, Color(0.92, 0.84, 0.68, 0.96), Vector3(0, -0.2, 0), true, Vector3.ONE, 0.75)
	var band := TorusMesh.new()
	band.inner_radius = 0.03
	band.outer_radius = 0.13
	_add_slot_mesh(band, Color(0.78, 0.63, 0.4), Vector3(0, -0.11, 0), false, Vector3(1.0, 0.8, 1.0), 0.7)
	# golden bow
	_add_ribbon_knot(Color(0.96, 0.78, 0.22), Vector3(0, -0.05, 0.14))


func _build_bottle_visual(product_color: Color) -> void:
	# Finished potion or perfume bottle (no flowers)
	var body := CylinderMesh.new()
	body.top_radius = 0.17
	body.bottom_radius = 0.23
	body.height = 0.4
	_add_slot_mesh(body, Color(0.86, 0.93, 0.98, 0.45), Vector3(0, -0.02, 0), true, Vector3.ONE, 0.1)
	var liquid := CylinderMesh.new()
	liquid.top_radius = 0.145
	liquid.bottom_radius = 0.2
	liquid.height = 0.26
	var liquid_color := product_color
	liquid_color.a = 0.88
	_add_slot_mesh(liquid, liquid_color, Vector3(0, -0.06, 0), true, Vector3.ONE, 0.18)
	var neck := CylinderMesh.new()
	neck.top_radius = 0.075
	neck.bottom_radius = 0.095
	neck.height = 0.14
	_add_slot_mesh(neck, Color(0.9, 0.95, 0.99, 0.75), Vector3(0, 0.23, 0), true, Vector3.ONE, 0.1)
	var cork := CylinderMesh.new()
	cork.top_radius = 0.08
	cork.bottom_radius = 0.085
	cork.height = 0.08
	_add_slot_mesh(cork, Color(0.62, 0.43, 0.28), Vector3(0, 0.34, 0), false, Vector3.ONE, 0.85)
	var shine := BoxMesh.new()
	shine.size = Vector3(0.03, 0.18, 0.02)
	_add_slot_mesh(shine, Color(1, 1, 1, 0.6), Vector3(-0.09, 0.0, 0.15), true, Vector3.ONE, 0.05)


func _add_flower_bloom(tint: Color, local_position: Vector3, radius: float) -> void:
	var offsets := [
		Vector3(0, 0.02, 0),
		Vector3(radius * 0.6, 0, 0),
		Vector3(-radius * 0.6, 0, 0),
		Vector3(0, 0, radius * 0.6),
		Vector3(0, 0, -radius * 0.6)
	]
	for i in range(offsets.size()):
		var petal := SphereMesh.new()
		petal.radius = radius * 0.65
		petal.height = radius * 1.3
		var c := tint.lerp(Color(1.0, 0.95, 0.9), float(i) * 0.05)
		_add_slot_mesh(petal, c, local_position + offsets[i], false, Vector3(1.0, 0.75, 1.0), 0.75)
	var center := SphereMesh.new()
	center.radius = radius * 0.35
	center.height = radius * 0.7
	_add_slot_mesh(center, Color(0.98, 0.84, 0.35), local_position + Vector3(0, 0.01, 0), false, Vector3.ONE, 0.7)


func _add_leaf_cluster(local_position: Vector3) -> void:
	for i in range(2):
		var leaf := SphereMesh.new()
		leaf.radius = 0.06
		leaf.height = 0.12
		var pos := local_position + Vector3(float(i) * 0.04, float(i) * 0.03, float(i) * -0.02)
		_add_slot_mesh(leaf, Color(0.32, 0.62, 0.35), pos, false, Vector3(1.2, 0.45, 0.8), 0.9)


func _add_ribbon_knot(tint: Color, local_position: Vector3) -> void:
	var loop_l := TorusMesh.new()
	loop_l.inner_radius = 0.025
	loop_l.outer_radius = 0.09
	_add_slot_mesh(loop_l, tint, local_position + Vector3(-0.07, 0.0, 0), false, Vector3(1.0, 0.75, 0.6), 0.55)
	var loop_r := TorusMesh.new()
	loop_r.inner_radius = 0.025
	loop_r.outer_radius = 0.09
	_add_slot_mesh(loop_r, tint, local_position + Vector3(0.07, 0.0, 0), false, Vector3(1.0, 0.75, 0.6), 0.55)
	var knot := SphereMesh.new()
	knot.radius = 0.04
	knot.height = 0.08
	_add_slot_mesh(knot, tint.lerp(Color(0.45, 0.3, 0.1), 0.2), local_position, false, Vector3(1.0, 0.8, 1.0), 0.6)
	for side in [-1.0, 1.0]:
		var tail := BoxMesh.new()
		tail.size = Vector3(0.05, 0.16, 0.015)
		_add_slot_mesh(tail, tint.lerp(Color(1.0, 0.9, 0.6), 0.2), local_position + Vector3(side * 0.04, -0.11, 0), false, Vector3.ONE, 0.65)


func _mix_stored_color() -> Color:
	if stored_ingredients.is_empty():
		return Color(0.7, 0.85, 0.95, 1.0)
	var mixed := Color(0, 0, 0, 0)
	for ingredient in stored_ingredients:
		mixed += ingredient.color
	mixed /= float(stored_ingredients.size())
	mixed.a = 1.0
	return mixed


func _add_slot_visual(tint: Color, local_position: Vector3, radius: float) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	_add_slot_mesh(sphere, tint, local_position)


func _add_slot_mesh(
	mesh: Mesh, tint: Color, local_position: Vector3, transparent: bool = false, local_scale: Vector3 = Vector3.ONE, roughness: float = 0.58
) -> void:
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
	slot_anchor.add_child(mesh_instance)
