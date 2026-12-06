extends Control

@onready var main_panel: Panel = $Panel
@onready var question_text: Label = $Panel/MarginContainer/QuestionText
@onready var margin_container: MarginContainer = $Panel/MarginContainer
@onready var timer_label: Label = $Panel/TimerLabel
@onready var question_timer: Timer = $Panel/QuestionTimer

@onready var grid_container: GridContainer = $Panel/GridContainer
@onready var answer_1: Button = $Panel/GridContainer/Answer1
@onready var answer_2: Button = $Panel/GridContainer/Answer2
@onready var answer_3: Button = $Panel/GridContainer/Answer3
@onready var answer_4: Button = $Panel/GridContainer/Answer4

@onready var action_box: HBoxContainer = $Panel/ActionBox
@onready var view_more_button: Button = $Panel/ActionBox/ViewMoreButton
@onready var next_button: Button = $Panel/ActionBox/NextButton

@onready var fact_sidebar: Panel = $FactSidebar
@onready var fact_text: Label = $FactSidebar/FactText
@onready var close_fact_button: Button = $FactSidebar/CloseFactButton

var current_questions: Array = []
var current_question_index: int = 0
var time_left: int = 30
var question_answered_correctly: bool = false
var wrong_on_current_question: bool = false

var report_card_container: VBoxContainer = null

@onready var answer_buttons: Array[Button] = [answer_1, answer_2, answer_3, answer_4]

func _ready() -> void:
	setup_responsive_layout()
	
	question_timer.timeout.connect(_on_question_timer_timeout)
	view_more_button.pressed.connect(_on_view_more_pressed)
	next_button.pressed.connect(_on_next_question_pressed)
	close_fact_button.pressed.connect(_on_close_fact_pressed)
	
	var chapter: int = GlobalTracker.current_chapter
	if GlobalTracker.QUIZ_DATABASE.has(chapter):
		current_questions = GlobalTracker.QUIZ_DATABASE[chapter]
		GlobalTracker.quiz_first_try_correct = 0
		load_question(0)
	else:
		close_quiz()

func _set_percent_rect(node: Control, left: float, top: float, right: float, bottom: float) -> void:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.anchor_left = left
	node.anchor_top = top
	node.anchor_right = right
	node.anchor_bottom = bottom
	node.offset_left = 0
	node.offset_top = 0
	node.offset_right = 0
	node.offset_bottom = 0

func setup_responsive_layout() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	main_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("default"))
	fact_sidebar.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("book_page"))
	
	if view_more_button.get_parent() != main_panel:
		view_more_button.reparent(main_panel)
	
	var vp_height: float = get_viewport_rect().size.y
	var question_font_size: int = int(clamp(vp_height * 0.036, 12, 20))
	var button_font_size: int = int(clamp(vp_height * 0.028, 10, 16))
	var small_font_size: int = int(clamp(vp_height * 0.025, 10, 14))
	
	_set_percent_rect(main_panel, 0.15, 0.08, 0.85, 0.92)
	
	_set_percent_rect(timer_label, 0.05, 0.04, 0.45, 0.12)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_label.add_theme_font_size_override("font_size", button_font_size)
	timer_label.self_modulate = Color(1.0, 0.92, 0.58)
	
	_set_percent_rect(view_more_button, 0.72, 0.03, 0.95, 0.12)
	view_more_button.text = "[+] View Fact"
	view_more_button.add_theme_font_size_override("font_size", small_font_size)
	GlobalTracker.apply_pixel_button(view_more_button, "wood")
	
	_set_percent_rect(margin_container, 0.05, 0.14, 0.95, 0.38)
	question_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	question_text.add_theme_font_size_override("font_size", question_font_size)
	
	_set_percent_rect(grid_container, 0.05, 0.40, 0.95, 0.81)
	grid_container.columns = 2
	grid_container.add_theme_constant_override("h_separation", 10)
	grid_container.add_theme_constant_override("v_separation", 10)
	
	for btn in answer_buttons:
		btn.custom_minimum_size = Vector2.ZERO
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", button_font_size)
		GlobalTracker.apply_pixel_button(btn, "wood")
		
	_set_percent_rect(action_box, 0.05, 0.84, 0.95, 0.96)
	action_box.alignment = BoxContainer.ALIGNMENT_CENTER
	next_button.add_theme_font_size_override("font_size", button_font_size)
	next_button.icon = GlobalTracker.get_ui_icon("arrow_right")
	next_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	GlobalTracker.apply_pixel_button(next_button, "green")
	
	_set_percent_rect(fact_sidebar, 0.66, 0.08, 0.97, 0.92)
	_set_percent_rect(fact_text, 0.07, 0.05, 0.93, 0.82)
	fact_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fact_text.add_theme_font_size_override("font_size", small_font_size)
	
	_set_percent_rect(close_fact_button, 0.20, 0.85, 0.80, 0.95)
	close_fact_button.add_theme_font_size_override("font_size", small_font_size)
	GlobalTracker.apply_pixel_button(close_fact_button, "wood")

func set_sidebar_open(is_open: bool) -> void:
	fact_sidebar.visible = is_open
	if is_open:
		_set_percent_rect(main_panel, 0.03, 0.08, 0.64, 0.92)
		view_more_button.text = "[-] Hide Fact"
	else:
		_set_percent_rect(main_panel, 0.15, 0.08, 0.85, 0.92)
		view_more_button.text = "[+] View Fact"

func load_question(index: int) -> void:
	question_answered_correctly = false
	wrong_on_current_question = false
	set_sidebar_open(false)
	view_more_button.hide()
	next_button.hide()
	
	for btn in answer_buttons:
		btn.self_modulate = Color(1, 1, 1)
		btn.disabled = false
		GlobalTracker.apply_pixel_button(btn, "wood")
		
	var q_data: Dictionary = current_questions[index]
	question_text.text = "Question " + str(index + 1) + " of " + str(current_questions.size()) + ":\n" + q_data["question"]
	
	var opts: Array = q_data["options"]
	for i in range(4):
		answer_buttons[i].text = opts[i]
		
	time_left = 30
	timer_label.text = "TIME REMAINING: 30s"
	question_timer.start()

func _on_question_timer_timeout() -> void:
	time_left -= 1
	timer_label.text = "TIME REMAINING: " + str(time_left) + "s"
	
	if time_left <= 0:
		question_timer.stop()
		GlobalTracker.quiz_missed_questions += 1
		advance_or_finish()

func check_answer(selected_index: int) -> void:
	if question_answered_correctly:
		return
		
	var q_data: Dictionary = current_questions[current_question_index]
	var clicked_button: Button = answer_buttons[selected_index]
	
	if selected_index == q_data["correct_index"]:
		question_answered_correctly = true
		question_timer.stop()
		
		if not wrong_on_current_question:
			GlobalTracker.quiz_first_try_correct += 1
			
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("success")
			
		GlobalTracker.apply_pixel_button(clicked_button, "green")
		
		var pts: int = q_data.get("points", 50)
		GlobalTracker.eco_points += pts
		if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
			HUDManager.update_profile_stats()
		
		fact_text.text = "ENVIRONMENTAL FIELD NOTE:\n\n" + q_data.get("fact", "No extra info available.")
		view_more_button.show()
		next_button.text = "View Score Card " if current_question_index == current_questions.size() - 1 else "Next Question "
		next_button.show()
	else:
		wrong_on_current_question = true
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("error")
		GlobalTracker.apply_pixel_button(clicked_button, "danger")
		clicked_button.disabled = true
		GlobalTracker.quiz_wrong_attempts += 1

func _on_view_more_pressed() -> void:
	set_sidebar_open(not fact_sidebar.visible)

func _on_close_fact_pressed() -> void:
	set_sidebar_open(false)

func _on_next_question_pressed() -> void:
	advance_or_finish()

func advance_or_finish() -> void:
	current_question_index += 1
	if current_question_index < current_questions.size():
		load_question(current_question_index)
	else:
		finish_assessment()

func finish_assessment() -> void:
	question_timer.stop()
	set_sidebar_open(false)
	GlobalTracker.chapter_1_quiz_completed = true
	GlobalTracker.eco_rank = max(GlobalTracker.eco_rank, 2)
	GlobalTracker.update_quest("Chapter 1 Complete.\nThank you for playing the\nRe:Eco-Verse Beta.")
	if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
		HUDManager.update_profile_stats()
	GlobalTracker.save_game()
	_show_score_card_and_achievements()

# Displays Assessment Score Card + Rank-Up & Chapter 1 Completion Achievement Cards
func _show_score_card_and_achievements() -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("victory_fanfare")
	
	timer_label.hide()
	view_more_button.hide()
	margin_container.hide()
	grid_container.hide()
	action_box.hide()
	
	_set_percent_rect(main_panel, 0.12, 0.05, 0.88, 0.95)
	
	report_card_container = VBoxContainer.new()
	report_card_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	report_card_container.offset_left = 24
	report_card_container.offset_right = -24
	report_card_container.offset_top = 16
	report_card_container.offset_bottom = -16
	report_card_container.alignment = BoxContainer.ALIGNMENT_CENTER
	report_card_container.add_theme_constant_override("separation", 10)
	main_panel.add_child(report_card_container)
	
	var header = Label.new()
	header.text = "YES-O ASSESSMENT SCORE CARD"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 22)
	header.self_modulate = Color(1.0, 0.92, 0.58)
	report_card_container.add_child(header)
	
	var total_q: int = max(current_questions.size(), 1)
	var accuracy_pct: int = int(round((float(GlobalTracker.quiz_first_try_correct) / float(total_q)) * 100.0))
	
	# Top Section: Score Card Metrics
	var score_panel = PanelContainer.new()
	score_panel.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("inset"))
	report_card_container.add_child(score_panel)
	
	var score_hbox = HBoxContainer.new()
	score_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	score_hbox.add_theme_constant_override("separation", 24)
	score_panel.add_child(score_hbox)
	
	var big_score_box = PanelContainer.new()
	big_score_box.custom_minimum_size = Vector2(150, 90)
	big_score_box.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("slot_selected"))
	score_hbox.add_child(big_score_box)
	
	var big_score_lbl = Label.new()
	big_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_score_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	big_score_lbl.add_theme_font_size_override("font_size", 20)
	big_score_lbl.self_modulate = Color(0.65, 1.0, 0.65)
	big_score_lbl.text = "SCORE\n" + str(GlobalTracker.quiz_first_try_correct) + " / " + str(total_q) + "\n(" + str(accuracy_pct) + "%)"
	big_score_box.add_child(big_score_lbl)
	
	var details_lbl = Label.new()
	details_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	details_lbl.add_theme_font_size_override("font_size", 14)
	details_lbl.text = (
		"Student Name: " + GlobalTracker.player_name + "\n" +
		"Total Eco-Points Earned: " + str(GlobalTracker.eco_points) + " pts   |   Eco-Meter: " + str(GlobalTracker.eco_meter) + "\n" +
		"Wrong Attempts: " + str(GlobalTracker.quiz_wrong_attempts) + "   |   Timed-Out Questions: " + str(GlobalTracker.quiz_missed_questions) + "\n" +
		"Riverbank Practicum Retries: " + str(GlobalTracker.minigame_retries)
	)
	score_hbox.add_child(details_lbl)
	
	# Bottom Section: Achievements Unlocked (Rank Up + Chapter 1 Complete)
	var ach_header = Label.new()
	ach_header.text = "ACHIEVEMENTS UNLOCKED"
	ach_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ach_header.add_theme_font_size_override("font_size", 16)
	ach_header.self_modulate = Color(1.0, 0.90, 0.55)
	report_card_container.add_child(ach_header)
	
	var ach_hbox = HBoxContainer.new()
	ach_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ach_hbox.add_theme_constant_override("separation", 14)
	report_card_container.add_child(ach_hbox)
	
	ach_hbox.add_child(_create_achievement_card(
		"compost",
		"RANK UP: ECO-RANK " + str(GlobalTracker.eco_rank),
		"Promoted to Barangay Eco-Guardian for mastering waste segregation and soil restoration."
	))
	ach_hbox.add_child(_create_achievement_card(
		"quest_book",
		"CHAPTER 1 COMPLETED",
		"Protector of Sinalhan: Completed all household, canal, Eco-Station, and riverbank tasks."
	))
	
	var finish_btn = Button.new()
	finish_btn.text = "Claim Achievements & Return to Map "
	finish_btn.icon = GlobalTracker.get_ui_icon("arrow_right")
	finish_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	finish_btn.custom_minimum_size = Vector2(340, 42)
	finish_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	finish_btn.add_theme_font_size_override("font_size", 16)
	GlobalTracker.apply_pixel_button(finish_btn, "green")
	finish_btn.pressed.connect(func():
		GlobalTracker.current_chapter += 1
		GlobalTracker.save_game()
		close_quiz()
	)
	report_card_container.add_child(finish_btn)

func _create_achievement_card(icon_id: String, title_txt: String, sub_txt: String) -> PanelContainer:
	var card = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", GlobalTracker.get_pixel_window_style("badge_gold"))
	
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	card.add_child(hbox)
	
	var icon_rect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(48, 48)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.texture = GlobalTracker.get_item_icon(icon_id)
	hbox.add_child(icon_rect)
	
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(vbox)
	
	var t_lbl = Label.new()
	t_lbl.text = title_txt
	t_lbl.add_theme_font_size_override("font_size", 15)
	t_lbl.self_modulate = Color(1.0, 0.94, 0.58)
	vbox.add_child(t_lbl)
	
	var s_lbl = Label.new()
	s_lbl.text = sub_txt
	s_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s_lbl.add_theme_font_size_override("font_size", 12)
	s_lbl.self_modulate = Color(0.92, 0.92, 0.88)
	vbox.add_child(s_lbl)
	
	return card

func close_quiz() -> void:
	if get_parent() is CanvasLayer:
		get_parent().queue_free()
	else:
		queue_free()

func _on_answer_1_pressed() -> void:
	check_answer(0)

func _on_answer_2_pressed() -> void:
	check_answer(1)

func _on_answer_3_pressed() -> void:
	check_answer(2)

func _on_answer_4_pressed() -> void:
	check_answer(3)
