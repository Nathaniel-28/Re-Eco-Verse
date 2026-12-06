extends Node2D

@export var max_trash_zones_on_map: int = 8
@export var real_seconds_per_10_mins: float = 10.0
@export var trash_scene: PackedScene

var trash_database: Dictionary = {
	"plastic_bottle": 9,
	"plastic_wrapper": 18,
	"crumpled_paper": 5,
	"carton": 6
}

@onready var spawn_points: Array = $SpawnPoints.get_children()
@onready var timer: Timer = $SpawnTimer

var zone_nodes: Dictionary = {}

func _ready() -> void:
	if spawn_points.size() == 0:
		print("Warning: No Marker2D spawn points found in TrashSpawner!")
		return
		
	_sanitize_saved_zones()
	_restore_saved_zones()
	
	timer.wait_time = real_seconds_per_10_mins
	if timer.timeout.is_connected(_on_ten_minutes_passed):
		timer.timeout.disconnect(_on_ten_minutes_passed)
	timer.timeout.connect(_on_ten_minutes_passed)
	timer.start()
	
	await get_tree().process_frame
	if zone_nodes.is_empty():
		attempt_spawn()
		attempt_spawn()

func _sanitize_saved_zones() -> void:
	var valid_keys = trash_database.keys()
	for z_id in GlobalTracker.active_trash_zones.keys():
		var arr: Array = GlobalTracker.active_trash_zones[z_id]
		for item_dict in arr:
			if not valid_keys.has(str(item_dict.get("id", ""))):
				item_dict["id"] = "plastic_bottle"
				item_dict["variant"] = 1

func _on_ten_minutes_passed() -> void:
	GlobalTracker.current_minute += 10
	
	if GlobalTracker.current_minute >= 60:
		GlobalTracker.current_minute = 0
		GlobalTracker.current_hour += 1
		
		if GlobalTracker.current_hour >= 24:
			GlobalTracker.current_hour = 0
			GlobalTracker.current_day += 1
			if GlobalTracker.current_day > 7:
				GlobalTracker.current_day = 1
				
	GlobalTracker.minutes_until_spawn -= 10
	if GlobalTracker.minutes_until_spawn <= 0:
		GlobalTracker.minutes_until_spawn = 120 if GlobalTracker.public_bin_built else 60
		attempt_spawn()
		if not GlobalTracker.public_bin_built:
			attempt_spawn()

func _restore_saved_zones() -> void:
	if not trash_scene:
		return
		
	for z_id in GlobalTracker.active_trash_zones.keys():
		var marker = $SpawnPoints.get_node_or_null(NodePath(z_id))
		if marker and marker is Marker2D:
			var saved_items: Array = GlobalTracker.active_trash_zones[z_id]
			var cluster = trash_scene.instantiate()
			cluster.zone_id = z_id
			cluster.global_position = marker.global_position
			cluster.add_to_group("litter")
			call_deferred("add_child", cluster)
			cluster.call_deferred("restore_from_data", saved_items)
			zone_nodes[z_id] = cluster

func attempt_spawn() -> void:
	if not trash_scene:
		print("Error: Please assign trash_item.tscn to the TrashSpawner script in the Inspector!")
		return
		
	for key in zone_nodes.keys():
		if not is_instance_valid(zone_nodes[key]):
			zone_nodes.erase(key)
			
	var available_markers: Array[Marker2D] = []
	for pt in spawn_points:
		if pt is Marker2D:
			var z_id = pt.name
			if zone_nodes.has(z_id) and is_instance_valid(zone_nodes[z_id]):
				if not zone_nodes[z_id].is_full():
					available_markers.append(pt)
			else:
				if zone_nodes.size() < max_trash_zones_on_map:
					available_markers.append(pt)
					
	if available_markers.is_empty():
		return
		
	var chosen_point: Marker2D = available_markers.pick_random()
	var z_id: String = chosen_point.name
	
	var trash_keys = trash_database.keys()
	var random_id: String = trash_keys[randi() % trash_keys.size()]
	var max_variants: int = trash_database[random_id]
	var random_variant: int = randi_range(1, max_variants)
	
	var cluster: Node = null
	if zone_nodes.has(z_id) and is_instance_valid(zone_nodes[z_id]):
		cluster = zone_nodes[z_id]
	else:
		cluster = trash_scene.instantiate()
		cluster.zone_id = z_id
		cluster.global_position = chosen_point.global_position
		cluster.add_to_group("litter")
		add_child(cluster)
		zone_nodes[z_id] = cluster
		
	if cluster.has_method("add_trash_to_slot"):
		cluster.add_trash_to_slot(random_id, random_variant)
		GlobalTracker.active_trash_zones[z_id] = cluster.spawned_items.duplicate(true)
