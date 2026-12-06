class_name State extends Node

# Stores a reference to the player that this  State belongs to
static var player : Player

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# What happen when the player enter this State?
func Enter() -> void:
	pass

# What happen when the player exit this State?
func Exit() -> void:
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func Process(_delta: float) -> State:
	return null

# What happens during the _physics_process update in this State?
func Physics(_delta: float) -> State:
	return null

# What happens with input event in this State?
func HandleInput(_event : InputEvent) -> State:
	return null
