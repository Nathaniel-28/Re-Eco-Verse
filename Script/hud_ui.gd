extends CanvasLayer

@export var player_name: String = "Eco-Scout"
@export var portrait_path: String = "res://Assets/Icons/player_portrait.png"
@export var toolbox_path: String = "res://Assets/Icons/toolbox.png"
@export var close_icon_path: String = "res://Assets/Icons/close.png"

var profile_panel: PanelContainer
var time_panel: PanelContainer
var quest_panel: Control
var quest_btn: Button
var quest_badge: Label
var rank_label: Label
var time_label: Label

var carry_btn: Button # Upward arrow button at bottom center

var wrench_btn: Button
var drawer_clip: Control
var drawer_panel: PanelContainer
var is_drawer_open: bool = false
var drawer_width: float = 256.0
var drawer_height: float = 74.0

var mm_dim: ColorRect
var mm_panel: PanelContainer
var interact_bubble_btn: Button
var interact_callback: Callable
var quit_dialog: ConfirmationDialog

func _ready() -> void:
	layer = 100
	build_hud()
	update_profile_stats()
	update_quest_ui()
	hide()

func _process(_delta: float) -> void:
	if rank_label:
		rank_label.text = "Eco Rank " + str(GlobalTracker.eco_rank) + "  |  " + str(GlobalTracker.eco_points) + " Pts"
		
	if time_label:
		time_label.text = GlobalTracker.get_time_string()
		
	var name_lbl = profile_panel.find_child("NameLabel", true, false)
	if name_lbl and name_lbl is Label:
		name_lbl.text = GlobalTracker.player_name
		
	if quest_badge:
		quest_badge.visible = GlobalTracker.has_unread_quest
		
	var in_dialogue: bool = (DialogueManager.dialog_box != null and DialogueManager.dialog_box.visible)
	var is_boss_scene: bool = (get_tree().current_scene != null and "bossminigame" in get_tree().current_scene.scene_file_path.to_lower())
	var show_corner_hud: bool = (not in_dialogue and not mm_panel.visible and not is_boss_scene)
	
	if wrench_btn and drawer_clip:
		wrench_btn.visible = show_corner_hud
		if not show_corner_hud and is_drawer_open:
			collapse_drawer()
		drawer_clip.visible = show_corner_hud and is_drawer_open
		
	if quest_panel:
		quest_panel.visible = show_corner_hud
	if time_panel:
		time_panel.visible = not is_boss_scene
	if carry_btn:
		carry_btn.visible = show_corner_hud

func _attach_button_hover_name(btn: Button, hover_text: String) -> void:
	btn.tooltip_text = ""
	var overlay = PanelContainer.new()
	overlay.name = "InButtonHoverOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hover_sb: StyleBoxTexture = GlobalTracker.get_pixel_button_style("hover", "wood")
	hover_sb.content_margin_left = 2
	hover_sb.content_margin_right = 2
	hover_sb.content_margin_top = 2
	hover_sb.content_margin_bottom = 2
	overlay.add_theme_stylebox_override("panel", hover_sb)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.hide()
	btn.add_child(overlay)
	
	var lbl = Label.new()
	lbl.name = "HoverLabel"
	lbl.text = hover_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.self_modulate = Color(1.0, 0.95, 0.68)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(lbl)
	
	btn.mouse_entered.connect(func(): overlay.show())
	btn.mouse_exited.connect(func(): overlay.hide())
	btn.pressed.connect(func(): overlay.hide())

func build_hud() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var corner_btn_size := Vector2(74, 74)
	
	profile_panel = PanelContainer.new()
	profile_panel.name = "ProfilePanel"
	profile_panel.position = Vector2(16, 16)
	profile_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	add_child(profile_panel)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 4)
	profile_panel.add_child(margin)
	
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	margin.add_child(hbox)
	
	# Dynamically fit Player Portrait instead of seedling
	var portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(46, 46)
	portrait.clip_contents = true
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	
	var exact_file = "male_lead_portrait.png" if GlobalTracker.player_gender == "male" else "female_lead_portrait.png"
	var final_path = "res://Assets/Icons/" + exact_file
	
	if ResourceLoader.exists(final_path):
		portrait.texture = load(final_path)
	elif ResourceLoader.exists("res://Assets/Icons/seedling.png"):
		portrait.texture = load("res://Assets/Icons/seedling.png")
	hbox.add_child(portrait)
	
	var info_vbox = VBoxContainer.new()
	info_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(info_vbox)
	
	var name_label = Label.new()
	name_label.name = "NameLabel"
	name_label.text = player_name
	name_label.add_theme_font_size_override("font_size", 18)
	info_vbox.add_child(name_label)
	
	var rank_hbox = HBoxContainer.new()
	rank_hbox.add_theme_constant_override("separation", 12)
	info_vbox.add_child(rank_hbox)
	
	rank_label = Label.new()
	rank_label.text = "Eco Rank 1  |  0 Pts"
	rank_label.add_theme_font_size_override("font_size", 14)
	rank_label.self_modulate = Color(0.6, 1.0, 0.6)
	rank_hbox.add_child(rank_label)
	
	# TIME PANEL MOVED TO UPPER RIGHT CORNER WITH PADDING
	time_panel = PanelContainer.new()
	time_panel.name = "TimePanel"
	time_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	add_child(time_panel)
	
	var time_margin = MarginContainer.new()
	time_margin.add_theme_constant_override("margin_left", 10)
	time_margin.add_theme_constant_override("margin_top", 4)
	time_margin.add_theme_constant_override("margin_right", 12)
	time_margin.add_theme_constant_override("margin_bottom", 4)
	time_panel.add_child(time_margin)
	
	time_label = Label.new()
	time_label.text = "Monday  |  8:00 AM"
	time_label.add_theme_font_size_override("font_size", 14)
	time_label.self_modulate = Color(0.96, 0.92, 0.72)
	time_margin.add_child(time_label)
	
	time_panel.position = Vector2(vp_size.x - 220, 16)

	quest_panel = Control.new()
	quest_panel.name = "QuestPanel"
	quest_panel.custom_minimum_size = corner_btn_size
	quest_panel.size = corner_btn_size
	quest_panel.position = Vector2(16, vp_size.y - corner_btn_size.y - 16)
	add_child(quest_panel)
	
	quest_btn = Button.new()
	quest_btn.name = "QuestBookButton"
	quest_btn.custom_minimum_size = corner_btn_size
	quest_btn.size = corner_btn_size
	quest_btn.pivot_offset = corner_btn_size * 0.5
	GlobalTracker.apply_pixel_button(quest_btn, "wood")
	quest_panel.add_child(quest_btn)
	
	var q_center = CenterContainer.new()
	q_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	q_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_btn.add_child(q_center)
	
	var book_icon = TextureRect.new()
	book_icon.custom_minimum_size = Vector2(42, 42)
	book_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	book_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	book_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	book_icon.texture = GlobalTracker.get_item_icon("quest_book")
	book_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_center.add_child(book_icon)
	
	quest_badge = Label.new()
	quest_badge.text = "!"
	quest_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quest_badge.offset_left = -16
	quest_badge.offset_top = 2
	quest_badge.offset_right = -4
	quest_badge.offset_bottom = 20
	quest_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quest_badge.add_theme_font_size_override("font_size", 15)
	quest_badge.add_theme_color_override("font_outline_color", Color.BLACK)
	quest_badge.add_theme_constant_override("outline_size", 4)
	quest_badge.self_modulate = Color(1.0, 0.88, 0.25)
	quest_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_btn.add_child(quest_badge)
	
	_attach_button_hover_name(quest_btn, "Quest")
	quest_btn.pressed.connect(func():
		if DialogueManager.has_method("open_quest_book"):
			DialogueManager.open_quest_book()
	)
	
	var wrench_pos := Vector2(vp_size.x - corner_btn_size.x - 16, vp_size.y - corner_btn_size.y - 16)
	
	drawer_clip = Control.new()
	drawer_clip.name = "DrawerClip"
	drawer_clip.clip_contents = true
	drawer_clip.size = Vector2(drawer_width, drawer_height)
	drawer_clip.position = Vector2(wrench_pos.x - drawer_width - 6.0, wrench_pos.y)
	drawer_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer_clip.hide()
	add_child(drawer_clip)
	
	drawer_panel = PanelContainer.new()
	drawer_panel.name = "DrawerPanel"
	drawer_panel.custom_minimum_size = Vector2(drawer_width, drawer_height)
	drawer_panel.size = Vector2(drawer_width, drawer_height)
	drawer_panel.position = Vector2(drawer_width + 10.0, 0)
	drawer_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	drawer_clip.add_child(drawer_panel)
	
	var drawer_hbox = HBoxContainer.new()
	drawer_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	drawer_hbox.add_theme_constant_override("separation", 6)
	drawer_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drawer_panel.add_child(drawer_hbox)
	
	_add_tool_icon_button(drawer_hbox, "res://Assets/Icons/backpack.png", "Backpack", _on_backpack_pressed)
	_add_tool_icon_button(drawer_hbox, "res://Assets/Icons/crafting.png", "Eco-Station", _on_crafting_pressed)
	_add_tool_icon_button(drawer_hbox, "res://Assets/Icons/main_menu.png", "Menu", _on_open_main_menu)
	
	wrench_btn = Button.new()
	wrench_btn.name = "WrenchButton"
	wrench_btn.custom_minimum_size = corner_btn_size
	wrench_btn.size = corner_btn_size
	wrench_btn.position = wrench_pos
	GlobalTracker.apply_pixel_button(wrench_btn, "wood")
	wrench_btn.pressed.connect(_on_wrench_pressed)
	add_child(wrench_btn)
	_set_toolbox_icon()
	_attach_button_hover_name(wrench_btn, "Toolbox")
	
	interact_bubble_btn = Button.new()
	interact_bubble_btn.name = "InteractBubble"
	interact_bubble_btn.text = "Talk"
	interact_bubble_btn.custom_minimum_size = Vector2(60, 60)
	interact_bubble_btn.size = Vector2(60, 60)
	interact_bubble_btn.position = Vector2(vp_size.x - 280, vp_size.y - 230)
	interact_bubble_btn.pressed.connect(_on_interact_bubble_pressed)
	interact_bubble_btn.hide()
	add_child(interact_bubble_btn)
	
	# CARRY ON ITEMS BUTTON (BOTTOM CENTER, UPWARD ARROW)
	carry_btn = Button.new()
	carry_btn.name = "CarryButton"
	carry_btn.text = "▲ Carry on Items"
	carry_btn.custom_minimum_size = Vector2(180, 42)
	carry_btn.add_theme_font_size_override("font_size", 16)
	GlobalTracker.apply_pixel_button(carry_btn, "wood")
	carry_btn.position = Vector2((vp_size.x - 180) / 2, vp_size.y - 64)
	carry_btn.pressed.connect(_on_carry_pressed)
	add_child(carry_btn)
	
	mm_dim = ColorRect.new()
	mm_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mm_dim.color = Color(0.06, 0.08, 0.07, 0.60)
	mm_dim.hide()
	add_child(mm_dim)
	
	mm_panel = PanelContainer.new()
	mm_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	mm_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var mm_w = 300.0
	var mm_h = 380.0
	mm_panel.size = Vector2(mm_w, mm_h)
	mm_panel.position = Vector2((vp_size.x - mm_w) / 2.0, (vp_size.y - mm_h) / 2.0)
	mm_panel.hide()
	add_child(mm_panel)
	
	var mm_margin = MarginContainer.new()
	mm_margin.add_theme_constant_override("margin_left", 24)
	mm_margin.add_theme_constant_override("margin_top", 24)
	mm_margin.add_theme_constant_override("margin_right", 24)
	mm_margin.add_theme_constant_override("margin_bottom", 24)
	mm_panel.add_child(mm_margin)
	
	var mm_vbox = VBoxContainer.new()
	mm_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	mm_vbox.add_theme_constant_override("separation", 14)
	mm_margin.add_child(mm_vbox)
	
	var mm_title = Label.new()
	mm_title.text = "MAIN MENU"
	mm_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mm_title.add_theme_font_size_override("font_size", 24)
	mm_title.self_modulate = Color(1.0, 0.92, 0.58)
	mm_vbox.add_child(mm_title)
	
	_add_overlay_btn(mm_vbox, "Resume", _on_mm_resume)
	_add_overlay_btn(mm_vbox, "Save Game", _on_mm_save)
	_add_overlay_btn(mm_vbox, "Load Game", _on_mm_load)
	_add_overlay_btn(mm_vbox, "Settings", _on_mm_settings)
	_add_overlay_btn(mm_vbox, "Exit to Title", _on_mm_exit)
	
	quit_dialog = ConfirmationDialog.new()
	quit_dialog.title = "Return to Title Screen"
	quit_dialog.dialog_text = "Are you sure you want to quit?\nAny unsaved progress will be permanently lost."
	quit_dialog.confirmed.connect(_execute_quit_to_menu)
	add_child(quit_dialog)

func update_quest_ui() -> void:
	if quest_badge:
		quest_badge.visible = GlobalTracker.has_unread_quest
	if quest_btn and GlobalTracker.has_unread_quest:
		var tw = create_tween()
		tw.tween_property(quest_btn, "scale", Vector2(1.14, 1.14), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(quest_btn, "scale", Vector2(1.0, 1.0), 0.16)

func _set_toolbox_icon() -> void:
	if ResourceLoader.exists(toolbox_path):
		wrench_btn.icon = load(toolbox_path)
		wrench_btn.expand_icon = true
		wrench_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wrench_btn.text = ""
	else:
		wrench_btn.icon = null
		wrench_btn.text = "Tools"
		wrench_btn.add_theme_font_size_override("font_size", 14)

func _add_tool_icon_button(parent: HBoxContainer, icon_path: String, hover_name: String, callback: Callable) -> void:
	var btn = Button.new()
	btn.custom_minimum_size = Vector2(74, 58)
	btn.size = Vector2(74, 58)
	GlobalTracker.apply_pixel_button(btn, "wood")
	
	if ResourceLoader.exists(icon_path):
		btn.icon = load(icon_path)
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		btn.text = hover_name.substr(0, 1)
		btn.add_theme_font_size_override("font_size", 18)
		
	_attach_button_hover_name(btn, hover_name)
	btn.pressed.connect(callback)
	parent.add_child(btn)

func _add_overlay_btn(parent: VBoxContainer, txt: String, callback: Callable) -> void:
	var btn = Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(250, 42)
	btn.add_theme_font_size_override("font_size", 18)
	GlobalTracker.apply_pixel_button(btn, "wood")
	btn.pressed.connect(callback)
	parent.add_child(btn)

func show_interact_bubble(label_text: String, callback: Callable) -> void:
	interact_callback = callback
	if interact_bubble_btn:
		interact_bubble_btn.text = label_text
		interact_bubble_btn.show()

func hide_interact_bubble() -> void:
	if interact_bubble_btn:
		interact_bubble_btn.hide()

func _on_interact_bubble_pressed() -> void:
	GlobalTracker.play_ui_click_safe()
	if interact_callback.is_valid():
		interact_callback.call()

func _on_wrench_pressed() -> void:
	GlobalTracker.play_ui_click_safe()
	if is_drawer_open:
		collapse_drawer()
	else:
		expand_drawer()

func expand_drawer() -> void:
	is_drawer_open = true
	drawer_clip.show()
	drawer_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	drawer_panel.position.x = 0.0
	
	if ResourceLoader.exists(close_icon_path):
		wrench_btn.icon = load(close_icon_path)
		wrench_btn.text = ""
	else:
		wrench_btn.icon = null
		wrench_btn.text = "X"
		wrench_btn.add_theme_font_size_override("font_size", 20)

func collapse_drawer() -> void:
	is_drawer_open = false
	drawer_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer_panel.position.x = drawer_width + 10.0
	drawer_clip.hide()
	_set_toolbox_icon()

func _on_backpack_pressed() -> void:
	GlobalTracker.play_ui_click_safe()
	collapse_drawer()
	var crafting_ui = get_tree().current_scene.get_node_or_null("CraftingUI")
	if crafting_ui and crafting_ui.has_method("close_crafting"):
		crafting_ui.close_crafting()
	if InventoryManager.has_method("open_inventory"):
		InventoryManager.open_inventory()

func _on_carry_pressed() -> void:
	GlobalTracker.play_ui_click_safe()
	var crafting_ui = get_tree().current_scene.get_node_or_null("CraftingUI")
	if crafting_ui and crafting_ui.has_method("close_crafting"):
		crafting_ui.close_crafting()
	# Call the new specialized Carry On UI Autoload
	if has_node("/root/CarryOnUI"):
		get_node("/root/CarryOnUI").open_ui()

func _on_crafting_pressed() -> void:
	GlobalTracker.play_ui_click_safe()
	collapse_drawer()
	if InventoryManager.has_method("close_inventory"):
		InventoryManager.close_inventory()
	var crafting_ui = get_tree().current_scene.get_node_or_null("CraftingUI")
	if crafting_ui and crafting_ui.has_method("open_crafting"):
		crafting_ui.open_crafting()

func _on_open_main_menu() -> void:
	GlobalTracker.play_ui_click_safe()
	collapse_drawer()
	mm_dim.show()
	mm_panel.show()

func _on_mm_resume() -> void:
	GlobalTracker.play_ui_click_safe()
	mm_dim.hide()
	mm_panel.hide()

func _on_mm_save() -> void:
	_on_mm_resume()
	GlobalTracker.save_game()
	DialogueManager.show_text("System:\nYour progress has been successfully saved.", true)

func _on_mm_load() -> void:
	_on_mm_resume()
	GlobalTracker.load_game()
	get_tree().change_scene_to_file("res://Scene/playground.tscn")

func _on_mm_settings() -> void:
	_on_mm_resume()
	DialogueManager.show_text("System:\nAudio and Video settings coming soon.", true)

func _on_mm_exit() -> void:
	_on_mm_resume()
	hide_interact_bubble()
	quit_dialog.popup_centered()

func _execute_quit_to_menu() -> void:
	hide()
	if ResourceLoader.exists("res://Scene/main_menu.tscn"):
		get_tree().change_scene_to_file("res://Scene/main_menu.tscn")
	elif ResourceLoader.exists("res://UI/main_menu.tscn"):
		get_tree().change_scene_to_file("res://UI/main_menu.tscn")

func update_profile_stats() -> void:
	if rank_label:
		rank_label.text = "Eco Rank " + str(GlobalTracker.eco_rank) + "  |  " + str(GlobalTracker.eco_points) + " Pts"
		
func _input(event: InputEvent) -> void:
	if not is_drawer_open:
		return
	var is_click = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var is_touch = event is InputEventScreenTouch and event.pressed
	if is_click or is_touch:
		var clicked_drawer = drawer_panel.get_global_rect().has_point(event.position)
		var clicked_wrench = wrench_btn.get_global_rect().has_point(event.position)
		if not clicked_drawer and not clicked_wrench:
			collapse_drawer()
