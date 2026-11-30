class_name Versus
extends Node

signal attack_incoming(victim: Board, effect: BoardEffect) # Maybe for HUDs later

## Effects applyed after N lines cleared. Each index is a effect pool, leave null for "no effects"
@export var pools_by_lines: Array[EffectPool]
@export var telegraph_delay := 0.6 ## Warning time before an attack lands, in seconds
@export var attack_immunity := 3.0 ## Seconds without  new attacks after one lands
@export var max_active_attacks := 2

var _boards: Array[Board] = []
var _immunity := { } # { Board: seconds left }


func _process(delta: float) -> void:
	for b in _immunity.keys():
		_immunity[b] = maxf(0.0, _immunity[b] - delta)


func register(board: Board) -> void:
	_boards.append(board)
	board.lines_cleared.connect(_on_lines_cleared.bind(board))


func send(effect: BoardEffect, from: Board) -> void:
	if effect.target == BoardEffect.Target.SELF:
		from.add_effect(effect)
		return

	var victim := _opponent_of(from)
	if victim == null:
		return
	if _immunity.get(victim, 0.0) > 0.0:
		return # Suffered from another effect, breath for a bit before applying new
	if _active_attacks(victim) >= max_active_attacks:
		return

	_immunity[victim] = attack_immunity
	attack_incoming.emit(victim, effect)
	await get_tree().create_timer(telegraph_delay, false).timeout # Pause a bit before applyinf effect
	if is_instance_valid(victim) and victim.is_playing():
		victim.add_effect(effect)


func clear() -> void:
	_boards.clear()
	_immunity.clear()


## Just find the first board in the pool that isn't yourself
func _opponent_of(board: Board) -> Board:
	for b in _boards:
		if b != board and b.is_playing():
			return b
	return null


func _active_attacks(board: Board) -> int:
	var n := 0
	for e in board.effects.get_actives():
		if e.target == BoardEffect.Target.OPPONENT:
			n += 1
	return n


func _on_lines_cleared(count: int, board: Board) -> void:
	if pools_by_lines.is_empty():
		return

	var pool := pools_by_lines[mini(count, pools_by_lines.size() - 1)]
	if pool == null:
		return

	var effect := pool.roll(GameRng.events)
	if effect != null:
		send(effect, board)
