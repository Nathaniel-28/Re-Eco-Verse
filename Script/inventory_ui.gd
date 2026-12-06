extends CanvasLayer

var bg: Control
var slot_Buttons: Array[PanelContainer] = []
var prompt_label: Label
var details_vbox: VBoxContainer
var preview_icon: TextureRect
var item_title_label: Label
var item_desc_label: Label
var use_btn: Button # Button to activate the garbage bag
var selected_slot_idx: int = -1

const TOTAL_SLOTS: int = 16

const ITEM_DESCRIPTIONS: Dictionary = {
	"seedling": "Deep-rooted native plant seedling used to stabilize bare soil and protect Barangay Sinalhan's riverbank against erosion.",
	"compost": "Nutrient-rich organic soil conditioner crafted from Dried Leaves and Fruit Peels. Helps soil absorb rainwater like a sponge.",
	"eco_brick": "A PET plastic bottle packed tightly with non-biodegradable plastic wrappers. Used to build Public Segregation Bin stations.",
	"water_filter": "Upcycled multi-layer water filter made with plastic bottles, fine sand, and charcoal.",
	"trash_scoop": "Heavy-duty scoop net crafted from bamboo poles, an old fishing net, and plastic bottles. Used to dredge clogged drainage canals.",
	"plastic_bottle": "Recyclable PET plastic bottle collected from the streets. Used for Eco-Bricks, Water Filters, and Trash Scoops.",
	"plastic_wrapper": "Residual single-use plastic wrapper. Pack 5 of these into a Plastic Bottle at the Eco-Station to craft an Eco-Brick.",
	"crumpled_paper": "Recyclable paper waste collected from street litter.",
	"carton": "Recyclable cardboard carton collected from street litter.",
	"dried_leaves": "Biodegradable yard waste. Combine 3x Dried Leaves with 2x Fruit Peels at the Eco-Station to craft Organic Compost.",
	"fruit_peels": "Biodegradable kitchen scraps. Combine with Dried Leaves at the Eco-Station to craft Organic Compost.",
	"charcoal": "Activated carbon material obtained from household eco-tasks. Used to filter impurities in an Improvised Water Filter.",
	"fine_sand": "Natural filtration sand obtained from Lola There. Used to trap suspended mud particles in an Improvised Water Filter.",
	"bamboo_pole": "Sturdy bamboo poles obtained from Father. Used as handles for the Heavy-Duty Trash Scoop.",
	"old_fishing_net": "Reclaimed fishing net obtained from Leo. Used to weave the Heavy-Duty Trash Scoop.",
	"garbage_bag": "Heavy-duty collection bag. Click USE to open Carry On Items and unlock a segregation partition."
}

func _ready() -> void:
	layer = 110
	_build_inventory_ui()
	close_inventory()

func _build_inventory_ui() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	
	bg = get_node_or_null("Background") as Control
	if bg == null:
		var color_bg = ColorRect.new()
		color_bg.name = "Background"
		color_bg.color = Color(0.04, 0.05, 0.06, 0.72)
		add_child(color_bg)
		bg = color_bg
	else:
		for child in bg.get_children():
			child.queue_free()
		if bg is ColorRect:
			bg.color = Color(0.04, 0.05, 0.06, 0.72)
			
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not bg.visibility_changed.is_connected(_on_bg_visibility_changed):
		bg.visibility_changed.connect(_on_bg_visibility_changed)
		
	var win_panel = PanelContainer.new()
	var win_size := Vector2(700, 456)
	win_panel.size = win_size
	win_panel.position = (vp_size - win_size) * 0.5
	win_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	bg.add_child(win_panel)
	
	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 6)
	win_panel.add_child(main_vbox)
	
	var header_margin = MarginContainer.new()
	header_margin.add_theme_constant_override("margin_left", 14)
	header_margin.add_theme_constant_override("margin_right", 10)
	header_margin.add_theme_constant_override("margin_top", 6)
	header_margin.add_theme_constant_override("margin_bottom", 4)
	main_vbox.add_child(header_margin)
	
	var header_hbox = HBoxContainer.new()
	header_margin.add_child(header_hbox)
	
	var title_lbl = Label.new()
	title_lbl.text = "Backpack"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.self_modulate = Color(0.98, 0.88, 0.58)
	title_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	title_lbl.add_theme_constant_override("outline_size", 4)
	header_hbox.add_child(title_lbl)
	
	var close_btn = Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(40, 34)
	close_btn.add_theme_font_size_override("font_size", 16)
	GlobalTracker.apply_pixel_button(close_btn, "danger")
	close_btn.pressed.connect(close_inventory)
	header_hbox.add_child(close_btn)
	
	main_vbox.add_child(HSeparator.new())
	
	var body_hbox = HBoxContainer.new()
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 10)
	main_vbox.add_child(body_hbox)
	
	var left_margin = MarginContainer.new()
	left_margin.add_theme_constant_override("margin_left", 14)
	left_margin.add_theme_constant_override("margin_right", 8)
	left_margin.add_theme_constant_override("margin_top", 10)
	left_margin.add_theme_constant_override("margin_bottom", 10)
	body_hbox.add_child(left_margin)
	
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	left_margin.add_child(grid)
	
	slot_Buttons.clear()
	for i in range(TOTAL_SLOTS):
		var slot_panel = _create_inventory_slot(i)
		grid.add_child(slot_panel)
		slot_Buttons.append(slot_panel)
		
	var right_margin = MarginContainer.new()
	right_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_margin.add_theme_constant_override("margin_left", 4)
	right_margin.add_theme_constant_override("margin_right", 14)
	right_margin.add_theme_constant_override("margin_top", 10)
	right_margin.add_theme_constant_override("margin_bottom", 10)
	body_hbox.add_child(right_margin)
	
	var inspector_frame = PanelContainer.new()
	inspector_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector_frame.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	right_margin.add_child(inspector_frame)
	
	prompt_label = Label.new()
	prompt_label.text = "Select an Item Slot"
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prompt_label.add_theme_font_size_override("font_size", 18)
	prompt_label.self_modulate = Color(0.68, 0.75, 0.70)
	inspector_frame.add_child(prompt_label)
	
	details_vbox = VBoxContainer.new()
	details_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	details_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_vbox.add_theme_constant_override("separation", 12)
	details_vbox.hide()
	inspector_frame.add_child(details_vbox)
	
	var icon_center = CenterContainer.new()
	details_vbox.add_child(icon_center)
	
	var preview_box = PanelContainer.new()
	preview_box.custom_minimum_size = Vector2(96, 96)
	preview_box.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("slot_selected"))
	icon_center.add_child(preview_box)
	
	preview_icon = TextureRect.new()
	preview_icon.custom_minimum_size = Vector2(76, 76)
	preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_box.add_child(preview_icon)
	
	item_title_label = Label.new()
	item_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_title_label.add_theme_font_size_override("font_size", 20)
	item_title_label.self_modulate = Color(1.0, 0.92, 0.58)
	item_title_label.add_theme_color_override("font_outline_color", Color.BLACK)
	item_title_label.add_theme_constant_override("outline_size", 3)
	details_vbox.add_child(item_title_label)
	
	details_vbox.add_child(HSeparator.new())
	
	var desc_scroll = ScrollContainer.new()
	desc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_vbox.add_child(desc_scroll)
	
	item_desc_label = Label.new()
	item_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	item_desc_label.add_theme_font_size_override("font_size", 14)
	item_desc_label.self_modulate = Color(0.90, 0.92, 0.88)
	item_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_scroll.add_child(item_desc_label)
	
	use_btn = Button.new()
	use_btn.text = "USE"
	use_btn.custom_minimum_size = Vector2(160, 40)
	use_btn.add_theme_font_size_override("font_size", 16)
	GlobalTracker.apply_pixel_button(use_btn, "green")
	use_btn.pressed.connect(_on_use_item_pressed)
	details_vbox.add_child(use_btn)

func _create_inventory_slot(slot_idx: int) -> PanelContainer:
	var slot = PanelContainer.new()
	slot.custom_minimum_size = Vector2(72, 72)
	slot.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("slot_normal"))
	
	var holder = Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(holder)
	
	var icon = TextureRect.new()
	icon.name = "ItemIcon"
	icon.custom_minimum_size = Vector2(48, 48)
	icon.size = Vector2(48, 48)
	icon.position = Vector2(5, 3)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.hide()
	holder.add_child(icon)
	
	var qty = Label.new()
	qty.name = "QuantityLabel"
	qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qty.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	qty.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	qty.offset_right = -2
	qty.offset_bottom = 0
	qty.add_theme_font_size_override("font_size", 14)
	qty.add_theme_color_override("font_outline_color", Color.BLACK)
	qty.add_theme_constant_override("outline_size", 4)
	qty.self_modulate = Color(1.0, 0.94, 0.58)
	qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qty.hide()
	holder.add_child(qty)
	
	slot.set_meta("item_name", "")
	slot.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var item_id: String = str(slot.get_meta("item_name", ""))
			if item_id != "":
				_select_slot(slot_idx, item_id, true)
	)
	return slot

func _on_bg_visibility_changed() -> void:
	if bg and bg.visible:
		update_inventory_ui()

func open_inventory() -> void:
	if bg:
		bg.show() 

func close_inventory() -> void:
	if bg:
		bg.hide()

func toggle_inventory() -> void:
	if bg:
		if bg.visible:
			close_inventory()
		else:
			open_inventory()

func update_inventory() -> void:
	update_inventory_ui()

func refresh_inventory() -> void:
	update_inventory_ui()

func update_inventory_ui() -> void:
	var items_owned: Array = []
	var all_trash = ["dirty_plastic_bottle", "plastic_bottle", "carton", "crumpled_paper", "dirty_plastic_wrapper", "plastic_wrapper", "fruit_peels"]
	
	for item_key in GlobalTracker.inventory.keys():
		var val = GlobalTracker.inventory[item_key]
		if typeof(val) == TYPE_INT or typeof(val) == TYPE_FLOAT:
			var qty: int = int(val)
			if qty > 0 and str(item_key) != "active_garbage_bags" and not (str(item_key) in all_trash):
				items_owned.append({"name": str(item_key), "qty": qty})
			
	for i in range(slot_Buttons.size()):
		var slot: PanelContainer = slot_Buttons[i]
		slot.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("slot_normal"))
		var icon: TextureRect = slot.find_child("ItemIcon", true, false)
		var qty_lbl: Label = slot.find_child("QuantityLabel", true, false)
		
		if i < items_owned.size():
			var i_name: String = items_owned[i]["name"]
			var i_qty: int = items_owned[i]["qty"]
			slot.set_meta("item_name", i_name)
			if icon:
				icon.texture = GlobalTracker.get_item_icon(i_name)
				icon.show()
			if qty_lbl:
				qty_lbl.text = "x" + str(i_qty)
				qty_lbl.show()
		else:
			slot.set_meta("item_name", "")
			if icon:
				icon.hide()
			if qty_lbl:
				qty_lbl.hide()
				
	if items_owned.size() > 0:
		_select_slot(0, items_owned[0]["name"], false)
	else:
		selected_slot_idx = -1
		details_vbox.hide()
		prompt_label.show()

func _select_slot(slot_idx: int, item_name: String, play_sound: bool = true) -> void:
	selected_slot_idx = slot_idx
	for i in range(slot_Buttons.size()):
		var style_key = "slot_selected" if i == selected_slot_idx else "slot_normal"
		slot_Buttons[i].add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style(style_key))
	_on_slot_clicked(item_name, play_sound)

func _on_slot_clicked(item_name: String, play_sound: bool = true) -> void:
	if play_sound and has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("click")
		
	prompt_label.hide()
	details_vbox.show()
	
	preview_icon.texture = GlobalTracker.get_item_icon(item_name)
	item_title_label.text = item_name.capitalize().replace("_", " ")
	item_desc_label.text = ITEM_DESCRIPTIONS.get(item_name, "Collected environmental resource.")
	
	if item_name == "garbage_bag":
		use_btn.show()
	else:
		use_btn.hide()

func _on_use_item_pressed() -> void:
	if selected_slot_idx < 0 or selected_slot_idx >= slot_Buttons.size():
		return
	var item_name = str(slot_Buttons[selected_slot_idx].get_meta("item_name", ""))
	if item_name == "garbage_bag":
		var qty = int(GlobalTracker.inventory.get("garbage_bag", 0))
		if qty > 0:
			GlobalTracker.play_ui_click_safe()
			close_inventory()
			if has_node("/root/CarryOnUI"):
				var carry_ui = get_node("/root/CarryOnUI")
				carry_ui.open_ui()
				if not GlobalTracker.inventory.get("bag_recyc_unlocked", false):
					carry_ui._prompt_unlock("bag_recyc", "Recyclable")
				elif not GlobalTracker.inventory.get("bag_non_unlocked", false):
					carry_ui._prompt_unlock("bag_non", "Non-Recyclable")
