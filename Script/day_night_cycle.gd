extends CanvasModulate

# Define the exact environmental lighting colors
const COLOR_DAWN = Color(0.86, 0.70, 0.70)    # Soft Pinkish Morning (5 AM - 7 AM)
const COLOR_DAY = Color(1.0, 1.0, 1.0)        # Bright Neutral (8 AM - 4 PM)
const COLOR_DUSK = Color(0.85, 0.55, 0.35)    # Orange/Warm Sunset (5 PM - 6 PM)
const COLOR_EVENING = Color(0.45, 0.45, 0.60) # Cool Dark Blue (7 PM - 9 PM)
const COLOR_NIGHT = Color(0.15, 0.15, 0.30)   # Very Dark Blue (10 PM - 4 AM)

# Add a variable to track when the hour actually changes
var _is_night_state: bool = false
var should_be_night: bool = false

func _process(delta: float) -> void:
	var hour = GlobalTracker.current_hour
	var target_color = COLOR_DAY
	
	# Determine what the lighting should be based on the hour
	if hour >= 22 or hour < 5:
		target_color = COLOR_NIGHT
	elif hour >= 19:
		target_color = COLOR_EVENING
	elif hour >= 17:
		target_color = COLOR_DUSK
	elif hour >= 5 and hour < 8:
		target_color = COLOR_DAWN
	else:
		target_color = COLOR_DAY
		
	# Smoothly fade from the current color into the new target color!
	color = color.lerp(target_color, delta * 2.0)
	
	# --- NEW LIGHTING TRIGGER LOGIC ---
	# Check if the current time falls inside the night window (5 PM to 4 AM)
	should_be_night = (hour >= 17 or hour < 5)
	
	# Only trigger the groups when transitioning between day and night
	if should_be_night != _is_night_state:
		_is_night_state = should_be_night
		if _is_night_state:
			get_tree().call_group("night_lights", "turn_on")
			get_tree().call_group("daytime_npcs", "go_to_sleep")
		else:
			get_tree().call_group("night_lights", "turn_off")
			get_tree().call_group("daytime_npcs", "wake_up")
