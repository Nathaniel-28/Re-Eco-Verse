extends StaticBody2D

@export var interaction_type: String = "item"
@export var clue_type: String = "Custom Clue" 
var custom_bubble_label: String = "Open Door" # Removed emoji

@onready var anim_sprite = $AnimatedSprite2D
@onready var collision = $CollisionShape2D
@onready var interaction_area = $InteractionArea

var is_open = false

func _ready() -> void:
	is_open = false
	anim_sprite.animation = "default" 
	anim_sprite.frame = 0 
	anim_sprite.stop()
	collision.set_deferred("disabled", false)
	
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)

func get_bubble_text() -> String:
	match clue_type:
		_:
			return custom_bubble_label

func trigger_interaction() -> void:
	if is_open:
		close_gate()
	else:
		open_gate()

func open_gate() -> void:
	is_open = true
	anim_sprite.play("default") 
	collision.set_deferred("disabled", true) 
	custom_bubble_label = "Close Door" # Removed emoji

	if AudioManager.has_method("play_sound"):
		AudioManager.play_sound("gate_open")
		
	_refresh_ui()

func close_gate() -> void:
	is_open = false
	anim_sprite.play_backwards("default") 
	collision.set_deferred("disabled", false) 
	custom_bubble_label = "Open Door" # Removed emoji

	if AudioManager.has_method("play_sound"):
		AudioManager.play_sound("gate_open")
		
	_refresh_ui()

func _refresh_ui() -> void:
	if has_node("/root/HUDManager"):
		var hud = get_node("/root/HUDManager")
		if hud.has_method("hide_interact_bubble") and hud.has_method("show_interact_bubble"):
			hud.hide_interact_bubble()
			hud.show_interact_bubble(get_bubble_text(), Callable(self, "trigger_interaction"))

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
