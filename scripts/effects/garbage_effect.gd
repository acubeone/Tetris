## Fill bottom rows of opponent with garbage
class_name GarbageEffect
extends BoardEffect

@export_range(1, 6) var rows := 2
# Data of which graphical tile to choose, so I can build the Block
@export var source_id := 0
@export var atlas_coords := Vector2i.ZERO


func start(board: Board) -> void:
	board.add_garbage(rows, Piece.pack(source_id, atlas_coords, 0))


func tick(_delta: float, _board: Board) -> void:
	pass


func finish(_board: Board) -> void:
	pass
