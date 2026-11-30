## Slow down active piece fall
class_name SlowFallEffect
extends BoardEffect

@export var factor := 2.0


func _init() -> void:
	target = Target.SELF
	duration = 8.0 # Default: 8 seconds


func modify_fall_interval(interval: float) -> float:
	return interval * factor


func start(_board: Board) -> void:
	pass


func tick(_delta: float, _board: Board) -> void:
	pass


func finish(_board: Board) -> void:
	pass
