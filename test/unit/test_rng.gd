# Tests de l'autoload Rng : avec la même graine, le hasard se rejoue à
# l'identique.
extends GutTest

const SEED: int = 1234


func _shuffled() -> Array:
	var values: Array = range(20)
	Rng.shuffle(values)
	return values


func test_meme_graine_meme_melange() -> void:
	Rng.start_run(SEED)
	var first: Array = _shuffled()
	Rng.start_run(SEED)
	assert_eq(_shuffled(), first)


func test_le_melange_garde_les_memes_elements() -> void:
	Rng.start_run(SEED)
	var values: Array = _shuffled()
	values.sort()
	assert_eq(values, range(20))


func test_graine_negative_acceptee() -> void:
	Rng.start_run(-42)
	assert_eq(Rng.get_seed(), -42)


func test_pick_tableau_vide() -> void:
	assert_null(Rng.pick([]))


func test_pick_renvoie_un_element_du_tableau() -> void:
	var values: Array = ["a", "b", "c"]
	assert_has(values, Rng.pick(values))
