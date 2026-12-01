# Script criado com auxilio de IA para controlar a navegacao do menu inicial.
extends Control

const GAME_SCENE := "res://scenes/game.tscn"

@onready var game_scene := preload("res://scenes/game.tscn")
@onready var default_piece_set := preload("res://assets/resources/veggies.tres")


func _new_game(pvp: bool) -> void:
	var player_one := PlayerSetup.new()
	player_one.kind = PlayerSetup.Kind.USER
	var player_two := PlayerSetup.new()
	player_two.kind = PlayerSetup.Kind.USER if pvp else PlayerSetup.Kind.CPU

	var game: Game = game_scene.instantiate()
	game.piece_set = default_piece_set
	game.setup_one = player_one
	game.setup_two = player_two
	get_tree().root.add_child(game)
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


func _on_btn_sair_pressed() -> void:
	get_tree().quit()


func _on_btn_vs_pressed() -> void:
	_new_game(true)


func _on_btn_pve_pressed() -> void:
	_new_game(false)
