extends Panel

@onready var item_icon: TextureRect = $ItemIcon
@onready var qty_label: Label = $QuantityLabel

signal slot_clicked(item_name: String)

var current_item: String = ""

func _ready() -> void:
	gui_input.connect(_on_gui_input)

func set_item_data(item_name: String, qty: int) -> void:
	current_item = item_name
	item_icon.show()
	item_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	qty_label.show()
	qty_label.text = "x" + str(qty)
	
	item_icon.texture = GlobalTracker.get_item_icon(item_name)

func set_empty() -> void:
	current_item = ""
	item_icon.hide()
	qty_label.hide()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if current_item != "":
			emit_signal("slot_clicked", current_item)
