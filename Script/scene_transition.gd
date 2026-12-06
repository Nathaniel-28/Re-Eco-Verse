extends CanvasLayer

var fade_rect: ColorRect
var is_transitioning: bool = false

func _ready() -> void:
	layer = 128 # Renders above HUDManager (100) and DialogueManager (120)
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	fade_rect = ColorRect.new()
	fade_rect.name = "FadeOverlay"
	fade_rect.color = Color.BLACK
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.modulate.a = 0.0
	add_child(fade_rect)

func change_scene(target_path: String, duration: float = 0.4) -> void:
	if is_transitioning:
		return
	is_transitioning = true
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	
	# 1. Fade Out to Black
	var tween_out = create_tween()
	tween_out.tween_property(fade_rect, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween_out.finished
	
	# 2. Switch Scene
	get_tree().change_scene_to_file(target_path)
	await get_tree().process_frame
	
	# 3. Automatically switch BGM based on destination scene
	if has_node("/root/AudioManager"):
		if "bossminigame" in target_path:
			AudioManager.play_bgm("boss")
		elif "playground" in target_path:
			AudioManager.play_bgm("overworld")
		elif "main_menu" in target_path or "character_select" in target_path:
			AudioManager.play_bgm("menu")
			
	# 4. Fade In from Black
	var tween_in = create_tween()
	tween_in.tween_property(fade_rect, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween_in.finished
	
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_transitioning = false
