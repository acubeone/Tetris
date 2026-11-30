## Freeze current active piece for duration
class_name FreezeEffect
extends BoardEffect

@export var active_duration := 2.0


func _init() -> void:
	duration = active_duration


func modify_fall_interval(_interval: float) -> float:
	return 0.0


func start(_board: Board) -> void:
	pass


func tick(_delta: float, _board: Board) -> void:
	pass


func finish(_board: Board) -> void:
	pass
