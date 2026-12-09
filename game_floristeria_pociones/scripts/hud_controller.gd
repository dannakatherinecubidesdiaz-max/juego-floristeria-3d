extends CanvasLayer
class_name HUDController

var game_manager: GameManager
var screen: Control
var order_panel: PanelContainer
var title_label: Label
var instructions_label: Label
var status_panel: PanelContainer
var order_label: Label
var hand_label: Label
var table_label: Label
var coins_label: Label
var status_label: Label
var _panel_style: StyleBoxFlat
var _status_style: StyleBoxFlat
var _ui_scale: float = 1.0


func _ready() -> void:
	game_manager = get_tree().get_first_node_in_group("game_manager") as GameManager
	_build_ui()
	get_viewport().size_changed.connect(_layout_ui)
	if game_manager != null:
		game_manager.state_changed.connect(_refresh)
	_layout_ui()
	_refresh()


func _build_ui() -> void:
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)

	order_panel = PanelContainer.new()
	_panel_style = StyleBoxFlat.new()
	_panel_style.bg_color = Color(0.16, 0.105, 0.09, 0.96)
	_panel_style.border_color = Color(0.78, 0.58, 0.39, 1.0)
	_panel_style.set_border_width_all(1)
	_panel_style.set_corner_radius_all(8)
	order_panel.add_theme_stylebox_override("panel", _panel_style)
	screen.add_child(order_panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_panel.add_child(content)
	title_label = Label.new()
	title_label.text = "FLORISTERÍA · TALLER"
	title_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.65))
	content.add_child(title_label)
	order_label = _new_label(content, Color(1.0, 0.94, 0.83))
	coins_label = _new_label(content, Color(1.0, 0.83, 0.48))
	hand_label = _new_label(content, Color(0.9, 0.96, 0.87))
	table_label = _new_label(content, Color(0.91, 0.84, 0.98))
	instructions_label = _new_label(content, Color(1.0, 0.95, 0.84))
	instructions_label.text = "Mover: WASD / flechas  ·  Interactuar: E / clic"

	status_panel = PanelContainer.new()
	status_panel.anchor_left = 0.5
	status_panel.anchor_top = 1.0
	status_panel.anchor_right = 0.5
	status_panel.anchor_bottom = 1.0
	_status_style = StyleBoxFlat.new()
	_status_style.bg_color = Color(0.16, 0.105, 0.09, 0.96)
	_status_style.border_color = Color(0.78, 0.58, 0.39, 1.0)
	_status_style.set_border_width_all(1)
	_status_style.set_corner_radius_all(8)
	_status_style.content_margin_left = 8.0
	_status_style.content_margin_right = 8.0
	_status_style.content_margin_top = 4.0
	_status_style.content_margin_bottom = 4.0
	status_panel.add_theme_stylebox_override("panel", _status_style)
	screen.add_child(status_panel)
	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.83))
	status_panel.add_child(status_label)


func _new_label(parent: VBoxContainer, color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _get_order_tag_labels(tags: PackedStringArray) -> PackedStringArray:
	var labels: PackedStringArray = []
	for tag in tags:
		match tag:
			"floral":
				labels.append("floral")
			"calm":
				labels.append("calmante")
			"scent":
				labels.append("aromático")
			"container":
				labels.append("frasco")
			"romantic":
				labels.append("romántico")
			"decorative":
				labels.append("decorativo")
			"fresh":
				labels.append("fresco")
			"sweet":
				labels.append("dulce")
			"bright":
				labels.append("brillante")
			_:
				labels.append(tag)
	return labels


func _layout_ui() -> void:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return

	_ui_scale = clampf(minf(viewport_size.x / 960.0, viewport_size.y / 600.0), 0.7, 1.0)
	var margin: float = maxf(8.0, 12.0 * _ui_scale)
	var panel_width: float = minf(390.0 * _ui_scale, viewport_size.x - margin * 2.0)
	var status_height: float = 58.0 * _ui_scale
	var panel_height: float = minf(
		292.0 * _ui_scale,
		viewport_size.y - margin * 2.0 - status_height - margin
	)
	order_panel.offset_left = margin
	order_panel.offset_top = margin
	order_panel.offset_right = margin + panel_width
	order_panel.offset_bottom = margin + panel_height

	var status_width: float = minf(700.0 * _ui_scale, viewport_size.x - margin * 2.0)
	status_panel.offset_left = -status_width * 0.5
	status_panel.offset_top = -margin - status_height
	status_panel.offset_right = status_width * 0.5
	status_panel.offset_bottom = -margin

	_panel_style.content_margin_left = 12.0 * _ui_scale
	_panel_style.content_margin_top = 8.0 * _ui_scale
	_panel_style.content_margin_right = 12.0 * _ui_scale
	_panel_style.content_margin_bottom = 8.0 * _ui_scale
	title_label.add_theme_font_size_override("font_size", maxi(13, roundi(19.0 * _ui_scale)))
	order_label.add_theme_font_size_override("font_size", maxi(12, roundi(16.0 * _ui_scale)))
	coins_label.add_theme_font_size_override("font_size", maxi(12, roundi(16.0 * _ui_scale)))
	hand_label.add_theme_font_size_override("font_size", maxi(12, roundi(14.0 * _ui_scale)))
	table_label.add_theme_font_size_override("font_size", maxi(12, roundi(14.0 * _ui_scale)))
	instructions_label.add_theme_font_size_override(
		"font_size", maxi(11, roundi(13.0 * _ui_scale))
	)
	status_label.add_theme_font_size_override("font_size", maxi(12, roundi(15.0 * _ui_scale)))


func _refresh() -> void:
	if game_manager == null or order_label == null:
		return
	var order: Dictionary = game_manager.current_order
	var tags: PackedStringArray = order.get("required_tags", PackedStringArray())
	var kind_label := "producto"
	match str(order.get("required_kind", "bouquet")):
		"bouquet":
			kind_label = "ramo"
		"potion":
			kind_label = "poción"
		"perfume":
			kind_label = "perfume"
	order_label.text = "Nivel %d/3  ·  Clientes: %d/%d  ·  Puntos: %d\nPEDIDO · %s · %s\nBusca %s · mín. %d · máx. 3 ingredientes · %d monedas" % [
		game_manager.current_level,
		game_manager.customers_served_in_level,
		game_manager.get_clients_target_for_level(),
		game_manager.points,
		kind_label,
		order.get("prompt_text", "Sin pedido"),
		", ".join(_get_order_tag_labels(tags)),
		int(order.get("required_count", 0)),
		int(order.get("reward", 0))
	]
	coins_label.text = "Dinero: %d monedas" % game_manager.coins

	if not game_manager.finished_product.is_empty():
		var product: Dictionary = game_manager.finished_product
		var product_ingredients: PackedStringArray = product.get(
			"ingredients", PackedStringArray()
		)
		hand_label.text = "Mano · %s" % product.get("display_name", "Producto")
		if not product_ingredients.is_empty():
			hand_label.text += " (%s)" % " + ".join(product_ingredients)
	elif game_manager.carried_ingredients.is_empty():
		hand_label.text = "Mano: vacía"
	else:
		var ingredient_names: PackedStringArray = []
		for ingredient in game_manager.carried_ingredients:
			ingredient_names.append(ingredient.display_name)
		hand_label.text = "Mano: %d/3 ingredientes · %s" % [
			ingredient_names.size(), " + ".join(ingredient_names)
		]

	var workbench: Workbench = get_tree().get_first_node_in_group("workbench") as Workbench
	var station_title: String = "Estación"
	var table_summary: String = "Vacía (0/3 ingredientes)"
	if workbench != null:
		station_title = workbench.get_station_title()
		table_summary = workbench.get_contents_summary()
	table_label.text = "%s · %s" % [station_title, table_summary]
	status_label.text = game_manager.status_message
