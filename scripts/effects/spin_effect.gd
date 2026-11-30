## Makes piece spin every set interval
class_name SpinEffect
extends BoardEffect

@export var interval := 0.35

var _timer := 0.0


func _init() -> void:
	bounded = true


func start(_board: Board) -> void:
	pass


func tick(delta: float, board: Board) -> void:
	_timer += delta
	if _timer >= interval:
		_timer -= interval # Reset interval
		board.rotate_piece()


func finish(_board: Board) -> void:
	pass
