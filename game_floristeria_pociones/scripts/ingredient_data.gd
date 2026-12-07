extends Resource
class_name IngredientData

@export var id: StringName
@export var display_name: String
@export_enum("flower", "herb", "accessory", "container") var category: String = "flower"
@export var tags: PackedStringArray = PackedStringArray()
@export var color: Color = Color.WHITE
