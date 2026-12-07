extends Area3D
class_name CounterCustomer

@export var prompt_text: String = "¡Hola! ¿Puedes preparar mi pedido?"
@onready var order_label: Label3D = $OrderLabel

var game_manager: GameManager
var _waiting_for_next_customer: bool = false
var _next_customer_timer: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	game_manager = get_tree().get_first_node_in_group("game_manager") as GameManager
	_refresh_customer()


func _process(delta: float) -> void:
	if not _waiting_for_next_customer:
		return
	_next_customer_timer -= delta
	if _next_customer_timer <= 0.0:
		_waiting_for_next_customer = false
		game_manager.advance_order()
		_refresh_customer()


func interact(player: PlayerController) -> String:
	if _waiting_for_next_customer:
		return "El siguiente cliente llegará enseguida."
	if game_manager == null:
		return "No se pudo cargar el pedido."
	if not player.has_finished_product():
		return "El cliente espera un producto terminado en tu mano."

	var product: Dictionary = game_manager.finished_product
	var order: Dictionary = game_manager.current_order
	var required_kind: String = str(order.get("required_kind", ""))
	var product_kind: String = str(product.get("kind", ""))
	if product_kind != required_kind:
		var expected_name: String = "ramo" if required_kind == "bouquet" else "perfume"
		return "Este pedido requiere un %s, no ese producto." % expected_name
	var product_tags: Array = product.get("tags", [])
	var required_tags: PackedStringArray = order.get("required_tags", PackedStringArray())
	for required_tag in required_tags:
		if not product_tags.has(required_tag):
			return "Aún no cumple el pedido: falta la etiqueta «%s»." % required_tag
	if int(product.get("ingredient_count", 0)) < int(order.get("required_count", 1)):
		return "El pedido necesita más ingredientes en la receta."

	game_manager.complete_order()
	player.clear_finished_product()
	_waiting_for_next_customer = true
	_next_customer_timer = 2.2
	_refresh_customer()
	return "¡Gracias! Tus monedas aumentaron."


func _refresh_customer() -> void:
	if game_manager == null:
		order_label.text = prompt_text
		return
	if _waiting_for_next_customer:
		order_label.text = "¡Muchas gracias!"
		return
	var order_name: String = str(game_manager.current_order.get("prompt_text", "Pedido"))
	order_label.text = "%s\n%s" % [prompt_text, order_name]
