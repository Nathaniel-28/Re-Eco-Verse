extends StaticBody2D

@onready var cast_light = $PointLight2D
@onready var glowing_bulb = $GlowingBulb

var is_on = false 
var base_energy = 1.0 

# This will remember if this specific pole rolled the "broken" dice
var is_faulty = false

func _ready():
	add_to_group("night_lights")
	
	cast_light.enabled = false
	glowing_bulb.visible = false
	
	# randf() generates a random decimal between 0.0 and 1.0. 
	# This gives a 20% chance that this pole will be a flickering one.
	if randf() <= 0.20:
		is_faulty = true

func turn_on():
	var random_delay = randf_range(0.5, 2.5)
	await get_tree().create_timer(random_delay).timeout
	
	cast_light.enabled = true
	glowing_bulb.visible = true
	is_on = true

func turn_off():
	cast_light.enabled = false
	glowing_bulb.visible = false
	is_on = false

func _process(_delta):
	# Now, it only flickers if the light is turned on AND it rolled the 20% chance
	if is_on and is_faulty:
		cast_light.energy = base_energy + randf_range(-0.15, 0.05)


func _on_visible_on_screen_notifier_2d_screen_entered() -> void:
	# Turns the flickering math back on when the player approaches
	set_process(true)

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	# Completely pauses the flickering math when the lamp is off-screen
	set_process(false)
