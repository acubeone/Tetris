## Sends piece back to the top
class_name ReturnPieceEffect
extends BoardEffect


func start(board: Board) -> void:
	board.reset_piece()


func tick(_delta: float, _board: Board) -> void:
	pass


func finish(_board: Board) -> void:
	pass
