class_name Player extends CharacterBody2D

var active_interactable : Node2D = null

var cardinal_direction : Vector2 = Vector2.DOWN
var direction : Vector2 = Vector2.ZERO

@onready var state_machine: PlayerStateMachine = $StateMachine
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var sprite_pivot: Node2D = get_node_or_null("SpritePivot")
@onready var sprite: Sprite2D = find_child("Sprite2D", true, false) as Sprite2D

func _ready() -> void:
	state_machine.Initialize(self)
	
	if sprite:
		sprite.scale = Vector2(1.0, 1.0)
	if sprite_pivot:
		sprite_pivot.scale = Vector2(1.0, 1.0)
	
	if has_node("/root/HUDManager"):
		var hud = get_node("/root/HUDManager")
		if is_instance_valid(hud):
			if hud.has_method("show"):
				hud.show()
			if hud.has_method("update_profile_stats"):
				hud.update_profile_stats()

func is_movement_locked() -> bool:
	if DialogueManager.dialog_box != null and DialogueManager.dialog_box.visible:
		return true
	if get_tree().get_nodes_in_group("ui_lock").size() > 0:
		return true
	if InventoryManager.get_node("Background").visible:
		return true
	var crafting_ui = get_tree().current_scene.get_node_or_null("CraftingUI")
	if crafting_ui and crafting_ui.bg.visible:
		return true
	if has_node("/root/HUDManager") and HUDManager.mm_panel.visible:
		return true
		
	return false

func _process(_delta: float) -> void:
	if has_node("/root/HUDManager"):
		if active_interactable != null and not is_movement_locked():
			var bubble_text = "Talk"
			
			if active_interactable.get("interaction_type") == "item":
				if active_interactable.has_method("get_bubble_text"):
					bubble_text = active_interactable.get_bubble_text()
				else:
					bubble_text = "Pick Up"
			elif active_interactable.get("interaction_type") == "npc":
				if active_interactable.has_method("get_bubble_text"):
					bubble_text = active_interactable.get_bubble_text()
				
			HUDManager.show_interact_bubble(bubble_text, _trigger_active_interactable)
		else:
			HUDManager.hide_interact_bubble()
	
	if is_movement_locked():
		direction = Vector2.ZERO
		return
		
	direction = Vector2(
		Input.get_axis("left", "right"),
		Input.get_axis("up", "down")
	).normalized()

func _physics_process(_delta: float) -> void:
	if is_movement_locked():
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	move_and_slide()

func _trigger_active_interactable() -> void:
	if is_movement_locked() or active_interactable == null:
		return
	if active_interactable.has_method("trigger_interaction"):
		if has_node("/root/HUDManager"):
			HUDManager.hide_interact_bubble()
		active_interactable.trigger_interaction()

func _unhandled_input(event: InputEvent) -> void:
	if is_movement_locked():
		return
	if DialogueManager.dialog_box != null and DialogueManager.dialog_box.visible:
		return
		
	if event.is_action_pressed("interact") and active_interactable != null:
		_trigger_active_interactable()
		if get_viewport():
			get_viewport().set_input_as_handled()
	
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F1:
				GlobalTracker.save_game()
				DialogueManager.show_loot_toast("quest_book", 1, "Game Saved")
			KEY_F2:
				GlobalTracker.load_game()
				DialogueManager.show_loot_toast("quest_book", 1, "Game Loaded")
			KEY_F3:
				for mat in ["dried_leaves", "fruit_peels", "plastic_bottle", "plastic_wrapper", "charcoal", "fine_sand", "bamboo_pole", "old_fishing_net"]:
					GlobalTracker.add_item(mat, 5)
				DialogueManager.show_loot_toast("dried_leaves", 5, "All Materials Added")
			KEY_F4:
				for tool_id in ["compost", "eco_brick", "water_filter", "trash_scoop"]:
					GlobalTracker.add_item(tool_id, 2)
				DialogueManager.show_loot_toast("trash_scoop", 2, "All 4 Eco-Tools Added")
			KEY_F5:
				var crafting_ui = get_tree().current_scene.get_node_or_null("CraftingUI")
				if crafting_ui and crafting_ui.has_method("open_crafting"):
					crafting_ui.open_crafting()
			KEY_F6:
				DialogueManager.open_quest_book()
			KEY_F7:
				if has_node("/root/SceneTransition"):
					get_node("/root/SceneTransition").change_scene("res://Scene/bossminigame_land.tscn")
				else:
					get_tree().change_scene_to_file("res://Scene/bossminigame_land.tscn")
			KEY_F8:
				var ador = get_tree().current_scene.find_child("NPC_MangAdor", true, false)
				if ador and ador.has_method("_launch_chapter_quiz"):
					ador._launch_chapter_quiz()
			KEY_F9:
				GlobalTracker.current_hour = 17
				DialogueManager.show_loot_toast("quest_book", 1, "Time Skipped to 5 PM")
			KEY_F10:
				GlobalTracker.current_hour = 8
				DialogueManager.show_loot_toast("quest_book", 1, "Time Skipped to 8 AM")

func SetDirection() -> bool:
	var new_dir : Vector2 = cardinal_direction
	if direction == Vector2.ZERO:
		return false
	
	if direction.y == 0:
		new_dir = Vector2.LEFT if direction.x < 0 else Vector2.RIGHT
	elif direction.x == 0:
		new_dir = Vector2.UP if direction.y < 0 else Vector2.DOWN
	
	if new_dir == cardinal_direction:
		return false
	
	cardinal_direction = new_dir
	
	if sprite:
		sprite.flip_h = (cardinal_direction == Vector2.LEFT)
		
	return true

func UpdateAnimation(state : String) -> void:
	animation_player.play(state + "_" + AnimDirection())

func AnimDirection() -> String:
	if cardinal_direction == Vector2.DOWN:
		return "down"
	elif cardinal_direction == Vector2.UP:
		return "up"
	else:
		return "side"

func _on_interaction_area_area_entered(area: Area2D) -> void:
	var target_node = area
	if area.get_parent() and area.get_parent().get("interaction_type") == "npc":
		target_node = area.get_parent()
		
	if target_node.get("interaction_type") == null:
		return 
		
	active_interactable = target_node
	
	if has_node("/root/HUDManager") and not is_movement_locked():
		var bubble_text = "Talk"
		if active_interactable.get("interaction_type") == "item":
			if active_interactable.has_method("get_bubble_text"):
				bubble_text = active_interactable.get_bubble_text()
			else:
				bubble_text = "Pick Up"
		elif active_interactable.get("interaction_type") == "npc":
			if active_interactable.has_method("get_bubble_text"):
				bubble_text = active_interactable.get_bubble_text()
			
		HUDManager.show_interact_bubble(bubble_text, _trigger_active_interactable)

func _on_interaction_area_area_exited(area: Area2D) -> void:
	var target_node = area
	if area.get_parent() and area.get_parent().get("interaction_type") == "npc":
		target_node = area.get_parent()
		
	if active_interactable == target_node:
		active_interactable = null
		if has_node("/root/HUDManager"):
			HUDManager.hide_interact_bubble()
