extends Node

enum ControllerType {
	User,
	Cpu,
}

enum Difficulty {
	Easy = 0,
	Medium = 50,
	Hard = 75,
	Impossible = 100,
}

const BOARD_SCENE := preload("res://scenes/board/board.tscn")

@export var pieces: Array[Piece]

@export var player_one := ControllerType.User
@export var player_two := ControllerType.User
@export var cpu_difficulty := Difficulty.Medium

var board_one: Board
var board_two: Board

@onready var board_one_pos: Marker2D = $BoardOne
@onready var board_two_pos: Marker2D = $BoardTwo


func _ready() -> void:
	var controller_one: Controller = _make_controller(player_one, PlayerController.PLAYER_ONE)
	var controller_two: Controller = _make_controller(player_two, PlayerController.PLAYER_TWO)

	board_one = _make_board(controller_one, board_one_pos.position)
	board_two = _make_board(controller_two, board_two_pos.position)


func _make_board(controller: Controller, pos: Vector2) -> Board:
	var board := BOARD_SCENE.instantiate() as Board
	board.controller = controller
	board.pieces = pieces
	board.position = pos
	add_child(board)
	return board


func _make_controller(type: ControllerType, kind: int = PlayerController.PLAYER_ONE) -> Controller:
	match type:
		ControllerType.User:
			return PlayerController.new(kind)
		_:
			var cpu := CpuController.new()
			cpu.planner = CpuPlanner.new() # Use default weights
			cpu.difficulty = cpu_difficulty / 100.0
			return cpu
