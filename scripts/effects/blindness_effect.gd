## Remove 'ghost' or 'stack' from opponent
class_name BlindnessEffect
extends BoardEffect

@export var hide_ghost := true
@export var hide_stack := false


func _init() -> void:
	duration = 5.0 # Default: 5 seconds


func start(board: Board) -> void:
	board.set_ghost_visible(not hide_ghost)
	board.set_stack_visible(not hide_stack)


func tick(_delta: float, _board: Board) -> void:
	pass


func finish(board: Board) -> void:
	board.set_ghost_visible(true)
	board.set_stack_visible(true)
