class_name State_Walk extends State

@export var move_speed : float = 100.00
@onready var idle: State = $"../Idle"

# What happen when the player enter this State?
func Enter() -> void:
	player.UpdateAnimation("walk")
	pass

# What happen when the player exit this State?
func Exit() -> void:
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func Process(_delta: float) -> State:
	if player.direction == Vector2.ZERO:
		return idle
	
	player.velocity = player.direction * move_speed
	
	if player.SetDirection():
		player.UpdateAnimation("walk")
	return null

# What happens during the _physics_process update in this State?
func Physics(_delta: float) -> State:
	return null

# What happens with input event in this State?
func HandleInput(_event : InputEvent) -> State:
	return null
