## Instant force switch
class_name ForceSwapEffect
extends BoardEffect


func start(board: Board) -> void:
	board.hold_piece(true)


func tick(_delta: float, _board: Board) -> void:
	pass


func finish(_board: Board) -> void:
	pass
