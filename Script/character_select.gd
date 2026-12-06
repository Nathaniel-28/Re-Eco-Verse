extends Control

const PAGE_1_PATHS: Array[String] = [
	"res://Assets/Comics/ch1_panel_1.png",
	"res://Assets/Comics/ch1_panel_2.png",
	"res://Assets/Comics/ch1_panel_3.png",
	"res://Assets/Comics/ch1_panel_4.png",
	"res://Assets/Comics/ch1_panel_5.png"
]

const PAGE_2_PATHS: Array[String] = [
	"res://Assets/Comics/ch1_panel_6.png",
	"res://Assets/Comics/ch1_panel_7.png",
	"res://Assets/Comics/ch1_panel_8.png",
	"res://Assets/Comics/ch1_panel_9.png",
	"res://Assets/Comics/ch1_panel_10.1.png"
]

# NEW: Page 3 paths for the 5-step morning routine
const PAGE_3_PATHS: Array[String] = [
	"res://Assets/Comics/intro_panel_1a.png", # Alarm
	"res://Assets/Comics/intro_panel_1b.png", # Bed
	"res://Assets/Comics/intro_panel_2a.png", # Bath/Tabo
	"res://Assets/Comics/intro_panel_2b.png", # Uniform
	"res://Assets/Comics/intro_panel_3.png"   # Breakfast
]

var selection_root_vbox: VBoxContainer
var name_input: LineEdit
var input_panel: PanelContainer
var char_hbox: HBoxContainer
var btn_male: Button
var btn_female: Button
var title_label: Label
var bg_rect: ColorRect

var comic_stage: Control
var page_1_container: Control
var page_2_container: Control
var page_3_container: Control # NEW
var page_1_panels: Array[PanelContainer] = []
var page_2_panels: Array[PanelContainer] = []
var page_3_panels: Array[PanelContainer] = [] # NEW

var quote_overlay_panel: PanelContainer
var quote_label: Label

var selected_gender: String = ""
var cutscene_step: int = 0

func _ready() -> void:
	if has_node("/root/HUDManager"):
		HUDManager.hide()
		
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	bg_rect = ColorRect.new()
	bg_rect.color = Color(0.11, 0.14, 0.13, 1.0)
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg_rect)
	
	title_label = Label.new()
	title_label.text = "SELECT YOUR CHARACTER"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 38)
	title_label.add_theme_color_override("font_outline_color", Color.BLACK)
	title_label.add_theme_constant_override("outline_size", 5)
	title_label.self_modulate = Color(1.0, 0.92, 0.58)
	title_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title_label.position.y = 32
	add_child(title_label)
	
	var center_box = CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.offset_top = 56
	add_child(center_box)
	
	selection_root_vbox = VBoxContainer.new()
	selection_root_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	selection_root_vbox.add_theme_constant_override("separation", 22)
	center_box.add_child(selection_root_vbox)
	
	char_hbox = HBoxContainer.new()
	char_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	char_hbox.add_theme_constant_override("separation", 96)
	selection_root_vbox.add_child(char_hbox)
	
	var male_col = _create_char_column("Male", "res://Assets/Icons/male_lead_portrait.png", true)
	char_hbox.add_child(male_col)
	
	var female_col = _create_char_column("Female", "res://Assets/Icons/female_lead_portrait.png", false)
	char_hbox.add_child(female_col)

	_setup_name_input_below_portraits()
	_build_comic_system()

func _create_char_column(gender_name: String, icon_path: String, is_male: bool) -> VBoxContainer:
	var col = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	
	var lbl = Label.new()
	lbl.text = gender_name
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.self_modulate = Color(0.98, 0.94, 0.84)
	col.add_child(lbl)
	
	var wrapper_btn = Button.new()
	wrapper_btn.custom_minimum_size = Vector2(236, 256)
	GlobalTracker.apply_pixel_button(wrapper_btn, "wood")
	
	var portrait_holder = Control.new()
	portrait_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait_holder.offset_left = 10
	portrait_holder.offset_right = -10
	portrait_holder.offset_top = 10
	portrait_holder.offset_bottom = -10
	portrait_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper_btn.add_child(portrait_holder)
	
	var tex = TextureRect.new()
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(icon_path):
		tex.texture = load(icon_path)
	portrait_holder.add_child(tex)
	
	var gender_code: String = "male" if is_male else "female"
	wrapper_btn.pressed.connect(_on_char_selected.bind(gender_code))
	col.add_child(wrapper_btn)
	
	if is_male:
		btn_male = wrapper_btn
	else:
		btn_female = wrapper_btn
		
	return col

func _setup_name_input_below_portraits() -> void:
	var input_center = CenterContainer.new()
	selection_root_vbox.add_child(input_center)
	
	input_panel = PanelContainer.new()
	input_panel.custom_minimum_size = Vector2(310, 48)
	input_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	input_panel.modulate = Color(1, 1, 1, 0.0)
	input_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	input_center.add_child(input_panel)
	
	var row_hbox = HBoxContainer.new()
	row_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	row_hbox.add_theme_constant_override("separation", 10)
	input_panel.add_child(row_hbox)
	
	name_input = LineEdit.new()
	name_input.custom_minimum_size = Vector2(246, 42)
	name_input.max_length = 12
	name_input.placeholder_text = "Enter your username"
	name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_input.add_theme_font_size_override("font_size", 18)
	name_input.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	name_input.add_theme_color_override("font_placeholder_color", Color(0.70, 0.74, 0.72, 0.80))
	name_input.add_theme_color_override("caret_color", Color(1.0, 0.90, 0.45))
	name_input.add_theme_stylebox_override("normal", GlobalTracker.get_pixel_window_style("name_input_normal"))
	name_input.add_theme_stylebox_override("focus", GlobalTracker.get_pixel_window_style("name_input_focus"))
	name_input.add_theme_stylebox_override("read_only", GlobalTracker.get_pixel_window_style("name_input_normal"))
	name_input.editable = false
	name_input.text_submitted.connect(func(_new_text: String): _on_name_confirmed_start_prologue())
	row_hbox.add_child(name_input)
	
	var arrow_btn = Button.new()
	arrow_btn.flat = true
	arrow_btn.focus_mode = Control.FOCUS_NONE
	arrow_btn.custom_minimum_size = Vector2(36, 42)
	arrow_btn.icon = GlobalTracker.get_ui_icon("arrow_right")
	arrow_btn.expand_icon = true
	arrow_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	arrow_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	arrow_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	arrow_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	arrow_btn.mouse_entered.connect(func(): arrow_btn.self_modulate = Color(1.0, 0.90, 0.45))
	arrow_btn.mouse_exited.connect(func(): arrow_btn.self_modulate = Color(1, 1, 1))
	arrow_btn.pressed.connect(_on_name_confirmed_start_prologue)
	row_hbox.add_child(arrow_btn)

func _on_char_selected(gender: String) -> void:
	selected_gender = gender
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("click")
		
	GlobalTracker.apply_pixel_button(btn_male, "green" if gender == "male" else "wood")
	GlobalTracker.apply_pixel_button(btn_female, "green" if gender == "female" else "wood")
	
	input_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	name_input.editable = true
	var tw = create_tween()
	tw.tween_property(input_panel, "modulate:a", 1.0, 0.2)
	name_input.grab_focus()

func _on_name_confirmed_start_prologue() -> void:
	if selected_gender == "":
		return
	var entered_name: String = name_input.text.strip_edges()
	if entered_name == "":
		entered_name = "Eco-Scout"
		
	GlobalTracker.reset_for_new_game(selected_gender)
	GlobalTracker.player_name = entered_name
	GlobalTracker.save_game()
	_apply_dynamic_panel_10(selected_gender)
	
	title_label.hide()
	selection_root_vbox.hide()
	bg_rect.color = Color(0.06, 0.07, 0.09, 1.0)
	
	if not DialogueManager.advance_requested.is_connected(_on_dialogue_advanced):
		DialogueManager.advance_requested.connect(_on_dialogue_advanced)
		
	var t = Timer.new()
	t.wait_time = 0.25
	t.one_shot = true
	t.timeout.connect(_start_cutscene)
	add_child(t)
	t.start()

func _resolve_comic_texture(base_path: String) -> Texture2D:
	var candidates: Array[String] = [
		base_path,
		base_path.replace(".png", ".jpg"),
		base_path.replace(".png", ".jpeg")
	]
	for path in candidates:
		if ResourceLoader.exists(path):
			return load(path)
	return null

func _apply_dynamic_panel_10(gender: String) -> void:
	if page_2_panels.size() < 5:
		return
	var panel_10_card: PanelContainer = page_2_panels[4]
	var tex_node = panel_10_card.get_node_or_null("PanelTexture") as TextureRect
	var lbl_node = panel_10_card.get_node_or_null("PlaceholderLabel") as Label
	
	var target_base: String = "res://Assets/Comics/ch1_panel_10.1.png" if gender == "male" else "res://Assets/Comics/ch1_panel_10.2.png"
	var loaded_tex: Texture2D = _resolve_comic_texture(target_base)
	if loaded_tex == null:
		loaded_tex = _resolve_comic_texture("res://Assets/Comics/ch1_panel_10.png")
		
	if tex_node and loaded_tex:
		tex_node.texture = loaded_tex
		if lbl_node:
			lbl_node.hide()

func _build_comic_system() -> void:
	var vp_size = get_viewport().get_visible_rect().size
	var stage_h: float = vp_size.y - 230.0
	
	comic_stage = Control.new()
	comic_stage.name = "ComicStage"
	comic_stage.size = Vector2(vp_size.x, stage_h)
	comic_stage.clip_contents = true
	comic_stage.hide()
	add_child(comic_stage)
	
	var p1_titles: Array[String] = [
		"Barangay Sinalhan in the Old Days",
		"Bountiful Harvests",
		"Vast Golden Fields",
		"Pure and Clean Riverbank",
		"Laguna de Bay Fishing Spot"
	]
	var p1_colors: Array[Color] = [
		Color(0.24, 0.38, 0.22, 1.0),
		Color(0.38, 0.32, 0.16, 1.0),
		Color(0.44, 0.38, 0.18, 1.0),
		Color(0.16, 0.38, 0.46, 1.0),
		Color(0.14, 0.32, 0.44, 1.0)
	]
	page_1_container = _create_five_panel_page(PAGE_1_PATHS, p1_titles, p1_colors, page_1_panels, Color(0.95, 0.88, 0.65))
	comic_stage.add_child(page_1_container)
	
	var p2_titles: Array[String] = [
		"Fields Crowded with Houses",
		"Rising Garbage and Wastewater",
		"Clutter of Street Trash",
		"Clogged Drainage Canals",
		"Polluted Laguna de Bay"
	]
	var p2_colors: Array[Color] = [
		Color(0.28, 0.28, 0.30, 1.0),
		Color(0.32, 0.26, 0.22, 1.0),
		Color(0.34, 0.24, 0.20, 1.0),
		Color(0.24, 0.20, 0.16, 1.0),
		Color(0.20, 0.24, 0.22, 1.0)
	]
	page_2_container = _create_five_panel_page(PAGE_2_PATHS, p2_titles, p2_colors, page_2_panels, Color(0.65, 0.65, 0.68))
	page_2_container.hide()
	comic_stage.add_child(page_2_container)
	
	# NEW: Page 3 Initialization (The Morning Routine)
	var p3_titles: Array[String] = [
		"6:00 AM Alarm",
		"Fixing the Bed",
		"The Morning Bath",
		"Sinalhan High Uniform",
		"Breakfast Time"
	]
	var p3_colors: Array[Color] = [
		Color(0.20, 0.25, 0.35, 1.0), # Rainy morning blue
		Color(0.35, 0.28, 0.20, 1.0), # Warm wood/bed
		Color(0.20, 0.35, 0.40, 1.0), # Water/Tabo
		Color(0.80, 0.80, 0.75, 1.0), # White uniform
		Color(0.40, 0.30, 0.20, 1.0)  # Breakfast table
	]
	page_3_container = _create_five_panel_page(PAGE_3_PATHS, p3_titles, p3_colors, page_3_panels, Color(0.9, 0.85, 0.6))
	page_3_container.hide()
	comic_stage.add_child(page_3_container)
	
	quote_overlay_panel = PanelContainer.new()
	quote_overlay_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	
	quote_label = Label.new()
	quote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_label.add_theme_font_size_override("font_size", 21)
	quote_label.self_modulate = Color(0.96, 0.94, 0.86)
	quote_overlay_panel.add_child(quote_label)
	
	var q_box_size := Vector2(vp_size.x * 0.72, 160)
	quote_overlay_panel.size = q_box_size
	quote_overlay_panel.position = Vector2((vp_size.x - q_box_size.x) * 0.5, (stage_h - q_box_size.y) * 0.5)
	quote_overlay_panel.hide()
	comic_stage.add_child(quote_overlay_panel)

func _create_five_panel_page(
	paths: Array[String],
	titles: Array[String],
	bg_colors: Array[Color],
	target_array: Array[PanelContainer],
	border_col: Color
) -> Control:
	var page_ctrl = Control.new()
	page_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var outer_vbox = VBoxContainer.new()
	outer_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_vbox.offset_left = 24
	outer_vbox.offset_right = -24
	outer_vbox.offset_top = 12
	outer_vbox.offset_bottom = -12
	outer_vbox.add_theme_constant_override("separation", 10)
	page_ctrl.add_child(outer_vbox)
	
	var top_row = HBoxContainer.new()
	top_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 10)
	outer_vbox.add_child(top_row)
	
	var bottom_row = HBoxContainer.new()
	bottom_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_row.add_theme_constant_override("separation", 10)
	outer_vbox.add_child(bottom_row)
	
	for i in range(5):
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		
		var style = StyleBoxFlat.new()
		style.bg_color = bg_colors[i]
		style.border_width_left = 3
		style.border_width_top = 3
		style.border_width_right = 3
		style.border_width_bottom = 3
		style.border_color = border_col
		card.add_theme_stylebox_override("panel", style)
		
		var tex = TextureRect.new()
		tex.name = "PanelTexture"
		tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var loaded_tex: Texture2D = _resolve_comic_texture(paths[i])
		if loaded_tex:
			tex.texture = loaded_tex
		card.add_child(tex)
		
		var lbl = Label.new()
		lbl.name = "PlaceholderLabel"
		lbl.text = titles[i]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.visible = (loaded_tex == null)
		card.add_child(lbl)
		
		card.modulate = Color(1, 1, 1, 0.0)
		if i < 3:
			top_row.add_child(card)
		else:
			bottom_row.add_child(card)
		target_array.append(card)
		
	return page_ctrl

func _highlight_panel(panels: Array[PanelContainer], active_idx: int) -> void:
	for i in range(panels.size()):
		if i < active_idx:
			panels[i].modulate = Color(0.62, 0.62, 0.62, 1.0)
		elif i == active_idx:
			panels[i].modulate = Color(1, 1, 1, 0.0)
			var tw = create_tween()
			tw.tween_property(panels[i], "modulate", Color(1, 1, 1, 1.0), 0.35)
		else:
			panels[i].modulate = Color(1, 1, 1, 0.0)

func _show_centered_quote_with_page_dim(panels: Array[PanelContainer], quote_str: String) -> void:
	var tw = create_tween().set_parallel(true)
	for p in panels:
		tw.tween_property(p, "modulate", Color(0.3, 0.3, 0.3, 1.0), 0.45)
	quote_label.text = quote_str
	quote_overlay_panel.modulate.a = 0.0
	quote_overlay_panel.show()
	tw.tween_property(quote_overlay_panel, "modulate:a", 1.0, 0.5)

# Removed comic_stage.hide() so the comic panels remain visible during the flash!
func _play_alarm_clock_wakeup() -> void:
	bg_rect.color = Color(0.10, 0.12, 0.16, 1.0)
	
	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		am.play_sfx("alarm_clock")
		
	# Pulse the background gently across the alarm duration to simulate urgency
	var flash_tw = create_tween()
	for i in range(4):
		flash_tw.tween_property(bg_rect, "color", Color(0.28, 0.32, 0.38, 1.0), 0.35)
		flash_tw.tween_property(bg_rect, "color", Color(0.12, 0.15, 0.20, 1.0), 0.65)

func _start_cutscene() -> void:
	cutscene_step = 1
	comic_stage.show()
	page_1_container.show()
	page_2_container.hide()
	page_3_container.hide()
	_highlight_panel(page_1_panels, 0)
	
	DialogueManager.show_text(
		"System:\nDecades ago, Barangay Sinalhan was a thriving sanctuary where people lived in deep harmony with the land and water.",
		false
	)

func _on_dialogue_advanced() -> void:
	cutscene_step += 1
	
	match cutscene_step:
		2:
			_highlight_panel(page_1_panels, 1)
			DialogueManager.show_text(
				"System:\nBlessed with dark, nutrient-rich topsoil, local farmers celebrated bountiful harvests of crops every single season.",
				false
			)
		3:
			_highlight_panel(page_1_panels, 2)
			DialogueManager.show_text(
				"System:\nThe community was surrounded by vast golden fields and open lots, shaded by abundant trees with only a few simple houses.",
				false
			)
		4:
			_highlight_panel(page_1_panels, 3)
			DialogueManager.show_text(
				"System:\nAlong the riverbank, the water ran so clean and pure that families and children happily gathered there to swim on occasion.",
				false
			)
		5:
			_highlight_panel(page_1_panels, 4)
			DialogueManager.show_text(
				"System:\nOut on Laguna de Bay, farmers and residents cast their nets into clear waters, catching bountiful fish both to sell and to feed their families.",
				false
			)
		6:
			_show_centered_quote_with_page_dim(
				page_1_panels,
				"\"Like winds and sunsets, wild things were taken for granted until progress began to do away with them.\"\n\n-- Aldo Leopold, A Sand County Almanac"
			)
			DialogueManager.show_continue_only("Continue")
		7:
			quote_overlay_panel.hide()
			page_1_container.hide()
			page_2_container.show()
			_highlight_panel(page_2_panels, 0)
			DialogueManager.show_text(
				"System:\nOver the years, the vast open fields and trees disappeared--now crowded with tightly packed houses and solid concrete.",
				false
			)
		8:
			_highlight_panel(page_2_panels, 1)
			DialogueManager.show_text(
				"System:\nWith the emerging residential community came barren, neglected lots and a steady rise in household waste.",
				false
			)
		9:
			_highlight_panel(page_2_panels, 2)
			DialogueManager.show_text(
				"System:\nIn narrow alleys, untreated dishwashing wastewater was poured straight into open drains while trash was carelessly tossed onto the ground.",
				false
			)
		10:
			_highlight_panel(page_2_panels, 3)
			DialogueManager.show_text(
				"System:\nAll that street litter, kitchen grease, and eroded mud washed toward the shoreline, choking the canals and muddying the water's edge.",
				false
			)
		11:
			_highlight_panel(page_2_panels, 4)
			DialogueManager.show_text(
				"System:\nLooking out from the wooden bridge, even vast Laguna de Bay was no longer pure--its murky waters now carried floating plastic trash.",
				false
			)
		12:
			_show_centered_quote_with_page_dim(
				page_2_panels,
				"\"The greatest threat to our planet is the belief that someone else will save it.\"\n\n-- Robert Swan"
			)
			DialogueManager.show_continue_only("Continue")
			
		# NEW PAGE 3: Morning Routine Sequence
		13:
			quote_overlay_panel.hide()
			page_2_container.hide()
			page_3_container.show()
			_highlight_panel(page_3_panels, 0)
			_play_alarm_clock_wakeup()
			DialogueManager.show_text(
				"System:\nRING! RING! RING! (Monday, 6:00 AM)\nYou hit the snooze button as the heavy morning rain taps against your window.",
				false
			)
		14:
			if has_node("/root/AudioManager"):
				var am = get_node("/root/AudioManager")
				if am.has_method("stop_sfx"):
					am.stop_sfx("alarm_clock")
			_highlight_panel(page_3_panels, 1)
			DialogueManager.show_text(
				"System:\nWith a stretch and a yawn, you stand up and quickly fix your bed. A good day always starts with a tidy room.",
				false
			)
		15:
			_highlight_panel(page_3_panels, 2)
			DialogueManager.show_text(
				"System:\nYou head straight to the bathroom. The freezing splash of cold water from the tabo instantly jolts you fully awake.",
				false
			)
		16:
			_highlight_panel(page_3_panels, 3)
			DialogueManager.show_text(
				"System:\nFresh and ready, you put on your uniform. Time to face another Monday as a high school student and YES-O club member.",
				false
			)
		17:
			_highlight_panel(page_3_panels, 4)
			DialogueManager.show_text(
				"Mother:\nEat up, Nak! Once you are full, bring the dirty plates and that pan of used oil out to the lababo (outdoor sink). I need your help before you leave.",
				true
			)
		18:
			# Sequence is finished, deploy the player into the overworld
			DialogueManager.hide_dialog()
			if DialogueManager.advance_requested.is_connected(_on_dialogue_advanced):
				DialogueManager.advance_requested.disconnect(_on_dialogue_advanced)
				
			GlobalTracker.update_quest("- Help your Mother at the outdoor sink.")
			GlobalTracker.save_game()
			
			if has_node("/root/SceneTransition"):
				get_node("/root/SceneTransition").change_scene("res://Scene/playground.tscn")
			else:
				get_tree().change_scene_to_file("res://Scene/playground.tscn")
