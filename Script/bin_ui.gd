extends CanvasLayer

var bin_ref: Area2D = null
var is_open: bool = false
var dump_quantities: Dictionary = {}

var bg: ColorRect
var card: PanelContainer
var title_lbl: Label
var cap_lbl: Label
var cap_bar_fill: ColorRect

var split_hbox: HBoxContainer
var list_vbox: VBoxContainer
var dump_btn: Button

# Right Hand UI Elements
var type_lbl: Label
var info_good_lbl: Label
var info_bad_lbl: Label
var info_icons_hbox: HBoxContainer
var points_earned_lbl: Label

const STEP_BTN_SIZE := Vector2(24, 24)

func _ready() -> void:
	layer = 115
	_build_ui()
	hide()

func _build_ui() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	
	bg = ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.08, 0.75)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	card = PanelContainer.new()
	var card_w: float = 740.0
	var card_h: float = 500.0
	card.custom_minimum_size = Vector2(card_w, card_h)
	card.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	card.position = Vector2((vp_size.x - card_w) * 0.5, (vp_size.y - card_h) * 0.5)
	card.clip_contents = true 
	bg.add_child(card)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 4)
	card.add_child(margin)
	
	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(main_vbox)
	
	var header_hbox = HBoxContainer.new()
	header_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	main_vbox.add_child(header_hbox)
	
	title_lbl = Label.new()
	title_lbl.text = "Trash Bin"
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
	
	main_vbox.add_child(HSeparator.new())
	
	split_hbox = HBoxContainer.new()
	split_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_hbox.add_theme_constant_override("separation", 16)
	main_vbox.add_child(split_hbox)
	
	var left_margin = MarginContainer.new()
	left_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_margin.add_theme_constant_override("margin_left", 14)
	left_margin.add_theme_constant_override("margin_top", 10)
	left_margin.add_theme_constant_override("margin_bottom", 10)
	split_hbox.add_child(left_margin)
	
	var left_panel = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	left_margin.add_child(left_panel)
	
	var left_inner_margin = MarginContainer.new()
	left_inner_margin.add_theme_constant_override("margin_left", 12)
	left_inner_margin.add_theme_constant_override("margin_right", 12)
	left_inner_margin.add_theme_constant_override("margin_top", 12)
	left_inner_margin.add_theme_constant_override("margin_bottom", 12)
	left_panel.add_child(left_inner_margin)
	
	var left_vbox = VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 12)
	left_inner_margin.add_child(left_vbox)
	
	var scroll_container = ScrollContainer.new()
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(scroll_container)
	
	list_vbox = VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 8)
	scroll_container.add_child(list_vbox)
	
	dump_btn = Button.new()
	dump_btn.text = "CONFIRM DISPOSAL"
	dump_btn.custom_minimum_size = Vector2(0, 42)
	GlobalTracker.apply_pixel_button(dump_btn, "green")
	dump_btn.pressed.connect(_execute_bulk_dump)
	left_vbox.add_child(dump_btn)
	
	var right_margin = MarginContainer.new()
	right_margin.custom_minimum_size = Vector2(340, 0)
	right_margin.add_theme_constant_override("margin_right", 14)
	right_margin.add_theme_constant_override("margin_top", 10)
	right_margin.add_theme_constant_override("margin_bottom", 10)
	split_hbox.add_child(right_margin)
	
	var right_panel = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	right_margin.add_child(right_panel)
	
	var right_vbox_margin = MarginContainer.new()
	right_vbox_margin.add_theme_constant_override("margin_left", 20)
	right_vbox_margin.add_theme_constant_override("margin_right", 20)
	right_vbox_margin.add_theme_constant_override("margin_top", 20)
	right_vbox_margin.add_theme_constant_override("margin_bottom", 20)
	right_panel.add_child(right_vbox_margin)
	
	var right_vbox = VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 12)
	right_vbox_margin.add_child(right_vbox)
	
	type_lbl = Label.new()
	type_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_lbl.add_theme_font_size_override("font_size", 16)
	type_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	type_lbl.add_theme_constant_override("outline_size", 3)
	right_vbox.add_child(type_lbl)
	
	cap_lbl = Label.new()
	cap_lbl.add_theme_font_size_override("font_size", 14)
	cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_vbox.add_child(cap_lbl)
	
	var cap_bar_bg = ColorRect.new()
	cap_bar_bg.custom_minimum_size = Vector2(260, 16)
	cap_bar_bg.color = Color(0.1, 0.1, 0.1, 0.9)
	var bar_center = CenterContainer.new()
	bar_center.add_child(cap_bar_bg)
	right_vbox.add_child(bar_center)
	
	cap_bar_fill = ColorRect.new()
	cap_bar_fill.custom_minimum_size = Vector2(0, 16)
	cap_bar_fill.color = Color(0.3, 0.8, 0.3, 1.0)
	cap_bar_bg.add_child(cap_bar_fill)
	
	right_vbox.add_child(HSeparator.new())
	
	info_icons_hbox = HBoxContainer.new()
	info_icons_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	info_icons_hbox.add_theme_constant_override("separation", 16)
	right_vbox.add_child(info_icons_hbox)
	
	right_vbox.add_child(HSeparator.new())
	
	var desc_scroll = ScrollContainer.new()
	desc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(desc_scroll)
	
	var desc_vbox = VBoxContainer.new()
	desc_vbox.add_theme_constant_override("separation", 10)
	desc_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_scroll.add_child(desc_vbox)
	
	info_good_lbl = Label.new()
	info_good_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_good_lbl.add_theme_font_size_override("font_size", 13)
	info_good_lbl.self_modulate = Color(0.6, 1.0, 0.6)
	desc_vbox.add_child(info_good_lbl)
	
	info_bad_lbl = Label.new()
	info_bad_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_bad_lbl.add_theme_font_size_override("font_size", 13)
	info_bad_lbl.self_modulate = Color(1.0, 0.6, 0.6)
	desc_vbox.add_child(info_bad_lbl)
	
	points_earned_lbl = Label.new()
	points_earned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	points_earned_lbl.add_theme_font_size_override("font_size", 13)
	points_earned_lbl.self_modulate = Color(1.0, 0.9, 0.4)
	right_vbox.add_child(points_earned_lbl)

func open_ui(target_bin: Area2D) -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("page_flip")
	bin_ref = target_bin
	bg.add_to_group("ui_lock")
	
	type_lbl.text = "Type: " + str(bin_ref.bin_type).to_upper()
	type_lbl.self_modulate = Color(1.0, 0.9, 0.5)
	
	_populate_info_for_type(bin_ref.bin_type)
	_update_capacity_label()
	_refresh_inventory_rows()
	
	if bin_ref.bin_type == "mixed":
		GlobalTracker.apply_pixel_button(dump_btn, "danger")
	else:
		GlobalTracker.apply_pixel_button(dump_btn, "green")
		
	show()

func _populate_info_for_type(b_type: String) -> void:
	for c in info_icons_hbox.get_children():
		c.queue_free()
		
	var items = []
	match b_type:
		"bio":
			items = ["fruit_peels", "dried_leaves"]
			info_good_lbl.text = "Proper Segregation:\nBiodegradable waste creates nutrient-rich compost to stabilize soil and prevent erosion."
			info_bad_lbl.text = "Impact of Poor Segregation:\nDumping non-bio waste here contaminates the compost, ruining it for agricultural use."
			points_earned_lbl.text = "Reward: +5 Eco-Points (per item)"
		"non_bio":
			items = ["dirty_plastic_wrapper", "plastic_wrapper"]
			info_good_lbl.text = "Proper Segregation:\nNon-biodegradable residual waste must be contained for proper disposal to prevent it from clogging drainage canals and causing floods."
			info_bad_lbl.text = "Impact of Poor Segregation:\nUnsegregated residual waste cements with mud and kitchen grease to create severe, unbreakable blockages in street drains."
			points_earned_lbl.text = "Reward: +5 Eco-Points (per item)"
		"recyclable":
			items = ["plastic_bottle", "carton", "crumpled_paper"]
			info_good_lbl.text = "Proper Segregation:\nClean plastics and paper are sent to the MRF or upcycled into Eco-Bricks and Filters to reduce landfill use."
			info_bad_lbl.text = "Impact of Poor Segregation:\nDumping food scraps here ruins the batch, preventing these materials from being recycled."
			points_earned_lbl.text = "Reward: +5 Eco-Points (per item)"
		"mixed":
			items = ["dirty_plastic_wrapper", "fruit_peels", "carton"]
			info_good_lbl.text = "Proper Segregation:\nIt is strongly discouraged to use Mixed bins unless no other options are available."
			info_bad_lbl.text = "Impact of Poor Segregation:\nCross-contamination ruins all potential recyclables and compost. Everything inside is rendered useless and sent straight to the landfill."
			points_earned_lbl.text = "Reward: +1 Eco-Point (Penalty)"
		"liquid":
			items = ["used_cooking_oil"]
			info_good_lbl.text = "Proper Segregation:\nDisposing of used oil and liquid waste here keeps it out of Sinalhan's drainage system and prevents the build-up of massive grease-clogs."
			info_bad_lbl.text = "Impact of Poor Segregation:\nPouring Fats, Oils, and Grease (FOG) down drains forms impenetrable blockages that trap solid waste and flood streets."
			points_earned_lbl.text = "Reward: +5 Eco-Points (per item)"
			
	for t in items:
		var slot_vbox = VBoxContainer.new()
		slot_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_vbox.add_theme_constant_override("separation", 6)
		
		var icon = TextureRect.new()
		if t == "used_cooking_oil":
			if ResourceLoader.exists("res://Assets/Icons/used_cooking_oil.png"):
				icon.texture = load("res://Assets/Icons/used_cooking_oil.png")
			elif ResourceLoader.exists("res://Assets/Icons/information.png"):
				icon.texture = load("res://Assets/Icons/information.png")
		else:
			icon.texture = GlobalTracker.get_item_icon(t)
			
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if "dirty" in t: icon.modulate = Color(0.85, 0.70, 0.45)
		
		var c_center = CenterContainer.new()
		c_center.add_child(icon)
		slot_vbox.add_child(c_center)
		
		var lbl = Label.new()
		if t == "used_cooking_oil":
			lbl.text = "Used Cooking Oil"
		else:
			lbl.text = t.replace("dirty_", "").capitalize().replace("_", " ")
			
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(70, 0)
		lbl.add_theme_font_size_override("font_size", 11)
		slot_vbox.add_child(lbl)
		
		info_icons_hbox.add_child(slot_vbox)

func _update_capacity_label() -> void:
	if bin_ref:
		var pct = float(bin_ref.current_trash_count) / float(bin_ref.max_capacity)
		var pct_clamped = clamp(pct, 0.0, 1.0)
		cap_lbl.text = "Filled Capacity: " + str(bin_ref.current_trash_count) + " / " + str(bin_ref.max_capacity)
		
		var target_w = 260.0 * pct_clamped
		var tw = create_tween()
		tw.tween_property(cap_bar_fill, "custom_minimum_size:x", target_w, 0.2).set_trans(Tween.TRANS_SINE)
		
		if pct_clamped >= 1.0:
			cap_bar_fill.color = Color(0.9, 0.2, 0.2)
			cap_lbl.self_modulate = Color(1.0, 0.4, 0.4)
			dump_btn.disabled = true
			dump_btn.text = "BIN IS FULL"
		else:
			cap_bar_fill.color = Color(0.3, 0.8, 0.3)
			cap_lbl.self_modulate = Color(0.8, 1.0, 0.8)
			dump_btn.disabled = false
			dump_btn.text = "CONFIRM DISPOSAL"

func close_ui() -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("click")
	bg.remove_from_group("ui_lock")
	hide()
	is_open = false
	bin_ref = null

func _style_step_button(btn: Button, theme_name: String) -> void:
	btn.custom_minimum_size = STEP_BTN_SIZE
	btn.size = STEP_BTN_SIZE
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 12)
	GlobalTracker.apply_pixel_button(btn, theme_name)

func _refresh_inventory_rows() -> void:
	for child in list_vbox.get_children():
		child.queue_free()
		
	var liquid_types = ["used_cooking_oil", "cooking_oil", "liquid_waste"]
	var solid_trash_types = ["dirty_plastic_wrapper", "plastic_wrapper", "dirty_plastic_bottle", "plastic_bottle", "carton", "crumpled_paper", "fruit_peels"]
	var trash_types = liquid_types if bin_ref.bin_type == "liquid" else solid_trash_types
	var has_items = false
	dump_quantities.clear()
	
	for t in trash_types:
		var inv_qty = int(GlobalTracker.inventory.get(t, 0))
		
		var bag_recyc_qty = 0
		var bag_non_qty = 0
		
		if GlobalTracker.inventory.has("bag_recyc_contents"):
			bag_recyc_qty = int(GlobalTracker.inventory["bag_recyc_contents"].get(t, 0))
		if GlobalTracker.inventory.has("bag_non_contents"):
			bag_non_qty = int(GlobalTracker.inventory["bag_non_contents"].get(t, 0))
			
		var total_owned = inv_qty + bag_recyc_qty + bag_non_qty
		
		if total_owned > 0:
			if bin_ref.bin_type == "recyclable" and t not in ["dirty_plastic_bottle", "plastic_bottle", "carton", "crumpled_paper"]:
				continue
			if bin_ref.bin_type == "non_bio" and t not in ["dirty_plastic_wrapper", "plastic_wrapper"]:
				continue
			if bin_ref.bin_type == "bio" and t not in ["fruit_peels"]:
				continue
			if bin_ref.bin_type == "liquid" and t not in liquid_types:
				continue
				
			has_items = true
			dump_quantities[t] = 0
			
			var row = HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 12)
			
			var row_margin = MarginContainer.new()
			row_margin.add_theme_constant_override("margin_left", 8)
			row_margin.add_theme_constant_override("margin_top", 4)
			row_margin.add_theme_constant_override("margin_bottom", 4)
			row.add_child(row_margin)
			
			var icon = TextureRect.new()
			if t == "used_cooking_oil" and ResourceLoader.exists("res://Assets/Icons/used_cooking_oil.png"):
				icon.texture = load("res://Assets/Icons/used_cooking_oil.png")
			else:
				icon.texture = GlobalTracker.get_item_icon(t)
			icon.custom_minimum_size = Vector2(28, 28)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			if "dirty" in t: icon.modulate = Color(0.85, 0.70, 0.45)
			row_margin.add_child(icon)
			
			var name_l = Label.new()
			name_l.text = t.replace("dirty_", "").capitalize().replace("_", " ")
			name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_l.add_theme_font_size_override("font_size", 14)
			row.add_child(name_l)
			
			var sub_btn = Button.new()
			sub_btn.text = "<"
			_style_step_button(sub_btn, "danger")
			row.add_child(sub_btn)
			
			var q_lbl = Label.new()
			q_lbl.text = "0 / " + str(total_owned)
			q_lbl.custom_minimum_size = Vector2(50, 0)
			q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.add_child(q_lbl)
			
			var add_btn = Button.new()
			add_btn.text = ">"
			_style_step_button(add_btn, "green")
			row.add_child(add_btn)
			
			sub_btn.pressed.connect(func():
				if dump_quantities[t] > 0:
					dump_quantities[t] -= 1
					q_lbl.text = str(dump_quantities[t]) + " / " + str(total_owned)
			)
			add_btn.pressed.connect(func():
				if dump_quantities[t] < total_owned:
					dump_quantities[t] += 1
					q_lbl.text = str(dump_quantities[t]) + " / " + str(total_owned)
			)
			list_vbox.add_child(row)
			
	if not has_items:
		var empty_state_vbox = VBoxContainer.new()
		empty_state_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		empty_state_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty_state_vbox.add_theme_constant_override("separation", 12)
		
		var empty_icon = TextureRect.new()
		if ResourceLoader.exists("res://Assets/Icons/information.png"):
			empty_icon.texture = load("res://Assets/Icons/information.png")
		empty_icon.custom_minimum_size = Vector2(64, 64)
		empty_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		empty_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		empty_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		
		var icon_center = CenterContainer.new()
		icon_center.add_child(empty_icon)
		empty_state_vbox.add_child(icon_center)
		
		var empty_lbl = Label.new()
		if bin_ref.bin_type == "mixed":
			empty_lbl.text = "You have no unsegregated trash."
		elif bin_ref.bin_type == "liquid":
			empty_lbl.text = "You have no liquid waste\nfor this bin type."
		else:
			empty_lbl.text = "You have no matching clean waste\nfor this bin type."
			
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_state_vbox.add_child(empty_lbl)
		
		list_vbox.add_child(empty_state_vbox)
		dump_btn.disabled = true

func _execute_bulk_dump() -> void:
	var total_to_dump = 0
	for t in dump_quantities.keys():
		total_to_dump += dump_quantities[t]
		
	if total_to_dump == 0:
		return
		
	if bin_ref.current_trash_count + total_to_dump > bin_ref.max_capacity:
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("error")
		return
		
	for t in dump_quantities.keys():
		var amt = dump_quantities[t]
		if amt > 0:
			while amt > 0:
				if GlobalTracker.inventory.has(t) and GlobalTracker.inventory[t] > 0:
					GlobalTracker.inventory[t] -= 1
					if GlobalTracker.inventory[t] <= 0: GlobalTracker.inventory.erase(t)
					amt -= 1
					continue
				if GlobalTracker.inventory.has("bag_recyc_contents") and GlobalTracker.inventory["bag_recyc_contents"].has(t) and GlobalTracker.inventory["bag_recyc_contents"][t] > 0:
					GlobalTracker.inventory["bag_recyc_contents"][t] -= 1
					if GlobalTracker.inventory["bag_recyc_contents"][t] <= 0: GlobalTracker.inventory["bag_recyc_contents"].erase(t)
					amt -= 1
					continue
				if GlobalTracker.inventory.has("bag_non_contents") and GlobalTracker.inventory["bag_non_contents"].has(t) and GlobalTracker.inventory["bag_non_contents"][t] > 0:
					GlobalTracker.inventory["bag_non_contents"][t] -= 1
					if GlobalTracker.inventory["bag_non_contents"][t] <= 0: GlobalTracker.inventory["bag_non_contents"].erase(t)
					amt -= 1
					continue
				
	bin_ref.current_trash_count += total_to_dump
	_update_capacity_label()
	
	if bin_ref.bin_type == "mixed":
		GlobalTracker.eco_points += (1 * total_to_dump)
		DialogueManager.show_loot_toast("eco_points", total_to_dump, "Mixed Penalty")
	else:
		GlobalTracker.eco_points += (5 * total_to_dump)
		DialogueManager.show_loot_toast("eco_points", total_to_dump * 5, "")
		
	GlobalTracker.save_game()
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("pickup")
	if has_node("/root/HUDManager"):
		HUDManager.update_profile_stats()
		
	_refresh_inventory_rows()
