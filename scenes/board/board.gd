class_name Board
extends Node2D

signal piece_locked
signal gameover

signal line_cleared(line: PackedInt32Array)
signal lines_cleared(count: int)
signal next_changed(piece: Piece)
signal reserved_changed(piece: Piece)
signal effect_started(effect: BoardEffect)
signal effect_ended(effect: BoardEffect)

const SOFTDROP_MULTIPLIER := 6.0
const SOFTDROP_MIN_INTERVAL := 0.06
const MIN_FALL_INTERVAL := 0.01

const AUTOREPEAT_DELAY := 0.15
const AUTOREPEAT_INTERVAL := 0.05

@export var pieces: Array[Piece]

var piece_rng: RandomNumberGenerator ## Set by the game: null just falls back to the global
var controller: Controller

var grid := Grid.new(10, 20) # HACK: Hardcode size
var effects: EffectRunner
var stats: ScoreKeeper

var _active_piece: ActivePiece # If this is null, then it's gameover!
var _next_piece: Piece
var _reserved_piece: Piece

var _fall_timer := 0.0
var _step_timer := 0.0
var _prev_dir := 0
var _hold_locked := false

@onready var _view: BoardView = $BoardView


func _init() -> void:
	effects = EffectRunner.new(self)
	effects.started.connect(effect_started.emit)
	effects.ended.connect(effect_ended.emit)


func _ready() -> void:
	assert(controller != null, "Controller is not set in board!")
	assert(not pieces.is_empty(), "Pieces pool is empty!")

	grid.changed.connect(_render_locked)
	grid.line_cleared.connect(_line_cleared)

	_next_piece = _pick_random()
	_place(take_next())


func _process(delta: float) -> void:
	if not is_playing():
		return
	controller.poll(delta, self)


func _physics_process(delta: float) -> void:
	if not is_playing():
		return

	effects.tick(delta)
	if not is_playing():
		return # An effect can lead to a gameover

	_step_horizontal(delta)
	if controller.consume_rotate():
		rotate_piece()
	if controller.consume_hold():
		hold_piece()
	_step_gravity(delta)

	if is_playing(): # Locking can do a gameover
		_view.draw_piece(_active_piece, grid)


func rotate_piece() -> bool:
	return is_playing() and _active_piece.try_rotate(grid)


## Swap current active piece with piece reserved. If there is not a reserved
## piece, reserve current and get force next. If [param force] is true, ignore
## locking and swap anyways
func hold_piece(force: bool = false) -> void:
	if not is_playing() or (_hold_locked && !force):
		return

	_hold_locked = true
	var current_pos := _active_piece.pos
	var next := _reserved_piece if _reserved_piece != null else take_next()

	_reserved_piece = _active_piece.piece
	reserved_changed.emit(_reserved_piece)

	_active_piece = ActivePiece.new(next, current_pos)
	_fall_timer = 0.0


func reset_piece() -> void:
	if not is_playing():
		return

	var spawn := get_spawnpoint()
	if grid.can_place(_active_piece.cells, spawn):
		_active_piece.pos = spawn
		_fall_timer = 0.0


## Stores [param current] and returns the next piece. If slot was empty, returns
## a new one
func swap_reserved(current: Piece) -> Piece:
	var next := _reserved_piece
	_reserved_piece = current
	reserved_changed.emit(_reserved_piece)
	return next if next != null else take_next()


func take_next() -> Piece:
	var piece := _next_piece
	_next_piece = _pick_random()
	next_changed.emit(_next_piece)
	return piece


func is_playing() -> bool:
	return _active_piece != null


func add_effect(effect: BoardEffect) -> void:
	if is_playing():
		effects.add(effect)


func remove_bottom_rows(count: int) -> void:
	for i in count:
		grid.remove_row(grid.get_height() - 1)


func push_garbage(rows: Array[PackedInt32Array]) -> void:
	if not is_playing():
		return # We can't

	for row in rows:
		if not grid.push_row(row):
			_end_game() # Overflow happened, gameover
			return

	for i in grid.get_height() + 8:
		if grid.can_place(_active_piece.cells, _active_piece.pos):
			return
		_active_piece.pos.y -= 1
	_end_game()


func get_active_piece() -> ActivePiece:
	return _active_piece


func peek_next() -> Piece:
	return _next_piece


func peek_reserved() -> Piece:
	return _reserved_piece


func get_spawnpoint() -> Vector2i:
	return Vector2i(grid.get_width() >> 1, 0) # Always in the middle


func set_ghost_visible(v: bool) -> void:
	_view.set_ghost_visible(v)


func set_stack_visible(v: bool) -> void:
	_view.set_stack_visible(v)


func _step_horizontal(delta: float) -> void:
	var dir := effects.apply_direction(controller.get_direction())
	var step := _step(delta, dir)
	if step != 0:
		_active_piece.try_move(grid, Vector2i(step, 0))


# Only apply gravity if timer reaches accumulated interval.
# If it can't move down, lock tile in place
func _step_gravity(delta: float) -> void:
	_fall_timer += minf(delta, 0.1)
	var interval := _fall_interval()
	if _fall_timer < interval:
		return # Do not go down

	# Keep left-over time
	_fall_timer = minf(_fall_timer - interval, interval)
	if _active_piece.try_move(grid, Vector2i.DOWN):
		if controller.is_drop_held():
			stats.add_soft_drop() # Start scoring soft drop
	else:
		_lock_piece()


# Check next step, always return: -1, 0, or 1
func _step(delta: float, dir: int) -> int:
	if dir == 0:
		_prev_dir = 0
		return 0 # Nothing changed
	if dir != _prev_dir:
		_prev_dir = dir
		_step_timer = AUTOREPEAT_DELAY
		return dir

	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = AUTOREPEAT_INTERVAL
		return dir
	return 0


# The fall interval is the accumulated effects, or the hard-drop
# when drop is held. Also, fall interval is always 100ms
func _fall_interval() -> float:
	var base_fall_interval := stats.rules.get_fall_interval(stats.level)
	var interval := effects.apply_fall_interval(base_fall_interval)
	if controller.is_drop_held():
		var soft := maxf(interval / SOFTDROP_MULTIPLIER, SOFTDROP_MIN_INTERVAL)
		interval = minf(interval, soft)
	return maxf(interval, MIN_FALL_INTERVAL)


func _place(piece: Piece) -> void:
	effects.end_piece_bound() # Any new placed piece ends the piece-bounded effects
	_active_piece = ActivePiece.new(piece, get_spawnpoint())
	_fall_timer = 0.0
	_hold_locked = false

	if not grid.can_place(_active_piece.cells, _active_piece.pos):
		_end_game() # Oh no


func _lock_piece() -> void:
	var alive := _active_piece.lock_into(grid)
	piece_locked.emit()
	var cleared := grid.clear_lines()
	stats.on_lock(cleared)
	if cleared > 0:
		lines_cleared.emit(cleared)
	if alive:
		_place(take_next())
	else:
		_end_game()


func _end_game() -> void:
	_active_piece = null
	effects.end_all()
	_view.clear_piece()
	gameover.emit()


func _pick_random() -> Piece:
	var weights := PackedFloat32Array()
	for piece in pieces:
		weights.append(piece.weight)

	var rng := piece_rng if piece_rng != null else GameRng.pieces
	var index := rng.rand_weighted(weights)
	return pieces[index]


func _render_locked() -> void:
	_view.draw_locked(grid)


func _line_cleared(line: PackedInt32Array) -> void:
	line_cleared.emit(line)
