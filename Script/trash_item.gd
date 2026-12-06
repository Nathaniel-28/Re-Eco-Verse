class_name TrashItem extends Area2D

var zone_id: String = ""
var spawned_items: Array = []
var max_accumulation: int = 3
var interaction_type: String = "item"

const RECYCLABLE_TYPES: Array = [
	"plastic_bottle",
	"carton",
	"crumpled_paper",
	"plastic_wrapper",
	"old_fishing_net",
	"recycling_bin",
	"sorted_litter"
]

var marker_offsets: Array[Vector2] = [
	Vector2(-24, 12),
	Vector2(24, 12),
	Vector2(0, -18)
]
var slot_sprites: Array[Sprite2D] = []
var overhead_panel: PanelContainer
var overhead_label: Label
var overhead_grab_icon: TextureRect
var is_setup: bool = false
static var _resized_cache: Dictionary = {}

func _ready() -> void:
	if not is_setup:
		_initialize_node()

func _initialize_node() -> void:
	var base_sprite = get_node_or_null("Sprite2D")
	if base_sprite:
		base_sprite.hide()
	_setup_collision_and_signals()
	_setup_three_markers()
	_setup_overhead_indicator()
	is_setup = true
	_refresh_visuals()

func _setup_collision_and_signals() -> void:
	collision_layer = 7
	collision_mask = 7
	monitoring = true
	monitorable = true
	var col_shape = get_node_or_null("CollisionShape2D")
	if not col_shape:
		col_shape = CollisionShape2D.new()
		col_shape.name = "CollisionShape2D"
		add_child(col_shape)
	if col_shape.shape == null:
		var circle = CircleShape2D.new()
		circle.radius = 42.0
		col_shape.shape = circle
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

func _setup_three_markers() -> void:
	var custom_markers: Array[Marker2D] = []
	for child in get_children():
		if child is Marker2D:
			custom_markers.append(child)
	for i in range(max_accumulation):
		var pos_offset = marker_offsets[i]
		if i < custom_markers.size():
			pos_offset = custom_markers[i].position
		var spr = Sprite2D.new()
		spr.name = "TrashSlot_" + str(i + 1)
		spr.position = pos_offset
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.hide()
		add_child(spr)
		slot_sprites.append(spr)

func _setup_overhead_indicator() -> void:
	overhead_panel = PanelContainer.new()
	overhead_panel.name = "OverheadIndicator"
	overhead_panel.scale = Vector2(0.55, 0.55)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.12, 0.12, 0.90)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.82, 0.66, 0.36, 1.0)
	overhead_panel.add_theme_stylebox_override("panel", style)
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_bottom", 2)
	overhead_panel.add_child(margin)
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(hbox)
	overhead_label = Label.new()
	overhead_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overhead_label.add_theme_font_size_override("font_size", 11)
	hbox.add_child(overhead_label)
	overhead_grab_icon = TextureRect.new()
	overhead_grab_icon.custom_minimum_size = Vector2(22, 22)
	overhead_grab_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overhead_grab_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	overhead_grab_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	overhead_grab_icon.texture = GlobalTracker.get_ui_icon("red_warning")
	overhead_grab_icon.hide()
	hbox.add_child(overhead_grab_icon)
	add_child(overhead_panel)

func is_full() -> bool:
	return spawned_items.size() >= max_accumulation

func add_trash_to_slot(item_id: String, variant: int) -> bool:
	if is_full(): return false
	if not is_setup: _initialize_node()
	spawned_items.append({"id": item_id, "variant": variant})
	_refresh_visuals()
	return true

func restore_from_data(items_array: Array) -> void:
	if not is_setup: _initialize_node()
	spawned_items = items_array.duplicate(true)
	_refresh_visuals()

func _get_valid_icon_path(item_id: String, variant: int) -> String:
	var search_id = item_id
	# Treat ground plastic wrappers and bottles as dirty visually
	if search_id == "plastic_wrapper" or search_id == "plastic_bottle":
		search_id = "dirty_" + search_id
		
	var candidate_paths = [
		"res://Assets/Icons/" + search_id + "_" + str(variant) + ".png",
		"res://Assets/Icons/" + search_id + ".png",
		"res://Assets/" + search_id + "_" + str(variant) + ".png",
		"res://Assets/" + search_id + ".png",
		"res://Assets/Icons/" + item_id + "_" + str(variant) + ".png",
		"res://Assets/Icons/" + item_id + ".png"
	]
	for path in candidate_paths:
		if ResourceLoader.exists(path): return path
	return "res://Assets/Icons/crumpled_paper_1.png"

func _get_ground_trash_texture(item_id: String, variant: int) -> Texture2D:
	var tex_path: String = _get_valid_icon_path(item_id, variant)
	if not ResourceLoader.exists(tex_path): return null
	if "plastic_bottle" in item_id or "plastic_wrapper" in item_id:
		if _resized_cache.has(tex_path): return _resized_cache[tex_path]
		var orig_tex: Texture2D = load(tex_path)
		if orig_tex != null:
			var img: Image = orig_tex.get_image()
			if img != null and not img.is_empty():
				img.resize(28, 28, Image.INTERPOLATE_NEAREST)
				var scaled_tex := ImageTexture.create_from_image(img)
				_resized_cache[tex_path] = scaled_tex
				return scaled_tex
		return orig_tex
	return load(tex_path)

func _refresh_visuals() -> void:
	for i in range(max_accumulation):
		if i < spawned_items.size():
			var item_data: Dictionary = spawned_items[i]
			var item_id: String = str(item_data["id"])
			var variant: int = int(item_data["variant"])
			var ground_tex: Texture2D = _get_ground_trash_texture(item_id, variant)
			if ground_tex != null:
				slot_sprites[i].texture = ground_tex
				slot_sprites[i].scale = Vector2.ONE
				slot_sprites[i].modulate = Color.WHITE
			slot_sprites[i].show()
		else:
			slot_sprites[i].hide()
			
	if overhead_label and overhead_panel and overhead_grab_icon:
		var count = spawned_items.size()
		if count == 0:
			overhead_panel.hide()
		elif count == 1:
			overhead_panel.show()
			overhead_grab_icon.hide()
			overhead_label.show()
			overhead_label.text = "● ○ ○"
			overhead_label.self_modulate = Color(0.7, 1.0, 0.7)
		elif count == 2:
			overhead_panel.show()
			overhead_grab_icon.hide()
			overhead_label.show()
			overhead_label.text = "● ● ○"
			overhead_label.self_modulate = Color(1.0, 0.9, 0.4)
		else:
			overhead_panel.show()
			overhead_label.hide()
			overhead_grab_icon.show()
		overhead_panel.reset_size()
		var scaled_w = overhead_panel.size.x * overhead_panel.scale.x
		overhead_panel.position = Vector2(-scaled_w * 0.5, -42)

func get_bubble_text() -> String:
	var has_bin = false
	for item in spawned_items:
		if "bin" in str(item["id"]): has_bin = true
	return "Empty Bin" if has_bin else "Pick Up"

func trigger_interaction() -> void:
	var current_trash_weight: int = 0
	var trash_types = ["dirty_plastic_wrapper", "dirty_plastic_bottle", "plastic_wrapper", "plastic_bottle", "carton", "crumpled_paper", "fruit_peels"]
	for t_type in trash_types:
		current_trash_weight += int(GlobalTracker.inventory.get(t_type, 0))
		
	var active_bags = int(GlobalTracker.inventory.get("active_garbage_bags", 0))
	var max_player_bag_capacity: int = 10 + (active_bags * 20)
	
	if current_trash_weight >= max_player_bag_capacity:
		if active_bags > 0:
			DialogueManager.show_center_alert_with_icon(
				"Trash Capacity Full (" + str(current_trash_weight) + "/" + str(max_player_bag_capacity) + ")\nDispose of waste at a Segregation Bin or upcycle it at the Eco-Station.",
				"res://Assets/Icons/red_warning.png"
			)
		else:
			DialogueManager.show_center_alert_with_icon(
				"On Hand Partition Full (" + str(current_trash_weight) + "/" + str(max_player_bag_capacity) + ")\nDispose of waste in a bin, upcycle it, or unlock a Garbage Bag.",
				"res://Assets/Icons/red_warning.png"
			)
		
		if has_node("/root/AudioManager"):
			get_node("/root/AudioManager").play_sfx("error")
		return

	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play_sfx("pickup")
		
	var recyclable_count: int = 0
	for item_data in spawned_items:
		if RECYCLABLE_TYPES.has(str(item_data["id"])):
			recyclable_count += 1
			
	var high_yield_chance: float = 0.0
	if recyclable_count == 1:
		high_yield_chance = 0.25
	elif recyclable_count == 2:
		high_yield_chance = 0.55
	elif recyclable_count >= 3:
		high_yield_chance = 0.85
		
	for item_data in spawned_items:
		var item_id: String = str(item_data["id"])
		var qty_awarded: int = 1
		
		if item_id in ["garbage_bag", "trash_bin", "recycling_bin", "sorted_litter"]:
			qty_awarded = randi_range(3, 5)
			if item_id == "recycling_bin" or item_id == "sorted_litter":
				item_id = ["dirty_plastic_bottle", "carton", "crumpled_paper"].pick_random()
			else:
				item_id = ["dirty_plastic_wrapper", "fruit_peels"].pick_random()
		else:
			if RECYCLABLE_TYPES.has(item_id):
				qty_awarded = randi_range(2, 2 + recyclable_count) if randf() <= high_yield_chance else randi_range(1, 2)
				if item_id == "plastic_bottle": item_id = "dirty_plastic_bottle"
				if item_id == "plastic_wrapper": item_id = "dirty_plastic_wrapper"
			else:
				qty_awarded = randi_range(1, 2)
			
		GlobalTracker.add_item(item_id, qty_awarded)
		DialogueManager.show_loot_toast(item_id, qty_awarded, "")
		
	if zone_id != "" and GlobalTracker.active_trash_zones.has(zone_id):
		GlobalTracker.active_trash_zones.erase(zone_id)
		
	GlobalTracker.save_game()
	queue_free()
