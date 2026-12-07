extends Area3D
class_name TrashBin


func _ready() -> void:
	add_to_group("interactable")


func interact(player: PlayerController) -> String:
	if player.clear_inventory():
		return "Despejaste lo que llevabas en la mano."

	var workbench: Workbench = get_tree().get_first_node_in_group("workbench") as Workbench
	if workbench != null and workbench.clear_contents():
		return "Despejaste los ingredientes y el producto de la mesa."
	return "No hay nada que tirar."
