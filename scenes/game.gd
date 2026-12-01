class_name Game
extends Node

signal match_over(winner: Board)

const BOARD_SCENE := preload("res://scenes/board/board.tscn")

@export var piece_set: PieceSet
@export var setup_one: PlayerSetup
@export var setup_two: PlayerSetup
@export var rules: ProgressionRules

var boards: Array[Board] = []

var _ended := false

@onready var _versus: Versus = $Versus
@onready var _slot_one: Marker2D = $BoardOne
@onready var _slot_two: Marker2D = $BoardTwo


func _ready() -> void:
	for piece in piece_set.list:
		piece.setup()

	if setup_one == null:
		setup_one = PlayerSetup.new()
	if setup_two == null:
		setup_two = PlayerSetup.new()
	restart_match()


## Restart and refreshes boards
func restart_match() -> void:
	for board in boards:
		board.queue_free()
	boards.clear()
	_versus.clear()
	_ended = false

	var piece_seed := randi() # Same seed for both players, so both get the same sequence
	boards.append(_make_board(setup_one, PlayerController.PLAYER_ONE, _slot_one, piece_seed))
	boards.append(_make_board(setup_two, PlayerController.PLAYER_TWO, _slot_two, piece_seed))

	for board in boards:
		_versus.register(board)
		board.gameover.connect(_on_gameover.bind(board))


func _make_board(setup: PlayerSetup, scheme: int, slot: Marker2D, piece_seed: int) -> Board:
	var board := BOARD_SCENE.instantiate() as Board
	board.controller = _make_controller(setup, scheme)
	board.stats = ScoreKeeper.new(rules if rules != null else ProgressionRules.new())
	board.pieces = piece_set.list
	board.piece_rng = RandomNumberGenerator.new()
	board.piece_rng.seed = piece_seed
	slot.add_child(board) # Follow the marker if it moves in editor
	return board


func _make_controller(setup: PlayerSetup, scheme: int) -> Controller:
	match setup.kind:
		PlayerSetup.Kind.CPU:
			return CpuController.new(CpuPlanner.new(), setup.skill())
		_:
			return PlayerController.new(scheme)


func _on_gameover(loser: Board) -> void:
	if _ended:
		return
	_ended = true
	var winner := boards[0] if loser == boards[1] else boards[1]
	winner.process_mode = Node.PROCESS_MODE_DISABLED # Freeze it
	print("Board %d won!" % [1 if loser == boards[1] else 2])
	match_over.emit(winner)
