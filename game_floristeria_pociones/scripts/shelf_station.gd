extends Area3D
class_name ShelfStation

@export var ingredient: IngredientData

@onready var preview_mesh: MeshInstance3D = $PreviewItemMesh
@onready var name_label: Label3D = $NameLabel
@onready var pot: MeshInstance3D = $Pot
@onready var pot_rim: MeshInstance3D = $PotRim
@onready var leaf_left: MeshInstance3D = $LeafLeft
@onready var leaf_right: MeshInstance3D = $LeafRight
@onready var leaf_back: MeshInstance3D = $LeafBack

var game_manager: GameManager


func _ready() -> void:
	add_to_group("interactable")
	game_manager = get_tree().get_first_node_in_group("game_manager") as GameManager
	if game_manager != null and not game_manager.state_changed.is_connected(_refresh_locked_state):
		game_manager.state_changed.connect(_refresh_locked_state)
	name_label.pixel_size = 0.0035
	name_label.outline_size = 3
	name_label.fixed_size = false
	name_label.modulate = Color(1.0, 0.98, 0.95, 1.0)
	name_label.outline_modulate = Color(0.05, 0.03, 0.02, 1.0)
	_build_preview()
	call_deferred("_refresh_locked_state")


func _refresh_locked_state() -> void:
	if game_manager == null:
		game_manager = get_tree().get_first_node_in_group("game_manager") as GameManager
		if game_manager != null and not game_manager.state_changed.is_connected(_refresh_locked_state):
			game_manager.state_changed.connect(_refresh_locked_state)
	if ingredient == null:
		name_label.text = "Ingrediente"
		return
	var locked := false
	if game_manager != null:
		locked = not game_manager.is_ingredient_unlocked(ingredient)
	if locked:
		var unlock_level := game_manager.get_unlock_level_for_ingredient(ingredient)
		name_label.text = "%s\n(Bloqueado Nv.%d)" % [ingredient.display_name, unlock_level]
		name_label.modulate = Color(1.0, 0.96, 0.82, 1.0)
	else:
		name_label.text = ingredient.display_name
		name_label.modulate = Color(1.0, 0.99, 0.96, 1.0)
	name_label.outline_modulate = Color(0.02, 0.01, 0.01, 1.0)
	name_label.outline_size = 3
	name_label.fixed_size = false
	name_label.pixel_size = 0.0035


func _build_preview() -> void:
	for child in preview_mesh.get_children():
		child.queue_free()
	preview_mesh.mesh = null
	if ingredient == null:
		_set_decor_visible(true)
		return

	var is_clean_display := _is_clean_display_item()
	_set_decor_visible(not is_clean_display)

	var tint := ingredient.color
	if is_clean_display and ingredient.category == "accessory":
		_build_accessory_preview(tint)
	elif is_clean_display and ingredient.category == "container":
		_build_bottle_preview(tint)
	else:
		match ingredient.category:
			"flower":
				_build_flower_preview(tint)
			"herb":
				_build_herb_preview(tint)
			"container":
				_build_bottle_preview(tint)
			"accessory":
				_build_accessory_preview(tint)
			_:
				_build_flower_preview(tint)


func _is_clean_display_item() -> bool:
	if ingredient == null:
		return false
	return str(ingredient.id) == "lazo_dorado" or str(ingredient.id) == "frasco_cristal" \
		or ingredient.category == "accessory" or ingredient.category == "container"


func _set_decor_visible(show_decor: bool) -> void:
	# Para accesorios/contenedores (lazo, frasco) ocultamos maceta y hojas.
	# Para flores/hierbas mantenemos la maceta, pero ocultamos las hojas estáticas
	# para evitar piezas flotantes/duplicadas (el preview procedural ya incluye hojas).
	if pot != null:
		pot.visible = show_decor
	if pot_rim != null:
		pot_rim.visible = show_decor
	if leaf_left != null:
		leaf_left.visible = false
	if leaf_right != null:
		leaf_right.visible = false
	if leaf_back != null:
		leaf_back.visible = false


func _make_material(tint: Color, roughness: float = 0.7, transparent: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = roughness
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _add_mesh(mesh: Mesh, tint: Color, local_position: Vector3, local_scale: Vector3 = Vector3.ONE, roughness: float = 0.7, transparent: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = local_position
	mi.scale = local_scale
	mi.material_override = _make_material(tint, roughness, transparent)
	preview_mesh.add_child(mi)
	return mi


func _build_flower_preview(tint: Color) -> void:
	# small stems
	for i in range(3):
		var stem := CylinderMesh.new()
		stem.top_radius = 0.012
		stem.bottom_radius = 0.015
		stem.height = 0.34
		var x := float(i - 1) * 0.07
		_add_mesh(stem, Color(0.28, 0.5, 0.28), Vector3(x, -0.02, 0.0), Vector3.ONE, 0.9)
	# leaves
	for i in range(4):
		var leaf := SphereMesh.new()
		leaf.radius = 0.07
		leaf.height = 0.14
		var angle := float(i) * PI * 0.5
		var pos := Vector3(cos(angle) * 0.11, -0.05 + float(i % 2) * 0.05, sin(angle) * 0.08)
		_add_mesh(leaf, Color(0.32, 0.62, 0.34).lerp(tint, 0.1), pos, Vector3(1.2, 0.45, 0.8), 0.9)
	# petals
	var petal_offsets := [
		Vector3(0, 0.16, 0), Vector3(0.08, 0.12, 0.03), Vector3(-0.08, 0.12, -0.02),
		Vector3(0.02, 0.12, 0.08), Vector3(-0.02, 0.12, -0.08), Vector3(0, 0.09, 0)
	]
	for i in range(petal_offsets.size()):
		var petal := SphereMesh.new()
		petal.radius = 0.075
		petal.height = 0.15
		var c := tint.lerp(Color(1.0, 0.95, 0.92), float(i) * 0.06)
		_add_mesh(petal, c, petal_offsets[i], Vector3(1.0, 0.7, 1.0), 0.75)
	# center
	var center := SphereMesh.new()
	center.radius = 0.045
	center.height = 0.09
	_add_mesh(center, Color(0.98, 0.82, 0.35), Vector3(0, 0.14, 0.01), Vector3.ONE, 0.7)


func _build_herb_preview(tint: Color) -> void:
	# bundle stems
	for i in range(5):
		var stem := CylinderMesh.new()
		stem.top_radius = 0.01
		stem.bottom_radius = 0.014
		stem.height = 0.38
		var x := float(i - 2) * 0.045
		var z := float((i % 2) - 0.5) * 0.04
		_add_mesh(stem, Color(0.34, 0.46, 0.24), Vector3(x, 0.0, z), Vector3.ONE, 0.9)
	# leaves
	for i in range(8):
		var leaf := SphereMesh.new()
		leaf.radius = 0.065
		leaf.height = 0.13
		var angle := float(i) * TAU / 8.0
		var radius := 0.09 + float(i % 3) * 0.03
		var y := 0.02 + float(i) * 0.03
		var pos := Vector3(cos(angle) * radius, y, sin(angle) * radius * 0.7)
		_add_mesh(leaf, tint.lerp(Color(0.2, 0.45, 0.2), float(i % 2) * 0.2), pos, Vector3(1.1, 0.4, 0.8), 0.88)
	# tie
	var tie := BoxMesh.new()
	tie.size = Vector3(0.14, 0.04, 0.1)
	_add_mesh(tie, Color(0.72, 0.58, 0.38), Vector3(0, -0.12, 0), Vector3.ONE, 0.85)


func _build_bottle_preview(tint: Color) -> void:
	# Clean glass bottle (no plants)
	var body := CylinderMesh.new()
	body.top_radius = 0.13
	body.bottom_radius = 0.16
	body.height = 0.34
	_add_mesh(body, tint.lerp(Color(0.9, 0.96, 1.0), 0.45), Vector3(0, -0.02, 0), Vector3.ONE, 0.12, true)
	var liquid := CylinderMesh.new()
	liquid.top_radius = 0.11
	liquid.bottom_radius = 0.135
	liquid.height = 0.2
	_add_mesh(liquid, tint, Vector3(0, -0.06, 0), Vector3.ONE, 0.2, true)
	var neck := CylinderMesh.new()
	neck.top_radius = 0.055
	neck.bottom_radius = 0.075
	neck.height = 0.14
	_add_mesh(neck, Color(0.88, 0.94, 0.98, 0.75), Vector3(0, 0.2, 0), Vector3.ONE, 0.1, true)
	var cork := CylinderMesh.new()
	cork.top_radius = 0.06
	cork.bottom_radius = 0.065
	cork.height = 0.08
	_add_mesh(cork, Color(0.62, 0.43, 0.28), Vector3(0, 0.31, 0), Vector3.ONE, 0.85)
	# glass shine
	var shine := BoxMesh.new()
	shine.size = Vector3(0.025, 0.16, 0.02)
	_add_mesh(shine, Color(1, 1, 1, 0.55), Vector3(-0.07, 0.0, 0.11), Vector3.ONE, 0.05, true)


func _build_accessory_preview(tint: Color) -> void:
	# Clean golden ribbon/bow (no plants)
	var loop_l := TorusMesh.new()
	loop_l.inner_radius = 0.035
	loop_l.outer_radius = 0.13
	_add_mesh(loop_l, tint, Vector3(-0.11, 0.06, 0), Vector3(1.0, 0.75, 0.55), 0.55)
	var loop_r := TorusMesh.new()
	loop_r.inner_radius = 0.035
	loop_r.outer_radius = 0.13
	_add_mesh(loop_r, tint, Vector3(0.11, 0.06, 0), Vector3(1.0, 0.75, 0.55), 0.55)
	# knot
	var knot := SphereMesh.new()
	knot.radius = 0.06
	knot.height = 0.12
	_add_mesh(knot, tint.lerp(Color(0.45, 0.3, 0.1), 0.25), Vector3(0, 0.06, 0), Vector3(1.0, 0.8, 1.0), 0.6)
	# tails
	for side in [-1.0, 1.0]:
		var tail := BoxMesh.new()
		tail.size = Vector3(0.08, 0.26, 0.02)
		_add_mesh(tail, tint.lerp(Color(0.95, 0.86, 0.55), 0.2), Vector3(side * 0.06, -0.12, 0), Vector3.ONE, 0.65)
	# small ribbon end cut
	for side in [-1.0, 1.0]:
		var tip := BoxMesh.new()
		tip.size = Vector3(0.08, 0.05, 0.02)
		_add_mesh(tip, tint.lerp(Color(0.95, 0.86, 0.55), 0.2), Vector3(side * 0.075, -0.26, 0), Vector3(1.0, 1.0, 1.0), 0.65)


func interact(player: PlayerController) -> String:
	if ingredient == null:
		return "Este estante todavía no tiene ingrediente."
	if game_manager != null and not game_manager.is_ingredient_unlocked(ingredient):
		var msg := game_manager.get_locked_ingredient_message(ingredient)
		game_manager.set_status(msg)
		return msg
	var block_reason := player.get_ingredient_pickup_block_reason()
	if not block_reason.is_empty():
		return block_reason
	if player.receive_ingredient(ingredient):
		return "Recogiste %s." % ingredient.display_name
	return "No se pudo recoger %s." % ingredient.display_name
