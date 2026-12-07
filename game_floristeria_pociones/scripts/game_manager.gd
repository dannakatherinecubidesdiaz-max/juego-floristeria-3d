extends Node
class_name GameManager

signal state_changed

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
	if not finished_product.is_empty():
		set_status("Primero entrega o guarda el producto terminado.")
		return false
	if carried_ingredients.size() >= 3:
		set_status("Llevas las manos llenas. La mesa admite hasta tres ingredientes.")
		return false

	carried_ingredients.append(ingredient)
	set_status("Guardaste %s en la mano." % ingredient.display_name)
	state_changed.emit()
	return true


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
