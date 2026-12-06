extends CanvasLayer

var bg: ColorRect
var recipe_list_vbox: VBoxContainer
var right_title_label: Label
var enlarged_icon_rect: TextureRect
var req_list_vbox: VBoxContainer
var desc_label: Label
var craft_btn: Button

var all_recipes: Array[Dictionary] = []
var selected_index: int = 0
var recipe_buttons: Array[Button] = []
var _last_craft_click_msec: int = 0

func _ready() -> void:
	layer = 110
	for child in get_children():
		child.queue_free()
		
	_compile_recipe_catalog()
	_build_eco_station_ui()
	close_crafting()

func _compile_recipe_catalog() -> void:
	all_recipes.clear()
	for mode_key in ["recycle", "upcycle"]:
		if GlobalTracker.CRAFTING_RECIPES.has(mode_key):
			var mode_dict: Dictionary = GlobalTracker.CRAFTING_RECIPES[mode_key]
			for rec_id in mode_dict.keys():
				all_recipes.append({
					"mode": mode_key,
					"id": rec_id
				})

func _build_eco_station_ui() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	
	bg = ColorRect.new()
	bg.name = "Background"
	bg.color = Color(0.04, 0.05, 0.06, 0.72)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	var win_panel = PanelContainer.new()
	var win_w: float = clamp(vp_size.x * 0.74, 700.0, 860.0)
	var win_h: float = clamp(vp_size.y * 0.82, 470.0, 560.0)
	win_panel.size = Vector2(win_w, win_h)
	win_panel.position = (vp_size - win_panel.size) * 0.5
	win_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	bg.add_child(win_panel)
	
	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 6)
	win_panel.add_child(main_vbox)
	
	# --- TOP HEADER BAR ---
	var header_margin = MarginContainer.new()
	header_margin.add_theme_constant_override("margin_left", 16)
	header_margin.add_theme_constant_override("margin_right", 10)
	header_margin.add_theme_constant_override("margin_top", 6)
	header_margin.add_theme_constant_override("margin_bottom", 4)
	main_vbox.add_child(header_margin)
	
	var header_hbox = HBoxContainer.new()
	header_margin.add_child(header_hbox)
	
	var title_lbl = Label.new()
	title_lbl.text = "ECO-STATION WORKBENCH"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.self_modulate = Color(0.98, 0.88, 0.58)
	title_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	title_lbl.add_theme_constant_override("outline_size", 4)
	header_hbox.add_child(title_lbl)
	
	var close_x_btn = Button.new()
	close_x_btn.text = "X"
	close_x_btn.custom_minimum_size = Vector2(40, 34)
	close_x_btn.add_theme_font_size_override("font_size", 16)
	GlobalTracker.apply_pixel_button(close_x_btn, "danger")
	close_x_btn.pressed.connect(close_crafting)
	header_hbox.add_child(close_x_btn)
	
	main_vbox.add_child(HSeparator.new())
	
	# --- BODY SPLIT: LEFT LIST (48x48 ICON + NAME) | RIGHT DETAILS ---
	var body_hbox = HBoxContainer.new()
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 10)
	main_vbox.add_child(body_hbox)
	
	# LEFT SIDE: Craftable Items List
	var left_margin = MarginContainer.new()
	left_margin.custom_minimum_size = Vector2(win_w * 0.38, 0)
	left_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_margin.add_theme_constant_override("margin_left", 10)
	left_margin.add_theme_constant_override("margin_right", 4)
	left_margin.add_theme_constant_override("margin_top", 8)
	left_margin.add_theme_constant_override("margin_bottom", 8)
	body_hbox.add_child(left_margin)
	
	var left_inset = PanelContainer.new()
	left_inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_inset.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_inset.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	left_margin.add_child(left_inset)
	
	var left_scroll = ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_inset.add_child(left_scroll)
	
	recipe_list_vbox = VBoxContainer.new()
	recipe_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_list_vbox.add_theme_constant_override("separation", 8)
	left_scroll.add_child(recipe_list_vbox)
	
	recipe_buttons.clear()
	for i in range(all_recipes.size()):
		var entry = all_recipes[i]
		var rec_data: Dictionary = GlobalTracker.CRAFTING_RECIPES[entry["mode"]][entry["id"]]
		var btn = _create_left_recipe_button(rec_data["name"], str(rec_data["output_item"]), i)
		recipe_list_vbox.add_child(btn)
		recipe_buttons.append(btn)
		
	# RIGHT SIDE: Item Title -> Enlarged Image -> Requirements -> Scrollable Description -> Right-Aligned Craft Button
	var right_margin = MarginContainer.new()
	right_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_margin.add_theme_constant_override("margin_left", 4)
	right_margin.add_theme_constant_override("margin_right", 12)
	right_margin.add_theme_constant_override("margin_top", 8)
	right_margin.add_theme_constant_override("margin_bottom", 8)
	body_hbox.add_child(right_margin)
	
	var right_vbox = VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 8)
	right_margin.add_child(right_vbox)
	
	# 1. Top-Center Item Name
	right_title_label = Label.new()
	right_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_title_label.add_theme_font_size_override("font_size", 21)
	right_title_label.self_modulate = Color(1.0, 0.92, 0.58)
	right_title_label.add_theme_color_override("font_outline_color", Color.BLACK)
	right_title_label.add_theme_constant_override("outline_size", 4)
	right_vbox.add_child(right_title_label)
	
	# 2. Enlarged Image of the Item (Centered 88x88 Framed Preview)
	var preview_center = CenterContainer.new()
	right_vbox.add_child(preview_center)
	
	var preview_frame = PanelContainer.new()
	preview_frame.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("slot_selected"))
	preview_center.add_child(preview_frame)
	
	enlarged_icon_rect = TextureRect.new()
	enlarged_icon_rect.custom_minimum_size = Vector2(88, 88)
	enlarged_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	enlarged_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	enlarged_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_frame.add_child(enlarged_icon_rect)
	
	# 3. Requirements Section (28x28 Icon on Left + Material Name + Owned/Required Fraction on Right)
	var req_header = Label.new()
	req_header.text = "REQUIRED MATERIALS:"
	req_header.add_theme_font_size_override("font_size", 14)
	req_header.self_modulate = Color(0.76, 0.90, 0.76)
	right_vbox.add_child(req_header)
	
	var req_panel = PanelContainer.new()
	req_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	right_vbox.add_child(req_panel)
	
	req_list_vbox = VBoxContainer.new()
	req_list_vbox.add_theme_constant_override("separation", 6)
	req_panel.add_child(req_list_vbox)
	
	# 4. Scrollable Description Box
	var desc_panel = PanelContainer.new()
	desc_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	right_vbox.add_child(desc_panel)
	
	var desc_scroll = ScrollContainer.new()
	desc_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_panel.add_child(desc_scroll)
	
	desc_label = Label.new()
	desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_font_size_override("font_size", 14)
	desc_label.self_modulate = Color(0.90, 0.92, 0.88)
	desc_scroll.add_child(desc_label)
	
	# 5. Separate Craft Button Aligned Underneath to the Right
	var bottom_action_hbox = HBoxContainer.new()
	bottom_action_hbox.alignment = BoxContainer.ALIGNMENT_END
	right_vbox.add_child(bottom_action_hbox)
	
	craft_btn = Button.new()
	craft_btn.custom_minimum_size = Vector2(190, 42)
	craft_btn.add_theme_font_size_override("font_size", 16)
	GlobalTracker.apply_pixel_button(craft_btn, "green")
	craft_btn.pressed.connect(_on_craft_pressed)
	bottom_action_hbox.add_child(craft_btn)

func _create_left_recipe_button(item_title: String, output_id: String, idx: int) -> Button:
	var btn = Button.new()
	btn.custom_minimum_size = Vector2(0, 64)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GlobalTracker.apply_pixel_button(btn, "wood")
	
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)
	
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hbox)
	
	var icon_rect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(48, 48)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.texture = GlobalTracker.get_item_icon(output_id)
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(icon_rect)
	
	var name_lbl = Label.new()
	name_lbl.text = item_title
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	name_lbl.add_theme_constant_override("outline_size", 3)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(name_lbl)
	
	btn.pressed.connect(func(): _select_recipe(idx))
	return btn

func _select_recipe(idx: int) -> void:
	if idx < 0 or idx >= all_recipes.size():
		return
	selected_index = idx
	
	for i in range(recipe_buttons.size()):
		var accent_mode: String = "green" if i == selected_index else "wood"
		GlobalTracker.apply_pixel_button(recipe_buttons[i], accent_mode)
		
	var entry = all_recipes[selected_index]
	var info: Dictionary = GlobalTracker.get_recipe_info(entry["mode"], entry["id"])
	if info.is_empty():
		return
		
	right_title_label.text = str(info["name"]).to_upper()
	enlarged_icon_rect.texture = GlobalTracker.get_item_icon(str(info["output_item"]))
	desc_label.text = str(info["description"])
	
	for child in req_list_vbox.get_children():
		child.queue_free()
		
	var mat_list: Array = info["materials_list"]
	for mat_entry in mat_list:
		var mat_id: String = str(mat_entry["material"])
		var owned_qty: int = int(mat_entry["owned"])
		var needed_qty: int = int(mat_entry["needed"])
		var has_enough: bool = bool(mat_entry["has_enough"])
		
		var row_hbox = HBoxContainer.new()
		row_hbox.add_theme_constant_override("separation", 10)
		
		var mat_icon = TextureRect.new()
		mat_icon.custom_minimum_size = Vector2(28, 28)
		mat_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mat_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mat_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mat_icon.texture = GlobalTracker.get_item_icon(mat_id)
		row_hbox.add_child(mat_icon)
		
		var mat_name_lbl = Label.new()
		mat_name_lbl.text = mat_id.capitalize().replace("_", " ")
		mat_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mat_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mat_name_lbl.add_theme_font_size_override("font_size", 15)
		row_hbox.add_child(mat_name_lbl)
		
		var frac_lbl = Label.new()
		frac_lbl.text = str(owned_qty) + " / " + str(needed_qty)
		frac_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		frac_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frac_lbl.add_theme_font_size_override("font_size", 16)
		frac_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		frac_lbl.add_theme_constant_override("outline_size", 3)
		frac_lbl.self_modulate = Color(0.52, 0.96, 0.52) if has_enough else Color(0.96, 0.44, 0.40)
		row_hbox.add_child(frac_lbl)
		
		req_list_vbox.add_child(row_hbox)
		
	var can_make: bool = bool(info["can_craft"])
	craft_btn.disabled = not can_make
	if can_make:
		craft_btn.text = "CRAFT ITEM"
	else:
		craft_btn.text = "MISSING MATERIALS"

func _on_craft_pressed() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_craft_click_msec < 260:
		return
	_last_craft_click_msec = now
	
	if selected_index < 0 or selected_index >= all_recipes.size():
		return
	var entry = all_recipes[selected_index]
	var info: Dictionary = GlobalTracker.get_recipe_info(entry["mode"], entry["id"])
	
	if GlobalTracker.execute_craft(entry["mode"], entry["id"]):
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("craft_tool")
		DialogueManager.show_loot_toast(str(info["output_item"]), int(info["output_qty"]), "Crafted")
		_select_recipe(selected_index)

func open_crafting() -> void:
	bg.show()
	_select_recipe(selected_index)

func close_crafting() -> void:
	if bg:
		bg.hide()
