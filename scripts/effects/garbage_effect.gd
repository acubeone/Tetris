## Fill bottom rows of opponent with garbage
class_name GarbageEffect
extends BoardEffect

@export_range(1, 6) var rows := 2
# Data of which graphical tile to choose, so I can build the Block
@export var source_id := 0
@export var atlas_coords := Vector2i.ZERO


func start(board: Board) -> void:
	var blocks := PackedInt32Array()
	for piece in board.pieces:
		var part := GameRng.events.randi_range(0, piece.tiles.size() - 1)
		blocks.append(Piece.pack(piece.source_id, piece.tiles[part], 0))

	if blocks.is_empty():
		return

	var width := board.grid.get_width()
	var hole := GameRng.events.randi_range(0, width - 1) # One hole in the row

	var batch: Array[PackedInt32Array] = []
	for _r in rows:
		var row := PackedInt32Array()
		row.resize(width)
		for x in width:
			var pick := blocks[GameRng.events.randf_range(0, blocks.size() - 1)]
			row[x] = Grid.EMPTY_CELL if x == hole else pick
		batch.append(row)

	board.push_garbage(batch)


func tick(_delta: float, _board: Board) -> void:
	pass


func finish(_board: Board) -> void:
	pass
