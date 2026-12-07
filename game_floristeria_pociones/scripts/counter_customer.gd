extends Area3D
class_name CounterCustomer

@export var prompt_text: String = "¡Hola! ¿Puedes preparar mi pedido?"
@onready var order_label: Label3D = $OrderLabel

var game_manager: GameManager
var _waiting_for_next_customer: bool = false
var _next_customer_timer: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	order_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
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
	var product_error := game_manager.get_order_product_error(product)
	if not product_error.is_empty():
		return product_error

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
