# enemy_database.gd
# Tous les ennemis, indexés par leur EnemyData.id, et les rencontres.
# Contenu vérifié au démarrage (_validate()).
extends Node

# Une entrée par ennemi : sa clé dans `enemies` est son id (EnemyData.id).
const ENEMY_LIST: Array[EnemyData] = [
	preload("res://resources/enemies/goblin.tres"),
]

# Groupes d'ennemis prédéfinis pour les rencontres (5 ennemis maximum :
# 5 points d'apparition). Seul le Gobelin existe pour l'instant : il sert
# de remplaçant partout.
const MAX_ENEMIES_PER_ENCOUNTER: int = 5
const ENCOUNTER_GROUPS: Dictionary[String, Array] = {
	"act1_easy_1": ["goblin"],
	"act1_easy_2": ["goblin"],
	"act1_medium_1": ["goblin", "goblin"],
	"act1_medium_2": ["goblin", "goblin", "goblin"],
	"act1_boss": ["goblin"],
}

var enemies: Dictionary[String, EnemyData] = {}


func _ready() -> void:
	for enemy in ENEMY_LIST:
		if enemy.id.is_empty():
			push_error("EnemyDatabase : ennemi sans id (%s)" % enemy.resource_path)
		elif enemies.has(enemy.id):
			push_error("EnemyDatabase : id d'ennemi en double '%s'" % enemy.id)
		else:
			enemies[enemy.id] = enemy
	_validate()


# Renvoie les EnemyData d'une rencontre.
func get_encounter(group_id: String) -> Array[EnemyData]:
	var result: Array[EnemyData] = []
	if not ENCOUNTER_GROUPS.has(group_id):
		push_error("EnemyDatabase : rencontre inconnue '%s'" % group_id)
		return result
	for enemy_id: String in ENCOUNTER_GROUPS[group_id]:
		if enemies.has(enemy_id):
			result.append(enemies[enemy_id])
		else:
			push_error(
				"EnemyDatabase : ennemi inconnu '%s' dans la rencontre '%s'" % [enemy_id, group_id]
			)
	return result


# Vérifie le contenu : PV positifs, au moins une action, chaque action avec
# au moins un effet non vide, rencontres non vides, de taille autorisée,
# sans ennemi inconnu.
func _validate() -> void:
	for enemy: EnemyData in enemies.values():
		if enemy.max_hp < 1:
			push_error("EnemyDatabase : '%s' a %d PV max" % [enemy.id, enemy.max_hp])
		if enemy.possible_actions.is_empty():
			push_error("EnemyDatabase : '%s' n'a aucune action" % enemy.id)
		for action: EnemyAction in enemy.possible_actions:
			if action == null or action.effects.is_empty():
				push_error("EnemyDatabase : '%s' a une action sans effet" % enemy.id)
			elif action.effects.has(null):
				push_error("EnemyDatabase : '%s' a une action avec un effet vide" % enemy.id)
	for group_id: String in ENCOUNTER_GROUPS:
		var group: Array = ENCOUNTER_GROUPS[group_id]
		if group.is_empty() or group.size() > MAX_ENEMIES_PER_ENCOUNTER:
			push_error(
				(
					"EnemyDatabase : la rencontre '%s' a %d ennemis (1 à %d)"
					% [group_id, group.size(), MAX_ENEMIES_PER_ENCOUNTER]
				)
			)
		for enemy_id: String in group:
			if not enemies.has(enemy_id):
				push_error(
					(
						"EnemyDatabase : ennemi inconnu '%s' dans la rencontre '%s'"
						% [enemy_id, group_id]
					)
				)
