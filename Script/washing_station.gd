class_name WashingStation extends Area2D

var interaction_type: String = "item"

func _ready() -> void:
	collision_layer = 7
	collision_mask = 7
	monitoring = true
	monitorable = true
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
	return "Wash Plastics"

func trigger_interaction() -> void:
	var btl_qty = int(GlobalTracker.inventory.get("dirty_plastic_bottle", 0))
	var wrp_qty = int(GlobalTracker.inventory.get("dirty_plastic_wrapper", 0))
	
	if btl_qty == 0 and wrp_qty == 0:
		DialogueManager.open_washing_select()
		return
		
	DialogueManager.open_washing_select()
