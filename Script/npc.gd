class_name NPC extends StaticBody2D

@export var npc_name: String = "Mother"
var interaction_type: String = "npc"

@onready var interaction_area: Area2D = $InteractionArea
@onready var anim_player: AnimationPlayer = get_node_or_null("AnimationPlayer")

var task_completed: bool = false
var quest_marker: Label

func _ready() -> void:
	add_to_group("daytime_npcs")
	_sync_task_state_from_tracker()
	
	if interaction_area:
		interaction_area.collision_layer = 7
		interaction_area.collision_mask = 7
		interaction_area.monitoring = true
		interaction_area.monitorable = true
		if not interaction_area.body_entered.is_connected(_on_body_entered):
			interaction_area.body_entered.connect(_on_body_entered)
		if not interaction_area.body_exited.is_connected(_on_body_exited):
			interaction_area.body_exited.connect(_on_body_exited)

	var spr = get_node_or_null("Sprite2D")
	var center_x: float = spr.position.x if spr else 0.0
	var scaled_h: float = 32.0 * 0.65

	var name_label = Label.new()
	if " " in npc_name:
		name_label.text = npc_name.replace(" ", "\n")
	else:
		name_label.text = npc_name
		
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	name_label.add_theme_font_size_override("font_size", 11)
	name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	name_label.add_theme_constant_override("outline_size", 3)
	name_label.add_theme_constant_override("line_spacing", -3)
	name_label.scale = Vector2(0.65, 0.65)
	name_label.custom_minimum_size = Vector2(100, 32)
	var scaled_w: float = 100.0 * 0.65
	name_label.position = Vector2(center_x - (scaled_w * 0.5), -47.0 - scaled_h)
	name_label.z_index = 10
	add_child(name_label)
	
	quest_marker = Label.new()
	quest_marker.text = "!"
	quest_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quest_marker.add_theme_font_size_override("font_size", 16)
	quest_marker.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	quest_marker.add_theme_color_override("font_outline_color", Color.BLACK)
	quest_marker.add_theme_constant_override("outline_size", 4)
	quest_marker.position = Vector2(center_x - 10, -85.0)
	quest_marker.z_index = 12
	quest_marker.hide()
	add_child(quest_marker)

func _process(delta: float) -> void:
	_update_quest_marker_visibility()
	if quest_marker.visible:
		var time = Time.get_ticks_msec() / 1000.0
		var spr = get_node_or_null("Sprite2D")
		var center_x: float = spr.position.x if spr else 0.0
		quest_marker.position.y = -85.0 + sin(time * 4.0) * 4.0
		quest_marker.position.x = center_x - 4

func _update_quest_marker_visibility() -> void:
	if GlobalTracker.chapter_1_quiz_completed:
		quest_marker.hide()
		return
		
	var is_active_target = false
	if npc_name == "Mother" and not GlobalTracker.mother_task_done:
		is_active_target = true
	elif npc_name == "Father" and GlobalTracker.mother_task_done and not GlobalTracker.father_task_done:
		is_active_target = true
	elif npc_name == "Lola There" and GlobalTracker.father_task_done and not GlobalTracker.lola_task_done:
		is_active_target = true
	elif npc_name == "Leo" and GlobalTracker.lola_task_done and not GlobalTracker.leo_task_done:
		is_active_target = true
	elif npc_name == "Mang Ador" and GlobalTracker.leo_task_done and not GlobalTracker.chapter_1_quiz_completed:
		is_active_target = true
		
	quest_marker.visible = is_active_target

func _sync_task_state_from_tracker() -> void:
	match npc_name:
		"Mother":
			task_completed = GlobalTracker.mother_task_done
		"Father":
			task_completed = GlobalTracker.father_task_done
		"Lola There":
			task_completed = GlobalTracker.lola_task_done
		"Leo":
			task_completed = GlobalTracker.leo_task_done

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player" or body.is_in_group("player"):
		body.set("active_interactable", self)

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player" or body.is_in_group("player"):
		if body.get("active_interactable") == self:
			body.set("active_interactable", null)
			if has_node("/root/HUDManager"):
				var hud = get_node("/root/HUDManager")
				if hud.has_method("hide_interact_bubble"):
					hud.hide_interact_bubble()

func get_bubble_text() -> String:
	return "Talk"

func _get_timeslot() -> String:
	var h: int = GlobalTracker.current_hour
	if h >= 6 and h < 12:
		return "morning"
	elif h >= 12 and h < 18:
		return "afternoon"
	return "evening"

func trigger_interaction() -> void:
	_sync_task_state_from_tracker()
	var p_name: String = GlobalTracker.player_name
	
	if npc_name == "Mother":
		await _handle_mother_dialogue(p_name)
	elif npc_name == "Father":
		await _handle_father_dialogue(p_name)
	elif npc_name == "Lola There":
		await _handle_lola_dialogue(p_name)
	elif npc_name == "Leo":
		await _handle_leo_dialogue(p_name)
	elif npc_name == "Mang Ador":
		await _handle_mang_ador_dialogue(p_name)
	else:
		DialogueManager.show_text(npc_name + ":\nHello there, " + p_name + ".", true)

func _handle_mother_dialogue(p_name: String) -> void:
	if not task_completed:
		DialogueManager.show_text(
			npc_name + ":\nFinish your breakfast, " + p_name + ". Look at those dark rain clouds over Sinalhan--I hope they do not suspend your classes at Sinalhan High School today.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_text(
			p_name + ":\nEvery time it rains hard, Ma, the road to school floods ankle-deep. Even our YES-O club advisor asked us to investigate why the barangay canals clog so fast.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_text(
			npc_name + ":\nIt starts right here with our morning breakfast dishes, anak. Look at this frying pan with leftover cooking oil and plates with food scraps.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_question(
			npc_name + ":\nMORNING CHORE BEFORE SCHOOL: How should we clear this used cooking oil and breakfast scraps before washing the dishes?",
			"Bottle oil & compost scraps",
			"Wash it down the sink"
		)
		var chose_correct: bool = await DialogueManager.choice_made
		DialogueManager.hide_dialog()
		
		if chose_correct:
			task_completed = true
			GlobalTracker.mother_task_done = true
			GlobalTracker.eco_points += 25
			GlobalTracker.add_item("fruit_peels", 2)
			GlobalTracker.add_item("charcoal", 2)
			GlobalTracker.check_and_advance_quest_progression()
			GlobalTracker.save_game()
			if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
				HUDManager.update_profile_stats()
				
			DialogueManager.show_reward_items([
				{"id": "fruit_peels", "qty": 2},
				{"id": "charcoal", "qty": 2},
				{"id": "eco_points", "qty": 25}
			])
			DialogueManager.show_text(
				npc_name + ":\nCorrect. Cooking oil solidifies in pipes and cements mud and plastic together. Now go help your Father in the yard before you walk to school.",
				true
			)
		else:
			GlobalTracker.quiz_wrong_attempts += 1
			DialogueManager.show_text(
				npc_name + ":\nWait, anak. Pouring Fats, Oils, and Grease (FOG) down the sink congeals inside the canal and traps street trash and mud. Talk to me again so we do it properly.",
				true
			)
	else:
		var slot: String = _get_timeslot()
		var follow_ups: Array[String] = []
		if slot == "morning":
			follow_ups = [
				"Don't forget to eat your packed lunch at school later.",
				"Make sure your school ID and YES-O notebook are inside your backpack.",
				"Walk carefully along the barangay road this morning, okay?"
			]
		elif slot == "afternoon":
			follow_ups = [
				"It's already afternoon--I hope you ate your packed lunch on time.",
				"The afternoon sky looks cloudy, so keep your umbrella handy after class.",
				"Don't stay out too late after your afternoon YES-O project."
			]
		else:
			follow_ups = [
				"It's getting late--wash your hands and get ready for dinner soon.",
				"Make sure you finish your homework early tonight so you can rest well.",
				"Close the windows before sleeping; the evening breeze from the bay is cold."
			]
		var chosen_talk: String = follow_ups[randi() % follow_ups.size()]
		DialogueManager.show_text(
			npc_name + ":\nThank you, nak, for helping me in the household. " + chosen_talk,
			true
		)

func _handle_father_dialogue(p_name: String) -> void:
	if not GlobalTracker.mother_task_done:
		var pre_lines: Array[String] = [
			npc_name + ":\nGood morning, " + p_name + ". Your Mother is calling you in the kitchen--help her with the breakfast dishes first before you help me here in the yard.",
			npc_name + ":\nMake sure your school uniform is neat today, anak. Check on your Mother in the kitchen first, then come back to help me sweep the yard.",
			npc_name + ":\nLooks like rain is coming to Sinalhan today, anak. Go assist your Mother with the kitchen chores first and we'll talk right after."
		]
		DialogueManager.show_text(pre_lines[randi() % pre_lines.size()], true)
		return
		
	if not task_completed:
		DialogueManager.show_text(
			npc_name + ":\nHeading to school soon, " + p_name + "? Back when I was a high schooler here in Sinalhan, we walked past green rice paddies every morning instead of crowded concrete.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_text(
			p_name + ":\nWe discussed that in Science class yesterday, Pa--how replacing farm soil with solid concrete stops rainwater from soaking into the ground.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_text(
			npc_name + ":\nExactly, anak. Before you leave for class, help me sort what I swept from the yard this morning.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_question(
			npc_name + ":\nMORNING YARD CHORE (RA 9003): I swept up dried leaves and plastic sachets by the gate. How should we segregate them before you head to school?",
			"Compost leaves & Eco-Brick sachets",
			"Burn them together in the yard"
		)
		var chose_correct: bool = await DialogueManager.choice_made
		DialogueManager.hide_dialog()
		
		if chose_correct:
			task_completed = true
			GlobalTracker.father_task_done = true
			GlobalTracker.eco_points += 25
			GlobalTracker.add_item("dried_leaves", 3)
			GlobalTracker.add_item("bamboo_pole", 2)
			GlobalTracker.check_and_advance_quest_progression()
			GlobalTracker.save_game()
			if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
				HUDManager.update_profile_stats()
				
			DialogueManager.show_reward_items([
				{"id": "dried_leaves", "qty": 3},
				{"id": "bamboo_pole", "qty": 2},
				{"id": "eco_points", "qty": 25}
			])
			DialogueManager.show_text(
				npc_name + ":\nWell done, anak. Open burning is illegal and toxic. Speak with your Lola There before you step out of the gate.",
				true
			)
		else:
			GlobalTracker.quiz_wrong_attempts += 1
			DialogueManager.show_text(
				npc_name + ":\nNever burn trash, anak. Burning plastic releases toxic fumes and wastes leaves we could compost. Try again.",
				true
			)
	else:
		var slot: String = _get_timeslot()
		var follow_ups: Array[String] = []
		if slot == "morning":
			follow_ups = [
				"Listen well to your Science teacher this morning and represent Sinalhan High with pride.",
				"The morning sun is still mild--good weather for your walk to school.",
				"Keep those bamboo poles safe in your bag for your morning practicum."
			]
		elif slot == "afternoon":
			follow_ups = [
				"The afternoon wind is picking up; head straight home after your school activities.",
				"How were your afternoon classes, anak? Keep up the good work with your YES-O club.",
				"Make sure the yard gate is latched if the afternoon rain gets heavy."
			]
		else:
			follow_ups = [
				"You worked hard today, anak. Review your lessons tonight and rest early.",
				"Let's have dinner together with your Mother and Lola There soon.",
				"Check your school bag tonight so you won't rush tomorrow morning."
			]
		var chosen_talk: String = follow_ups[randi() % follow_ups.size()]
		DialogueManager.show_text(
			npc_name + ":\nThank you for helping me segregate the yard waste, " + p_name + ". " + chosen_talk,
			true
		)

func _handle_lola_dialogue(p_name: String) -> void:
	if not GlobalTracker.mother_task_done or not GlobalTracker.father_task_done:
		var pre_lines: Array[String] = [
			npc_name + ":\nGood morning, my dear apo. Finish helping your Mother in the kitchen and your Father in the yard first, then come back to Lola before you walk to school.",
			npc_name + ":\nBless you, " + p_name + ". I prepared something for your school garden project, but make sure you finish your morning chores with your parents first.",
			npc_name + ":\nHow fast you've grown in your high school uniform, apo. Help your Mother and Father with their chores first and I'll tell you a story about our river."
		]
		DialogueManager.show_text(pre_lines[randi() % pre_lines.size()], true)
		return
		
	if not task_completed:
		DialogueManager.show_text(
			npc_name + ":\nCome here before you walk to school, " + p_name + ". Look at this old photo--when I was a student your age, my classmates and I used to dip our feet in the crystal-clear Sinalhan riverbank after class.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_text(
			p_name + ":\nI wish our generation could experience the river like that, Lola. Today it is murky brown and full of floating plastic.",
			false
		)
		await DialogueManager.advance_requested
		
		task_completed = true
		GlobalTracker.lola_task_done = true
		GlobalTracker.eco_points += 20
		GlobalTracker.add_item("fine_sand", 2)
		GlobalTracker.add_item("dried_leaves", 3)
		GlobalTracker.check_and_advance_quest_progression()
		GlobalTracker.save_game()
		if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
			HUDManager.update_profile_stats()
			
		DialogueManager.show_reward_items([
			{"id": "fine_sand", "qty": 2},
			{"id": "dried_leaves", "qty": 3},
			{"id": "eco_points", "qty": 20}
		])
		DialogueManager.show_text(
			npc_name + ":\nThat brownish mud is eroded topsoil ('banlik'). Take these garden supplies and go meet your classmate Leo along the street.",
			true
		)
	else:
		var slot: String = _get_timeslot()
		var follow_ups: Array[String] = []
		if slot == "morning":
			follow_ups = [
				"Drink a glass of water before your morning classes begin, okay?",
				"Say hello to your classmate Leo and Mang Ador for me this morning.",
				"May you learn plenty of good lessons at Sinalhan High School today."
			]
		elif slot == "afternoon":
			follow_ups = [
				"Come home for some warm afternoon merienda after your YES-O project.",
				"Don't let the afternoon drizzle catch you without your umbrella, apo.",
				"I'm proud of how you and your classmates care for our river this afternoon."
			]
		else:
			follow_ups = [
				"Put on a jacket tonight, apo--the evening breeze from Laguna de Bay is cool.",
				"Time to rest your eyes from studying and enjoy a warm dinner with the family.",
				"Good night and God bless you, apo. Tomorrow is another bright school day."
			]
		var chosen_talk: String = follow_ups[randi() % follow_ups.size()]
		DialogueManager.show_text(
			npc_name + ":\nSalamat sa pakikinig kay Lola, " + p_name + ". " + chosen_talk,
			true
		)

func _handle_leo_dialogue(p_name: String) -> void:
	if not GlobalTracker.lola_task_done:
		var pre_lines: Array[String] = [
			npc_name + ":\nHey, " + p_name + "! I'm waiting for you so we can do our YES-O canal inspection together. Finish helping your Mother, Father, and Lola There at home first!",
			npc_name + ":\nMorning, classmate! Did you bring your YES-O supplies from home yet? Talk to your family first and meet me right back here by the drain.",
			npc_name + ":\nBro, our Science report is due soon! Finish up your morning chores with your parents and Lola There so we can start our street observation."
		]
		DialogueManager.show_text(pre_lines[randi() % pre_lines.size()], true)
		return
		
	if not task_completed:
		DialogueManager.show_text(
			npc_name + ":\nHey, " + p_name + ". Good thing you are on your way to school too. Look at our barangay road--because there are not enough public segregation bins along the street, commuters drop their wrappers on the ground.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_text(
			p_name + ":\nNo wonder our walk to Sinalhan High School gets flooded. The wind and rain sweep all that street litter straight into this drainage grate.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_question(
			npc_name + ":\nYES-O FIELD OBSERVATION: For our Science report, look inside this grate--it is packed with mud (silt), congealed kitchen oil, and plastic. What happens if we do not clear it before the storm?",
			"Silt & plastic block water, flooding the road",
			"Rainwater dissolves plastic naturally"
		)
		var chose_correct: bool = await DialogueManager.choice_made
		DialogueManager.hide_dialog()
		
		if chose_correct:
			task_completed = true
			GlobalTracker.leo_task_done = true
			GlobalTracker.eco_points += 25
			GlobalTracker.add_item("old_fishing_net", 1)
			GlobalTracker.check_and_advance_quest_progression()
			GlobalTracker.save_game()
			if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
				HUDManager.update_profile_stats()
				
			DialogueManager.show_reward_items([
				{"id": "old_fishing_net", "qty": 1},
				{"id": "eco_points", "qty": 25}
			])
			DialogueManager.show_text(
				npc_name + ":\nSpot on, partner. Take this old fishing net to Mang Ador's Eco-Station so we can craft restoration tools and stabilize the bare Erosion Zone.",
				true
			)
		else:
			GlobalTracker.quiz_wrong_attempts += 1
			DialogueManager.show_text(
				npc_name + ":\nPlastic never dissolves in rainwater, classmate--it tangles with silt and cooking grease to seal the canal shut. Let us try that observation again.",
				true
			)
	else:
		var slot: String = _get_timeslot()
		var follow_ups: Array[String] = []
		if slot == "morning":
			follow_ups = [
				"We still have time before the morning bell--head over to Mang Ador's Eco-Station!",
				"Our morning YES-O patrol is off to a great start. Let's get an A+ in Science!",
				"If you see plastic bottles on the road this morning, grab them for Eco-Bricks."
			]
		elif slot == "afternoon":
			follow_ups = [
				"Awesome work this afternoon, partner! Let's buy snacks at the canteen after we finish.",
				"The afternoon clouds look heavy--good thing we're helping Mang Ador secure the soil.",
				"Our YES-O advisor is going to be super impressed with our afternoon fieldwork."
			]
		else:
			follow_ups = [
				"It's getting dark already, classmate! Don't forget to head home for dinner.",
				"See you at flag ceremony tomorrow morning, partner!",
				"What a productive day for our YES-O club. Rest up tonight!"
			]
		var chosen_talk: String = follow_ups[randi() % follow_ups.size()]
		DialogueManager.show_text(
			npc_name + ":\nThanks for teaming up with me on the canal inspection, " + p_name + ". " + chosen_talk,
			true
		)

func _handle_mang_ador_dialogue(p_name: String) -> void:
	if not GlobalTracker.leo_task_done:
		var pre_lines: Array[String] = [
			npc_name + ":\nMabuhay, " + p_name + ". I am preparing the Gulayan nursery for your YES-O practicum. Finish helping your family at home and check on your classmate Leo by the street canal first.",
			npc_name + ":\nGood to see you, anak. Before we start at the Eco-Station, make sure you complete your morning tasks with your Mother, Father, Lola There, and your classmate Leo.",
			npc_name + ":\nThe seedlings are almost ready, " + p_name + ". Go assist your family and meet Leo along the road first so you have all the materials you need for the Eco-Station."
		]
		DialogueManager.show_text(pre_lines[randi() % pre_lines.size()], true)
		return
		
	if GlobalTracker.chapter_1_quiz_completed:
		var slot: String = _get_timeslot()
		var follow_ups: Array[String] = []
		if slot == "morning":
			follow_ups = [
				"The morning sunlight is helping our newly planted riverbank seedlings take root.",
				"You are a true Eco-Guardian this morning, anak. Enjoy the rest of your morning classes.",
				"Drop by the Eco-Station anytime this morning if you want to recycle more street litter."
			]
		elif slot == "afternoon":
			follow_ups = [
				"Even with this afternoon's rain, the riverbank soil is holding firm thanks to your work.",
				"Make sure you eat your afternoon merienda and share what you learned with your classmates.",
				"The nursery looks much greener this afternoon because of your dedication."
			]
		else:
			follow_ups = [
				"It is evening already, anak--head home safely to your parents and Lola There.",
				"Rest well tonight, Eco-Guardian. Barangay Sinalhan is safer from flooding because of you.",
				"Good evening, " + p_name + ". Thank you for all your hard work at the nursery today."
			]
		var chosen_talk: String = follow_ups[randi() % follow_ups.size()]
		DialogueManager.show_text(
			npc_name + ":\nMaraming salamat for stabilizing the riverbank and passing your YES-O assessment, " + p_name + ". " + chosen_talk,
			true
		)
		return
		
	if GlobalTracker.chapter_1_boss_defeated:
		GlobalTracker.update_quest("- Complete your School YES-O\nChapter 1 Assessment Quiz\nwith Mang Ador.")
		
		DialogueManager.show_text(
			npc_name + ":\nOutstanding work, " + p_name + ". Your class's deep-rooted seedlings held the riverbank soil firm against the downpour--your Science teacher and the whole barangay will be proud.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_question(
			npc_name + ":\nAre you ready to take your Sinalhan High School YES-O Chapter 1 Assessment Quiz now, or do you want to use the Eco-Station first?",
			"Take Quiz",
			"Eco-Station"
		)
		var take_quiz: bool = await DialogueManager.choice_made
		DialogueManager.hide_dialog()
		
		if take_quiz:
			_launch_chapter_quiz()
		else:
			_open_eco_station()
		return
		
	if not GlobalTracker.erosion_fixed:
		GlobalTracker.update_quest("- Craft Organic Compost at the\nEco-Station and plant in the\nbare Erosion Zone nearby.")
		
		DialogueManager.show_text(
			npc_name + ":\nMabuhay, " + p_name + ". Welcome to our Barangay and School Gulayan Nursery. Before we head to the riverbank storm defense, use the Eco-Station to craft Organic Compost and stabilize that bare Erosion Zone nearby.",
			true
		)
		await DialogueManager.advance_requested
		_open_eco_station()
	else:
		GlobalTracker.update_quest("- Return to Mang Ador.\n- Select 'Fix Riverbank'\nto face the storm.")
		
		DialogueManager.show_text(
			npc_name + ":\nGreat job stabilizing the bare Erosion Zone with Organic Compost, " + p_name + ". Now you are ready for the riverbank storm defense.",
			false
		)
		await DialogueManager.advance_requested
		
		DialogueManager.show_question(
			npc_name + ":\nWould you like to craft more tools at the Eco-Station, or head to the riverbank now to face the approaching storm?",
			"Use Eco-Station",
			"Fix Riverbank"
		)
		var choice_is_eco_station: bool = await DialogueManager.choice_made
		DialogueManager.hide_dialog()
		
		if choice_is_eco_station:
			_open_eco_station()
		else:
			if has_node("/root/SceneTransition"):
				get_node("/root/SceneTransition").change_scene("res://Scene/bossminigame_land.tscn")
			else:
				get_tree().change_scene_to_file("res://Scene/bossminigame_land.tscn")

func _open_eco_station() -> void:
	var crafting_ui = get_tree().current_scene.get_node_or_null("CraftingUI")
	if crafting_ui and crafting_ui.has_method("open_crafting"):
		crafting_ui.open_crafting()

func _launch_chapter_quiz() -> void:
	if not ResourceLoader.exists("res://UI/quiz_ui.tscn"):
		return
		
	var quiz_overlay = load("res://UI/quiz_ui.tscn").instantiate()
	quiz_overlay.add_to_group("ui_lock")
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var canvas_wrapper = CanvasLayer.new()
	canvas_wrapper.layer = 105
	canvas_wrapper.name = "QuizLayer"
	get_tree().current_scene.add_child(canvas_wrapper)
	
	var dim_overlay = ColorRect.new()
	dim_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_overlay.color = Color(0.06, 0.08, 0.07, 0.65)
	canvas_wrapper.add_child(dim_overlay)
	
	var q_size = Vector2(vp_size.x * 0.65, vp_size.y * 0.70)
	var q_pos = Vector2(vp_size.x * 0.175, vp_size.y * 0.15)
	
	if quiz_overlay is CanvasLayer:
		for child in quiz_overlay.get_children():
			if child is Control:
				child.set_anchors_preset(Control.PRESET_TOP_LEFT)
				child.position = q_pos
				child.size = q_size
		canvas_wrapper.add_child(quiz_overlay)
	else:
		quiz_overlay.set_anchors_preset(Control.PRESET_TOP_LEFT)
		quiz_overlay.position = q_pos
		quiz_overlay.size = q_size
		canvas_wrapper.add_child(quiz_overlay)
		
	quiz_overlay.tree_exited.connect(canvas_wrapper.queue_free)

func go_to_sleep() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED 

func wake_up() -> void:
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
