extends Node2D

var name_input: LineEdit
var confirm_btn: Button
var input_panel: PanelContainer

# Tracks the exact stage of our cutscene!
var cutscene_step: int = 0

func _ready() -> void:
	var bg = ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.z_index = -1
	add_child(bg)
	
	_setup_name_input_ui()
	
	# Connect to the DialogueManager's signal ONCE
	if not DialogueManager.advance_requested.is_connected(_on_dialogue_advanced):
		DialogueManager.advance_requested.connect(_on_dialogue_advanced)
	
	# Wait 1 second before starting the cinematic so the screen can load
	var start_timer = Timer.new()
	start_timer.wait_time = 1.0
	start_timer.one_shot = true
	start_timer.timeout.connect(_start_intro)
	add_child(start_timer)
	start_timer.start()

func _start_intro() -> void:
	cutscene_step = 1
	DialogueManager.show_text("Mother:\nThe flooding here in Barangay Sinalhan is getting worse every year... The drainage canals are completely choked with plastic again.", false)

func _on_dialogue_advanced() -> void:
	# The player clicked Next or Close. Advance the cutscene state!
	cutscene_step += 1
	
	if cutscene_step == 2:
		DialogueManager.show_text("Lola There:\nLook at this old photo, apo. This was a natural spring right here in Santa Rosa. The water was so clear...", false)
	elif cutscene_step == 3:
		DialogueManager.show_text("Mother:\nBefore you head out to Macabling to help Mang Ador with the seedlings, please sign the community logbook, anak.", false)
	elif cutscene_step == 4:
		DialogueManager.show_text("Mother:\nWait, what did you write down as your name again?", false)
	elif cutscene_step == 5:
		DialogueManager.hide_dialog()
		_prompt_for_name()
	elif cutscene_step == 6:
		# This is the final step AFTER the outro dialogue!
		DialogueManager.hide_dialog()
		
		# Disconnect the signal so we don't accidentally trigger it again in the main game
		if DialogueManager.advance_requested.is_connected(_on_dialogue_advanced):
			DialogueManager.advance_requested.disconnect(_on_dialogue_advanced)
			
		GlobalTracker.save_game()
		get_tree().change_scene_to_file("res://Scene/playground.tscn")

func _setup_name_input_ui() -> void:
	var vp_size = get_viewport().get_visible_rect().size
	
	input_panel = PanelContainer.new()
	input_panel.hide()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.15, 0.15, 0.95)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.4, 0.8, 0.4, 1.0)
	input_panel.add_theme_stylebox_override("panel", style)
	add_child(input_panel)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	input_panel.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)
	
	var lbl = Label.new()
	lbl.text = "Enter Your Name:"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 24)
	vbox.add_child(lbl)
	
	name_input = LineEdit.new()
	name_input.max_length = 10 
	name_input.placeholder_text = "Eco-Scout"
	name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_input.add_theme_font_size_override("font_size", 24)
	vbox.add_child(name_input)
	
	confirm_btn = Button.new()
	confirm_btn.text = "Confirm"
	confirm_btn.add_theme_font_size_override("font_size", 20)
	confirm_btn.pressed.connect(_on_name_confirmed)
	vbox.add_child(confirm_btn)
	
	input_panel.size = Vector2(300, 180)
	input_panel.position = Vector2((vp_size.x - 300) / 2.0, (vp_size.y - 180) / 2.0 - 50)

func _prompt_for_name() -> void:
	input_panel.show()
	name_input.grab_focus()

func _on_name_confirmed() -> void:
	var entered_name = name_input.text.strip_edges()
	if entered_name == "":
		entered_name = "Eco-Scout" 
		
	GlobalTracker.player_name = entered_name
	input_panel.hide()
	
	# Trigger the final piece of dialogue (Step 5 -> 6)
	DialogueManager.show_text("Mother:\nThank you, " + GlobalTracker.player_name + ". Be careful out there, nak.", true)
