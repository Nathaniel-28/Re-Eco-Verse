extends Control

@onready var bg_rect: TextureRect = $TextureRect
@onready var title_label: Label = $TextureRect/Label
@onready var vbox: VBoxContainer = $VBoxContainer
@onready var continue_button: Button = $VBoxContainer/ContinueButton

func _ready() -> void:
	setup_responsive_menu()
	if FileAccess.file_exists(GlobalTracker.SAVE_PATH):
		continue_button.disabled = false
	else:
		continue_button.disabled = true
		
	# Ensure the HUD is hidden while on the Main Menu
	if has_node("/root/HUDManager"):
		HUDManager.hide()

func setup_responsive_menu() -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	var vp_height: float = vp_size.y
	
	# 1. Force the root node and background to Full Screen
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	
	var title_font_size: int = int(clamp(vp_height * 0.08, 32, 60))
	var button_font_size: int = int(clamp(vp_height * 0.04, 16, 28))
	
	# 2. Mathematically center the Title Label (Zero out editor anchors first!)
	title_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title_label.size = Vector2(vp_size.x, vp_height * 0.20)
	title_label.position = Vector2(0, vp_height * 0.10)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", title_font_size)
	
	# 3. Mathematically center the Buttons (Zero out editor anchors first!)
	vbox.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var vbox_width: float = vp_size.x * 0.36
	var vbox_height: float = vp_height * 0.50
	
	vbox.size = Vector2(vbox_width, vbox_height)
	vbox.position = Vector2((vp_size.x - vbox_width) / 2.0, vp_height * 0.35)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	
	# 4. Scale the buttons inside VBoxContainer
	for child in vbox.get_children():
		if child is Button:
			child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			child.size_flags_vertical = Control.SIZE_EXPAND_FILL
			child.add_theme_font_size_override("font_size", button_font_size)

func _on_new_game_button_pressed() -> void:
	GlobalTracker.inventory = {"seedling": 10}
	GlobalTracker.current_chapter = 1
	GlobalTracker.eco_points = 0
	GlobalTracker.eco_meter = 0
	GlobalTracker.eco_rank = 1
	GlobalTracker.active_trash_zones.clear()
	GlobalTracker.current_hour = 8
	GlobalTracker.current_minute = 0
	
	# Transition to the Character Select Screen instead of the playground!
	await get_tree().create_timer(0.1).timeout
	get_tree().change_scene_to_file("res://Scene/character_select.tscn")

func _on_continue_button_pressed() -> void:
	GlobalTracker.load_game()
	
	await get_tree().create_timer(0.1).timeout
	get_tree().change_scene_to_file("res://Scene/playground.tscn")

func _on_quit_button_pressed() -> void:
	get_tree().quit()
