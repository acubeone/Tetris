# Script criado com auxilio de IA para conectar a HUD (score, timer, previews de Next/Hold
# e tela de fim de jogo) ao estado gerenciado por game.gd e board.gd.
extends Control

@export var score_p1: Label
@export var score_p2: Label
@export var timer_label: Label
@export var gameover_panel: Control
@export var winner_label: Label

@export_group("Previews Next e Hold")
@export var next_p1: TileMapLayer
@export var hold_p1: TileMapLayer
@export var next_p2: TileMapLayer
@export var hold_p2: TileMapLayer
@export var preview_scale := Vector2(0.55, 0.55)

var _game: Node
var _elapsed_time := 0.0
var _match_ended := false
var _bound_p1: Board
var _bound_p2: Board
var _base_positions: Dictionary = { }


func _ready() -> void:
	_game = get_parent()
	if _game != null and _game.has_signal("match_over"):
		_game.match_over.connect(_on_match_over)
	if gameover_panel != null:
		gameover_panel.visible = false

	for layer in [next_p1, hold_p1, next_p2, hold_p2]:
		if layer != null:
			_base_positions[layer] = layer.position


func _process(delta: float) -> void:
	if _game == null or not ("boards" in _game):
		return

	if not _match_ended:
		_elapsed_time += delta
		_update_timer()

	if _game.boards.size() >= 2:
		if _bound_p1 != _game.boards[0]:
			_bound_p1 = _game.boards[0]
			_bind_board_previews(_bound_p1, next_p1, hold_p1)
		if _bound_p2 != _game.boards[1]:
			_bound_p2 = _game.boards[1]
			_bind_board_previews(_bound_p2, next_p2, hold_p2)

		_update_score(score_p1, _bound_p1)
		_update_score(score_p2, _bound_p2)


func _bind_board_previews(board: Board, next_layer: TileMapLayer, hold_layer: TileMapLayer) -> void:
	var active_layer := board.get_node_or_null("BoardView/Active") as TileMapLayer
	if active_layer != null and active_layer.tile_set != null:
		if next_layer != null:
			next_layer.tile_set = active_layer.tile_set
		if hold_layer != null:
			hold_layer.tile_set = active_layer.tile_set

	if next_layer != null:
		board.next_changed.connect(_draw_preview.bind(next_layer))
		_draw_preview(board.peek_next(), next_layer)
	if hold_layer != null:
		board.reserved_changed.connect(_draw_preview.bind(hold_layer))
		_draw_preview(board.peek_reserved(), hold_layer)


func _draw_preview(piece: Piece, layer: TileMapLayer) -> void:
	if layer == null:
		return
	layer.clear()
	if piece == null or layer.tile_set == null:
		return

	var cells := piece.get_cells(0)
	var blocks := piece.get_blocks(0)
	if cells.is_empty():
		return

	var min_x := cells[0].x
	var max_x := cells[0].x
	var min_y := cells[0].y
	var max_y := cells[0].y

	for i in cells.size():
		var c := cells[i]
		Piece.paint(layer, c, blocks[i])
		min_x = mini(min_x, c.x)
		max_x = maxi(max_x, c.x)
		min_y = mini(min_y, c.y)
		max_y = maxi(max_y, c.y)

	layer.scale = preview_scale
	var tile_size := Vector2(layer.tile_set.tile_size)
	var center := Vector2(min_x + max_x + 1, min_y + max_y + 1) * tile_size * 0.5
	var base_pos: Vector2 = _base_positions.get(layer, layer.position)
	layer.position = base_pos - (center * preview_scale)


func _update_score(label: Label, board: Board) -> void:
	if label == null or board == null or board.stats == null:
		return
	var pts = board.stats.get("score")
	if pts == null:
		pts = 0
	label.text = "SCORE: %d" % int(pts)


func _update_timer() -> void:
	if timer_label == null:
		return
	var total_sec := int(_elapsed_time)
	var mins := total_sec / 60
	var secs := total_sec % 60
	timer_label.text = "%02d:%02d" % [mins, secs]


func _on_match_over(winner: Board) -> void:
	_match_ended = true
	if winner_label != null and _game.boards.size() >= 2:
		var num := 1 if winner == _game.boards[0] else 2
		winner_label.text = "JOGADOR %d VENCEU!" % num
	if gameover_panel != null:
		gameover_panel.visible = true


func _on_btn_reiniciar_pressed() -> void:
	_elapsed_time = 0.0
	_match_ended = false
	if gameover_panel != null:
		gameover_panel.visible = false
	if _game != null and _game.has_method("restart_match"):
		_game.restart_match()


func _on_btn_menu_pressed() -> void:
	get_parent().queue_free()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
