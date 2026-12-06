class_name ErosionZone extends Area2D

@export_enum("erosion_soil", "clogged_canal", "public_bin_spot", "contaminated_water") var zone_type: String = "erosion_soil"

var interaction_type: String = "item"
var is_fixed: bool = false

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")

func _ready() -> void:
	collision_layer = 7
	collision_mask = 7
	monitoring = true
	monitorable = true
	
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
		
	_auto_detect_zone_type_from_name()
	_restore_saved_state()

func _auto_detect_zone_type_from_name() -> void:
	var n_lower: String = name.to_lower()
	if "canal" in n_lower or "grate" in n_lower or "drain" in n_lower:
		zone_type = "clogged_canal"
	elif "bin" in n_lower or "segregat" in n_lower:
		zone_type = "public_bin_spot"
	elif "water" in n_lower or "filter" in n_lower or "runoff" in n_lower:
		zone_type = "contaminated_water"

func _restore_saved_state() -> void:
	match zone_type:
		"erosion_soil":
			is_fixed = GlobalTracker.erosion_fixed
			if sprite:
				sprite.frame = 3 if is_fixed else 0
		"clogged_canal":
			is_fixed = GlobalTracker.canal_cleared
		"public_bin_spot":
			is_fixed = GlobalTracker.public_bin_built
		"contaminated_water":
			is_fixed = GlobalTracker.water_filtered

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
	match zone_type:
		"clogged_canal":
			return "[Cleared] Canal Desilted" if is_fixed else "Dredge Clogged Canal"
		"public_bin_spot":
			return "[Active] 3-Bin Station" if is_fixed else "Install Public Bins"
		"contaminated_water":
			return "[Active] Runoff Filtered" if is_fixed else "Filter Runoff Water"
		_:
			return "[Secured] Soil Stabilized" if is_fixed else "Plant Seedlings"

func trigger_interaction() -> void:
	match zone_type:
		"clogged_canal":
			_handle_clogged_canal()
		"public_bin_spot":
			_handle_public_bin_spot()
		"contaminated_water":
			_handle_contaminated_water()
		_:
			_handle_erosion_soil()

func _handle_erosion_soil() -> void:
	if is_fixed:
		DialogueManager.show_text("System:\nThis soil is already stabilized with Organic Compost and deep-rooted seedlings.", true)
		return
		
	var has_compost: bool = int(GlobalTracker.inventory.get("compost", 0)) >= 1
	var has_seedling: bool = int(GlobalTracker.inventory.get("seedling", 0)) >= 1
	
	if has_compost and has_seedling:
		GlobalTracker.inventory["compost"] -= 1
		if GlobalTracker.inventory["compost"] <= 0:
			GlobalTracker.inventory.erase("compost")
		GlobalTracker.inventory["seedling"] -= 1
		
		GlobalTracker.eco_points += 50
		GlobalTracker.eco_meter += 15
		is_fixed = true
		GlobalTracker.erosion_fixed = true
		
		if sprite:
			sprite.frame = 3
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("plant_seed")
		if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
			HUDManager.update_profile_stats()
			
		GlobalTracker.check_and_advance_quest_progression()
		GlobalTracker.save_game()
		
		DialogueManager.show_text(
			"System:\n" + GlobalTracker.player_name + " enriched the soil with Organic Compost and planted a native seedling (+50 Eco-Points). The fibrous roots will now prevent 'banlik' mud from washing into the canal.",
			true
		)
	else:
		var fail_msg = "System:\nTo stabilize this bare erosion zone, you need:\n"
		if not has_compost:
			fail_msg += "- 1x Organic Compost (Craft at Mang Ador's Eco-Station)\n"
		if not has_seedling:
			fail_msg += "- 1x Seedling\n"
		DialogueManager.show_text(fail_msg.strip_edges(), true)

func _handle_clogged_canal() -> void:
	if is_fixed:
		DialogueManager.show_text("System:\nThis drainage canal grate is clear of silt, congealed grease, and plastic wrappers. Floodwater can flow freely.", true)
		return
		
	DialogueManager.show_visual_popup("res://Assets/Icons/clogged_canal.png", "Clogged Canal: Silt ('Banlik'), Congealed Grease & Plastic")
	
	var has_scoop: bool = int(GlobalTracker.inventory.get("trash_scoop", 0)) >= 1
	if has_scoop:
		GlobalTracker.inventory["trash_scoop"] -= 1
		if GlobalTracker.inventory["trash_scoop"] <= 0:
			GlobalTracker.inventory.erase("trash_scoop")
			
		GlobalTracker.eco_points += 50
		GlobalTracker.eco_meter += 15
		is_fixed = true
		GlobalTracker.canal_cleared = true
		
		if sprite:
			sprite.self_modulate = Color(0.65, 1.0, 0.75)
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("success")
		if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
			HUDManager.update_profile_stats()
			
		GlobalTracker.check_and_advance_quest_progression()
		GlobalTracker.save_game()
		
		DialogueManager.show_text(
			"System:\nYou used the Heavy-Duty Trash Scoop to dredge out the congealed cooking oil, silt, and tangled plastics from the canal grate (+50 Eco-Points).",
			true
		)
	else:
		DialogueManager.show_text(
			"System:\nThis drainage grate is choked with eroded mud ('banlik'), solidified kitchen grease, and plastic wrappers.\nCraft a 1x Heavy-Duty Trash Scoop at Mang Ador's Eco-Station to clear it safely.",
			true
		)

func _handle_public_bin_spot() -> void:
	if is_fixed:
		DialogueManager.show_text("System:\nThe Designated 3-Bin Public Segregation Station (Biodegradable, Recyclable, Residual) is active and reducing street litter.", true)
		return
		
	var has_brick: bool = int(GlobalTracker.inventory.get("eco_brick", 0)) >= 1
	if has_brick:
		GlobalTracker.inventory["eco_brick"] -= 1
		if GlobalTracker.inventory["eco_brick"] <= 0:
			GlobalTracker.inventory.erase("eco_brick")
			
		GlobalTracker.eco_points += 50
		GlobalTracker.eco_meter += 15
		is_fixed = true
		GlobalTracker.public_bin_built = true
		
		if sprite:
			sprite.self_modulate = Color(0.55, 0.95, 1.0)
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("success")
		if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
			HUDManager.update_profile_stats()
			
		GlobalTracker.check_and_advance_quest_progression()
		GlobalTracker.save_game()
		
		DialogueManager.show_text(
			"System:\nYou used the Eco-Brick to construct a Designated 3-Bin Public Segregation Station under RA 9003 (+50 Eco-Points). Street litter accumulation across Barangay Sinalhan is now reduced.",
			true
		)
	else:
		DialogueManager.show_text(
			"System:\nResidents have nowhere to segregate trash along this road.\nCraft 1x Eco-Brick (1 Plastic Bottle + 5 Plastic Wrappers) at the Eco-Station to build a Public Segregation Bin Station here.",
			true
		)

func _handle_contaminated_water() -> void:
	if is_fixed:
		DialogueManager.show_text("System:\nThe Improvised Water Filter is actively trapping suspended mud and grease from this runoff channel.", true)
		return
		
	var has_filter: bool = int(GlobalTracker.inventory.get("water_filter", 0)) >= 1
	if has_filter:
		GlobalTracker.inventory["water_filter"] -= 1
		if GlobalTracker.inventory["water_filter"] <= 0:
			GlobalTracker.inventory.erase("water_filter")
			
		GlobalTracker.eco_points += 50
		GlobalTracker.eco_meter += 15
		is_fixed = true
		GlobalTracker.water_filtered = true
		
		if sprite:
			sprite.self_modulate = Color(0.55, 0.88, 1.0)
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("water_pour")
		if has_node("/root/HUDManager") and HUDManager.has_method("update_profile_stats"):
			HUDManager.update_profile_stats()
			
		GlobalTracker.check_and_advance_quest_progression()
		GlobalTracker.save_game()
		
		DialogueManager.show_text(
			"System:\nYou installed the Improvised Water Filter. Its fine sand and activated charcoal layers are now filtering murky runoff before it reaches Laguna de Bay (+50 Eco-Points).",
			true
		)
	else:
		DialogueManager.show_text(
			"System:\nMurky greywater and suspended silt are flowing toward the lake.\nCraft 1x Improvised Water Filter (2 Plastic Bottles + 2 Charcoal + 2 Fine Sand) at the Eco-Station to filter this outflow.",
			true
		)
