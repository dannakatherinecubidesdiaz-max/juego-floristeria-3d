extends Area3D
class_name TrashBin


func _ready() -> void:
	add_to_group("interactable")


func interact(player: PlayerController) -> String:
	var workbench: Workbench = get_tree().get_first_node_in_group("workbench") as Workbench
	if player.clear_inventory():
		if workbench != null and workbench.has_contents():
			return "Despejaste la mano; la mesa se conserva. Puedes recoger el producto o volver a usar la papelera para vaciarla."
		return "Despejaste lo que llevabas en la mano."

	if workbench != null and workbench.clear_contents():
		return "Despejaste los ingredientes y el producto de la mesa."
	return "No hay nada que tirar."
