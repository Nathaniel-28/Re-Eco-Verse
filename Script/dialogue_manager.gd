extends CanvasLayer

signal advance_requested
signal choice_made(is_ready: bool)

var _last_click_msec: int = 0
const CLICK_DEBOUNCE_MS: int = 280
const FIXED_BOX_H: float = 230.0
const PORTRAIT_SIZE: float = 225.0

var dialog_box: Panel
var dialog_margin: MarginContainer
var portrait_container: Control
var portrait_rect: TextureRect
var portrait_spacer: Control
var text_label: Label
var text_margin: MarginContainer
var next_btn: Button
var close_btn: Button
var standalone_continue_btn: Button

var inline_reward_container: HBoxContainer
var inline_reward_slots_hbox: HBoxContainer
var choice_hbox: HBoxContainer
var btn_yes: Button
var btn_no: Button

var visual_popup_panel: PanelContainer
var visual_popup_tex: TextureRect
var visual_popup_caption: Label

# CENTER ALERT PANEL
var center_alert_panel: PanelContainer
var center_alert_label: Label
var center_alert_icon: TextureRect
var center_alert_timer: Timer

# UNIFIED WASHING SELECTION UI
var washing_select_bg: ColorRect
var washing_select_panel: Panel
var washing_list_vbox: VBoxContainer
var wash_confirm_btn: Button
var wash_cancel_btn: Button
var washing_tex: TextureRect
var washing_timer: Timer
var washing_frames: Array[Texture2D] = []
var current_washing_frame: int = 0
var washing_cycles: int = 0
var _washing_selections: Dictionary = {}
var washing_empty_msg_lbl: Label
var washing_empty_icon: TextureRect
var washing_filter_mode: String = "all"
var _washing_filter_btns: Dictionary = {}

# Invisible global click blocker for center alerts
var global_alert_blocker: ColorRect

var toast_root: Control
var active_toasts: Array[Dictionary] = []
const MAX_FIFO_TOASTS: int = 3
const TOAST_CARD_W: float = 300.0
const TOAST_CARD_H: float = 44.0
const TOAST_GAP: float = 6.0

var _pending_rewards: Array = []

var quest_book_bg: ColorRect
var quest_list_vbox: VBoxContainer
var quest_right_title: Label
var quest_right_desc: Label
var quest_npc_portrait: TextureRect
var quest_npc_name_lbl: Label
var quest_rewards_hbox: HBoxContainer
var selected_quest_id: String = "q1_home_kitchen"

var _hooked_interact_btn: Button = null
var _interact_icon_rect: TextureRect = null
var _interact_under_label: Label = null
var _last_interact_mode_is_talk: bool = false
var _last_interact_label_text: String = "Pick Up"

func _ready() -> void:
	layer = 120
	Input.emulate_touch_from_mouse = false
	
	_build_ui()
	_build_visual_popup()
	_build_fifo_toast_system()
	_build_quest_book_ui()
	hide_dialog()
	
	GlobalTracker.quest_stack_updated.connect(_on_quest_stack_updated)
	get_tree().node_added.connect(_on_tree_node_added)
	call_deferred("_style_current_scene_buttons")

func _process(_delta: float) -> void:
	_update_circular_interact_button()
	call_deferred("_strip_circle_button_text_deferred")

# --- UNIFIED WASHING STATION UI & ANIMATION ---
func _generate_washing_frame(idx: int) -> ImageTexture:
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	
	var bottle_col = Color(0.85, 0.70, 0.45) if idx < 3 else Color(0.8, 0.95, 1.0)
	img.fill_rect(Rect2i(24, 20, 16, 32), bottle_col)
	img.fill_rect(Rect2i(28, 12, 8, 8), bottle_col)
	img.fill_rect(Rect2i(26, 10, 12, 4), Color(0.8, 0.2, 0.2)) 
	
	if idx < 3:
		var water_y = 10 + (idx * 12)
		img.fill_rect(Rect2i(20, water_y, 24, 12), Color(0.2, 0.5, 0.9, 0.8)) 
	else:
		img.fill_rect(Rect2i(18, 18, 2, 2), Color.YELLOW)
		img.fill_rect(Rect2i(16, 20, 2, 2), Color.YELLOW)
		img.fill_rect(Rect2i(46, 30, 2, 2), Color.YELLOW)
		img.fill_rect(Rect2i(44, 28, 2, 2), Color.YELLOW)
		
	return ImageTexture.create_from_image(img)

func _get_washing_partition_qty(partition: String, item_id: String) -> int:
	match partition:
		"on_hand":
			return int(GlobalTracker.inventory.get(item_id, 0))
		"bag_recyc":
			if GlobalTracker.inventory.has("bag_recyc_contents") and typeof(GlobalTracker.inventory["bag_recyc_contents"]) == TYPE_DICTIONARY:
				return int(GlobalTracker.inventory["bag_recyc_contents"].get(item_id, 0))
			return 0
		"bag_non":
			if GlobalTracker.inventory.has("bag_non_contents") and typeof(GlobalTracker.inventory["bag_non_contents"]) == TYPE_DICTIONARY:
				return int(GlobalTracker.inventory["bag_non_contents"].get(item_id, 0))
			return 0
		_:
			return _get_washing_partition_qty("on_hand", item_id) + _get_washing_partition_qty("bag_recyc", item_id) + _get_washing_partition_qty("bag_non", item_id)

func _get_washing_selection_key(partition: String, item_id: String) -> String:
	return partition + "|" + item_id

func _set_washing_filter(mode: String) -> void:
	GlobalTracker.play_ui_click_safe()
	washing_filter_mode = mode
	_refresh_washing_filter_buttons()
	_rebuild_washing_item_list()

func _refresh_washing_filter_buttons() -> void:
	for mode_key in _washing_filter_btns.keys():
		var f_btn: Button = _washing_filter_btns[mode_key]
		if is_instance_valid(f_btn):
			GlobalTracker.apply_pixel_button(f_btn, "green" if mode_key == washing_filter_mode else "wood")

func _rebuild_washing_item_list() -> void:
	for child in washing_list_vbox.get_children():
		child.queue_free()
		
	washing_tex.texture = washing_frames[0]
	washing_tex.show()
	washing_empty_msg_lbl.hide()
	washing_empty_icon.hide()
	
	var dirty_types = ["dirty_plastic_bottle", "dirty_plastic_wrapper"]
	var partitions_to_check: Array[String] = []
	if washing_filter_mode == "all":
		partitions_to_check = ["on_hand", "bag_recyc", "bag_non"]
	else:
		partitions_to_check = [washing_filter_mode]
		
	var has_items = false
	
	for p_key in partitions_to_check:
		var p_tag = ""
		match p_key:
			"on_hand": p_tag = "On Hand"
			"bag_recyc": p_tag = "Recyclable Bag"
			"bag_non": p_tag = "Non-Recyclable Bag"
			
		for t in dirty_types:
			var inv_qty = _get_washing_partition_qty(p_key, t)
			if inv_qty > 0:
				has_items = true
				var sel_key = _get_washing_selection_key(p_key, t)
				if not _washing_selections.has(sel_key):
					_washing_selections[sel_key] = 0
				else:
					_washing_selections[sel_key] = clamp(int(_washing_selections[sel_key]), 0, inv_qty)
				var current_sel = int(_washing_selections[sel_key])
				
				var row = HBoxContainer.new()
				row.alignment = BoxContainer.ALIGNMENT_CENTER
				row.add_theme_constant_override("separation", 8)
				
				var icon = TextureRect.new()
				icon.texture = GlobalTracker.get_item_icon(t)
				icon.custom_minimum_size = Vector2(28, 28)
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.modulate = Color(0.85, 0.70, 0.45)
				row.add_child(icon)
				
				var name_l = Label.new()
				var base_name = t.replace("dirty_", "").capitalize().replace("_", " ")
				name_l.text = base_name + (" [" + p_tag + "]" if washing_filter_mode == "all" else "")
				name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				name_l.add_theme_font_size_override("font_size", 13)
				row.add_child(name_l)
				
				var sub_btn = Button.new()
				sub_btn.text = "<"
				sub_btn.custom_minimum_size = Vector2(24, 24)
				sub_btn.size = Vector2(24, 24)
				sub_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				sub_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				sub_btn.add_theme_font_size_override("font_size", 12)
				GlobalTracker.apply_pixel_button(sub_btn, "danger")
				row.add_child(sub_btn)
				
				var q_lbl = Label.new()
				q_lbl.text = str(current_sel) + " / " + str(inv_qty)
				q_lbl.custom_minimum_size = Vector2(52, 0)
				q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				row.add_child(q_lbl)
				
				var add_btn = Button.new()
				add_btn.text = ">"
				add_btn.custom_minimum_size = Vector2(24, 24)
				add_btn.size = Vector2(24, 24)
				add_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				add_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				add_btn.add_theme_font_size_override("font_size", 12)
				GlobalTracker.apply_pixel_button(add_btn, "green")
				row.add_child(add_btn)
				
				sub_btn.pressed.connect(func():
					var cur = int(_washing_selections.get(sel_key, 0))
					if cur > 0:
						cur -= 1
						_washing_selections[sel_key] = cur
						q_lbl.text = str(cur) + " / " + str(inv_qty)
						_update_wash_confirm_btn()
				)
				add_btn.pressed.connect(func():
					var cur = int(_washing_selections.get(sel_key, 0))
					if cur < inv_qty:
						cur += 1
						_washing_selections[sel_key] = cur
						q_lbl.text = str(cur) + " / " + str(inv_qty)
						_update_wash_confirm_btn()
				)
				
				washing_list_vbox.add_child(row)
				
	if not has_items:
		washing_tex.hide()
		washing_empty_icon.show()
		washing_empty_msg_lbl.show()
		wash_confirm_btn.disabled = true
	else:
		_update_wash_confirm_btn()

func open_washing_select() -> void:
	_safe_collapse_hud()
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("page_flip")
		
	_washing_selections.clear()
	washing_filter_mode = "all"
	wash_confirm_btn.disabled = false
	if is_instance_valid(wash_cancel_btn):
		wash_cancel_btn.disabled = false
	_refresh_washing_filter_buttons()
	_rebuild_washing_item_list()
	
	washing_select_panel.size = Vector2(620, 380)
	var vp_size = get_viewport().get_visible_rect().size
	washing_select_panel.position = (vp_size - Vector2(620, 380)) * 0.5
	
	washing_select_bg.show()
	washing_select_panel.show()
	washing_select_bg.add_to_group("ui_lock")

func _update_wash_confirm_btn() -> void:
	var total = 0
	for qty in _washing_selections.values():
		total += int(qty)
	wash_confirm_btn.disabled = (total == 0)

func _deduct_from_washing_partition(partition: String, item_id: String, qty: int) -> int:
	if qty <= 0:
		return 0
	match partition:
		"on_hand":
			var avail = int(GlobalTracker.inventory.get(item_id, 0))
			var take = min(avail, qty)
			if take > 0:
				GlobalTracker.inventory[item_id] = avail - take
				if GlobalTracker.inventory[item_id] <= 0:
					GlobalTracker.inventory.erase(item_id)
			return take
		"bag_recyc":
			if not GlobalTracker.inventory.has("bag_recyc_contents") or typeof(GlobalTracker.inventory["bag_recyc_contents"]) != TYPE_DICTIONARY:
				return 0
			var d_recyc: Dictionary = GlobalTracker.inventory["bag_recyc_contents"]
			var avail = int(d_recyc.get(item_id, 0))
			var take = min(avail, qty)
			if take > 0:
				d_recyc[item_id] = avail - take
				if d_recyc[item_id] <= 0:
					d_recyc.erase(item_id)
			return take
		"bag_non":
			if not GlobalTracker.inventory.has("bag_non_contents") or typeof(GlobalTracker.inventory["bag_non_contents"]) != TYPE_DICTIONARY:
				return 0
			var d_non: Dictionary = GlobalTracker.inventory["bag_non_contents"]
			var avail = int(d_non.get(item_id, 0))
			var take = min(avail, qty)
			if take > 0:
				d_non[item_id] = avail - take
				if d_non[item_id] <= 0:
					d_non.erase(item_id)
			return take
		_:
			return 0

func _on_wash_confirm_pressed() -> void:
	GlobalTracker.play_ui_click_safe()
	wash_confirm_btn.disabled = true
	if is_instance_valid(wash_cancel_btn):
		wash_cancel_btn.disabled = true
	
	# Disable filter buttons during animation
	for mode_key in _washing_filter_btns.keys():
		var f_btn: Button = _washing_filter_btns[mode_key]
		if is_instance_valid(f_btn):
			f_btn.disabled = true
	
	for child in washing_list_vbox.get_children():
		for btn in child.find_children("*", "Button", true, false):
			btn.disabled = true
			
	var total_washed = 0
	var items_to_reward = []
	
	for sel_key in _washing_selections.keys():
		var qty = int(_washing_selections[sel_key])
		if qty > 0 and "|" in str(sel_key):
			var parts = str(sel_key).split("|", true, 1)
			var p_key = parts[0]
			var t = parts[1]
			var taken = _deduct_from_washing_partition(p_key, t, qty)
			
			if taken > 0:
				total_washed += taken
				var clean_item = t.replace("dirty_", "")
				
				var target_dict = GlobalTracker.inventory
				if p_key == "bag_recyc":
					if not GlobalTracker.inventory.has("bag_recyc_contents"):
						GlobalTracker.inventory["bag_recyc_contents"] = {}
					target_dict = GlobalTracker.inventory["bag_recyc_contents"]
				elif p_key == "bag_non":
					if not GlobalTracker.inventory.has("bag_non_contents"):
						GlobalTracker.inventory["bag_non_contents"] = {}
					target_dict = GlobalTracker.inventory["bag_non_contents"]
					
				target_dict[clean_item] = int(target_dict.get(clean_item, 0)) + taken
				
				var entry_found = false
				for entry in items_to_reward:
					if entry["id"] == clean_item:
						entry["qty"] += taken
						entry_found = true
						break
				if not entry_found:
					items_to_reward.append({"id": clean_item, "qty": taken})
			
	if total_washed > 0:
		var points_earned = total_washed * 2
		GlobalTracker.eco_points += points_earned
		items_to_reward.append({"id": "eco_points", "qty": points_earned})
		
		GlobalTracker.save_game()
		if has_node("/root/HUDManager"):
			HUDManager.update_profile_stats()
			
		_pending_rewards = items_to_reward
		_play_washing_animation()
	else:
		washing_select_panel.hide()
		washing_select_bg.hide()
		washing_select_bg.remove_from_group("ui_lock")
		if is_instance_valid(wash_cancel_btn):
			wash_cancel_btn.disabled = false
		for mode_key in _washing_filter_btns.keys():
			var f_btn: Button = _washing_filter_btns[mode_key]
			if is_instance_valid(f_btn):
				f_btn.disabled = false

func _play_washing_animation() -> void:
	current_washing_frame = 0
	washing_cycles = 0
	washing_tex.texture = washing_frames[0]
	washing_timer.start()

func _on_washing_timer_tick() -> void:
	if washing_cycles < 3:
		current_washing_frame = (current_washing_frame + 1) % 3
		washing_tex.texture = washing_frames[current_washing_frame]
		if current_washing_frame == 2:
			washing_cycles += 1
	else:
		washing_timer.stop()
		washing_tex.texture = washing_frames[3]
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("success")
			
		get_tree().create_timer(1.0).timeout.connect(func():
			if is_instance_valid(wash_cancel_btn):
				wash_cancel_btn.disabled = false
			for mode_key in _washing_filter_btns.keys():
				var f_btn: Button = _washing_filter_btns[mode_key]
				if is_instance_valid(f_btn):
					f_btn.disabled = false
			for entry in _pending_rewards:
				var item_id: String = str(entry.get("id", ""))
				var qty: int = int(entry.get("qty", 1))
				if item_id != "":
					show_loot_toast(item_id, qty, "")
			_pending_rewards.clear()
			_washing_selections.clear()
			_rebuild_washing_item_list()
		)
# --- END WASHING STATION UI ---

# --- CENTER FLOATING ALERT ---
func show_center_alert(msg: String) -> void:
	_safe_collapse_hud()
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("error")
	
	if ResourceLoader.exists("res://Assets/Icons/information.png"):
		center_alert_icon.texture = load("res://Assets/Icons/information.png")
	
	center_alert_label.text = msg
	center_alert_panel.reset_size()
	var vp_size = get_viewport().get_visible_rect().size
	center_alert_panel.position = (vp_size - center_alert_panel.size) * 0.5
	
	global_alert_blocker.show()
	center_alert_panel.show()
	center_alert_timer.start(1.0)

func show_center_alert_with_icon(msg: String, icon_path: String = "res://Assets/Icons/information.png") -> void:
	_safe_collapse_hud()
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("error")
	
	if icon_path != "" and ResourceLoader.exists(icon_path):
		center_alert_icon.texture = load(icon_path)
	elif ResourceLoader.exists("res://Assets/Icons/information.png"):
		center_alert_icon.texture = load("res://Assets/Icons/information.png")
	
	center_alert_label.text = msg
	center_alert_panel.reset_size()
	var vp_size = get_viewport().get_visible_rect().size
	center_alert_panel.position = (vp_size - center_alert_panel.size) * 0.5
	
	global_alert_blocker.show()
	center_alert_panel.show()
	center_alert_timer.start(1.0)

func hide_center_alert() -> void:
	if not center_alert_panel.visible: return
	center_alert_panel.hide()
	global_alert_blocker.hide()
	center_alert_timer.stop()
# --- END CENTER FLOATING ALERT ---

func _on_tree_node_added(node: Node) -> void:
	if node is Button and not is_ancestor_of(node):
		call_deferred("_style_external_button", node)

func _style_external_button(btn: Button) -> void:
	if not is_instance_valid(btn) or btn.flat:
		return
	if btn == _hooked_interact_btn:
		return
	if has_node("/root/HUDManager") and get_node("/root/HUDManager").is_ancestor_of(btn):
		return
	GlobalTracker.apply_pixel_button(btn, "wood")

func _style_current_scene_buttons() -> void:
	if get_tree().current_scene:
		for btn in get_tree().current_scene.find_children("*", "Button", true, false):
			if btn is Button:
				_style_external_button(btn)

func _strip_circle_button_text_deferred() -> void:
	if is_instance_valid(_hooked_interact_btn) and _hooked_interact_btn.visible:
		var raw: String = _hooked_interact_btn.text.strip_edges()
		var is_door: bool = false
		
		if raw != "":
			_last_interact_mode_is_talk = ("talk" in raw.to_lower())
			is_door = ("door" in raw.to_lower() or "gate" in raw.to_lower())
			
			if _last_interact_mode_is_talk:
				_last_interact_label_text = "Talk"
			elif "pick up" in raw.to_lower() or "collect" in raw.to_lower():
				_last_interact_label_text = "Pick Up"
			else:
				_last_interact_label_text = raw
				
			_hooked_interact_btn.text = ""
			_hooked_interact_btn.icon = null
			
		_hooked_interact_btn.custom_minimum_size = Vector2(80, 80)
		_hooked_interact_btn.size = Vector2(80, 80)
		
		if is_instance_valid(_interact_icon_rect):
			if is_door:
				_interact_icon_rect.texture = GlobalTracker.get_ui_icon("door")
			else:
				_interact_icon_rect.texture = GlobalTracker.get_ui_icon("talk_bubble" if _last_interact_mode_is_talk else "palm_hand")
				
		if is_instance_valid(_interact_under_label):
			_interact_under_label.text = _last_interact_label_text

func _find_hud_interact_button(hud: Node) -> Button:
	for prop in ["interact_bubble_btn", "interact_btn", "interact_button", "bubble_btn"]:
		var val = hud.get(prop)
		if val is Button:
			return val
	var by_name = hud.get_node_or_null("InteractBubble")
	if by_name is Button:
		return by_name
	return null

func _update_circular_interact_button() -> void:
	if not has_node("/root/HUDManager"):
		return
	var hud = get_node("/root/HUDManager")
	var ibtn: Button = _find_hud_interact_button(hud)
	if ibtn == null:
		return
		
	if _hooked_interact_btn != ibtn:
		_hooked_interact_btn = ibtn
		ibtn.focus_mode = Control.FOCUS_NONE
		ibtn.flat = false
		ibtn.clip_contents = false
		ibtn.add_theme_stylebox_override("normal", GlobalTracker.get_circle_button_style("normal"))
		ibtn.add_theme_stylebox_override("hover", GlobalTracker.get_circle_button_style("hover"))
		ibtn.add_theme_stylebox_override("pressed", GlobalTracker.get_circle_button_style("pressed"))
		ibtn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		
		ibtn.add_theme_font_size_override("font_size", 1)
		for col_name in ["font_color", "font_focus_color", "font_hover_color", "font_hover_pressed_color", "font_pressed_color", "font_disabled_color", "font_outline_color"]:
			ibtn.add_theme_color_override(col_name, Color(0, 0, 0, 0))
		ibtn.add_theme_constant_override("outline_size", 0)
		
		for old_child in ibtn.get_children():
			if old_child is CanvasItem:
				old_child.hide()
				
		var center_wrap = CenterContainer.new()
		center_wrap.name = "CircleIconCenter"
		center_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ibtn.add_child(center_wrap)
		
		_interact_icon_rect = TextureRect.new()
		_interact_icon_rect.name = "CircleIcon"
		_interact_icon_rect.custom_minimum_size = Vector2(38, 38)
		_interact_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_interact_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_interact_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_interact_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center_wrap.add_child(_interact_icon_rect)
		
		_interact_under_label = Label.new()
		_interact_under_label.name = "UnderLabel"
		_interact_under_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_interact_under_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_interact_under_label.offset_left = -70
		_interact_under_label.offset_right = 70
		_interact_under_label.offset_top = 4
		_interact_under_label.offset_bottom = 26
		_interact_under_label.add_theme_font_size_override("font_size", 15)
		_interact_under_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_interact_under_label.add_theme_constant_override("outline_size", 4)
		_interact_under_label.self_modulate = Color(0.98, 0.94, 0.82)
		_interact_under_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ibtn.add_child(_interact_under_label)
		
	_strip_circle_button_text_deferred()

func _can_accept_click() -> bool:
	var now: int = Time.get_ticks_msec()
	if now - _last_click_msec < CLICK_DEBOUNCE_MS:
		return false
	_last_click_msec = now
	return true

func _build_ui() -> void:
	dialog_box = Panel.new()
	dialog_box.name = "DialogBox"
	dialog_box.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("dialogue_top_only"))
	
	dialog_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dialog_box.offset_top = -FIXED_BOX_H
	dialog_box.offset_bottom = 0
	dialog_box.offset_left = 0
	dialog_box.offset_right = 0
	add_child(dialog_box)
	
	portrait_container = Control.new()
	portrait_container.name = "PortraitContainer"
	portrait_container.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	portrait_container.offset_left = 14
	portrait_container.offset_right = 14 + PORTRAIT_SIZE
	portrait_container.offset_top = -PORTRAIT_SIZE
	portrait_container.offset_bottom = 0
	portrait_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog_box.add_child(portrait_container)
	
	portrait_rect = TextureRect.new()
	portrait_rect.name = "PortraitRect"
	portrait_rect.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	portrait_rect.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	portrait_rect.offset_left = 0
	portrait_rect.offset_right = PORTRAIT_SIZE
	portrait_rect.offset_top = -PORTRAIT_SIZE
	portrait_rect.offset_bottom = 0
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_container.add_child(portrait_rect)
	
	dialog_margin = MarginContainer.new()
	dialog_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	dialog_margin.add_theme_constant_override("margin_left", 20)
	dialog_margin.add_theme_constant_override("margin_top", 14)
	dialog_margin.add_theme_constant_override("margin_right", 24)
	dialog_margin.add_theme_constant_override("margin_bottom", 10)
	dialog_box.add_child(dialog_margin)
	
	var main_hbox = HBoxContainer.new()
	main_hbox.add_theme_constant_override("separation", 18)
	dialog_margin.add_child(main_hbox)
	
	portrait_spacer = Control.new()
	portrait_spacer.custom_minimum_size = Vector2(PORTRAIT_SIZE, 0)
	main_hbox.add_child(portrait_spacer)
	
	var text_vbox = VBoxContainer.new()
	text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_vbox.add_theme_constant_override("separation", 6)
	main_hbox.add_child(text_vbox)
	
	text_label = Label.new()
	text_label.add_theme_font_size_override("font_size", 20)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_label.add_theme_color_override("font_outline_color", Color.BLACK)
	text_label.add_theme_constant_override("outline_size", 3)
	
	text_margin = MarginContainer.new()
	text_margin.add_theme_constant_override("margin_top", 6)
	text_margin.add_theme_constant_override("margin_bottom", 46)
	text_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_margin.add_child(text_label)
	text_vbox.add_child(text_margin)
	
	inline_reward_container = HBoxContainer.new()
	inline_reward_container.alignment = BoxContainer.ALIGNMENT_BEGIN
	inline_reward_container.add_theme_constant_override("separation", 12)
	inline_reward_container.custom_minimum_size = Vector2(0, 68)
	inline_reward_container.hide()
	text_vbox.add_child(inline_reward_container)
	
	var reward_tag_lbl = Label.new()
	reward_tag_lbl.text = "REWARDS RECEIVED:"
	reward_tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reward_tag_lbl.add_theme_font_size_override("font_size", 14)
	reward_tag_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	reward_tag_lbl.add_theme_constant_override("outline_size", 3)
	reward_tag_lbl.self_modulate = Color(1.0, 0.92, 0.55)
	inline_reward_container.add_child(reward_tag_lbl)
	
	inline_reward_slots_hbox = HBoxContainer.new()
	inline_reward_slots_hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	inline_reward_slots_hbox.add_theme_constant_override("separation", 12)
	inline_reward_container.add_child(inline_reward_slots_hbox)
	
	var btn_margin = MarginContainer.new()
	btn_margin.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_margin.offset_left = -146
	btn_margin.offset_top = -56
	btn_margin.offset_right = -20
	btn_margin.offset_bottom = -16
	dialog_box.add_child(btn_margin)
	
	next_btn = Button.new()
	next_btn.text = "Next"
	next_btn.icon = GlobalTracker.get_ui_icon("arrow_right")
	next_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	next_btn.add_theme_constant_override("h_separation", 8)
	next_btn.add_theme_font_size_override("font_size", 18)
	GlobalTracker.apply_pixel_button(next_btn, "wood")
	next_btn.pressed.connect(_on_next_pressed)
	btn_margin.add_child(next_btn)
	
	close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.add_theme_font_size_override("font_size", 18)
	GlobalTracker.apply_pixel_button(close_btn, "wood")
	close_btn.pressed.connect(_on_close_pressed)
	btn_margin.add_child(close_btn)
	
	standalone_continue_btn = Button.new()
	standalone_continue_btn.text = "Continue"
	standalone_continue_btn.icon = GlobalTracker.get_ui_icon("arrow_right")
	standalone_continue_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	standalone_continue_btn.add_theme_constant_override("h_separation", 8)
	standalone_continue_btn.add_theme_font_size_override("font_size", 18)
	GlobalTracker.apply_pixel_button(standalone_continue_btn, "wood")
	standalone_continue_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	standalone_continue_btn.offset_left = -162
	standalone_continue_btn.offset_top = -56
	standalone_continue_btn.offset_right = -20
	standalone_continue_btn.offset_bottom = -16
	standalone_continue_btn.pressed.connect(_on_next_pressed)
	standalone_continue_btn.hide()
	add_child(standalone_continue_btn)
	
	choice_hbox = HBoxContainer.new()
	choice_hbox.alignment = BoxContainer.ALIGNMENT_END
	choice_hbox.add_theme_constant_override("separation", 12)
	choice_hbox.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	choice_hbox.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	choice_hbox.offset_left = -680
	choice_hbox.offset_top = -56
	choice_hbox.offset_right = -20
	choice_hbox.offset_bottom = -16
	dialog_box.add_child(choice_hbox)
	
	btn_yes = Button.new()
	btn_yes.custom_minimum_size = Vector2(140, 40)
	btn_yes.add_theme_font_size_override("font_size", 16)
	GlobalTracker.apply_pixel_button(btn_yes, "green")
	btn_yes.pressed.connect(_on_choice_made.bind(true))
	choice_hbox.add_child(btn_yes)
	
	btn_no = Button.new()
	btn_no.custom_minimum_size = Vector2(140, 40)
	btn_no.add_theme_font_size_override("font_size", 16)
	GlobalTracker.apply_pixel_button(btn_no, "wood")
	btn_no.pressed.connect(_on_choice_made.bind(false))
	choice_hbox.add_child(btn_no)
	
	var vp_size = get_viewport().get_visible_rect().size
	
	# INITIALIZE CENTER ALERT (WITHOUT X BUTTON)
	global_alert_blocker = ColorRect.new()
	global_alert_blocker.color = Color(0, 0, 0, 0)
	global_alert_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	global_alert_blocker.hide()
	add_child(global_alert_blocker)
	
	center_alert_panel = PanelContainer.new()
	center_alert_panel.name = "CenterAlertPanel"
	center_alert_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	
	var alert_vbox = VBoxContainer.new()
	alert_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	alert_vbox.add_theme_constant_override("separation", 16)
	center_alert_panel.add_child(alert_vbox)
	
	center_alert_icon = TextureRect.new()
	center_alert_icon.custom_minimum_size = Vector2(64, 64)
	center_alert_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	center_alert_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	center_alert_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://Assets/Icons/information.png"):
		center_alert_icon.texture = load("res://Assets/Icons/information.png")
	alert_vbox.add_child(center_alert_icon)
	
	center_alert_label = Label.new()
	center_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_alert_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center_alert_label.add_theme_font_size_override("font_size", 16)
	center_alert_label.custom_minimum_size = Vector2(300, 0)
	
	var center_margin = MarginContainer.new()
	center_margin.add_theme_constant_override("margin_left", 20)
	center_margin.add_theme_constant_override("margin_right", 20)
	center_margin.add_theme_constant_override("margin_top", 10)
	center_margin.add_theme_constant_override("margin_bottom", 20)
	center_margin.add_child(center_alert_label)
	alert_vbox.add_child(center_margin)
	
	center_alert_panel.hide()
	add_child(center_alert_panel)
	
	center_alert_timer = Timer.new()
	center_alert_timer.name = "CenterAlertTimer"
	center_alert_timer.wait_time = 1.0
	center_alert_timer.one_shot = true
	center_alert_timer.timeout.connect(hide_center_alert)
	center_alert_panel.add_child(center_alert_timer)
	
	# ADD BACKGROUND DIM FOR WASHING UI
	washing_select_bg = ColorRect.new()
	washing_select_bg.name = "WashingSelectBG"
	washing_select_bg.color = Color(0.04, 0.05, 0.06, 0.72)
	washing_select_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	washing_select_bg.hide()
	add_child(washing_select_bg)
	
	# INITIALIZE UNIFIED WASHING SELECTION UI
	washing_select_panel = Panel.new()
	washing_select_panel.name = "WashingSelectPanel"
	var ws_size := Vector2(620, 380)
	washing_select_panel.custom_minimum_size = ws_size
	washing_select_panel.size = ws_size
	washing_select_panel.clip_contents = true
	washing_select_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	washing_select_panel.hide()
	
	var ws_margin = MarginContainer.new()
	ws_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ws_margin.add_theme_constant_override("margin_left", 16)
	ws_margin.add_theme_constant_override("margin_right", 16)
	ws_margin.add_theme_constant_override("margin_top", 12)
	ws_margin.add_theme_constant_override("margin_bottom", 12)
	washing_select_panel.add_child(ws_margin)
	
	var ws_main_vbox = VBoxContainer.new()
	ws_main_vbox.add_theme_constant_override("separation", 10)
	ws_margin.add_child(ws_main_vbox)
	
	var ws_title = Label.new()
	ws_title.text = "Washing Station"
	ws_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ws_title.add_theme_font_size_override("font_size", 20)
	ws_title.self_modulate = Color(1.0, 0.92, 0.58)
	ws_main_vbox.add_child(ws_title)
	
	var filter_hbox = HBoxContainer.new()
	filter_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	filter_hbox.add_theme_constant_override("separation", 6)
	ws_main_vbox.add_child(filter_hbox)
	
	var filter_defs = [
		{"mode": "all", "label": "All"},
		{"mode": "on_hand", "label": "On Hand"},
		{"mode": "bag_recyc", "label": "Recyclable Bag"},
		{"mode": "bag_non", "label": "Non-Recyclable Bag"}
	]
	_washing_filter_btns.clear()
	for f_def in filter_defs:
		var f_mode: String = str(f_def["mode"])
		var f_btn = Button.new()
		f_btn.text = str(f_def["label"])
		f_btn.custom_minimum_size = Vector2(0, 30)
		f_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f_btn.add_theme_font_size_override("font_size", 12)
		GlobalTracker.apply_pixel_button(f_btn, "green" if f_mode == washing_filter_mode else "wood")
		f_btn.pressed.connect(_set_washing_filter.bind(f_mode))
		filter_hbox.add_child(f_btn)
		_washing_filter_btns[f_mode] = f_btn
	
	ws_main_vbox.add_child(HSeparator.new())
	
	var split_hbox = HBoxContainer.new()
	split_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_hbox.add_theme_constant_override("separation", 16)
	ws_main_vbox.add_child(split_hbox)
	
	var left_panel = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	split_hbox.add_child(left_panel)
	
	var ws_scroll = ScrollContainer.new()
	ws_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ws_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ws_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ws_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	left_panel.add_child(ws_scroll)
	
	washing_list_vbox = VBoxContainer.new()
	washing_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	washing_list_vbox.add_theme_constant_override("separation", 10)
	ws_scroll.add_child(washing_list_vbox)
	
	var right_vbox = VBoxContainer.new()
	right_vbox.custom_minimum_size = Vector2(220, 260)
	split_hbox.add_child(right_vbox)
	
	var content_spacer = VBoxContainer.new()
	content_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_spacer.alignment = BoxContainer.ALIGNMENT_CENTER
	content_spacer.add_theme_constant_override("separation", 16)
	right_vbox.add_child(content_spacer)
	
	washing_tex = TextureRect.new()
	washing_tex.custom_minimum_size = Vector2(112, 112)
	washing_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	washing_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	washing_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	content_spacer.add_child(washing_tex)
	
	# EMPTY STATE ICON AND LABEL
	washing_empty_icon = TextureRect.new()
	washing_empty_icon.custom_minimum_size = Vector2(64, 64)
	washing_empty_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	washing_empty_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	washing_empty_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://Assets/Icons/information.png"):
		washing_empty_icon.texture = load("res://Assets/Icons/information.png")
	washing_empty_icon.hide()
	content_spacer.add_child(washing_empty_icon)
	
	washing_empty_msg_lbl = Label.new()
	washing_empty_msg_lbl.text = "You have no contaminated\nplastics in your\nbackpack to wash."
	washing_empty_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	washing_empty_msg_lbl.add_theme_font_size_override("font_size", 14)
	washing_empty_msg_lbl.hide()
	content_spacer.add_child(washing_empty_msg_lbl)
	
	var btn_vbox = VBoxContainer.new()
	btn_vbox.add_theme_constant_override("separation", 10)
	btn_vbox.alignment = BoxContainer.ALIGNMENT_END
	right_vbox.add_child(btn_vbox)
	
	wash_confirm_btn = Button.new()
	wash_confirm_btn.text = "Wash Items"
	wash_confirm_btn.custom_minimum_size = Vector2(140, 42)
	GlobalTracker.apply_pixel_button(wash_confirm_btn, "green")
	btn_vbox.add_child(wash_confirm_btn)
	
	wash_cancel_btn = Button.new()
	wash_cancel_btn.text = "Close"
	wash_cancel_btn.custom_minimum_size = Vector2(140, 42)
	GlobalTracker.apply_pixel_button(wash_cancel_btn, "wood")
	btn_vbox.add_child(wash_cancel_btn)
	
	add_child(washing_select_panel)
	
	wash_confirm_btn.pressed.connect(_on_wash_confirm_pressed)
	wash_cancel_btn.pressed.connect(func():
		GlobalTracker.play_ui_click_safe()
		washing_select_panel.hide()
		washing_select_bg.hide()
		washing_select_bg.remove_from_group("ui_lock")
	)
	
	washing_timer = Timer.new()
	washing_timer.wait_time = 0.25
	washing_timer.timeout.connect(_on_washing_timer_tick)
	add_child(washing_timer)
	
	for i in range(4):
		washing_frames.append(_generate_washing_frame(i))

# --- REWARD & QUESTION DISPLAYS MODIFIED TO RETAIN PORTRAITS ---
func show_reward_items(rewards: Array) -> void:
	for child in inline_reward_slots_hbox.get_children():
		child.queue_free()
		
	_pending_rewards = rewards.duplicate(true)
		
	for entry in rewards:
		var item_id: String = str(entry.get("id", ""))
		var qty: int = int(entry.get("qty", 1))
		if item_id == "":
			continue
		var slot_widget = create_item_reward_slot(item_id, qty)
		inline_reward_slots_hbox.add_child(slot_widget)
		
	dialog_box.offset_top = -FIXED_BOX_H
	text_label.add_theme_font_size_override("font_size", 18)
	text_margin.add_theme_constant_override("margin_bottom", 6)
	inline_reward_container.show()

func create_item_reward_slot(item_id: String, qty: int) -> VBoxContainer:
	var slot_vbox = VBoxContainer.new()
	slot_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	slot_vbox.add_theme_constant_override("separation", 2)
	slot_vbox.custom_minimum_size = Vector2(76, 68)
	
	var center_wrap = CenterContainer.new()
	slot_vbox.add_child(center_wrap)
	
	var icon_box = PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(48, 48)
	icon_box.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("slot_selected"))
	center_wrap.add_child(icon_box)
	
	var icon_holder = Control.new()
	icon_holder.custom_minimum_size = Vector2(36, 36)
	icon_box.add_child(icon_holder)
	
	var icon_tex = TextureRect.new()
	icon_tex.custom_minimum_size = Vector2(36, 36)
	icon_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_tex.texture = GlobalTracker.get_item_icon(item_id)
	icon_holder.add_child(icon_tex)
	
	var qty_lbl = Label.new()
	qty_lbl.text = ("+" + str(qty)) if item_id == "eco_points" else ("x" + str(qty))
	qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	qty_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	qty_lbl.offset_right = 2
	qty_lbl.offset_bottom = 3
	qty_lbl.add_theme_font_size_override("font_size", 12)
	qty_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	qty_lbl.add_theme_constant_override("outline_size", 4)
	qty_lbl.self_modulate = Color(1.0, 0.95, 0.55)
	icon_holder.add_child(qty_lbl)
	
	var name_lbl = Label.new()
	name_lbl.text = "Eco-Points" if item_id == "eco_points" else item_id.capitalize().replace("_", " ")
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	name_lbl.add_theme_constant_override("outline_size", 3)
	name_lbl.self_modulate = Color(0.92, 0.95, 0.92)
	slot_vbox.add_child(name_lbl)
	
	return slot_vbox

func hide_reward_items() -> void:
	if inline_reward_container:
		inline_reward_container.hide()
	if dialog_box:
		dialog_box.offset_top = -FIXED_BOX_H
	if text_label:
		text_label.add_theme_font_size_override("font_size", 20)
	if text_margin:
		text_margin.add_theme_constant_override("margin_bottom", 46)

func _build_quest_book_ui() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	
	quest_book_bg = ColorRect.new()
	quest_book_bg.name = "QuestBookOverlay"
	quest_book_bg.color = Color(0.04, 0.05, 0.07, 0.72)
	quest_book_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quest_book_bg.hide()
	add_child(quest_book_bg)
	
	var book_cover = PanelContainer.new()
	var book_w: float = clamp(vp_size.x * 0.76, 700.0, 860.0)
	var book_h: float = clamp(vp_size.y * 0.82, 460.0, 540.0)
	book_cover.size = Vector2(book_w, book_h)
	book_cover.position = (vp_size - book_cover.size) * 0.5
	book_cover.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("book_cover"))
	quest_book_bg.add_child(book_cover)
	
	var book_vbox = VBoxContainer.new()
	book_vbox.add_theme_constant_override("separation", 8)
	book_cover.add_child(book_vbox)
	
	var top_bar = HBoxContainer.new()
	book_vbox.add_child(top_bar)
	
	var book_header = Label.new()
	book_header.text = "SINALHAN HIGH SCHOOL YES-O FIELD JOURNAL"
	book_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	book_header.add_theme_font_size_override("font_size", 20)
	book_header.add_theme_color_override("font_outline_color", Color.BLACK)
	book_header.add_theme_constant_override("outline_size", 4)
	book_header.self_modulate = Color(1.0, 0.90, 0.62)
	top_bar.add_child(book_header)
	
	var close_book_btn = Button.new()
	close_book_btn.text = "X"
	close_book_btn.custom_minimum_size = Vector2(40, 34)
	close_book_btn.add_theme_font_size_override("font_size", 16)
	GlobalTracker.apply_pixel_button(close_book_btn, "danger")
	close_book_btn.pressed.connect(close_quest_book)
	top_bar.add_child(close_book_btn)
	
	var pages_hbox = HBoxContainer.new()
	pages_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages_hbox.add_theme_constant_override("separation", 0)
	book_vbox.add_child(pages_hbox)
	
	var left_page = PanelContainer.new()
	left_page.custom_minimum_size = Vector2(book_w * 0.40, 0)
	left_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_page.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("book_page"))
	pages_hbox.add_child(left_page)
	
	var left_vbox = VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 8)
	left_page.add_child(left_vbox)
	
	var left_title = Label.new()
	left_title.text = "QUEST PROGRESSION LOG"
	left_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_title.add_theme_font_size_override("font_size", 15)
	left_title.self_modulate = Color(0.75, 0.92, 0.75)
	left_vbox.add_child(left_title)
	
	left_vbox.add_child(HSeparator.new())
	
	var left_scroll = ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(left_scroll)
	
	quest_list_vbox = VBoxContainer.new()
	quest_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest_list_vbox.add_theme_constant_override("separation", 8)
	left_scroll.add_child(quest_list_vbox)
	
	var spine_rect = ColorRect.new()
	spine_rect.custom_minimum_size = Vector2(10, 0)
	spine_rect.color = Color(0.10, 0.06, 0.04, 1.0)
	pages_hbox.add_child(spine_rect)
	
	var right_page = PanelContainer.new()
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_page.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("book_page"))
	pages_hbox.add_child(right_page)
	
	var right_vbox = VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 8)
	right_page.add_child(right_vbox)
	
	quest_right_title = Label.new()
	quest_right_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quest_right_title.add_theme_font_size_override("font_size", 18)
	quest_right_title.add_theme_color_override("font_outline_color", Color.BLACK)
	quest_right_title.add_theme_constant_override("outline_size", 3)
	quest_right_title.self_modulate = Color(1.0, 0.92, 0.58)
	right_vbox.add_child(quest_right_title)
	
	var desc_box = PanelContainer.new()
	desc_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_box.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	right_vbox.add_child(desc_box)
	
	var desc_scroll = ScrollContainer.new()
	desc_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_box.add_child(desc_scroll)
	
	quest_right_desc = Label.new()
	quest_right_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest_right_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_right_desc.add_theme_font_size_override("font_size", 14)
	quest_right_desc.self_modulate = Color(0.92, 0.92, 0.88)
	desc_scroll.add_child(quest_right_desc)
	
	var npc_panel = PanelContainer.new()
	npc_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	right_vbox.add_child(npc_panel)
	
	var npc_hbox = HBoxContainer.new()
	npc_hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	npc_hbox.add_theme_constant_override("separation", 12)
	npc_panel.add_child(npc_hbox)
	
	quest_npc_portrait = TextureRect.new()
	quest_npc_portrait.custom_minimum_size = Vector2(44, 44)
	quest_npc_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	quest_npc_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	npc_hbox.add_child(quest_npc_portrait)
	
	quest_npc_name_lbl = Label.new()
	quest_npc_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quest_npc_name_lbl.add_theme_font_size_override("font_size", 15)
	quest_npc_name_lbl.self_modulate = Color(0.75, 0.95, 0.75)
	npc_hbox.add_child(quest_npc_name_lbl)
	
	var rewards_panel = PanelContainer.new()
	rewards_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	right_vbox.add_child(rewards_panel)
	
	var rewards_vbox = VBoxContainer.new()
	rewards_vbox.add_theme_constant_override("separation", 4)
	rewards_panel.add_child(rewards_vbox)
	
	var rew_header = Label.new()
	rew_header.text = "COMPLETION REWARDS:"
	rew_header.add_theme_font_size_override("font_size", 13)
	rew_header.self_modulate = Color(1.0, 0.90, 0.55)
	rewards_vbox.add_child(rew_header)
	
	quest_rewards_hbox = HBoxContainer.new()
	quest_rewards_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	quest_rewards_hbox.add_theme_constant_override("separation", 14)
	rewards_vbox.add_child(quest_rewards_hbox)

func _on_quest_stack_updated() -> void:
	if not GlobalTracker.quest_history.is_empty():
		selected_quest_id = GlobalTracker.quest_history.back()
	if quest_book_bg and quest_book_bg.visible:
		_refresh_quest_book_ui()

func open_quest_book() -> void:
	if not _can_accept_click():
		return
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("page_flip")
	GlobalTracker.has_unread_quest = false
	if has_node("/root/HUDManager") and HUDManager.has_method("update_quest_ui"):
		HUDManager.update_quest_ui()
	if not GlobalTracker.quest_history.is_empty():
		selected_quest_id = GlobalTracker.quest_history.back()
	_refresh_quest_book_ui()
	quest_book_bg.add_to_group("ui_lock")
	quest_book_bg.show()

func close_quest_book() -> void:
	if not _can_accept_click():
		return
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("page_flip")
	if quest_book_bg:
		quest_book_bg.remove_from_group("ui_lock")
		quest_book_bg.hide()

func _refresh_quest_book_ui() -> void:
	for child in quest_list_vbox.get_children():
		child.queue_free()
		
	var hist: Array[String] = GlobalTracker.quest_history
	for i in range(hist.size()):
		var q_id: String = hist[i]
		if not GlobalTracker.QUEST_CATALOG.has(q_id):
			continue
		var q_data: Dictionary = GlobalTracker.QUEST_CATALOG[q_id]
		var is_completed: bool = (i < hist.size() - 1) or (q_id == "q7_chapter_complete")
		
		var q_btn = Button.new()
		q_btn.custom_minimum_size = Vector2(0, 46)
		q_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		q_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		q_btn.icon = GlobalTracker.get_ui_icon("checkbox_checked" if is_completed else "checkbox_unchecked")
		q_btn.text = " " + str(q_data["title"])
		q_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q_btn.add_theme_font_size_override("font_size", 13)
		
		var accent_mode: String = "green" if q_id == selected_quest_id else "wood"
		GlobalTracker.apply_pixel_button(q_btn, accent_mode)
			
		q_btn.pressed.connect(func():
			if not _can_accept_click():
				return
			if has_node("/root/AudioManager"):
				get_node("/root/AudioManager").play_sfx("page_flip")
			selected_quest_id = q_id
			_refresh_quest_book_ui()
		)
		quest_list_vbox.add_child(q_btn)
		
	if GlobalTracker.QUEST_CATALOG.has(selected_quest_id):
		var sel_data: Dictionary = GlobalTracker.QUEST_CATALOG[selected_quest_id]
		quest_right_title.text = str(sel_data["title"])
		quest_right_desc.text = str(sel_data["description"])
		quest_npc_name_lbl.text = "Target NPC: " + str(sel_data["npc_name"])
		
		var p_path: String = str(sel_data.get("npc_portrait", ""))
		if p_path != "" and ResourceLoader.exists(p_path):
			quest_npc_portrait.texture = load(p_path)
			quest_npc_portrait.show()
		else:
			quest_npc_portrait.hide()
			
		for child in quest_rewards_hbox.get_children():
			child.queue_free()
			
		var rew_list: Array = sel_data.get("rewards", [])
		for r_entry in rew_list:
			var slot = create_item_reward_slot(str(r_entry["id"]), int(r_entry["qty"]))
			quest_rewards_hbox.add_child(slot)

func _build_fifo_toast_system() -> void:
	toast_root = Control.new()
	toast_root.name = "FIFOLootToastRoot"
	toast_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_root)

func show_loot_toast(item_id: String, qty: int, extra_tag: String = "") -> void:
	var non_removing: Array[Dictionary] = []
	for entry in active_toasts:
		if not entry["removing"]:
			non_removing.append(entry)
			
	if non_removing.size() >= MAX_FIFO_TOASTS:
		_evict_fifo_toast(non_removing[0])
		
	var card = _create_toast_card(item_id, qty, extra_tag)
	toast_root.add_child(card)
	
	var new_entry: Dictionary = {
		"node": card,
		"removing": false
	}
	active_toasts.append(new_entry)
	
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var active_count: int = _get_non_removing_count()
	var top_slot_y: float = _get_slot_y(active_count - 1)
	card.position = Vector2((vp_size.x - TOAST_CARD_W) * 0.5, top_slot_y - 24.0)
	card.modulate.a = 0.0
	
	_relayout_fifo_toasts()
	
	get_tree().create_timer(2.8).timeout.connect(func():
		if active_toasts.has(new_entry) and not new_entry["removing"]:
			_evict_fifo_toast(new_entry)
	)

func _create_toast_card(item_id: String, qty: int, extra_tag: String) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(TOAST_CARD_W, TOAST_CARD_H)
	panel.size = Vector2(TOAST_CARD_W, TOAST_CARD_H)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("toast"))
	
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hbox)
	
	var icon_rect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(28, 28)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.texture = GlobalTracker.get_item_icon(item_id)
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(icon_rect)
	
	var display_name: String = item_id.capitalize().replace("_", " ")
	var lbl = Label.new()
	
	lbl.text = "+" + str(qty) + "x " + display_name + (" [" + extra_tag + "]" if extra_tag != "" else "")
	
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	
	if extra_tag == "Contaminated" or "dirty" in item_id:
		lbl.self_modulate = Color(0.85, 0.70, 0.45) 
	else:
		lbl.self_modulate = Color(0.92, 0.98, 0.88) 
		
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(lbl)
	
	return panel

func _get_non_removing_count() -> int:
	var c: int = 0
	for entry in active_toasts:
		if not entry["removing"]:
			c += 1
	return c

func _get_slot_y(slot_idx: int) -> float:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var base_bottom_y: float = vp_size.y - 26.0 - TOAST_CARD_H
	return base_bottom_y - float(slot_idx) * (TOAST_CARD_H + TOAST_GAP)

func _relayout_fifo_toasts() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var center_x: float = (vp_size.x - TOAST_CARD_W) * 0.5
	var slot_idx: int = 0
	
	for entry in active_toasts:
		if entry["removing"]:
			continue
		var node: Control = entry["node"]
		if is_instance_valid(node):
			var target_pos := Vector2(center_x, _get_slot_y(slot_idx))
			var tw = create_tween().set_parallel(true)
			tw.tween_property(node, "position", target_pos, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(node, "modulate:a", 1.0, 0.20)
		slot_idx += 1

func _evict_fifo_toast(entry: Dictionary) -> void:
	if entry["removing"]:
		return
	entry["removing"] = true
	var node: Control = entry["node"]
	
	_relayout_fifo_toasts()
	
	if is_instance_valid(node):
		var tw = create_tween().set_parallel(true)
		tw.tween_property(node, "position:y", node.position.y + 34.0, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(node, "modulate:a", 0.0, 0.25)
		await tw.finished
		if is_instance_valid(node):
			node.queue_free()
	active_toasts.erase(entry)

func _build_visual_popup() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	
	visual_popup_panel = PanelContainer.new()
	visual_popup_panel.name = "VisualInspectionPopup"
	visual_popup_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	visual_popup_panel.add_child(vbox)
	
	visual_popup_tex = TextureRect.new()
	visual_popup_tex.custom_minimum_size = Vector2(360, 210)
	visual_popup_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	visual_popup_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(visual_popup_tex)
	
	visual_popup_caption = Label.new()
	visual_popup_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visual_popup_caption.add_theme_font_size_override("font_size", 15)
	visual_popup_caption.self_modulate = Color(0.96, 0.92, 0.68)
	vbox.add_child(visual_popup_caption)
	
	var pop_size := Vector2(388, 264)
	visual_popup_panel.size = pop_size
	visual_popup_panel.position = Vector2((vp_size.x - pop_size.x) * 0.5, (vp_size.y - FIXED_BOX_H - pop_size.y) * 0.5)
	visual_popup_panel.hide()
	add_child(visual_popup_panel)

func show_visual_popup(tex_path: String, caption_text: String = "") -> void:
	if ResourceLoader.exists(tex_path):
		visual_popup_tex.texture = load(tex_path)
	else:
		visual_popup_tex.texture = _create_fallback_canal_illustration()
	visual_popup_caption.text = caption_text
	visual_popup_caption.visible = (caption_text != "")
	visual_popup_panel.show()

func hide_visual_popup() -> void:
	if visual_popup_panel:
		visual_popup_panel.hide()

func _create_fallback_canal_illustration() -> ImageTexture:
	var img = Image.create(360, 210, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.22, 0.16, 0.11, 1.0))
	for x in range(30, 330, 45):
		img.fill_rect(Rect2i(x, 0, 12, 210), Color(0.35, 0.38, 0.42, 1.0))
	img.fill_rect(Rect2i(20, 75, 320, 65), Color(0.55, 0.45, 0.18, 0.88))
	img.fill_rect(Rect2i(65, 55, 70, 45), Color(0.75, 0.88, 0.95, 0.9))
	img.fill_rect(Rect2i(185, 90, 95, 50), Color(0.92, 0.35, 0.35, 0.9))
	return ImageTexture.create_from_image(img)

func _set_flush_portrait(loaded_tex: Texture2D) -> void:
	var img = loaded_tex.get_image()
	if img != null and not img.is_empty():
		var used = img.get_used_rect()
		var bottom_y: int = used.position.y + used.size.y
		var tex_w: int = loaded_tex.get_width()
		if bottom_y > 0 and tex_w > 0:
			var side: int = max(tex_w, bottom_y)
			var square_img := Image.create(side, side, false, Image.FORMAT_RGBA8)
			square_img.fill(Color(0, 0, 0, 0))
			var dst_x: int = int((side - tex_w) * 0.5)
			var dst_y: int = side - bottom_y
			square_img.blit_rect(img, Rect2i(0, 0, tex_w, bottom_y), Vector2i(dst_x, dst_y))
			portrait_rect.texture = ImageTexture.create_from_image(square_img)
			portrait_rect.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
			portrait_rect.offset_left = 0
			portrait_rect.offset_right = PORTRAIT_SIZE
			portrait_rect.offset_top = -PORTRAIT_SIZE
			portrait_rect.offset_bottom = 0
			return
	portrait_rect.texture = loaded_tex
	portrait_rect.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	portrait_rect.offset_left = 0
	portrait_rect.offset_right = PORTRAIT_SIZE
	portrait_rect.offset_top = -PORTRAIT_SIZE
	portrait_rect.offset_bottom = 0
	
func _parse_and_display(raw_text: String) -> void:
	var split_text = raw_text.split(":\n", true, 1)
	
	if split_text.size() > 1:
		var raw_name = split_text[0].strip_edges()
		var body_str = split_text[1].strip_edges()
		
		text_label.text = body_str
		
		if raw_name.to_lower() in ["system", "narrator", ""]:
			portrait_container.hide()
			portrait_spacer.hide()
			return
			
		var exact_file = ""
		if raw_name == GlobalTracker.player_name:
			exact_file = "male_lead_portrait.png" if GlobalTracker.player_gender == "male" else "female_lead_portrait.png"
		else:
			match raw_name:
				"Mother": exact_file = "mother_portrait.png"
				"Father": exact_file = "father_portrait.png"
				"Lola There": exact_file = "lola_there_portrait.png"
				"Leo": exact_file = "leo_portrait.png"
				"Mang Ador": exact_file = "mang_ador_portrait.png"
				
		var final_path = ""
		if exact_file != "":
			if ResourceLoader.exists("res://Assets/Icons/" + exact_file):
				final_path = "res://Assets/Icons/" + exact_file
				
		if final_path != "":
			var loaded_tex = load(final_path)
			if loaded_tex:
				_set_flush_portrait(loaded_tex)
				portrait_container.show()
				portrait_spacer.show()
				return
				
		portrait_container.hide()
		portrait_spacer.hide()
	else:
		portrait_container.hide()
		portrait_spacer.hide()
		text_label.text = raw_text

func _safe_collapse_hud() -> void:
	if has_node("/root/HUDManager"):
		var hud = get_node("/root/HUDManager")
		if is_instance_valid(hud) and hud.has_method("collapse_drawer"):
			hud.collapse_drawer()

func show_continue_only(btn_text: String = "Continue") -> void:
	_safe_collapse_hud()
	dialog_box.hide()
	standalone_continue_btn.text = btn_text.replace(">>", "").strip_edges()
	standalone_continue_btn.icon = GlobalTracker.get_ui_icon("arrow_right")
	standalone_continue_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	standalone_continue_btn.show()

func show_text(content: String, is_final: bool = true) -> void:
	_safe_collapse_hud()
	standalone_continue_btn.hide()
	dialog_box.offset_top = -FIXED_BOX_H
	dialog_box.show()
	_parse_and_display(content)
	choice_hbox.hide()
	
	if is_final:
		next_btn.hide()
		close_btn.show()
	else:
		close_btn.hide()
		next_btn.show()

func show_question(content: String, yes_text: String, no_text: String) -> void:
	_safe_collapse_hud()
	standalone_continue_btn.hide()
	hide_reward_items()
	dialog_box.offset_top = -FIXED_BOX_H
	dialog_box.show()
	_parse_and_display(content)
	
	next_btn.hide()
	close_btn.hide()
	btn_yes.text = "  " + yes_text + "  "
	btn_no.text = "  " + no_text + "  "
	choice_hbox.show()

func hide_dialog() -> void:
	dialog_box.hide()
	standalone_continue_btn.hide()
	hide_visual_popup()
	hide_reward_items()

func _on_next_pressed() -> void:
	if not _can_accept_click():
		return
	GlobalTracker.play_ui_click_safe()
	hide_reward_items()
	standalone_continue_btn.hide()
	advance_requested.emit()

func _on_close_pressed() -> void:
	if not _can_accept_click():
		return
	GlobalTracker.play_ui_click_safe()
	hide_dialog()
	
	for entry in _pending_rewards:
		var item_id: String = str(entry.get("id", ""))
		var qty: int = int(entry.get("qty", 1))
		if item_id != "":
			show_loot_toast(item_id, qty, "")
	_pending_rewards.clear()
	
	advance_requested.emit()

func _on_choice_made(decision: bool) -> void:
	if not _can_accept_click():
		return
	GlobalTracker.play_ui_click_safe()
	choice_hbox.hide()
	choice_made.emit(decision)
