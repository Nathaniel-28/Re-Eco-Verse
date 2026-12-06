class_name SegregationBin extends Area2D

@export_enum("bio", "non_bio", "recyclable", "liquid", "mixed") var bin_type: String = "non_bio"
@export var max_capacity: int = 10
@export var bin_texture: Texture2D

var current_trash_count: int = 0
var last_collection_day: int = 0
var interaction_type: String = "item"

func _ready() -> void:
	var sprite = get_node_or_null("Sprite2D")
	if sprite and bin_texture:
		sprite.texture = bin_texture
		
	collision_layer = 7
	collision_mask = 7
	monitoring = true
	monitorable = true
	
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

func _process(_delta: float) -> void:
	_check_garbage_truck_schedule()

func _check_garbage_truck_schedule() -> void:
	var today = GlobalTracker.current_day
	if today != last_collection_day:
		var day_name = GlobalTracker.days_of_week[today - 1]
		var is_general_collection = day_name == "Sunday" and GlobalTracker.current_hour >= 10
		
		var is_bio_day = day_name in ["Monday", "Wednesday", "Friday"]
		var is_non_bio_day = day_name in ["Tuesday", "Thursday", "Saturday"]
		
		var should_empty = false
		if is_general_collection:
			should_empty = true
		elif bin_type == "bio" and is_bio_day:
			should_empty = true
		elif bin_type == "non_bio" and is_non_bio_day:
			should_empty = true
			
		if should_empty:
			current_trash_count = 0
			last_collection_day = today

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player" or body.is_in_group("player"):
		body.set("active_interactable", self)

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player" or body.is_in_group("player"):
		if body.get("active_interactable") == self:
			body.set("active_interactable", null)
			if has_node("/root/HUDManager"):
				HUDManager.hide_interact_bubble()

func get_bubble_text() -> String:
	return "Open Bin"

func trigger_interaction() -> void:
	if has_node("/root/BinUI"):
		get_node("/root/BinUI").open_ui(self)

func _inspect_bin() -> void:
	var msg: String = "System:\n[Capacity: " + str(current_trash_count) + "/" + str(max_capacity) + "]\n"
	match bin_type:
		"bio":
			msg += "Contains biodegradable organic matter like fruit peels and dried leaves. This will be collected and turned into compost."
		"non_bio":
			msg += "Contains non-biodegradable residual waste. These items cannot be recycled and will go straight to the landfill."
		"recyclable":
			msg += "Contains clean plastics and cartons. These items will be sent to the Materials Recovery Facility (MRF)."
		"liquid":
			msg += "Contains used cooking oil and liquid waste to keep them out of Sinalhan's drainage canals."
		"mixed":
			msg += "Contains unsegregated mixed waste. Food scraps are contaminating the plastics, making everything inside unrecyclable. It will all end up in a landfill."
			
	DialogueManager.show_text(msg, true)

func _attempt_disposal() -> void:
	if current_trash_count >= max_capacity:
		DialogueManager.show_text("System:\nThis " + bin_type.capitalize() + " bin is full (" + str(current_trash_count) + "/" + str(max_capacity) + "). You must wait for the barangay garbage truck schedule to empty it.", true)
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("error")
		return
		
	var has_trash = false
	var trash_items = ["dirty_plastic_wrapper", "plastic_wrapper", "dirty_plastic_bottle", "plastic_bottle", "carton", "crumpled_paper", "fruit_peels"]
	for item in trash_items:
		if int(GlobalTracker.inventory.get(item, 0)) > 0:
			has_trash = true
			break
			
	if not has_trash:
		DialogueManager.show_text("System:\nYou have no collected trash in your backpack to dispose of.", true)
		return

	if bin_type == "mixed":
		DialogueManager.show_question(
			"System:\nThrow unsegregated trash into this mixed bin?",
			"Throw Away",
			"Keep for Upcycling"
		)
		var dump_mixed: bool = await DialogueManager.choice_made
		DialogueManager.hide_dialog()
		if dump_mixed:
			_process_mixed_disposal()
	else:
		DialogueManager.show_question(
			"System:\nWhat would you like to dispose of?",
			"Residual/Wrappers",
			"Recyclables (Bottles)"
		)
		var chose_residual: bool = await DialogueManager.choice_made
		DialogueManager.hide_dialog()
		_process_disposal(chose_residual)

func _process_mixed_disposal() -> void:
	var trash_items = ["dirty_plastic_wrapper", "plastic_wrapper", "dirty_plastic_bottle", "plastic_bottle", "carton", "crumpled_paper", "fruit_peels"]
	var item_to_remove = ""
	for item in trash_items:
		if int(GlobalTracker.inventory.get(item, 0)) > 0:
			item_to_remove = item
			break
			
	if item_to_remove == "":
		return
		
	GlobalTracker.inventory[item_to_remove] -= 1
	if GlobalTracker.inventory[item_to_remove] <= 0:
		GlobalTracker.inventory.erase(item_to_remove)
		
	current_trash_count += 1
	GlobalTracker.eco_points += 1 # Only 1 point for lazy mixed dumping
	GlobalTracker.save_game()
	
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("pickup")
		
	DialogueManager.show_text("System:\nYou threw away waste in the mixed bin (+1 Eco-Point). Try to wash and separate your waste into designated bins or upcycle it at the Eco-Station for greater rewards!", true)
	if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
		HUDManager.update_profile_stats()

func _process_disposal(is_residual: bool) -> void:
	var candidates = ["dirty_plastic_wrapper", "plastic_wrapper"] if is_residual else ["dirty_plastic_bottle", "plastic_bottle"]
	var item_to_remove = ""
	
	for c in candidates:
		if int(GlobalTracker.inventory.get(c, 0)) > 0:
			item_to_remove = c
			break
			
	if item_to_remove == "":
		DialogueManager.show_text("System:\nYou don't have any of those items in your backpack.", true)
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("error")
		return
		
	GlobalTracker.inventory[item_to_remove] -= 1
	if GlobalTracker.inventory[item_to_remove] <= 0:
		GlobalTracker.inventory.erase(item_to_remove)
		
	current_trash_count += 1
	GlobalTracker.save_game()
	
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("pickup")
		
	if not is_residual:
		DialogueManager.show_text("System:\nYou disposed of a recyclable bottle (+5 Eco-Points).\n\nNOTE: You save more landfill space and earn (+50 Eco-Points) by washing and upcycling these at Mang Ador's Eco-Station instead of throwing them away!", true)
		GlobalTracker.eco_points += 5
	else:
		DialogueManager.show_text("System:\nYou properly disposed of residual waste (+10 Eco-Points). This prevents it from clogging the barangay drainage canals.", true)
		GlobalTracker.eco_points += 10
		
	if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
		HUDManager.update_profile_stats()
