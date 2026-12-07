extends Node
class_name GameManager

signal state_changed

const MAX_CARRIED_INGREDIENTS: int = 3

var coins: int = 20
var carried_ingredients: Array[IngredientData] = []
var finished_product: Dictionary = {}
var current_order: Dictionary = {}
var status_message: String = "¡Bienvenida a tu floristería!"
var _order_index: int = 0

var _orders: Array[Dictionary] = [
	{
		"prompt_text": "Un ramo de bienvenida",
		"required_kind": "bouquet",
		"required_tags": PackedStringArray(["floral"]),
		"required_count": 2,
		"reward": 8
	},
	{
		"prompt_text": "Un perfume para descansar",
		"required_kind": "potion",
		"required_tags": PackedStringArray(["calm", "scent", "container"]),
		"required_count": 3,
		"reward": 14
	},
	{
		"prompt_text": "Un ramo romántico con un detalle",
		"required_kind": "bouquet",
		"required_tags": PackedStringArray(["floral", "romantic", "decorative"]),
		"required_count": 3,
		"reward": 12
	}
]


func _ready() -> void:
	add_to_group("game_manager")
	current_order = _orders[_order_index].duplicate(true)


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
		if required_kind == "bouquet":
			return "El pedido requiere un ramo; quita el frasco o vacía la mesa y empieza de nuevo."
		return "El pedido requiere un perfume; añade un Frasco de cristal a la mezcla."
	if ingredient_count < required_count:
		return "Faltan ingredientes: llevas %d de %d como mínimo." % [
			ingredient_count, required_count
		]
	return ""


func _get_required_ingredient_hint(tag: String) -> String:
	match tag:
		"container":
			return "Frasco de cristal"
		"calm", "scent":
			return "Lavanda o Menta"
		"floral":
			return "Rosa o Lavanda"
		"romantic":
			return "Rosa o Lazo dorado"
		"decorative":
			return "Lazo dorado"
		_:
			return "un ingrediente con etiqueta «%s»" % tag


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
	status_message = "¡Pedido entregado! +%d monedas." % reward
	state_changed.emit()


func advance_order() -> void:
	_order_index = (_order_index + 1) % _orders.size()
	current_order = _orders[_order_index].duplicate(true)
	status_message = "Llegó un nuevo cliente."
	state_changed.emit()


func set_status(message: String) -> void:
	status_message = message
	state_changed.emit()
