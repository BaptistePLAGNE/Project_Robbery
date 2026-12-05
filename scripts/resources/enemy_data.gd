# enemy_data.gd
class_name EnemyData
extends Resource

@export var id: String = ""
@export var name: String = ""
@export var max_hp: int = 100
@export var texture: Texture2D
# Une action par tour, jouées en boucle. Chaque action est un seul effet
# (la cible d'un effet TARGET est un personnage vivant tiré au hasard).
@export var possible_actions: Array[Effect] = []


# Actions jouées en boucle : tour 0 → première action, tour 1 → deuxième…
func get_next_action(turn_number: int) -> Effect:
	if possible_actions.is_empty():
		return null

	var index: int = turn_number % possible_actions.size()
	return possible_actions[index]
