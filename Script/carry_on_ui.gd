extends CanvasLayer

var bg: Control
var slot_Buttons: Array[PanelContainer] = []
var prompt_label: Label
var details_vbox: VBoxContainer
var preview_icon: TextureRect
var item_title_label: Label
var item_desc_label: Label
var action_btn: Button
var selected_slot_idx: int = -1
var selected_item_id: String = ""

var tabs_hbox: HBoxContainer
var btn_tab_on_hand: Button
var btn_tab_bag_recyc: Button
var btn_tab_bag_non: Button
var active_tab: String = "on_hand"

var title_lbl: Label
var weight_lbl: Label

# UNLOCK POPUP UI
var unlock_popup: PanelContainer
var unlock_icon: TextureRect
var unlock_msg: Label
var unlock_confirm_btn: Button
var unlock_cancel_btn: Button
var _pending_unlock_tab: String = ""

# TRANSFER TARGET POPUP UI
var transfer_popup: PanelContainer
var transfer_msg: Label
var transfer_recyc_btn: Button
var transfer_non_btn: Button
var transfer_cancel_btn: Button

# NEW: Invisible Click Blocker
var popup_blocker: ColorRect

# Custom Quantity Transfer Controls
var transfer_qty: int = 1
var max_transfer_qty: int = 1
var transfer_qty_lbl: Label
var transfer_target_dict_key: String = ""
var transfer_icon: TextureRect

var target_selection_hbox: HBoxContainer
var qty_selection_vbox: VBoxContainer
var qty_confirm_btn: Button

const TOTAL_SLOTS: int = 16

const ITEM_DESCRIPTIONS: Dictionary = {
	"garbage_bag": "Heavy-duty collection bag. Unlocks partitioned tabs for segregating street litter!",
	"dirty_plastic_bottle": "Contaminated PET plastic bottle. Wash it at the Washing Station before you upcycle it.",
	"plastic_bottle": "Clean PET plastic bottle. Ready to be used for Eco-Bricks.",
	"dirty_plastic_wrapper": "Contaminated residual wrapper. Wash it at the Washing Station before you upcycle it.",
	"plastic_wrapper": "Clean residual plastic wrapper. Pack 5 of these into a Plastic Bottle to craft an Eco-Brick.",
	"crumpled_paper": "Recyclable paper waste collected from street litter.",
	"carton": "Recyclable cardboard carton collected from street litter.",
	"fruit_peels": "Biodegradable kitchen scraps. Use to craft Organic Compost."
}

var recyc_trash = ["dirty_plastic_bottle", "plastic_bottle", "carton", "crumpled_paper"]
var non_recyc_residual = ["dirty_plastic_wrapper", "plastic_wrapper"]
var non_recyc_bio = ["fruit_peels"]

func _ready() -> void:
	layer = 112
	_build_ui()
	_build_unlock_popup()
	_build_transfer_popup()
	close_ui()

func _build_ui() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	
	var color_bg = ColorRect.new()
	color_bg.name = "Background"
	color_bg.color = Color(0.04, 0.05, 0.06, 0.72)
	add_child(color_bg)
	bg = color_bg
	
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.visibility_changed.connect(_on_bg_visibility_changed)
	
	var win_panel = PanelContainer.new()
	var win_size := Vector2(740, 500)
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
	
	title_lbl = Label.new()
	title_lbl.name = "WindowTitle"
	title_lbl.text = "Carry on Items"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.self_modulate = Color(0.98, 0.88, 0.58)
	header_hbox.add_child(title_lbl)
	
	var close_btn = Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(40, 34)
	GlobalTracker.apply_pixel_button(close_btn, "danger")
	close_btn.pressed.connect(close_ui)
	header_hbox.add_child(close_btn)
	
	tabs_hbox = HBoxContainer.new()
	tabs_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs_hbox.add_theme_constant_override("separation", 8)
	main_vbox.add_child(tabs_hbox)
	
	btn_tab_on_hand = Button.new()
	btn_tab_on_hand.text = "On Hand"
	btn_tab_on_hand.custom_minimum_size = Vector2(0, 36)
	btn_tab_on_hand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GlobalTracker.apply_pixel_button(btn_tab_on_hand, "green")
	btn_tab_on_hand.pressed.connect(_switch_tab.bind("on_hand"))
	tabs_hbox.add_child(btn_tab_on_hand)
	
	btn_tab_bag_recyc = Button.new()
	btn_tab_bag_recyc.text = "Recyclable Bag"
	btn_tab_bag_recyc.custom_minimum_size = Vector2(0, 36)
	btn_tab_bag_recyc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GlobalTracker.apply_pixel_button(btn_tab_bag_recyc, "wood")
	btn_tab_bag_recyc.pressed.connect(_switch_tab.bind("bag_recyc"))
	tabs_hbox.add_child(btn_tab_bag_recyc)
	
	btn_tab_bag_non = Button.new()
	btn_tab_bag_non.text = "Non-Recyclable Bag"
	btn_tab_bag_non.custom_minimum_size = Vector2(0, 36)
	btn_tab_bag_non.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	GlobalTracker.apply_pixel_button(btn_tab_bag_non, "wood")
	btn_tab_bag_non.pressed.connect(_switch_tab.bind("bag_non"))
	tabs_hbox.add_child(btn_tab_bag_non)
	
	main_vbox.add_child(HSeparator.new())
	
	var body_hbox = HBoxContainer.new()
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 10)
	main_vbox.add_child(body_hbox)
	
	var left_margin = MarginContainer.new()
	left_margin.add_theme_constant_override("margin_left", 14)
	left_margin.add_theme_constant_override("margin_top", 10)
	body_hbox.add_child(left_margin)
	
	var left_vbox = VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 8)
	left_margin.add_child(left_vbox)
	
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	left_vbox.add_child(grid)
	
	slot_Buttons.clear()
	for i in range(TOTAL_SLOTS):
		var slot_panel = _create_inventory_slot(i)
		grid.add_child(slot_panel)
		slot_Buttons.append(slot_panel)
		
	weight_lbl = Label.new()
	weight_lbl.text = "Lifting Capacity: 0/10"
	weight_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weight_lbl.add_theme_font_size_override("font_size", 14)
	left_vbox.add_child(weight_lbl)
		
	var right_margin = MarginContainer.new()
	right_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_margin.add_theme_constant_override("margin_right", 14)
	right_margin.add_theme_constant_override("margin_top", 10)
	body_hbox.add_child(right_margin)
	
	var inspector_frame = PanelContainer.new()
	inspector_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector_frame.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	right_margin.add_child(inspector_frame)
	
	prompt_label = Label.new()
	prompt_label.text = "Select an Item"
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector_frame.add_child(prompt_label)
	
	details_vbox = VBoxContainer.new()
	details_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	details_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_vbox.add_theme_constant_override("separation", 12)
	details_vbox.hide()
	inspector_frame.add_child(details_vbox)
	
	var preview_box = PanelContainer.new()
	preview_box.custom_minimum_size = Vector2(96, 96)
	preview_box.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("slot_selected"))
	var icon_center = CenterContainer.new()
	details_vbox.add_child(icon_center)
	icon_center.add_child(preview_box)
	
	preview_icon = TextureRect.new()
	preview_icon.custom_minimum_size = Vector2(76, 76)
	preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_box.add_child(preview_icon)
	
	item_title_label = Label.new()
	item_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_title_label.add_theme_font_size_override("font_size", 20)
	item_title_label.self_modulate = Color(1.0, 0.92, 0.58)
	details_vbox.add_child(item_title_label)
	
	var desc_scroll = ScrollContainer.new()
	desc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_vbox.add_child(desc_scroll)
	
	item_desc_label = Label.new()
	item_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_desc_label.add_theme_font_size_override("font_size", 14)
	item_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_scroll.add_child(item_desc_label)
	
	action_btn = Button.new()
	action_btn.custom_minimum_size = Vector2(160, 42)
	GlobalTracker.apply_pixel_button(action_btn, "wood")
	action_btn.pressed.connect(_on_action_pressed)
	details_vbox.add_child(action_btn)
	
	# Transparent overlay to block clicks
	popup_blocker = ColorRect.new()
	popup_blocker.color = Color(0, 0, 0, 0)
	popup_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup_blocker.hide()
	add_child(popup_blocker)

func _build_unlock_popup() -> void:
	var vp_size = get_viewport().get_visible_rect().size
	unlock_popup = PanelContainer.new()
	unlock_popup.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	unlock_popup.hide()
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	unlock_popup.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)
	
	unlock_icon = TextureRect.new()
	unlock_icon.custom_minimum_size = Vector2(64, 64)
	unlock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	unlock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	unlock_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	unlock_icon.texture = GlobalTracker.get_item_icon("garbage_bag")
	vbox.add_child(unlock_icon)
	
	unlock_msg = Label.new()
	unlock_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unlock_msg.add_theme_font_size_override("font_size", 16)
	unlock_msg.custom_minimum_size = Vector2(300, 0)
	vbox.add_child(unlock_msg)
	
	var btn_hbox = HBoxContainer.new()
	btn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_hbox)
	
	unlock_confirm_btn = Button.new()
	unlock_confirm_btn.custom_minimum_size = Vector2(120, 40)
	GlobalTracker.apply_pixel_button(unlock_confirm_btn, "green")
	unlock_confirm_btn.pressed.connect(_execute_unlock)
	btn_hbox.add_child(unlock_confirm_btn)
	
	unlock_cancel_btn = Button.new()
	unlock_cancel_btn.text = "Cancel"
	unlock_cancel_btn.custom_minimum_size = Vector2(120, 40)
	GlobalTracker.apply_pixel_button(unlock_cancel_btn, "wood")
	unlock_cancel_btn.pressed.connect(func():
		GlobalTracker.play_ui_click_safe()
		unlock_popup.hide()
		popup_blocker.hide()
	)
	btn_hbox.add_child(unlock_cancel_btn)
	
	add_child(unlock_popup)
	
	unlock_popup.reset_size()
	unlock_popup.position = (vp_size - unlock_popup.size) * 0.5

func _build_transfer_popup() -> void:
	var vp_size = get_viewport().get_visible_rect().size
	transfer_popup = PanelContainer.new()
	transfer_popup.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	transfer_popup.hide()
	
	var top_hbox = HBoxContainer.new()
	top_hbox.alignment = BoxContainer.ALIGNMENT_END
	var x_btn = Button.new()
	x_btn.text = "X"
	x_btn.custom_minimum_size = Vector2(34, 30)
	GlobalTracker.apply_pixel_button(x_btn, "danger")
	x_btn.pressed.connect(func():
		GlobalTracker.play_ui_click_safe()
		transfer_popup.hide()
		popup_blocker.hide()
	)
	top_hbox.add_child(x_btn)
	
	var full_vbox = VBoxContainer.new()
	transfer_popup.add_child(full_vbox)
	
	var header_margin = MarginContainer.new()
	header_margin.add_theme_constant_override("margin_right", 8)
	header_margin.add_theme_constant_override("margin_top", 8)
	header_margin.add_child(top_hbox)
	full_vbox.add_child(header_margin)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 20)
	full_vbox.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)
	
	transfer_msg = Label.new()
	transfer_msg.text = "Where do you want to transfer this item?"
	transfer_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	transfer_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	transfer_msg.add_theme_font_size_override("font_size", 16)
	transfer_msg.custom_minimum_size = Vector2(340, 0)
	vbox.add_child(transfer_msg)
	
	target_selection_hbox = HBoxContainer.new()
	target_selection_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	target_selection_hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(target_selection_hbox)
	
	transfer_recyc_btn = Button.new()
	transfer_recyc_btn.text = "Recyclable Bag"
	transfer_recyc_btn.custom_minimum_size = Vector2(140, 40)
	GlobalTracker.apply_pixel_button(transfer_recyc_btn, "wood")
	transfer_recyc_btn.pressed.connect(func():
		GlobalTracker.play_ui_click_safe()
		transfer_target_dict_key = "bag_recyc_contents"
		_show_transfer_quantity_phase()
	)
	target_selection_hbox.add_child(transfer_recyc_btn)
	
	transfer_non_btn = Button.new()
	transfer_non_btn.text = "Non-Recyclable Bag"
	transfer_non_btn.custom_minimum_size = Vector2(150, 40)
	GlobalTracker.apply_pixel_button(transfer_non_btn, "wood")
	transfer_non_btn.pressed.connect(func():
		GlobalTracker.play_ui_click_safe()
		transfer_target_dict_key = "bag_non_contents"
		_show_transfer_quantity_phase()
	)
	target_selection_hbox.add_child(transfer_non_btn)
	
	qty_selection_vbox = VBoxContainer.new()
	qty_selection_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	qty_selection_vbox.add_theme_constant_override("separation", 16)
	qty_selection_vbox.hide()
	vbox.add_child(qty_selection_vbox)
	
	var icon_box = PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(56, 56)
	icon_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_box.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("slot_normal"))
	var icon_center = CenterContainer.new()
	icon_box.add_child(icon_center)
	
	transfer_icon = TextureRect.new()
	transfer_icon.custom_minimum_size = Vector2(40, 40)
	transfer_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	transfer_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_center.add_child(transfer_icon)
	qty_selection_vbox.add_child(icon_box)
	
	var qty_hbox = HBoxContainer.new()
	qty_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	qty_hbox.add_theme_constant_override("separation", 12)
	qty_selection_vbox.add_child(qty_hbox)
	
	var btn_min = Button.new()
	btn_min.text = "<<"
	btn_min.custom_minimum_size = Vector2(36, 36)
	GlobalTracker.apply_pixel_button(btn_min, "danger")
	btn_min.pressed.connect(func():
		transfer_qty = 1
		_update_transfer_qty_label()
	)
	qty_hbox.add_child(btn_min)
	
	var btn_sub = Button.new()
	btn_sub.text = "<"
	btn_sub.custom_minimum_size = Vector2(36, 36)
	GlobalTracker.apply_pixel_button(btn_sub, "danger")
	btn_sub.pressed.connect(func():
		transfer_qty = max(1, transfer_qty - 1)
		_update_transfer_qty_label()
	)
	qty_hbox.add_child(btn_sub)
	
	transfer_qty_lbl = Label.new()
	transfer_qty_lbl.text = "1"
	transfer_qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	transfer_qty_lbl.custom_minimum_size = Vector2(40, 0)
	transfer_qty_lbl.add_theme_font_size_override("font_size", 16)
	qty_hbox.add_child(transfer_qty_lbl)
	
	var btn_add = Button.new()
	btn_add.text = ">"
	btn_add.custom_minimum_size = Vector2(36, 36)
	GlobalTracker.apply_pixel_button(btn_add, "green")
	btn_add.pressed.connect(func():
		transfer_qty = min(max_transfer_qty, transfer_qty + 1)
		_update_transfer_qty_label()
	)
	qty_hbox.add_child(btn_add)
	
	var btn_max = Button.new()
	btn_max.text = ">>"
	btn_max.custom_minimum_size = Vector2(36, 36)
	GlobalTracker.apply_pixel_button(btn_max, "green")
	btn_max.pressed.connect(func():
		transfer_qty = max_transfer_qty
		_update_transfer_qty_label()
	)
	qty_hbox.add_child(btn_max)
	
	qty_confirm_btn = Button.new()
	qty_confirm_btn.text = "Confirm"
	qty_confirm_btn.custom_minimum_size = Vector2(140, 42)
	qty_confirm_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	GlobalTracker.apply_pixel_button(qty_confirm_btn, "green")
	qty_confirm_btn.pressed.connect(_execute_confirmed_transfer)
	qty_selection_vbox.add_child(qty_confirm_btn)
	
	add_child(transfer_popup)
	transfer_popup.reset_size()
	transfer_popup.position = (vp_size - transfer_popup.size) * 0.5

func _show_transfer_quantity_phase() -> void:
	transfer_msg.text = "How much " + str(selected_item_id.capitalize().replace("_", " ")) + " to transfer?"
	target_selection_hbox.hide()
	qty_selection_vbox.show()
	
	transfer_icon.texture = GlobalTracker.get_item_icon(selected_item_id)
	if "dirty" in selected_item_id:
		transfer_icon.modulate = Color(0.85, 0.70, 0.45)
	else:
		transfer_icon.modulate = Color.WHITE

func _update_transfer_qty_label() -> void:
	if transfer_qty_lbl:
		transfer_qty_lbl.text = str(transfer_qty)

func _create_inventory_slot(slot_idx: int) -> PanelContainer:
	var slot = PanelContainer.new()
	slot.custom_minimum_size = Vector2(72, 72)
	slot.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("slot_normal"))
	
	var holder = Control.new()
	slot.add_child(holder)
	
	var icon = TextureRect.new()
	icon.name = "ItemIcon"
	icon.custom_minimum_size = Vector2(48, 48)
	icon.position = Vector2(5, 3)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.hide()
	holder.add_child(icon)
	
	var qty = Label.new()
	qty.name = "QuantityLabel"
	qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qty.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	qty.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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

func _switch_tab(tab_name: String) -> void:
	GlobalTracker.play_ui_click_safe()
	var recyc_unlocked = GlobalTracker.inventory.get("bag_recyc_unlocked", false)
	var non_unlocked = GlobalTracker.inventory.get("bag_non_unlocked", false)
	
	if tab_name == "bag_recyc" and not recyc_unlocked:
		_prompt_unlock("bag_recyc", "Recyclable Bag")
		return
	if tab_name == "bag_non" and not non_unlocked:
		_prompt_unlock("bag_non", "Non-Recyclable Bag")
		return
		
	active_tab = tab_name
	
	selected_slot_idx = -1
	selected_item_id = ""
	
	_refresh_tab_styles()
	_update_carry_ui()

func _prompt_unlock(target_tab: String, display_name: String) -> void:
	_pending_unlock_tab = target_tab
	var bags_owned = int(GlobalTracker.inventory.get("garbage_bag", 0))
	
	unlock_popup.reset_size()
	var vp_size = get_viewport().get_visible_rect().size
	unlock_popup.position = (vp_size - unlock_popup.size) * 0.5
	
	if bags_owned > 0:
		popup_blocker.show()
		unlock_msg.text = "Do you want to use 1x Heavy-Duty Garbage Bag to unlock the " + display_name + " partition? (+20 Capacity)"
		unlock_confirm_btn.text = "Use Bag"
		unlock_confirm_btn.show()
		unlock_icon.texture = GlobalTracker.get_item_icon("garbage_bag")
		unlock_icon.modulate = Color.WHITE
		unlock_popup.show()
	else:
		DialogueManager.show_center_alert_with_icon("You need to craft a Heavy-Duty Garbage Bag at the Eco-Station to unlock this partition.", "res://Assets/Icons/red_warning.png")

func _execute_unlock() -> void:
	GlobalTracker.play_ui_click_safe()
	unlock_popup.hide()
	popup_blocker.hide()
	GlobalTracker.inventory["garbage_bag"] -= 1
	if GlobalTracker.inventory["garbage_bag"] <= 0:
		GlobalTracker.inventory.erase("garbage_bag")
		
	GlobalTracker.inventory[_pending_unlock_tab + "_unlocked"] = true
	GlobalTracker.add_item("active_garbage_bags", 1)
	GlobalTracker.save_game()
	
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("equip")
		
	var bag_name = "Recyclable Bag" if _pending_unlock_tab == "bag_recyc" else "Non-Recyclable Bag"
	DialogueManager.show_center_alert_with_icon("Successfully unlocked the " + bag_name + " partition!", "res://Assets/Icons/garbage_bag.png")
	
	_switch_tab(_pending_unlock_tab)

func _has_any(items_arr: Array, source_dict: Dictionary) -> bool:
	for item in items_arr:
		if int(source_dict.get(item, 0)) > 0:
			return true
	return false

func _apply_locked_tab_look(btn: Button) -> void:
	btn.disabled = false
	btn.icon = GlobalTracker.get_ui_icon("padlock")
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	GlobalTracker.apply_pixel_button(btn, "disabled")
	btn.modulate = Color(0.68, 0.68, 0.70, 0.92)

func _refresh_tab_styles() -> void:
	btn_tab_on_hand.disabled = false
	btn_tab_on_hand.modulate = Color.WHITE
	GlobalTracker.apply_pixel_button(btn_tab_on_hand, "green" if active_tab == "on_hand" else "wood")
	
	var recyc_unlocked = GlobalTracker.inventory.get("bag_recyc_unlocked", false)
	var non_unlocked = GlobalTracker.inventory.get("bag_non_unlocked", false)
	
	if recyc_unlocked:
		btn_tab_bag_recyc.disabled = false
		btn_tab_bag_recyc.modulate = Color.WHITE
		btn_tab_bag_recyc.icon = null
		GlobalTracker.apply_pixel_button(btn_tab_bag_recyc, "green" if active_tab == "bag_recyc" else "wood")
	else:
		_apply_locked_tab_look(btn_tab_bag_recyc)
		
	if non_unlocked:
		btn_tab_bag_non.disabled = false
		btn_tab_bag_non.modulate = Color.WHITE
		btn_tab_bag_non.icon = null
		GlobalTracker.apply_pixel_button(btn_tab_bag_non, "green" if active_tab == "bag_non" else "wood")
	else:
		_apply_locked_tab_look(btn_tab_bag_non)

func _on_bg_visibility_changed() -> void:
	if bg and bg.visible:
		bg.add_to_group("ui_lock")
		_refresh_tab_styles()
		_update_carry_ui()
		unlock_popup.hide()
		transfer_popup.hide()
		popup_blocker.hide()
	elif bg and not bg.visible:
		bg.remove_from_group("ui_lock")

func open_ui() -> void:
	active_tab = "on_hand"
	if bg:
		bg.show()

func close_ui() -> void:
	if bg: bg.hide()

func _update_carry_ui() -> void:
	var items_owned: Array = []
	var all_trash = recyc_trash + non_recyc_bio + non_recyc_residual
	var current_weight: int = 0
	
	var source_dict = GlobalTracker.inventory
	if active_tab == "bag_recyc":
		if not GlobalTracker.inventory.has("bag_recyc_contents"):
			GlobalTracker.inventory["bag_recyc_contents"] = {}
		source_dict = GlobalTracker.inventory["bag_recyc_contents"]
	elif active_tab == "bag_non":
		if not GlobalTracker.inventory.has("bag_non_contents"):
			GlobalTracker.inventory["bag_non_contents"] = {}
		source_dict = GlobalTracker.inventory["bag_non_contents"]
	
	for item_key in source_dict.keys():
		var i_name = str(item_key)
		if i_name in all_trash:
			var qty: int = int(source_dict[item_key])
			if qty > 0:
				current_weight += qty
				items_owned.append({"name": i_name, "qty": qty})
					
	var max_cap: int = 10
	if active_tab == "bag_recyc" or active_tab == "bag_non":
		max_cap = 20
		
	if weight_lbl:
		weight_lbl.text = "Capacity: " + str(current_weight) + "/" + str(max_cap)
		weight_lbl.self_modulate = Color(1.0, 0.4, 0.4) if current_weight >= max_cap else Color(0.8, 1.0, 0.8)
			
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
				if "dirty" in i_name: icon.modulate = Color(0.85, 0.70, 0.45)
				else: icon.modulate = Color.WHITE
				icon.show()
			if qty_lbl:
				qty_lbl.text = "x" + str(i_qty)
				qty_lbl.show()
		else:
			slot.set_meta("item_name", "")
			if icon: icon.hide()
			if qty_lbl: qty_lbl.hide()
				
	if items_owned.size() > 0:
		_select_slot(0, items_owned[0]["name"], false)
	else:
		selected_slot_idx = -1
		details_vbox.hide()
		prompt_label.show()

func _select_slot(slot_idx: int, item_name: String, play_sound: bool = true) -> void:
	selected_slot_idx = slot_idx
	selected_item_id = item_name
	
	for i in range(slot_Buttons.size()):
		var style_key = "slot_selected" if i == selected_slot_idx else "slot_normal"
		slot_Buttons[i].add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style(style_key))
	if play_sound and has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("click")
		
	prompt_label.hide()
	details_vbox.show()
	
	preview_icon.texture = GlobalTracker.get_item_icon(item_name)
	if "dirty" in item_name:
		preview_icon.modulate = Color(0.85, 0.70, 0.45)
	else:
		preview_icon.modulate = Color.WHITE
		
	item_title_label.text = item_name.capitalize().replace("_", " ")
	item_desc_label.text = ITEM_DESCRIPTIONS.get(item_name, "Collected environmental resource.")
	
	action_btn.text = "Transfer"
	action_btn.show()

func _on_action_pressed() -> void:
	GlobalTracker.play_ui_click_safe()
	if selected_item_id == "": return
	
	var source_dict = GlobalTracker.inventory
	if active_tab == "bag_recyc":
		source_dict = GlobalTracker.inventory.get("bag_recyc_contents", {})
	elif active_tab == "bag_non":
		source_dict = GlobalTracker.inventory.get("bag_non_contents", {})
		
	max_transfer_qty = int(source_dict.get(selected_item_id, 0))
	transfer_qty = 1
	_update_transfer_qty_label()
	
	target_selection_hbox.show()
	qty_selection_vbox.hide()
	
	if active_tab == "on_hand":
		var recyc_unlocked = GlobalTracker.inventory.get("bag_recyc_unlocked", false)
		var non_unlocked = GlobalTracker.inventory.get("bag_non_unlocked", false)
		
		if not recyc_unlocked and not non_unlocked:
			DialogueManager.show_center_alert_with_icon("You must unlock a Garbage Bag first.", "res://Assets/Icons/red_warning.png")
			return
			
		transfer_msg.text = "Where do you want to transfer " + str(selected_item_id.capitalize().replace("_", " ")) + "?"
		transfer_recyc_btn.show()
		transfer_non_btn.show()
		transfer_recyc_btn.visible = recyc_unlocked
		transfer_non_btn.visible = non_unlocked
		popup_blocker.show()
		transfer_popup.show()
		
	else:
		transfer_target_dict_key = "on_hand_contents"
		_show_transfer_quantity_phase()
		popup_blocker.show()
		transfer_popup.show()

func _execute_confirmed_transfer() -> void:
	if transfer_target_dict_key == "on_hand_contents":
		_execute_transfer_to_on_hand()
	else:
		_execute_transfer_to_bag()

func _execute_transfer_to_bag() -> void:
	GlobalTracker.play_ui_click_safe()
	var is_recyc = (selected_item_id in recyc_trash)
	var is_non = (selected_item_id in non_recyc_bio) or (selected_item_id in non_recyc_residual)
	
	if transfer_target_dict_key == "bag_recyc_contents" and is_non:
		transfer_popup.hide()
		popup_blocker.hide()
		DialogueManager.show_center_alert_with_icon("WARNING: Placing non-recyclables here will cause cross-contamination!", "res://Assets/Icons/red_warning.png")
		return
		
	var target_dict = _get_or_create_dict(transfer_target_dict_key)
	var target_weight = _get_dict_weight(target_dict)
	
	if target_weight + transfer_qty > 20:
		transfer_popup.hide()
		popup_blocker.hide()
		var bag_name = "Garbage Bag (Recyclable)" if transfer_target_dict_key == "bag_recyc_contents" else "Garbage Bag (Non-Recyclable)"
		DialogueManager.show_center_alert_with_icon(bag_name + " does not have enough capacity for " + str(transfer_qty) + " items.", "res://Assets/Icons/red_warning.png")
		return
		
	GlobalTracker.inventory[selected_item_id] -= transfer_qty
	if GlobalTracker.inventory[selected_item_id] <= 0:
		GlobalTracker.inventory.erase(selected_item_id)
		
	target_dict[selected_item_id] = target_dict.get(selected_item_id, 0) + transfer_qty
	
	GlobalTracker.save_game()
	transfer_popup.hide()
	popup_blocker.hide()
	_update_carry_ui()

func _execute_transfer_to_on_hand() -> void:
	GlobalTracker.play_ui_click_safe()
	var source_dict = _get_or_create_dict("bag_recyc_contents" if active_tab == "bag_recyc" else "bag_non_contents")
	var hand_weight = _get_on_hand_weight()
	
	if hand_weight + transfer_qty > 10:
		transfer_popup.hide()
		popup_blocker.hide()
		DialogueManager.show_center_alert_with_icon(
			"On Hand Partition Full (10/10)\nFree up space or transfer items into a bag first.",
			"res://Assets/Icons/red_warning.png"
		)
		return
		
	source_dict[selected_item_id] -= transfer_qty
	if source_dict[selected_item_id] <= 0:
		source_dict.erase(selected_item_id)
		
	GlobalTracker.inventory[selected_item_id] = GlobalTracker.inventory.get(selected_item_id, 0) + transfer_qty
	
	GlobalTracker.save_game()
	transfer_popup.hide()
	popup_blocker.hide()
	_update_carry_ui()

func _get_or_create_dict(key: String) -> Dictionary:
	if not GlobalTracker.inventory.has(key):
		GlobalTracker.inventory[key] = {}
	return GlobalTracker.inventory[key]

func _get_dict_weight(d: Dictionary) -> int:
	var w = 0
	for v in d.values(): w += int(v)
	return w

func _get_on_hand_weight() -> int:
	var w = 0
	var all_trash = recyc_trash + non_recyc_bio + non_recyc_residual
	for item_key in GlobalTracker.inventory.keys():
		var i_name = str(item_key)
		if i_name in all_trash:
			w += int(GlobalTracker.inventory[item_key])
	return w
