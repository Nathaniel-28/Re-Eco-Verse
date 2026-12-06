class_name State_Idle extends State

@onready var walk: State = $"../Walk"

# What happen when the player enter this State?
func Enter() -> void:
	player.UpdateAnimation("idle")
	pass

# What happen when the player exit this State?
func Exit() -> void:
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func Process(_delta: float) -> State:
	if player.direction != Vector2.ZERO:
		return walk
	player.velocity = Vector2.ZERO
	return null

# What happens during the _physics_process update in this State?
func Physics(_delta: float) -> State:
	return null

# What happens with input event in this State?
func HandleInput(_event : InputEvent) -> State:
	return null
