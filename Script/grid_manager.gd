extends TileMapLayer

signal seed_planted_changed(total_planted: int)

var is_game_active: bool = false
var seeds_planted: int = 0:
	set(value):
		seeds_planted = value
		seed_planted_changed.emit(seeds_planted)

var hover_cursor: Node2D
var hovered_cell: Vector2i = Vector2i(-999, -999)

func _ready() -> void:
	# Disable old 1-click auto-planting so bossminigame_land.gd handles the 3-tool (Seeds -> Water -> Compost -> 5s Grow) loop
	set_process_input(false)
	set_process_unhandled_input(false)
	_build_hover_cursor()

func _build_hover_cursor() -> void:
	hover_cursor = Node2D.new()
	hover_cursor.name = "TileHoverCursor"
	hover_cursor.z_index = 4
	hover_cursor.hide()
	add_child(hover_cursor)
	
	var spr = Sprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.texture = _create_cursor_texture()
	hover_cursor.add_child(spr)

func _create_cursor_texture() -> ImageTexture:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col := Color(1.0, 0.92, 0.45, 0.90)
	
	# 16-bit corner targeting brackets around the 48x48 soil cell
	for corner_x in [2, 36]:
		for corner_y in [2, 36]:
			img.fill_rect(Rect2i(corner_x, corner_y, 10, 2), col)
			img.fill_rect(Rect2i(corner_x, corner_y + 8, 10, 2), col)
	img.fill_rect(Rect2i(2, 2, 2, 10), col)
	img.fill_rect(Rect2i(44, 2, 2, 10), col)
	img.fill_rect(Rect2i(2, 36, 2, 10), col)
	img.fill_rect(Rect2i(44, 36, 2, 10), col)
	
	return ImageTexture.create_from_image(img)

func _process(_delta: float) -> void:
	var parent_scene = get_parent()
	var match_running: bool = false
	if parent_scene and parent_scene.get("is_match_running") != null:
		match_running = bool(parent_scene.get("is_match_running"))
		
	if not match_running and not is_game_active:
		if hover_cursor:
			hover_cursor.hide()
		return
		
	var cell: Vector2i = local_to_map(get_local_mouse_position())
	if get_cell_source_id(cell) != -1:
		hovered_cell = cell
		if hover_cursor:
			hover_cursor.position = map_to_local(cell)
			hover_cursor.show()
	else:
		hovered_cell = Vector2i(-999, -999)
		if hover_cursor:
			hover_cursor.hide()
