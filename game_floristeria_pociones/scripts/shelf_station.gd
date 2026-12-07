extends Area3D
class_name ShelfStation

@export var ingredient: IngredientData

@onready var preview_mesh: MeshInstance3D = $PreviewItemMesh
@onready var name_label: Label3D = $NameLabel


func _ready() -> void:
	add_to_group("interactable")
	name_label.text = ingredient.display_name if ingredient != null else "Ingrediente"
	if ingredient != null:
		var material := StandardMaterial3D.new()
		material.albedo_color = ingredient.color
		material.roughness = 0.48
		preview_mesh.material_override = material


func interact(player: PlayerController) -> String:
	if ingredient == null:
		return "Este estante todavía no tiene ingrediente."
	var block_reason := player.get_ingredient_pickup_block_reason()
	if not block_reason.is_empty():
		return block_reason
	if player.receive_ingredient(ingredient):
		return "Recogiste %s." % ingredient.display_name
	return "No se pudo recoger %s." % ingredient.display_name
