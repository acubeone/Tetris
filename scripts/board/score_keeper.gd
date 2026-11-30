class_name ScoreKeeper
extends RefCounted

signal score_changed(score: int)
signal lines_changed(lines: int)
signal level_changed(level: int)

var rules: ProgressionRules
var score := 0
var lines := 0
var level := 1
var combo := -1 ## -1 = no streak


func _init(new_rules: ProgressionRules) -> void:
	rules = new_rules


## Called on every grid locking
func on_lock(cleared: int) -> void:
	if cleared <= 0:
		combo = -1
		return

	combo += 1
	var index := mini(cleared, rules.line_scores.size() - 1)
	# Calculate total score from locking
	var points := (rules.line_scores[index] + (rules.combo_bonus * maxi(combo, 0)) * level)
	_add(points)

	lines += cleared
	lines_changed.emit(lines)
	set_level(1 + floori(float(lines) / rules.lines_per_level))


func add_soft_drop(cells: int = 1) -> void:
	_add(cells * rules.softdrop_points)


func set_level(new_level: int) -> void:
	new_level = clampi(new_level, 1, rules.max_level)
	if new_level != level:
		level = new_level
		level_changed.emit(level)


func _add(points: int) -> void:
	score += points
	score_changed.emit(score)
