extends Area3D
class_name CounterCustomer

@export var prompt_text: String = "?Hola! ?Puedes preparar mi pedido?"
@onready var order_label: Label3D = $CustomerRig/OrderLabel
@onready var customer_rig: Node3D = $CustomerRig

var game_manager: GameManager
var _waiting_for_next_customer: bool = false
var _next_customer_timer: float = 0.0

# Entrance / waiting state
var _state: String = "seated" # "entering", "seated", "leaving_hidden"
var _path_points: Array[Vector3] = []
var _path_index: int = 0
var _walk_phase: float = 0.0
var _base_rig_pos: Vector3 = Vector3.ZERO
var _base_rig_rot: Vector3 = Vector3.ZERO
var _door_node: Node3D
var _player_node: Node3D
var _door_visuals: Array[Node3D] = []
var _door_visual_base: Array[Transform3D] = []
var _door_open_t: float = 0.0

# Leg/arm refs for simple walk swing (optional nodes)
var _leg_l: Node3D
var _leg_r: Node3D
var _shoe_l: Node3D
var _shoe_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _hand_l: Node3D
var _hand_r: Node3D
# Seated pose (authoritative rest pose)
var _seat_leg_l_pos: Vector3
var _seat_leg_r_pos: Vector3
var _seat_shoe_l_pos: Vector3
var _seat_shoe_r_pos: Vector3
var _seat_leg_l_rot: Vector3
var _seat_leg_r_rot: Vector3
var _seat_shoe_l_rot: Vector3
var _seat_shoe_r_rot: Vector3
var _seat_arm_l_pos: Vector3
var _seat_arm_r_pos: Vector3
var _seat_hand_l_pos: Vector3
var _seat_hand_r_pos: Vector3
var _seat_arm_l_rot: Vector3
var _seat_arm_r_rot: Vector3
var _seat_hand_l_rot: Vector3
var _seat_hand_r_rot: Vector3
# Current walk-animation bases (standing while entering)
var _base_leg_l_pos: Vector3
var _base_leg_r_pos: Vector3
var _base_shoe_l_pos: Vector3
var _base_shoe_r_pos: Vector3
var _base_leg_l_rot: Vector3
var _base_leg_r_rot: Vector3
var _base_shoe_l_rot: Vector3
var _base_shoe_r_rot: Vector3
var _base_arm_l_pos: Vector3
var _base_arm_r_pos: Vector3
var _base_hand_l_pos: Vector3
var _base_hand_r_pos: Vector3
var _base_arm_l_rot: Vector3
var _base_arm_r_rot: Vector3
var _base_hand_l_rot: Vector3
var _base_hand_r_rot: Vector3

const WALK_SPEED := 2.2
const OUTFIT_PARTS := ["CustomerBody", "ArmLeft", "ArmRight", "LegLeft", "LegRight"]
const SKIN_PARTS := ["CustomerHead", "CustomerFace", "CustomerNose", "HandLeft", "HandRight"]
const HAIR_PARTS := [
	"CustomerHairBack", "CustomerBangs", "CustomerPonytail", "CustomerShortHair",
	"CustomerBeard", "CustomerMustacheLeft", "CustomerMustacheRight"
]
const BOW_PARTS := ["HairBow", "HairBowLeft", "HairBowRight", "HairBowKnot"]
const ACCESSORY_PARTS := ["CustomerCollar", "CustomerBeret"]
const SHOE_PARTS := ["ShoeLeft", "ShoeRight"]

var _appearance_index: int = -1
var _base_appearance_materials: Dictionary = {}

func _ready() -> void:
	add_to_group("interactable")
	order_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	game_manager = get_tree().get_first_node_in_group("game_manager") as GameManager
	_cache_rig_parts()
	_cache_appearance_materials()
	# Center the torso over the bench and rest its base on the seat.
	_base_rig_pos = Vector3(0.0, -0.005, 1.2)
	_base_rig_rot = Vector3.ZERO
	_setup_door_visuals()
	_start_entrance()
	_refresh_customer()


func _cache_rig_parts() -> void:
	_leg_l = customer_rig.get_node_or_null("LegLeft") as Node3D
	_leg_r = customer_rig.get_node_or_null("LegRight") as Node3D
	_shoe_l = customer_rig.get_node_or_null("ShoeLeft") as Node3D
	_shoe_r = customer_rig.get_node_or_null("ShoeRight") as Node3D
	_arm_l = customer_rig.get_node_or_null("ArmLeft") as Node3D
	_arm_r = customer_rig.get_node_or_null("ArmRight") as Node3D
	_hand_l = customer_rig.get_node_or_null("HandLeft") as Node3D
	_hand_r = customer_rig.get_node_or_null("HandRight") as Node3D
	if _leg_l: _seat_leg_l_pos = _leg_l.position; _seat_leg_l_rot = _leg_l.rotation
	if _leg_r: _seat_leg_r_pos = _leg_r.position; _seat_leg_r_rot = _leg_r.rotation
	if _shoe_l: _seat_shoe_l_pos = _shoe_l.position; _seat_shoe_l_rot = _shoe_l.rotation
	if _shoe_r: _seat_shoe_r_pos = _shoe_r.position; _seat_shoe_r_rot = _shoe_r.rotation
	if _arm_l: _seat_arm_l_pos = _arm_l.position; _seat_arm_l_rot = _arm_l.rotation
	if _arm_r: _seat_arm_r_pos = _arm_r.position; _seat_arm_r_rot = _arm_r.rotation
	if _hand_l: _seat_hand_l_pos = _hand_l.position; _seat_hand_l_rot = _hand_l.rotation
	if _hand_r: _seat_hand_r_pos = _hand_r.position; _seat_hand_r_rot = _hand_r.rotation
	# Default bases are seated; entrance will switch to standing bases.
	_cache_walk_bases_from_seated()


func _cache_walk_bases_from_current() -> void:
	if _leg_l: _base_leg_l_pos = _leg_l.position; _base_leg_l_rot = _leg_l.rotation
	if _leg_r: _base_leg_r_pos = _leg_r.position; _base_leg_r_rot = _leg_r.rotation
	if _shoe_l: _base_shoe_l_pos = _shoe_l.position; _base_shoe_l_rot = _shoe_l.rotation
	if _shoe_r: _base_shoe_r_pos = _shoe_r.position; _base_shoe_r_rot = _shoe_r.rotation
	if _arm_l: _base_arm_l_pos = _arm_l.position; _base_arm_l_rot = _arm_l.rotation
	if _arm_r: _base_arm_r_pos = _arm_r.position; _base_arm_r_rot = _arm_r.rotation
	if _hand_l: _base_hand_l_pos = _hand_l.position; _base_hand_l_rot = _hand_l.rotation
	if _hand_r: _base_hand_r_pos = _hand_r.position; _base_hand_r_rot = _hand_r.rotation


func _cache_walk_bases_from_seated() -> void:
	if _leg_l: _base_leg_l_pos = _seat_leg_l_pos; _base_leg_l_rot = _seat_leg_l_rot
	if _leg_r: _base_leg_r_pos = _seat_leg_r_pos; _base_leg_r_rot = _seat_leg_r_rot
	if _shoe_l: _base_shoe_l_pos = _seat_shoe_l_pos; _base_shoe_l_rot = _seat_shoe_l_rot
	if _shoe_r: _base_shoe_r_pos = _seat_shoe_r_pos; _base_shoe_r_rot = _seat_shoe_r_rot
	if _arm_l: _base_arm_l_pos = _seat_arm_l_pos; _base_arm_l_rot = _seat_arm_l_rot
	if _arm_r: _base_arm_r_pos = _seat_arm_r_pos; _base_arm_r_rot = _seat_arm_r_rot
	if _hand_l: _base_hand_l_pos = _seat_hand_l_pos; _base_hand_l_rot = _seat_hand_l_rot
	if _hand_r: _base_hand_r_pos = _seat_hand_r_pos; _base_hand_r_rot = _seat_hand_r_rot


func _process(delta: float) -> void:
	_update_door_visual(delta)
	if _state == "entering":
		_update_entrance(delta)
		return

	if not _waiting_for_next_customer:
		return
	_next_customer_timer -= delta
	if _next_customer_timer <= 0.0:
		_waiting_for_next_customer = false
		game_manager.advance_order()
		_start_entrance()
		_refresh_customer()


func interact(player: PlayerController) -> String:
	if _waiting_for_next_customer:
		return "El siguiente cliente llegar? enseguida."
	if _state == "entering":
		return "La clienta est? entrando, espera un momento."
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
	return game_manager.status_message


func _refresh_customer() -> void:
	if game_manager == null:
		order_label.text = prompt_text
		return
	if _waiting_for_next_customer:
		order_label.text = "?Muchas gracias!"
		return
	var order_name: String = str(game_manager.current_order.get("prompt_text", "Pedido"))
	if _state == "entering":
		order_label.text = "..."
		return
	order_label.text = "%s\n%s" % [prompt_text, order_name]


func _start_entrance() -> void:
	_apply_next_appearance()
	# Build a path in world space: outside front door -> inside door -> aisle -> side of seat -> seat.
	var seat_world := global_transform * _base_rig_pos
	# Door opening is around world x=0, z~8.7. Outside is z>9.2. Keep clear of walls/counter/bench.
	var p_outside := Vector3(0.0, 0.0, 10.8)
	var p_door := Vector3(0.0, 0.0, 8.85)
	var p_inside := Vector3(0.0, 0.0, 7.1)
	var p_aisle := Vector3(seat_world.x - 2.0, 0.0, 5.2)
	var p_side := Vector3(seat_world.x - 1.4, 0.0, seat_world.z + 0.2)
	var p_near := Vector3(seat_world.x, 0.0, seat_world.z)
	_path_points = [p_outside, p_door, p_inside, p_aisle, p_side, p_near]
	_path_index = 0
	_state = "entering"
	_walk_phase = 0.0
	# Place rig at outside point (convert to local)
	customer_rig.global_position = p_outside
	_face_toward(_path_points[1])
	_apply_standing_walk_pose()
	_set_walk_pose(0.0)
	_refresh_customer()


func _cache_appearance_materials() -> void:
	for part_name in OUTFIT_PARTS + SKIN_PARTS + HAIR_PARTS + BOW_PARTS + ACCESSORY_PARTS + SHOE_PARTS:
		var mesh := customer_rig.get_node_or_null(part_name) as MeshInstance3D
		if mesh == null:
			push_error("Missing customer appearance mesh: %s" % part_name)
			continue
		var material := mesh.material_override as StandardMaterial3D
		if material == null:
			push_error("Missing customer appearance material: %s" % part_name)
			continue
		_base_appearance_materials[part_name] = material


func _apply_next_appearance() -> void:
	_appearance_index = (_appearance_index + 1) % 8
	match _appearance_index:
		0:
			_set_customer_appearance(
				Color(0.72, 0.62, 0.84), Color(0.95, 0.8, 0.68), Color(0.36, 0.24, 0.17),
				Color(0.95, 0.68, 0.76), Color(0.62, 0.42, 0.38),
				true, true, false, true, false, false, false
			)
		1:
			_set_customer_appearance(
				Color(0.45, 0.58, 0.43), Color(0.68, 0.45, 0.34), Color(0.17, 0.13, 0.12),
				Color(0.88, 0.66, 0.34), Color(0.33, 0.25, 0.2),
				false, false, true, true, false, false, true
			)
		2:
			_set_customer_appearance(
				Color(0.45, 0.58, 0.43), Color(0.95, 0.78, 0.67), Color(0.3, 0.2, 0.14),
				Color(0.91, 0.75, 0.48), Color(0.55, 0.36, 0.28),
				false, true, true, true, false, false, false
			)
		3:
			_set_customer_appearance(
				Color(0.4, 0.57, 0.7), Color(0.88, 0.66, 0.51), Color(0.18, 0.16, 0.15),
				Color(0.91, 0.79, 0.57), Color(0.3, 0.31, 0.35),
				false, false, false, false, true, false, true
			)
		4:
			_set_customer_appearance(
				Color(0.43, 0.6, 0.73), Color(0.88, 0.66, 0.52), Color(0.2, 0.23, 0.3),
				Color(0.91, 0.79, 0.57), Color(0.32, 0.34, 0.4),
				false, false, false, true, false, false, false
			)
		5:
			_set_customer_appearance(
				Color(0.69, 0.37, 0.27), Color(0.82, 0.58, 0.43), Color(0.27, 0.19, 0.15),
				Color(0.91, 0.68, 0.3), Color(0.34, 0.23, 0.18),
				false, false, false, false, true, true, false
			)
		6:
			_set_customer_appearance(
				Color(0.73, 0.39, 0.28), Color(0.98, 0.76, 0.61), Color(0.55, 0.28, 0.18),
				Color(0.91, 0.68, 0.3), Color(0.39, 0.25, 0.2),
				false, true, false, true, false, false, false
			)
		7:
			_set_customer_appearance(
				Color(0.68, 0.58, 0.42), Color(0.73, 0.5, 0.38), Color(0.42, 0.27, 0.16),
				Color(0.46, 0.59, 0.44), Color(0.35, 0.25, 0.19),
				false, false, true, false, true, false, false
			)


func _set_customer_appearance(
	outfit_color: Color,
	skin_color: Color,
	hair_color: Color,
	accent_color: Color,
	shoe_color: Color,
	show_bow: bool,
	show_ponytail: bool,
	show_beret: bool,
	show_bangs: bool,
	show_short_hair: bool,
	show_beard: bool,
	show_mustache: bool
) -> void:
	_tint_appearance_parts(OUTFIT_PARTS, outfit_color)
	_tint_appearance_parts(SKIN_PARTS, skin_color)
	_tint_appearance_parts(HAIR_PARTS, hair_color)
	_tint_appearance_parts(BOW_PARTS, accent_color)
	_tint_appearance_parts(ACCESSORY_PARTS, accent_color)
	_tint_appearance_parts(SHOE_PARTS, shoe_color)
	var body := customer_rig.get_node("CustomerBody") as MeshInstance3D
	body.scale.x = 1.08 if _appearance_index % 2 == 1 else 1.0
	for part_name in BOW_PARTS:
		(customer_rig.get_node(part_name) as MeshInstance3D).visible = show_bow
	(customer_rig.get_node("CustomerPonytail") as MeshInstance3D).visible = show_ponytail
	(customer_rig.get_node("CustomerBeret") as MeshInstance3D).visible = show_beret
	(customer_rig.get_node("CustomerBangs") as MeshInstance3D).visible = show_bangs
	(customer_rig.get_node("CustomerShortHair") as MeshInstance3D).visible = show_short_hair
	(customer_rig.get_node("CustomerBeard") as MeshInstance3D).visible = show_beard
	(customer_rig.get_node("CustomerMustacheLeft") as MeshInstance3D).visible = show_mustache
	(customer_rig.get_node("CustomerMustacheRight") as MeshInstance3D).visible = show_mustache


func _tint_appearance_parts(part_names: Array, tint: Color) -> void:
	for part_name in part_names:
		var mesh := customer_rig.get_node_or_null(part_name) as MeshInstance3D
		var base_material := _base_appearance_materials.get(part_name) as StandardMaterial3D
		if mesh == null or base_material == null:
			push_error("Cannot tint customer appearance mesh: %s" % part_name)
			continue
		var tinted_material := base_material.duplicate() as StandardMaterial3D
		tinted_material.albedo_color = tint
		mesh.material_override = tinted_material


func _update_entrance(delta: float) -> void:
	if _path_index >= _path_points.size():
		_finish_entrance()
		return
	var target: Vector3 = _path_points[_path_index]
	var current := customer_rig.global_position
	var to_target := target - current
	to_target.y = 0.0
	var dist := to_target.length()
	if dist < 0.05:
		_path_index += 1
		if _path_index >= _path_points.size():
			_finish_entrance()
		return
	var step: float = minf(dist, WALK_SPEED * delta)
	var dir := to_target / dist
	customer_rig.global_position = current + dir * step
	# Keep movement grounded on floor.
	customer_rig.global_position.y = 0.0
	# Face movement direction; on final approach, smoothly turn toward counter/attention (-Z).
	if _path_index >= _path_points.size() - 1:
		var current_yaw := customer_rig.global_rotation.y
		customer_rig.global_rotation = Vector3(0.0, lerp_angle(current_yaw, 0.0, 1.0 - exp(-4.0 * delta)), 0.0)
	else:
		_face_toward(target)
	# Walk cycle proportional to actual displacement speed.
	var speed_ratio := clampf((step / maxf(delta, 0.0001)) / WALK_SPEED, 0.0, 1.0)
	_walk_phase = wrapf(_walk_phase + delta * (3.0 + speed_ratio * 7.0), 0.0, TAU)
	_set_walk_pose(sin(_walk_phase) * speed_ratio)


func _finish_entrance() -> void:
	_state = "seated"
	# Snap to exact seat pose and face the counter/attention area (-Z).
	customer_rig.position = _base_rig_pos
	customer_rig.rotation = _base_rig_rot
	customer_rig.rotation.y = 0.0
	_restore_seated_pose()
	_refresh_customer()


func _apply_standing_walk_pose() -> void:
	# Temporary upright pose for walking (keeps parts connected). Seated base pose is restored on arrival.
	# Legs/shoes: straight, grounded (shoe bottom ~ y=0).
	if _leg_l:
		_leg_l.position = Vector3(-0.12, 0.395, 0.65)
		_leg_l.rotation = Vector3(0.0, 0.0, 0.0)
	if _leg_r:
		_leg_r.position = Vector3(0.12, 0.395, 0.65)
		_leg_r.rotation = Vector3(0.0, 0.0, 0.0)
	if _shoe_l:
		_shoe_l.position = Vector3(-0.12, 0.05, 0.65)
		_shoe_l.rotation = Vector3(0.0, 0.0, 0.0)
	if _shoe_r:
		_shoe_r.position = Vector3(0.12, 0.05, 0.65)
		_shoe_r.rotation = Vector3(0.0, 0.0, 0.0)
	# Arms/hands: relaxed at sides, connected to torso.
	if _arm_l:
		_arm_l.position = Vector3(-0.36, 0.96, 0.62)
		_arm_l.rotation = Vector3(0.18, 0.0, 0.24)
	if _arm_r:
		_arm_r.position = Vector3(0.36, 0.96, 0.62)
		_arm_r.rotation = Vector3(0.18, 0.0, -0.24)
	if _hand_l:
		_hand_l.position = Vector3(-0.43, 0.77, 0.56)
		_hand_l.rotation = Vector3(0.0, 0.0, 0.0)
	if _hand_r:
		_hand_r.position = Vector3(0.43, 0.77, 0.56)
		_hand_r.rotation = Vector3(0.0, 0.0, 0.0)
	# Re-cache standing as walk base by updating base refs used by _set_walk_pose
	_cache_walk_bases_from_current()


func _face_toward(world_target: Vector3) -> void:
	var to_target := world_target - customer_rig.global_position
	to_target.y = 0.0
	if to_target.length_squared() < 0.0001:
		return
	# Model front faces local -Z (same convention as the player).
	var target_yaw := atan2(-to_target.x, -to_target.z)
	var current_yaw := customer_rig.global_rotation.y
	customer_rig.global_rotation = Vector3(0.0, lerp_angle(current_yaw, target_yaw, 0.18), 0.0)


func _set_walk_pose(swing: float) -> void:
	# swing 0 => neutral (also used for seated reset before restore)
	var amp := 0.45
	var s := swing * amp
	# Slight body bob (rig stays grounded; only local child offsets move)
	customer_rig.position.y = _base_rig_pos.y
	if _leg_l:
		_leg_l.position = _base_leg_l_pos + Vector3(0.0, maxf(0.0, s) * 0.01, s * 0.06)
		_leg_l.rotation = _base_leg_l_rot + Vector3(s * 0.55, 0.0, 0.0)
	if _leg_r:
		_leg_r.position = _base_leg_r_pos + Vector3(0.0, maxf(0.0, -s) * 0.01, -s * 0.06)
		_leg_r.rotation = _base_leg_r_rot + Vector3(-s * 0.55, 0.0, 0.0)
	if _shoe_l:
		var leg_swing_l := s * 0.55
		_shoe_l.position = _base_shoe_l_pos + Vector3(
			0.0,
			maxf(0.0, s) * 0.01 + 0.3 * (1.0 - cos(leg_swing_l)),
			s * 0.06 - 0.3 * sin(leg_swing_l)
		)
		_shoe_l.rotation = _base_shoe_l_rot + Vector3(s * 0.25, 0.0, 0.0)
	if _shoe_r:
		var leg_swing_r := -s * 0.55
		_shoe_r.position = _base_shoe_r_pos + Vector3(
			0.0,
			maxf(0.0, -s) * 0.01 + 0.3 * (1.0 - cos(leg_swing_r)),
			-s * 0.06 - 0.3 * sin(leg_swing_r)
		)
		_shoe_r.rotation = _base_shoe_r_rot + Vector3(-s * 0.25, 0.0, 0.0)
	if _arm_l:
		_arm_l.rotation = _base_arm_l_rot + Vector3(-s * 0.25, 0.0, 0.0)
		_arm_l.position = _base_arm_l_pos + Vector3(0.0, 0.0, -s * 0.02)
	if _arm_r:
		_arm_r.rotation = _base_arm_r_rot + Vector3(s * 0.25, 0.0, 0.0)
		_arm_r.position = _base_arm_r_pos + Vector3(0.0, 0.0, s * 0.02)
	if _hand_l:
		_hand_l.position = _base_hand_l_pos + Vector3(0.0, 0.0, -s * 0.03)
	if _hand_r:
		_hand_r.position = _base_hand_r_pos + Vector3(0.0, 0.0, s * 0.03)


func _restore_seated_pose() -> void:
	# Ensure exact seated base pose (no walk offsets)
	if _leg_l: _leg_l.position = _seat_leg_l_pos; _leg_l.rotation = _seat_leg_l_rot
	if _leg_r: _leg_r.position = _seat_leg_r_pos; _leg_r.rotation = _seat_leg_r_rot
	if _shoe_l: _shoe_l.position = _seat_shoe_l_pos; _shoe_l.rotation = _seat_shoe_l_rot
	if _shoe_r: _shoe_r.position = _seat_shoe_r_pos; _shoe_r.rotation = _seat_shoe_r_rot
	if _arm_l: _arm_l.position = _seat_arm_l_pos; _arm_l.rotation = _seat_arm_l_rot
	if _arm_r: _arm_r.position = _seat_arm_r_pos; _arm_r.rotation = _seat_arm_r_rot
	if _hand_l: _hand_l.position = _seat_hand_l_pos; _hand_l.rotation = _seat_hand_l_rot
	if _hand_r: _hand_r.position = _seat_hand_r_pos; _hand_r.rotation = _seat_hand_r_rot
	_cache_walk_bases_from_seated()


func _setup_door_visuals() -> void:
	_door_node = get_tree().current_scene.find_child("EntryDoor", true, false) as Node3D
	_player_node = get_tree().current_scene.find_child("Player", true, false) as Node3D
	_door_visuals.clear()
	_door_visual_base.clear()
	if _door_node == null:
		return
	# Animate only visual children (not collision) so the customer can pass through the opening during entrance.
	for child in _door_node.get_children():
		var n := child as Node3D
		if n == null:
			continue
		if n is CollisionShape3D or n is StaticBody3D:
			continue
		_door_visuals.append(n)
		_door_visual_base.append(n.transform)
	_apply_door_open(0.0)


func _update_door_visual(delta: float) -> void:
	if _door_node == null or _door_visuals.is_empty():
		return
	var near_door := false
	if _state == "entering":
		# Open when near the doorway, close after passing inside.
		var z := customer_rig.global_position.z
		near_door = absf(customer_rig.global_position.x) < 1.3 and z > 7.0 and z < 10.8
	if _player_node != null:
		var player_z := _player_node.global_position.z
		near_door = near_door or (
			absf(_player_node.global_position.x) < 1.3 and player_z > 7.0 and player_z < 10.8
		)
	var target := 1.0 if near_door else 0.0
	_door_open_t = lerpf(_door_open_t, target, 1.0 - exp(-6.0 * delta))
	_apply_door_open(_door_open_t)


func _apply_door_open(t: float) -> void:
	# Slide visuals to the side and slightly inward to suggest opening; collision remains unchanged.
	var offset := Vector3(-1.15 * t, 0.0, -0.08 * t)
	var rot := Vector3(0.0, 0.35 * t, 0.0)
	for i in range(_door_visuals.size()):
		var n := _door_visuals[i]
		var base: Transform3D = _door_visual_base[i]
		var target_transform := base
		target_transform.origin = base.origin + offset
		target_transform.basis = Basis.from_euler(base.basis.get_euler() + rot) 
		n.transform = target_transform

