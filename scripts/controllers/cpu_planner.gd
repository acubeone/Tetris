class_name CpuPlanner
extends RefCounted

const TOP_OUT_SCORE := -1e10 # Really low score
const MOVE_TIEBREAK := 1e-4 # Tie-break strenght

var lines_weight := 0.76
var height_weight := -0.51
var holes_weight := -0.36
var bump_weight := -0.18
var noise := 0.0 # Score noising


func _init(lines: float = 0.76, height: float = -0.51, holes: float = -0.36, bump: float = -0.18) -> void:
	lines_weight = lines
	height_weight = height
	holes_weight = holes
	bump_weight = bump


func plan(
	grid: Grid,
	piece: Piece,
	from_pos: Vector2i,
	only_rotation: int = -1,
) -> Array[Dictionary]:
	var plans: Array[Dictionary] = []
	var seen: Array[int] = [] # Set of unique masks

	for rot in range(4):
		# Try to rotate only in the provided rotation
		if only_rotation >= 0 and rot != only_rotation:
			continue

		var cells := piece.get_cells(rot)
		var key = _normalize(cells)
		if key in seen:
			continue # Identitical shape already seen, skip it.
		seen.append(key)

		# Reach from maximum possible column
		var reach := 0
		for cell in cells:
			reach = maxi(reach, absi(cell.x))

		for x in range(-reach, grid.get_width() + reach):
			var result := _simulate(grid, cells, x, from_pos)
			if result.is_empty():
				continue

			var score := 0.0
			if result["reached_top"]:
				score = TOP_OUT_SCORE # Oof
			else:
				var cost := absi(x - from_pos.x)
				score = _evaluate(result["grid"], result["lines"])
				# Plans that cost more movements perform less
				score -= (MOVE_TIEBREAK * cost)
				if noise > 0.0:
					score += noise * GameRng.events.randf_range(-1.0, 1.0)

			plans.append({ "rotation": rot, "column": x, "score": score })

	plans.sort_custom(_sort_descending_score)
	return plans


func _sort_descending_score(a: Dictionary, b: Dictionary) -> bool:
	assert(a.has("score") and b.has("score"), "Must have 'score' key!")
	return a["score"] > b["score"]


## Normalize cells to the top-left corner (0,0), then store format as mask.
## Note: Piece cannot be bigger than 8x8 cells.
func _normalize(cells: Array[Vector2i]) -> int:
	assert(cells.size() < 64, "Piece cannot be bigger than 8x8 cells.")

	var minimum := Vector2i.MAX
	for cell in cells:
		minimum.x = mini(minimum.x, cell.x)
		minimum.y = mini(minimum.y, cell.y)

	var mask := 0
	for cell in cells:
		var shift := ((cell.x - minimum.x) + ((cell.y - minimum.y) * 8))
		mask |= 1 << shift
	return mask


## Try to lower piece at the most bottom in a simulated grid, then capture result
func _simulate(grid: Grid, cells: Array[Vector2i], pos_x: int, from_pos: Vector2i) -> Dictionary:
	# Try to place piece on grid or slide it along wall
	if not grid.can_place(cells, Vector2i(pos_x, from_pos.y)):
		return { }
	if not _can_slide(grid, cells, from_pos.x, pos_x, from_pos.y):
		return { }

	return _place(grid, cells, pos_x, from_pos.y)


## Move piece horizontally until find wall or reach desired position
func _can_slide(grid: Grid, cells: Array[Vector2i], from_x: int, to_x: int, y: int) -> bool:
	var step := signi(to_x - from_x) # Which direction to move?

	var x := from_x
	while x != to_x:
		x += step
		if not grid.can_place(cells, Vector2i(x, y)):
			return false # There's a wall in the way
	return true


## Drop piece straight downn from starting Y and lock it into the copy
func _place(grid: Grid, cells: Array[Vector2i], pos_x: int, start_y: int) -> Dictionary:
	# Try to go all the way down
	var pos_y := start_y
	while grid.can_place(cells, Vector2i(pos_x, pos_y + 1)):
		pos_y += 1

	# Just fill the cells with dummy no-empty blocks
	var blocks := PackedInt32Array()
	blocks.resize(cells.size())
	blocks.fill(1)

	var sim := grid.copy() # Do not modify original grid
	var ok := sim.lock(cells, Vector2i(pos_x, pos_y), blocks)
	var lines := sim.clear_lines()
	return { "grid": sim, "lines": lines, "reached_top": not ok }


## Calculate the resulting grid, lines cleared, height achieved and bumps on
## grid, them apply weights and sum them all up for the final score
func _evaluate(grid: Grid, lines: int) -> float:
	var holes := 0
	var heights: Array[int] = [] # Height of each column
	heights.resize(grid.get_width())

	for x in range(grid.get_width()):
		var has_seen_filled := false
		for y in range(grid.get_height()):
			if grid.get_cell(Vector2i(x, y)) != Grid.EMPTY_CELL:
				if not has_seen_filled:
					heights[x] = grid.get_height() - y # First filled cell sets the column height
					has_seen_filled = true
			elif has_seen_filled:
				holes += 1 # Empty cell, but there something above it

	var aggregate := 0
	var bumpiness := 0

	if not heights.is_empty():
		for y in heights:
			aggregate += y
		# Calculate how much peaks the each column has
		for x in range(grid.get_width() - 1):
			bumpiness += absi(heights[x] - heights[x + 1])

	var score: float = 0
	score += lines * lines_weight
	score += aggregate * height_weight
	score += holes * holes_weight
	score += bumpiness * bump_weight
	return score
