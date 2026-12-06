extends Node2D

@onready var cast_light = $PointLight2D
@onready var fixture_sprite = $Sprite2D

var is_on = false
var base_energy = 1.0
var is_faulty = false

func _ready():
	add_to_group("night_lights")
	cast_light.enabled = false
	fixture_sprite.visible = false
	
	# Start with the process loop OFF. The VisibleOnScreenNotifier2D will 
	# turn it on automatically if the player is already nearby!
	set_process(false) 
	
	# Grabs whatever energy you set in the Inspector
	base_energy = cast_light.energy
	
	# 10% chance for a porch light to be flickering
	if randf() <= 0.10:
		is_faulty = true

func turn_on():
	var random_delay = randf_range(0.5, 3.5)
	await get_tree().create_timer(random_delay).timeout
	
	cast_light.enabled = true
	fixture_sprite.visible = true
	is_on = true

func turn_off():
	cast_light.enabled = false
	fixture_sprite.visible = false
	is_on = false

func _process(_delta):
	if is_on and is_faulty:
		# Flickers both the light cast on the ground and the bulb sprite on the wall
		cast_light.energy = base_energy + randf_range(-0.15, 0.05)
		fixture_sprite.modulate.a = 1.0 + randf_range(-0.3, 0.0)


func _on_visible_on_screen_notifier_2d_screen_entered():
	# Turns the _process math back on when the player walks nearby
	set_process(true)

func _on_visible_on_screen_notifier_2d_screen_exited():
	# Completely pauses the _process math when the light is off-screen
	set_process(false)
