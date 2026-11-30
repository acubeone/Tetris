class_name EffectPool
extends Resource

@export var effects: Array[BoardEffect]


func roll(rng: RandomNumberGenerator) -> BoardEffect:
	if effects.is_empty():
		return null

	var weights := PackedFloat32Array()
	for e in effects:
		weights.append(e.weight)

	return effects[rng.rand_weighted(weights)]
