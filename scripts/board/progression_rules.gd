class_name ProgressionRules
extends Resource

@export_group("Score")
@export var line_scores: Array[int] = [0, 100, 300, 500, 800] ## Index = lines cleared at one.
@export var combo_bonus := 50
@export var softdrop_points := 1 ## Per cell, while soft dropping

@export_group("Levels")
@export var lines_per_level := 10
@export var max_level := 20

@export_group("Gravity")
@export var base_fall_interval := 0.8 ## Seconds per row at level 1
@export_range(0.5, 1.0, 0.01) var speedup := 0.85 ## Multiplier by level
@export var min_fall_interval := 0.03


func get_fall_interval(level: int) -> float:
	var current_speedup := pow(speedup, level - 1) # Levels start at 1, but level 1 has no speedup
	return maxf(base_fall_interval * current_speedup, min_fall_interval) ## Prevent negative
