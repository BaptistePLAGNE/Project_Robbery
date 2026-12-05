# Rng.gd
# Générateur aléatoire central du jeu, avec graine. Tout le hasard (mélange
# du deck, cible des ennemis…) doit passer par ici, jamais par randi(),
# randi_range() ou Array.shuffle(), qui utilisent le générateur global :
# avec la même graine, une partie se rejoue à l'identique (bug reproductible,
# « graine du jour »…).
#
# La graine est tirée au hasard au lancement et affichée dans la sortie.
# Pour rejouer une partie : godot --path . -- --seed=1234
extends Node

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	start_run(_seed_from_command_line())


# Démarre une partie avec cette graine (null = graine aléatoire). Le futur
# World_Manager l'appellera au début de chaque partie. Une graine peut être
# négative (entier 64 bits) : null sert donc de « pas de graine ».
func start_run(new_seed: Variant = null) -> void:
	if new_seed == null:
		_rng.randomize()
	else:
		_rng.seed = new_seed
	print("Graine de la partie : %d" % get_seed())


func get_seed() -> int:
	return _rng.seed


# Entier entre from et to inclus.
func randi_range(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


# Élément au hasard (null si le tableau est vide).
func pick(array: Array) -> Variant:
	if array.is_empty():
		return null
	return array[_rng.randi_range(0, array.size() - 1)]


# Mélange le tableau sur place (Fisher-Yates).
func shuffle(array: Array) -> void:
	for i in range(array.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: Variant = array[i]
		array[i] = array[j]
		array[j] = tmp


# --seed=N passé après « -- » sur la ligne de commande, sinon null.
func _seed_from_command_line() -> Variant:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			var value: String = arg.trim_prefix("--seed=")
			if value.is_valid_int():
				return int(value)
			push_error("Rng : graine invalide « %s »" % value)
	return null
