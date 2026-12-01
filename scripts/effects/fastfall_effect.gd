## Makes piece falls faster
class_name FastFallEffect
extends BoardEffect

@export var speed_multiplier := 1.2


func _init() -> void:
	bounded = true


func modify_fall_interval(interval: float) -> float:
	return interval / speed_multiplier


func start(_board: Board) -> void:
	pass


func tick(_delta: float, _board: Board) -> void:
	pass


func finish(_board: Board) -> void:
	pass
