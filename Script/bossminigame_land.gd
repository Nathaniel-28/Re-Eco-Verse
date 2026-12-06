extends Node2D

const HOME_ICON_PATH = "res://Assets/Icons/home.png"

@onready var grid_manager: TileMapLayer = $GridManager
@onready var minigame_ui: CanvasLayer = $MinigameUI
@onready var time_label: Label = $MinigameUI/TimeLabel
@onready var storm_timer: Timer = $StormTimer

var seeds_needed_to_win: int = 10
var storm_duration: float = 30.0
var is_match_running: bool = false
var is_game_over: bool = false
var is_dragging_tool: bool = false

var top_banner_panel: PanelContainer
var countdown_label: Label
var home_btn: Button
var instruction_book_bg: ColorRect

# Bottom-Right 3 Horizontal Box Tool Buttons (1. Seeds | 2. Watering Can | 3. Organic Compost)
var tool_bar_hbox: HBoxContainer
var tool_buttons: Array[Button] = []
var selected_tool_index: int = 0 # 0 = Seeds, 1 = Watering Can, 2 = Organic Compost

# Cached 5-frame textures sliced from erosion_zone.png (Frame 0..4)
var erosion_frames: Array[Texture2D] = []
var cell_states: Dictionary = {}
var cell_visual_root: Node2D
var grown_count: int = 0
var fertilized_count: int = 0

signal instructions_confirmed

func _ready() -> void:
	_load_erosion_zone_frames()
	_set_overworld_hud_panels_visible(false)
	
	storm_duration = 30.0
	seeds_needed_to_win = 10
	storm_timer.stop()
	
	if not storm_timer.timeout.is_connected(_on_storm_timer_timeout):
		storm_timer.timeout.connect(_on_storm_timer_timeout)
		
	grid_manager.is_game_active = false
	grid_manager.set_process_input(false)
	grid_manager.set_process_unhandled_input(false)
	
	cell_visual_root = Node2D.new()
	cell_visual_root.name = "CellStageVisuals"
	cell_visual_root.z_index = 5
	add_child(cell_visual_root)
		
	_setup_top_center_timer_ui()
	_setup_center_countdown_ui()
	_build_bottom_right_three_tool_buttons()
	_build_return_home_button()
	_build_graphical_instruction_book_modal()
	
	await get_tree().process_frame
	_set_overworld_hud_panels_visible(false)
	_run_tutorial_and_countdown()

func _exit_tree() -> void:
	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		if am.has_method("stop_ambience"):
			am.stop_ambience()
		if am.has_method("stop_sfx"):
			am.stop_sfx("countdown_beep")
	_set_overworld_hud_panels_visible(true)

func _load_erosion_zone_frames() -> void:
	erosion_frames.clear()
	var tex: Texture2D = null
	var candidate_paths: Array[String] = [
		"res://Assets/Icons/erosion_zone.png",
		"res://Assets/erosion_zone.png",
		"res://Assets/Sprites/erosion_zone.png",
		"res://Assets/Tilesets/erosion_zone.png",
		"res://erosion_zone.png"
	]
	for p in candidate_paths:
		if ResourceLoader.exists(p):
			tex = load(p) as Texture2D
			if tex != null:
				break
				
	if tex == null:
		var found_path: String = _find_file_in_dir("res://", "erosion_zone.png")
		if found_path != "" and ResourceLoader.exists(found_path):
			tex = load(found_path) as Texture2D
			
	if tex != null:
		var frame_w: int = int(tex.get_width() / 5.0)
		var frame_h: int = tex.get_height()
		for i in range(5):
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(i * frame_w, 0, frame_w, frame_h)
			erosion_frames.append(atlas)

func _find_file_in_dir(dir_path: String, target_file: String) -> String:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return ""
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if file_name != "." and file_name != ".." and not file_name.begins_with("."):
			var full_path: String = dir_path.path_join(file_name)
			if dir.current_is_dir():
				var sub_res: String = _find_file_in_dir(full_path, target_file)
				if sub_res != "":
					return sub_res
			elif file_name.to_lower() == target_file.to_lower():
				return full_path
		file_name = dir.get_next()
	return ""

func _set_overworld_hud_panels_visible(is_visible: bool) -> void:
	if has_node("/root/HUDManager"):
		var hud = get_node("/root/HUDManager")
		if not is_visible and hud.has_method("collapse_drawer"):
			hud.collapse_drawer()
		for panel_name in ["TimePanel", "QuestPanel", "WrenchButton"]:
			var node = hud.get_node_or_null(panel_name)
			if node is CanvasItem:
				node.visible = is_visible
		var clip = hud.get_node_or_null("DrawerClip")
		if clip is CanvasItem:
			clip.visible = false

func _process(_delta: float) -> void:
	_set_overworld_hud_panels_visible(false)
	if is_match_running and not storm_timer.is_stopped():
		time_label.text = "STORM ARRIVES IN: " + str(int(ceil(storm_timer.time_left))) + "s  |  GROWN: " + str(grown_count) + "/" + str(seeds_needed_to_win)
		
	# DRAG-TO-PLANT processing each frame if the mouse is held down
	if is_match_running and not is_game_over and is_dragging_tool:
		var local_pos: Vector2 = grid_manager.get_local_mouse_position()
		var cell: Vector2i = grid_manager.local_to_map(local_pos)
		_handle_grid_cell_click(cell)

func _unhandled_input(event: InputEvent) -> void:
	if not is_match_running or is_game_over:
		return
		
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_1:
			_select_tool(0)
		elif event.keycode == KEY_2:
			_select_tool(1)
		elif event.keycode == KEY_3:
			_select_tool(2)
			
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				is_dragging_tool = true
				var local_pos: Vector2 = grid_manager.get_local_mouse_position()
				var cell: Vector2i = grid_manager.local_to_map(local_pos)
				_handle_grid_cell_click(cell)
			else:
				is_dragging_tool = false

func _is_valid_soil_cell(cell: Vector2i) -> bool:
	return grid_manager.get_cell_source_id(cell) != -1

func _handle_grid_cell_click(cell: Vector2i) -> void:
	if not _is_valid_soil_cell(cell):
		return
		
	var current_stage: int = 0
	if cell_states.has(cell):
		current_stage = int(cell_states[cell]["stage"])
		
	if selected_tool_index == 0 and current_stage == 0:
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("plant_seed")
		var vis = _create_cell_stage_visual(cell, 1)
		cell_states[cell] = {"stage": 1, "visual": vis}
		
	elif selected_tool_index == 1 and current_stage == 1:
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("water_pour")
		cell_states[cell]["stage"] = 2
		_update_cell_stage_visual(cell_states[cell]["visual"], 2)
		
	elif selected_tool_index == 2 and current_stage == 2:
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("plant_seed")
		cell_states[cell]["stage"] = 3
		fertilized_count += 1
		var vis_node: Node2D = cell_states[cell]["visual"]
		_update_cell_stage_visual(vis_node, 3)
		_start_five_second_growth(cell, vis_node)

func _start_five_second_growth(cell: Vector2i, vis_node: Node2D) -> void:
	var bar_fill = vis_node.get_node_or_null("TimerBarBg/TimerBarFill") as ColorRect
	if bar_fill:
		bar_fill.size.x = 0.0
		var tw = create_tween()
		tw.tween_property(bar_fill, "size:x", 36.0, 5.0)
		
	await get_tree().create_timer(5.0).timeout
	if is_game_over or not is_instance_valid(vis_node):
		return
	if cell_states.has(cell) and int(cell_states[cell]["stage"]) == 3:
		cell_states[cell]["stage"] = 4
		_update_cell_stage_visual(vis_node, 4)
		grown_count += 1
		grid_manager.seeds_planted = grown_count
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("success")
		if grown_count >= seeds_needed_to_win and not is_game_over:
			_trigger_victory()

func _create_cell_stage_visual(cell: Vector2i, stage: int) -> Node2D:
	var holder = Node2D.new()
	holder.position = grid_manager.to_global(grid_manager.map_to_local(cell))
	cell_visual_root.add_child(holder)
	
	var spr = Sprite2D.new()
	spr.name = "StageSprite"
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.add_child(spr)
	
	var bar_bg = ColorRect.new()
	bar_bg.name = "TimerBarBg"
	bar_bg.size = Vector2(36, 5)
	bar_bg.position = Vector2(-18, 16)
	bar_bg.color = Color(0.08, 0.09, 0.08, 0.90)
	bar_bg.hide()
	holder.add_child(bar_bg)
	
	var bar_fill = ColorRect.new()
	bar_fill.name = "TimerBarFill"
	bar_fill.size = Vector2(0, 5)
	bar_fill.color = Color(0.48, 0.96, 0.48, 1.0)
	bar_bg.add_child(bar_fill)
	
	_update_cell_stage_visual(holder, stage)
	return holder

func _update_cell_stage_visual(holder: Node2D, stage: int) -> void:
	var spr = holder.get_node_or_null("StageSprite") as Sprite2D
	var bar_bg = holder.get_node_or_null("TimerBarBg") as ColorRect
	if spr:
		spr.texture = _get_stage_tile_texture(stage)
	if bar_bg:
		bar_bg.visible = (stage == 3)

func _get_stage_tile_texture(stage: int) -> Texture2D:
	var frame_idx: int = clamp(stage, 0, 4)
	if erosion_frames.size() == 5:
		return erosion_frames[frame_idx]
	return GlobalTracker.get_item_icon("seedling")

func _build_bottom_right_three_tool_buttons() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	
	tool_bar_hbox = HBoxContainer.new()
	tool_bar_hbox.name = "BossToolBarHBox"
	tool_bar_hbox.alignment = BoxContainer.ALIGNMENT_END
	tool_bar_hbox.add_theme_constant_override("separation", 8)
	
	var bar_w: float = 3 * 68.0 + 16.0
	tool_bar_hbox.size = Vector2(bar_w, 76)
	tool_bar_hbox.position = Vector2(vp_size.x - bar_w - 16.0, vp_size.y - 84.0)
	minigame_ui.add_child(tool_bar_hbox)
	
	var tools_meta: Array[Dictionary] = [
		{"name": "Seeds", "icon": "seedling"},
		{"name": "Water", "icon": "watering_can"},
		{"name": "Compost", "icon": "compost"}
	]
	
	tool_buttons.clear()
	for i in range(tools_meta.size()):
		var t_info: Dictionary = tools_meta[i]
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(68, 72)
		btn.size = Vector2(68, 72)
		btn.focus_mode = Control.FOCUS_NONE
		
		var vbox = VBoxContainer.new()
		vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 2)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vbox)
		
		var c_wrap = CenterContainer.new()
		c_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(c_wrap)
		
		var icon_rect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(40, 40)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.texture = GlobalTracker.get_item_icon(str(t_info["icon"]))
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c_wrap.add_child(icon_rect)
		
		var lbl = Label.new()
		lbl.text = str(t_info["name"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		lbl.add_theme_constant_override("outline_size", 3)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(lbl)
		
		btn.pressed.connect(func(): _select_tool(i))
		tool_bar_hbox.add_child(btn)
		tool_buttons.append(btn)
		
	_select_tool(0)

func _select_tool(idx: int) -> void:
	selected_tool_index = clamp(idx, 0, tool_buttons.size() - 1)
	for i in range(tool_buttons.size()):
		var accent_mode: String = "green" if i == selected_tool_index else "wood"
		GlobalTracker.apply_pixel_button(tool_buttons[i], accent_mode)

func _setup_top_center_timer_ui() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	
	top_banner_panel = PanelContainer.new()
	top_banner_panel.name = "TopTimerBanner"
	top_banner_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	minigame_ui.add_child(top_banner_panel)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 6)
	top_banner_panel.add_child(margin)
	
	time_label.reparent(margin)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time_label.add_theme_font_size_override("font_size", 19)
	time_label.self_modulate = Color(1.0, 0.92, 0.58)
	time_label.text = "STORM ARRIVES IN: " + str(int(storm_duration)) + "s  |  GROWN: 0/" + str(seeds_needed_to_win)
	
	top_banner_panel.reset_size()
	top_banner_panel.position = Vector2((vp_size.x - top_banner_panel.size.x) * 0.5, 12.0)

func _setup_center_countdown_ui() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	
	countdown_label = Label.new()
	countdown_label.name = "CenterCountdownLabel"
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_label.add_theme_font_size_override("font_size", 96)
	countdown_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	countdown_label.add_theme_constant_override("outline_size", 10)
	countdown_label.self_modulate = Color(0.5, 1.0, 0.5)
	
	var box_size := Vector2(400, 160)
	countdown_label.size = box_size
	countdown_label.pivot_offset = box_size * 0.5
	countdown_label.position = (vp_size - box_size) * 0.5
	countdown_label.hide()
	minigame_ui.add_child(countdown_label)

func _build_graphical_instruction_book_modal() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	
	instruction_book_bg = ColorRect.new()
	instruction_book_bg.name = "InstructionBookOverlay"
	instruction_book_bg.color = Color(0.04, 0.05, 0.07, 0.74)
	instruction_book_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	instruction_book_bg.add_to_group("ui_lock")
	minigame_ui.add_child(instruction_book_bg)
	
	var book_cover = PanelContainer.new()
	var book_w: float = clamp(vp_size.x * 0.78, 700.0, 860.0)
	var book_h: float = clamp(vp_size.y * 0.76, 410.0, 490.0)
	book_cover.size = Vector2(book_w, book_h)
	book_cover.position = (vp_size - book_cover.size) * 0.5
	book_cover.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("book_cover"))
	instruction_book_bg.add_child(book_cover)
	
	var book_vbox = VBoxContainer.new()
	book_vbox.add_theme_constant_override("separation", 10)
	book_cover.add_child(book_vbox)
	
	var title_lbl = Label.new()
	title_lbl.text = "RIVERBANK STORM DEFENSE: GROW 10 SEEDLINGS IN 30 SECONDS"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 19)
	title_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	title_lbl.add_theme_constant_override("outline_size", 4)
	title_lbl.self_modulate = Color(1.0, 0.90, 0.62)
	book_vbox.add_child(title_lbl)
	
	var inner_page = PanelContainer.new()
	inner_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner_page.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("book_page"))
	book_vbox.add_child(inner_page)
	
	var page_vbox = VBoxContainer.new()
	page_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	page_vbox.add_theme_constant_override("separation", 12)
	inner_page.add_child(page_vbox)
	
	var sub_lbl = Label.new()
	sub_lbl.text = "Use the 3 Tool Buttons in the bottom-right corner on bare soil tiles:"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 15)
	sub_lbl.self_modulate = Color(0.82, 0.96, 0.82)
	page_vbox.add_child(sub_lbl)
	
	var steps_hbox = HBoxContainer.new()
	steps_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	steps_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	steps_hbox.add_theme_constant_override("separation", 8)
	page_vbox.add_child(steps_hbox)
	
	var step_defs: Array[Dictionary] = [
		{"step": 1, "title": "1. PLANT", "caption": "Select Seeds &\nclick bare soil", "tool_icon": "seedling"},
		{"step": 2, "title": "2. WATER", "caption": "Select Water &\nclick seeded tile", "tool_icon": "watering_can"},
		{"step": 3, "title": "3. FERTILIZE", "caption": "Add Compost\nto nourish roots", "tool_icon": "compost"},
		{"step": 4, "title": "4. GROW (5s)", "caption": "Auto-grows in 5s\nto hold riverbank", "tool_icon": ""}
	]
	
	for i in range(step_defs.size()):
		var sd: Dictionary = step_defs[i]
		steps_hbox.add_child(_create_graphical_step_card(int(sd["step"]), str(sd["title"]), str(sd["caption"]), str(sd["tool_icon"])))
		if i < step_defs.size() - 1:
			var arrow_center = CenterContainer.new()
			steps_hbox.add_child(arrow_center)
			var arr_tex = TextureRect.new()
			arr_tex.custom_minimum_size = Vector2(18, 18)
			arr_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			arr_tex.texture = GlobalTracker.get_ui_icon("arrow_right")
			arrow_center.add_child(arr_tex)
			
	var bottom_hbox = HBoxContainer.new()
	bottom_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	page_vbox.add_child(bottom_hbox)
	
	var rew_lbl = Label.new()
	rew_lbl.text = "Goal: Grow 10 Seedlings before the storm hits  |  Reward: +100 Eco-Points"
	rew_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rew_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rew_lbl.add_theme_font_size_override("font_size", 14)
	rew_lbl.self_modulate = Color(1.0, 0.92, 0.58)
	bottom_hbox.add_child(rew_lbl)
	
	var start_btn = Button.new()
	start_btn.text = "Begin Storm Defense"
	start_btn.icon = GlobalTracker.get_ui_icon("arrow_right")
	start_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	start_btn.add_theme_constant_override("h_separation", 8)
	start_btn.custom_minimum_size = Vector2(220, 42)
	start_btn.add_theme_font_size_override("font_size", 16)
	GlobalTracker.apply_pixel_button(start_btn, "green")
	start_btn.pressed.connect(func():
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("click")
		instruction_book_bg.remove_from_group("ui_lock")
		instruction_book_bg.hide()
		instructions_confirmed.emit()
	)
	bottom_hbox.add_child(start_btn)

func _create_graphical_step_card(step_num: int, title_str: String, caption_str: String, tool_icon_id: String) -> PanelContainer:
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(148, 210)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)
	
	var t_lbl = Label.new()
	t_lbl.text = title_str
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_size_override("font_size", 15)
	t_lbl.self_modulate = Color(1.0, 0.92, 0.58)
	vbox.add_child(t_lbl)
	
	var pic_center = CenterContainer.new()
	vbox.add_child(pic_center)
	
	var frame = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("slot_normal"))
	pic_center.add_child(frame)
	
	var canvas_box = Control.new()
	canvas_box.custom_minimum_size = Vector2(104, 104)
	frame.add_child(canvas_box)
	
	var ground_tex = TextureRect.new()
	ground_tex.custom_minimum_size = Vector2(58, 58)
	ground_tex.size = Vector2(58, 58)
	ground_tex.position = Vector2(8, 38)
	ground_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ground_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground_tex.texture = _get_stage_tile_texture(step_num)
	canvas_box.add_child(ground_tex)
	
	if tool_icon_id != "":
		var tool_tex = TextureRect.new()
		tool_tex.custom_minimum_size = Vector2(36, 36)
		tool_tex.size = Vector2(36, 36)
		tool_tex.position = Vector2(62, 4)
		tool_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tool_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tool_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tool_tex.texture = GlobalTracker.get_item_icon(tool_icon_id)
		canvas_box.add_child(tool_tex)
		
		var arrow_tex = TextureRect.new()
		arrow_tex.custom_minimum_size = Vector2(28, 28)
		arrow_tex.size = Vector2(28, 28)
		arrow_tex.position = Vector2(44, 26)
		arrow_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		arrow_tex.texture = _create_diagonal_arrow_icon()
		canvas_box.add_child(arrow_tex)
	else:
		var timer_badge = Label.new()
		timer_badge.text = "5s"
		timer_badge.position = Vector2(66, 8)
		timer_badge.add_theme_font_size_override("font_size", 18)
		timer_badge.add_theme_color_override("font_outline_color", Color.BLACK)
		timer_badge.add_theme_constant_override("outline_size", 4)
		timer_badge.self_modulate = Color(0.55, 1.0, 0.55)
		canvas_box.add_child(timer_badge)
	
	var c_lbl = Label.new()
	c_lbl.text = caption_str
	c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_lbl.add_theme_font_size_override("font_size", 12)
	c_lbl.self_modulate = Color(0.90, 0.92, 0.88)
	vbox.add_child(c_lbl)
	
	return card

func _create_diagonal_arrow_icon() -> ImageTexture:
	var img := Image.create(28, 28, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col := Color(1.0, 0.90, 0.42, 1.0)
	for i in range(14):
		img.fill_rect(Rect2i(20 - i, 4 + i, 3, 3), col)
	img.fill_rect(Rect2i(5, 11, 3, 10), col)
	img.fill_rect(Rect2i(5, 18, 10, 3), col)
	return ImageTexture.create_from_image(img)

func _run_tutorial_and_countdown() -> void:
	is_match_running = false
	
	instruction_book_bg.show()
	await instructions_confirmed
	
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("countdown_beep")
		
	await _play_countdown_step("3", Color(1.0, 0.9, 0.4))
	await _play_countdown_step("2", Color(1.0, 0.75, 0.3))
	await _play_countdown_step("1", Color(1.0, 0.5, 0.3))
	await _play_countdown_step("START", Color(0.4, 1.0, 0.5))
	
	if has_node("/root/AudioManager") and get_node("/root/AudioManager").has_method("play_ambience"):
		get_node("/root/AudioManager").play_ambience("storm_rain")
		
	is_match_running = true
	storm_timer.start(storm_duration)

func _play_countdown_step(txt: String, tint: Color) -> void:
	countdown_label.text = txt
	countdown_label.self_modulate = tint
	countdown_label.scale = Vector2(0.5, 0.5)
	countdown_label.modulate.a = 1.0
	countdown_label.show()
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(countdown_label, "scale", Vector2(1.7, 1.7), 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(countdown_label, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	countdown_label.hide()

func _on_seed_planted_changed(_total_planted: int) -> void:
	pass

func _on_storm_timer_timeout() -> void:
	if is_game_over:
		return
		
	if grown_count >= seeds_needed_to_win:
		_trigger_victory()
	elif fertilized_count >= seeds_needed_to_win:
		time_label.text = "FINAL SEEDLINGS SPROUTING..."
		await get_tree().create_timer(5.1).timeout
		if not is_game_over:
			if grown_count >= seeds_needed_to_win:
				_trigger_victory()
			else:
				_trigger_defeat()
	else:
		_trigger_defeat()

func _trigger_victory() -> void:
	is_game_over = true
	is_match_running = false
	storm_timer.stop()
	tool_bar_hbox.hide()
	
	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		if am.has_method("stop_ambience"):
			am.stop_ambience()
		am.play_sfx("victory_fanfare")
	
	time_label.text = "RIVERBANK SECURED (" + str(grown_count) + "/" + str(seeds_needed_to_win) + " SEEDLINGS)"
	time_label.self_modulate = Color(0.55, 1.0, 0.55)
	
	GlobalTracker.chapter_1_boss_defeated = true
	GlobalTracker.eco_points += 100
	GlobalTracker.eco_meter += 25
	GlobalTracker.update_quest("- Return to Mang Ador for your\nChapter 1 Assessment Quiz.")
	GlobalTracker.save_game()
	
	DialogueManager.show_text(
		"System:\nCongratulations. You planted, watered, and fertilized all 10 seedlings. Their deep roots bound the soil together and stopped the erosion.\n(+100 Eco-Points)",
		false
	)
	await DialogueManager.advance_requested
	
	DialogueManager.show_text(
		"Mang Ador:\nMaraming salamat, " + GlobalTracker.player_name + ". Because of your quick work, this soil will not wash down into Barangay Sinalhan's drainage canals.",
		false
	)
	await DialogueManager.advance_requested
	
	DialogueManager.show_text(
		"Mang Ador:\nWalk around and inspect the stabilized riverbank, anak. Click Return to Map at the bottom when you are ready for your assessment.",
		true
	)
	await DialogueManager.advance_requested
	
	if home_btn:
		home_btn.show()

func _trigger_defeat() -> void:
	is_game_over = true
	is_match_running = false
	storm_timer.stop()
	
	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		if am.has_method("stop_ambience"):
			am.stop_ambience()
		am.play_sfx("error")
	
	GlobalTracker.minigame_retries += 1
	GlobalTracker.save_game()
	
	DialogueManager.show_question(
		"Mang Ador:\nThe heavy rain arrived before 10 seedlings were planted, watered, and fertilized, " + GlobalTracker.player_name + ". Do you want to try securing the riverbank again?",
		"Try Again",
		"Return to Map"
	)
	var retry: bool = await DialogueManager.choice_made
	DialogueManager.hide_dialog()
	
	if retry:
		get_tree().reload_current_scene()
	else:
		_set_overworld_hud_panels_visible(true)
		SceneTransition.change_scene("res://Scene/playground.tscn")

func _build_return_home_button() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var btn_size := Vector2(230, 50)
	
	home_btn = Button.new()
	home_btn.name = "ReturnHomeButton"
	home_btn.size = btn_size
	home_btn.position = Vector2((vp_size.x - btn_size.x) * 0.5, vp_size.y - btn_size.y - 85.0)
	
	if ResourceLoader.exists(HOME_ICON_PATH):
		home_btn.icon = load(HOME_ICON_PATH)
		home_btn.expand_icon = true
		home_btn.text = " Return to Map"
	else:
		home_btn.text = "Return to Map"
		
	home_btn.add_theme_font_size_override("font_size", 17)
	GlobalTracker.apply_pixel_button(home_btn, "green")
	
	home_btn.pressed.connect(func():
		_set_overworld_hud_panels_visible(true)
		GlobalTracker.save_game()
		SceneTransition.change_scene("res://Scene/playground.tscn")
	)
	home_btn.hide()
	minigame_ui.add_child(home_btn)
