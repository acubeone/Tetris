class_name PlayerSetup
extends Resource

enum Kind {
	USER,
	CPU,
}
enum Difficulty {
	EASY = 25,
	MEDIUM = 50,
	HARD = 75,
	IMPOSSIBLE = 100,
}

@export var kind := Kind.USER
@export var difficulty := Difficulty.MEDIUM ## CPU difficulty


func skill() -> float:
	return difficulty / 100.0
