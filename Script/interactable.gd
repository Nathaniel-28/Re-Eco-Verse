class_name Interactable extends Area2D

@export var interaction_type: String = "dialogue"
@export var action_id: String = ""

@export_enum(
	"Choked Canal Grate",
	"Public Bin Station",
	"Exposed Soil Warning",
	"Sinalhan Riverbank Memory",
	"Custom Clue"
) var clue_type: String = "Choked Canal Grate"

@export var inspection_image_path: String = "res://Assets/Icons/clogged_canal_closeup.png"
@export var custom_bubble_label: String = "🔍 Inspect"
@export_multiline var custom_dialogue: String = "System:\nYou inspect the area closely."

var has_been_inspected: bool = false

func _ready() -> void:
	collision_layer = 7
	collision_mask = 7
	monitoring = true
	monitorable = true
	
	var col_shape = get_node_or_null("CollisionShape2D")
	if not col_shape:
		col_shape = CollisionShape2D.new()
		col_shape.name = "CollisionShape2D"
		var circle = CircleShape2D.new()
		circle.radius = 36.0
		col_shape.shape = circle
		add_child(col_shape)
		
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)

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
	match clue_type:
		"Choked Canal Grate":
			return "🔍 Inspect Canal"
		"Public Bin Station":
			return "🗑️ Public Bin Spot"
		"Exposed Soil Warning":
			return "🔍 Inspect Soil"
		"Sinalhan Riverbank Memory":
			return "🪧 Read Historical Marker"
		_:
			return custom_bubble_label

func trigger_interaction() -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("pickup")
		
	if interaction_type == "item" and action_id != "":
		GlobalTracker.add_item(action_id, 1)
		queue_free()
		return
		
	var reward_note: String = ""
	if not has_been_inspected:
		has_been_inspected = true
		GlobalTracker.eco_points += 15
		GlobalTracker.save_game()
		reward_note = " (+15 Eco-Points!)"
		
	match clue_type:
		"Choked Canal Grate":
			if int(GlobalTracker.inventory.get("trash_scoop", 0)) >= 1:
				GlobalTracker.inventory["trash_scoop"] -= 1
				GlobalTracker.eco_points += 50
				GlobalTracker.save_game()
				DialogueManager.show_text(
					"System:\n🛠️ You used the Heavy-Duty Trash Scoop to dredge the muddy, grease-choked drainage canal! (+50 Eco-Points)\nRemoving silt (banlik) and tangled plastic restores the canal's flood-carrying capacity!",
					true
				)
			else:
				DialogueManager.show_visual_popup(
					inspection_image_path,
					"⚠️ Close-Up: Silt (Banlik), Congealed Cooking Oil & Plastic Blocking Grate"
				)
				DialogueManager.show_text(
					"System:\n🔍 CLOGGED DRAINAGE CANAL: Thick mud (silt) eroded from bare land has mixed with congealed kitchen cooking oil and plastic wrappers, sealing the grate shut." + reward_note,
					true
				)
		"Public Bin Station":
			if int(GlobalTracker.inventory.get("eco_brick", 0)) >= 1:
				GlobalTracker.inventory["eco_brick"] -= 1
				GlobalTracker.eco_points += 50
				GlobalTracker.save_game()
				DialogueManager.show_text(
					"System:\n♻️ You used an Eco-Brick to anchor a Designated 3-Bin Public Segregation Station (Biodegradable, Recyclable, Residual)! (+50 Eco-Points)",
					true
				)
			else:
				DialogueManager.show_text(
					"System:\n🗑️ MISSING PUBLIC BIN: Residents often throw litter on the ground when there is no designated segregation bin nearby. Craft an Eco-Brick at the Eco-Station to build one here!" + reward_note,
					true
				)
		"Exposed Soil Warning":
			DialogueManager.show_text(
				"System:\n🔍 DEPLETED TOPSOIL: Because trees were cleared and nearby lots were paved with concrete, rainwater strips away the fertile soil—hurting farm harvests and filling Sinalhan's canals with mud." + reward_note,
				true
			)
		"Sinalhan Riverbank Memory":
			DialogueManager.show_text(
				"System:\n🪧 SINALHAN HERITAGE SIGN: 'Decades ago, residents bathed, washed, and fished in crystal-clear waters along this riverbank. Help restore our waterway by keeping grease, silt, and plastic out of our drains!'" + reward_note,
				true
			)
		_:
			DialogueManager.show_text(custom_dialogue + reward_note, true)
