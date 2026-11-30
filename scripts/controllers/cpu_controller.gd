class_name CpuController
extends Controller

const _TO_REACTION_DELAY := 0.15
const _FROM_REACTION_DELAY := 0.70
const _TO_ROTATION_DELAY := 0.12
const _FROM_ROTATION_DELAY := 0.35
const _STUCK_LIMIT := Board.AUTOREPEAT_DELAY + (3 * Board.AUTOREPEAT_INTERVAL)
const _MAX_STEP_DELAY := 0.2
const _MAX_PRESSES := 5 ## How much presses are permited by plan
const _MAX_REPICKS := 2 ## How many repicks before giving up
const _MAX_PLANNER_NOISE := 0.0

const _HARD_DROP_CHANCE := 0.4
const _FUMBLE_CHANCE := 0.25

var _planner: CpuPlanner = null
var _difficulty: float = 1.0:
	set(val):
		_difficulty = clampf(val, 0.0, 1.0)

var _plans: Array[Dictionary] = []
var _current := -1
var _planned_piece: ActivePiece = null
var _giveup := false # If true, drop the piece
var _use_harddrop := false
var _rotation_locked := false # If true, stop trying to rotate
var _banned: Array[Dictionary] = []
var _last_x := -1
var _repicks := 0

var _think_timer := 0.0
var _stuck_timer := 0.0
var _rotation_cooldown := 0.0
var _rotation_presses := 0
var _step_cooldown := 0.0


func _init(planner: CpuPlanner, difficulty: float) -> void:
	_planner = planner
	_difficulty = difficulty


func poll(delta: float, board: Board) -> void:
	if _rotation_cooldown > 0:
		_rotation_cooldown -= delta

	var active := board.get_active_piece()
	if active == null: # Game Over
		_reset_inputs()
		_planned_piece = null
		return

	if not active == _planned_piece:
		_begin_plans(board, active)

	if _giveup: # Accept fate and drop piece down
		_reset_inputs()
		_drop_held = true
		return

	if _think_timer > 0: # Do nothing while thinking
		_think_timer -= delta
		return

	# Grab current plan
	var plan := _plans[_current]

	# Rotate at spawn row, where there is room
	if active.rotation != plan["rotation"]:
		_direction = 0
		_drop_held = false

		if _rotation_locked: # Nothing can be done, stop rotating!
			_replan(board, active)
			return

		if _rotation_cooldown > 0.0 or _rotate_queued:
			return

		if _rotation_presses >= _MAX_PRESSES:
			_rotation_locked = true
			_replan(board, active)
			return

		_rotate_queued = true
		_rotation_presses += 1
		_rotation_cooldown = lerpf(_FROM_ROTATION_DELAY, _TO_ROTATION_DELAY, _difficulty) # In seconds
		return

	# Wait a bit before stepping again
	if _step_cooldown > 0.0:
		_step_cooldown -= delta
		_direction = 0
		return

	# Slide down to the planned column (retry every frame)
	var dir := signi(plan["column"] - active.pos.x)

	if dir == 0:
		_stuck_timer = 0
		_direction = 0
		_drop_held = _use_harddrop
		return # Aligned, just drop down

	_direction = _get_direction(dir, board)
	_drop_held = false

	if active.pos.x != _last_x: # Making progress
		_last_x = active.pos.x
		_step_cooldown = lerpf(_MAX_STEP_DELAY, 0.0, _difficulty) # Difficulty says how much wait before step
		_stuck_timer = 0
	else:
		_stuck_timer += delta
		if _stuck_timer >= _STUCK_LIMIT: # We are stuck, ban current plan and pick a new one
			_banned.append({ "rotation": plan["rotation"], "column": plan["column"] })
			_repicks += 1
			if _repicks > _MAX_REPICKS:
				_giveup = true
			else:
				_replan(board, active)


## Initialize everything and begin the plans
func _begin_plans(board: Board, active: ActivePiece) -> void:
	_reset_inputs()
	_planned_piece = active
	_giveup = false
	_rotation_locked = false
	_use_harddrop = GameRng.events.randf() < lerpf(_HARD_DROP_CHANCE, 1.0, _difficulty)
	_repicks = 0
	_banned.clear()
	_last_x = active.pos.x
	_think_timer = lerpf(_FROM_REACTION_DELAY, _TO_REACTION_DELAY, _difficulty) # Seconds after new piece

	_planner.noise = lerpf(_MAX_PLANNER_NOISE, 0.0, _difficulty)
	_plans = _planner.plan(board.grid, active.piece, active.pos)
	if GameRng.events.randf() < lerpf(_FUMBLE_CHANCE, 0.0, _difficulty):
		_current = _choose_dumb_plan(_plans)
	else:
		_current = _choose_plan(_plans)

	_reset_counters()
	if _current == -1:
		_giveup = true


func _replan(board: Board, active: ActivePiece) -> void:
	_plans = _planner.plan(board.grid, active.piece, active.pos, active.rotation)

	# Filter out banned plans
	for ban in _banned:
		_plans = _plans.filter(
			func(plan):
				return plan["rotation"] != ban["rotation"] || plan["column"] != ban["column"],
		)

	_current = _choose_plan(_plans)
	_reset_counters()
	_last_x = active.pos.x
	if _current == -1:
		_giveup = true


func _choose_plan(plans: Array[Dictionary]) -> int:
	if plans.is_empty():
		return -1

	var key := clampi(roundi(lerpf(5, 1, _difficulty)), 1, plans.size())
	return floori(key * (GameRng.events.randf() ** 2))


func _choose_dumb_plan(plans: Array[Dictionary]) -> int:
	var last := -1
	for i in range(plans.size() - 1, -1, -1):
		if plans[i]["score"] > CpuPlanner.TOP_OUT_SCORE:
			last = i
			break

	if last == -1:
		return -1

	var start := floori((last + 1) / 4.0) # Pick the bottom 3/4 of the plans
	return GameRng.events.randi_range(start, last)


func _reset_inputs() -> void:
	_direction = 0
	_drop_held = false
	_rotate_queued = false


func _reset_counters() -> void:
	_rotation_presses = 0
	_stuck_timer = 0.0
	_rotation_cooldown = 0.0
	_step_cooldown = 0.0


func _get_direction(desired: int, board: Board) -> int:
	for dir in [-1, 0, 1]:
		if board.effects.apply_direction(dir) == desired:
			return dir
	return 0
