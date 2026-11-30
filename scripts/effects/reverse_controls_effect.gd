class_name ReverseControlsEffect
extends BoardEffect

@export var active_duration := 6.0


func _init() -> void:
	duration = active_duration


func modify_direction(direction: int) -> int:
	return -direction


func start(_board: Board) -> void:
	pass


func tick(_delta: float, _board: Board) -> void:
	pass


func finish(_board: Board) -> void:
	pass
