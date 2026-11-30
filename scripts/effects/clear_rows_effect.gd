## Caller clear some rows on itself
class_name ClearRowsEffect
extends BoardEffect

@export_range(1, 4) var rows := 1


func _init() -> void:
	target = Target.SELF


func start(board: Board) -> void:
	board.remove_bottom_rows(rows)


func tick(_delta: float, _board: Board) -> void:
	pass


func finish(_board: Board) -> void:
	pass
