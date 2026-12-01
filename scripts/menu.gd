# Script criado com auxilio de IA para controlar a navegacao do menu inicial.
extends Control

const GAME_SCENE := "res://scenes/game.tscn"


func _on_btn_jogar_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_btn_sair_pressed() -> void:
	get_tree().quit()
