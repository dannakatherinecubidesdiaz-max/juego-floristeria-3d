extends Node
class_name GameManager

signal state_changed

const MAX_CARRIED_INGREDIENTS: int = 3
const CLIENTS_PER_LEVEL: int = 5
const MAX_LEVEL: int = 3

var coins: int = 20
var points: int = 0
var current_level: int = 1
var customers_served_in_level: int = 0
var total_customers_served: int = 0
var carried_ingredients: Array[IngredientData] = []
var finished_product: Dictionary = {}
var current_order: Dictionary = {}
var status_message: String = "¡Bienvenida a tu floristería! Atiende 5 clientes para subir de nivel."
var _order_cycle_level: int = 1
var _order_cycle_index: int = 0
var _order_index_by_kind: Dictionary = {"bouquet": 0, "potion": 0, "perfume": 0}

var _orders: Array[Dictionary] = [
	{
		"prompt_text": "Un ramo de bienvenida",
		"required_kind": "bouquet",
		"required_tags": PackedStringArray(["floral"]),
		"required_count": 2,
		"reward": 8,
		"min_level": 1
	},
	{
		"prompt_text": "Un perfume floral y romántico",
		"required_kind": "perfume",
		"required_tags": PackedStringArray(["floral", "romantic", "scent", "container"]),
		"required_count": 3,
		"reward": 12,
		"min_level": 1
	},
	{
		"prompt_text": "Una poción para descansar",
		"required_kind": "potion",
		"required_tags": PackedStringArray(["calm", "scent", "container"]),
		"required_count": 3,
		"reward": 14,
		"min_level": 2
	},
	{
		"prompt_text": "Un ramo romántico con un detalle",
		"required_kind": "bouquet",
		"required_tags": PackedStringArray(["floral", "romantic", "decorative"]),
		"required_count": 3,
		"reward": 12,
		"min_level": 1
	},
	{
		"prompt_text": "Un ramo dulce y aromático",
		"required_kind": "bouquet",
		"required_tags": PackedStringArray(["floral", "sweet", "scent"]),
		"required_count": 3,
		"reward": 13,
		"min_level": 1
	},
	{
		"prompt_text": "Una poción fresca de invernadero",
		"required_kind": "potion",
		"required_tags": PackedStringArray(["fresh", "scent", "container"]),
		"required_count": 3,
		"reward": 15,
		"min_level": 2
	},
	{
		"prompt_text": "Una poción dulce y acogedora",
		"required_kind": "potion",
		"required_tags": PackedStringArray(["sweet", "scent", "container"]),
		"required_count": 3,
		"reward": 16,
		"min_level": 2
	},
	{
		"prompt_text": "Un perfume dulce de vainilla",
		"required_kind": "perfume",
		"required_tags": PackedStringArray(["sweet", "scent", "container"]),
		"required_count": 3,
		"reward": 17,
		"min_level": 2
	},
	{
		"prompt_text": "Un ramo brillante y decorado",
		"required_kind": "bouquet",
		"required_tags": PackedStringArray(["floral", "decorative", "bright"]),
		"required_count": 3,
		"reward": 18,
		"min_level": 3
	},
	{
		"prompt_text": "Un perfume brillante de girasol",
		"required_kind": "perfume",
		"required_tags": PackedStringArray(["floral", "bright", "scent", "container"]),
		"required_count": 3,
		"reward": 20,
		"min_level": 3
	},
	{
		"prompt_text": "Una poción floral alegre",
		"required_kind": "potion",
		"required_tags": PackedStringArray(["floral", "scent", "container"]),
		"required_count": 3,
		"reward": 18,
		"min_level": 3
	},
	{
		"prompt_text": "Una poción herbal de menta y eucalipto",
		"required_kind": "potion",
		"required_tags": PackedStringArray(["calm", "fresh", "scent", "container"]),
		"required_count": 3,
		"reward": 20,
		"min_level": 3
	},
	{
		"prompt_text": "Una poción de vainilla y lavanda",
		"required_kind": "potion",
		"required_tags": PackedStringArray(["sweet", "calm", "scent", "container"]),
		"required_count": 3,
		"reward": 22,
		"min_level": 3
	}
]


func _ready() -> void:
	add_to_group("game_manager")
	_pick_order_for_current_level()


func add_ingredient(ingredient: IngredientData) -> bool:
	if ingredient == null:
		set_status("No se pudo recoger ese ingrediente.")
		return false
	var block_reason := get_ingredient_pickup_block_reason()
	if not block_reason.is_empty():
		set_status(block_reason)
		return false

	carried_ingredients.append(ingredient)
	set_status("Guardaste %s en la mano." % ingredient.display_name)
	state_changed.emit()
	return true


func get_ingredient_pickup_block_reason() -> String:
	if not finished_product.is_empty():
		return "Llevas un producto terminado; entrégalo al cliente o usa la papelera antes de recoger ingredientes."
	if carried_ingredients.size() >= MAX_CARRIED_INGREDIENTS:
		return "Llevas 3 ingredientes; deposítalos en la mesa o despeja la mano con la papelera."
	return ""


func is_ingredient_unlocked(ingredient: IngredientData) -> bool:
	if ingredient == null:
		return false
	return current_level >= get_unlock_level_for_ingredient(ingredient)


func get_unlock_level_for_ingredient(ingredient: IngredientData) -> int:
	# Lazo y frasco/envase: SIEMPRE disponibles.
	match str(ingredient.id):
		"menta", "rosa", "lavanda", "miel", "lazo_dorado", "frasco_cristal":
			return 1
		"vainilla":
			return 2
		"girasol":
			return 3
		_:
			# Seguridad: nunca bloquear accesorios/contenedores.
			if ingredient.category == "accessory" or ingredient.category == "container":
				return 1
			if ingredient.tags.has("decorative") or ingredient.tags.has("container"):
				return 1
			return 1


func get_locked_ingredient_message(ingredient: IngredientData) -> String:
	if ingredient == null:
		return "Este ingrediente no está disponible."
	var unlock_level := get_unlock_level_for_ingredient(ingredient)
	return "%s está bloqueado. Se desbloquea en el Nivel %d." % [ingredient.display_name, unlock_level]


func get_clients_target_for_level() -> int:
	return CLIENTS_PER_LEVEL


func get_order_product_error(product: Dictionary) -> String:
	if current_order.is_empty():
		return "No hay un pedido activo."

	var required_kind: String = str(current_order.get("required_kind", ""))
	var product_tags: Array = product.get("tags", [])
	var required_tags: PackedStringArray = current_order.get(
		"required_tags", PackedStringArray()
	)
	var missing_tags: PackedStringArray = []
	var missing_ingredients: PackedStringArray = []
	for required_tag in required_tags:
		if not product_tags.has(required_tag):
			missing_tags.append(required_tag)
			var ingredient_hint := _get_required_ingredient_hint(required_tag)
			if not missing_ingredients.has(ingredient_hint):
				missing_ingredients.append(ingredient_hint)

	var ingredient_count: int = int(product.get("ingredient_count", 0))
	var required_count: int = int(current_order.get("required_count", 1))
	if not missing_tags.is_empty():
		var error := "Faltan las etiquetas: %s." % ", ".join(missing_tags)
		if not missing_ingredients.is_empty():
			error += " Añade %s." % " y ".join(missing_ingredients)
		if ingredient_count < required_count:
			error += " Llevas %d de %d ingredientes como mínimo." % [
				ingredient_count, required_count
			]
		return error

	var product_kind: String = str(product.get("kind", ""))
	if product_kind != required_kind:
		match required_kind:
			"bouquet":
				return "El pedido requiere un ramo; quita el frasco o vacía la mesa y empieza de nuevo."
			"potion":
				return "El pedido requiere una poción; añade un Frasco de cristal a la mezcla."
			"perfume":
				return "El pedido requiere un perfume; añade un Frasco de cristal a la mezcla."
			_:
				return "El tipo de producto no coincide con el pedido."
	if ingredient_count < required_count:
		return "Faltan ingredientes: llevas %d de %d como mínimo." % [
			ingredient_count, required_count
		]
	return ""


func _get_required_ingredient_hint(tag: String) -> String:
	match tag:
		"container":
			return "Frasco de cristal"
		"calm":
			return "Lavanda, Menta, Miel o Vainilla"
		"scent":
			return "Lavanda, Menta, Jazmín, Eucalipto o Vainilla"
		"fresh":
			return "Menta o Eucalipto"
		"sweet":
			return "Miel o Vainilla"
		"floral":
			return "Rosa, Lavanda, Jazmín o Girasol"
		"romantic":
			return "Rosa o Lazo dorado"
		"decorative":
			return "Lazo dorado o Girasol"
		"bright":
			return "Girasol"
		_:
			return "un ingrediente con etiqueta \"%s\"" % tag


func take_ingredients(max_count: int) -> Array[IngredientData]:
	var taken: Array[IngredientData] = []
	while not carried_ingredients.is_empty() and taken.size() < max_count:
		var ingredient: IngredientData = carried_ingredients[0]
		taken.append(ingredient)
		carried_ingredients.remove_at(0)
	state_changed.emit()
	return taken


func set_finished_product(product: Dictionary) -> bool:
	if not carried_ingredients.is_empty() or not finished_product.is_empty():
		return false
	finished_product = product.duplicate(true)
	state_changed.emit()
	return true


func take_finished_product() -> Dictionary:
	var product := finished_product.duplicate(true)
	finished_product.clear()
	state_changed.emit()
	return product


func clear_carried_inventory() -> bool:
	var had_items := not carried_ingredients.is_empty() or not finished_product.is_empty()
	carried_ingredients.clear()
	finished_product.clear()
	if had_items:
		state_changed.emit()
	return had_items


func complete_order() -> void:
	var reward := int(current_order.get("reward", 0))
	coins += reward
	points += reward
	total_customers_served += 1
	customers_served_in_level += 1
	status_message = "¡Pedido entregado! +%d monedas y +%d puntos." % [reward, reward]

	if current_level < MAX_LEVEL and customers_served_in_level >= CLIENTS_PER_LEVEL:
		current_level += 1
		customers_served_in_level = 0
		var unlocked_name := get_newly_unlocked_ingredient_name(current_level)
		if unlocked_name.is_empty():
			status_message += " ¡Subiste al Nivel %d!" % current_level
		else:
			status_message += " ¡Subiste al Nivel %d! Desbloqueaste: %s." % [current_level, unlocked_name]
	elif current_level >= MAX_LEVEL:
		customers_served_in_level = mini(customers_served_in_level, CLIENTS_PER_LEVEL)
		status_message += " ¡Ya estás en el nivel máximo!"

	state_changed.emit()


func get_newly_unlocked_ingredient_name(level: int) -> String:
	match level:
		2:
			return "Vainilla"
		3:
			return "Girasol"
		_:
			return ""


func advance_order() -> void:
	_pick_order_for_current_level()
	var progress := "%d/%d" % [customers_served_in_level, get_clients_target_for_level()]
	if status_message.contains("¡Subiste al Nivel"):
		# Conserva el aviso de subida/desbloqueo cuando entra el siguiente cliente.
		if current_level >= MAX_LEVEL:
			status_message += " Nuevo cliente (Nivel %d, máximo)." % current_level
		else:
			status_message += " Nuevo cliente (Nivel %d · Clientes: %s)." % [current_level, progress]
	elif current_level >= MAX_LEVEL:
		status_message = "Llegó un nuevo cliente. Nivel %d (máximo) · Puntos: %d." % [current_level, points]
	else:
		status_message = "Llegó un nuevo cliente. Nivel %d · Clientes: %s." % [current_level, progress]
	state_changed.emit()


func _pick_order_for_current_level() -> void:
	if current_level != _order_cycle_level:
		_order_cycle_level = current_level
		_order_cycle_index = 0
		_order_index_by_kind = {"bouquet": 0, "potion": 0, "perfume": 0}

	var available: Array[Dictionary] = []
	var current_level_bouquets: Array[Dictionary] = []
	var previous_bouquets: Array[Dictionary] = []
	var current_level_potions: Array[Dictionary] = []
	var previous_potions: Array[Dictionary] = []
	var current_level_perfumes: Array[Dictionary] = []
	var previous_perfumes: Array[Dictionary] = []
	for order in _orders:
		var min_level := int(order.get("min_level", 1))
		if min_level > current_level:
			continue
		available.append(order)
		match str(order.get("required_kind", "")):
			"bouquet":
				if min_level == current_level:
					current_level_bouquets.append(order)
				else:
					previous_bouquets.append(order)
			"potion":
				if min_level == current_level:
					current_level_potions.append(order)
				else:
					previous_potions.append(order)
			"perfume":
				if min_level == current_level:
					current_level_perfumes.append(order)
				else:
					previous_perfumes.append(order)
	if available.is_empty():
		current_order = _orders[0].duplicate(true)
		return

	var bouquet_orders := current_level_bouquets
	bouquet_orders.append_array(previous_bouquets)
	var potion_orders := current_level_potions
	potion_orders.append_array(previous_potions)
	var perfume_orders := current_level_perfumes
	perfume_orders.append_array(previous_perfumes)
	var required_kind := "bouquet"
	match current_level:
		1:
			match _order_cycle_index % CLIENTS_PER_LEVEL:
				1, 3:
					required_kind = "perfume"
		2:
			match _order_cycle_index % CLIENTS_PER_LEVEL:
				0, 3:
					required_kind = "potion"
				2:
					required_kind = "perfume"
		_:
			match _order_cycle_index % CLIENTS_PER_LEVEL:
				1, 3:
					required_kind = "potion"
				2:
					required_kind = "perfume"

	var selected_orders: Array[Dictionary] = bouquet_orders
	match required_kind:
		"potion":
			selected_orders = potion_orders
		"perfume":
			selected_orders = perfume_orders
	if selected_orders.is_empty():
		selected_orders = available
		required_kind = str(selected_orders[0].get("required_kind", "bouquet"))

	var start_index := int(_order_index_by_kind.get(required_kind, 0)) % selected_orders.size()
	var current_prompt := str(current_order.get("prompt_text", ""))
	for offset in range(selected_orders.size()):
		var candidate_index := (start_index + offset) % selected_orders.size()
		var candidate: Dictionary = selected_orders[candidate_index]
		if str(candidate.get("prompt_text", "")) != current_prompt or selected_orders.size() == 1:
			current_order = candidate.duplicate(true)
			_order_index_by_kind[required_kind] = (candidate_index + 1) % selected_orders.size()
			_order_cycle_index += 1
			return
	current_order = selected_orders[start_index].duplicate(true)
	_order_index_by_kind[required_kind] = (start_index + 1) % selected_orders.size()
	_order_cycle_index += 1


func set_status(message: String) -> void:
	status_message = message
	state_changed.emit()
