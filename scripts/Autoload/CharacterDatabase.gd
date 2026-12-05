# CharacterDatabase.gd
# Tous les personnages jouables, indexés par leur CharacterData.id, et les
# équipes. Contenu vérifié au démarrage (_validate()).
extends Node

# Une entrée par personnage : sa clé dans `characters` est son id.
const CHARACTER_LIST: Array[CharacterData] = [
	preload("res://Ressources/Characters/Brain.tres"),
	preload("res://Ressources/Characters/Muscle.tres"),
	preload("res://Ressources/Characters/Driver.tres"),
]

# Équipes prédéfinies (3 personnages maximum : 3 points d'apparition).
const MAX_TEAM_SIZE: int = 3
const TEAMS: Dictionary[String, Array] = {
	"starter": ["brain", "muscle", "driver"],
}

var characters: Dictionary[String, CharacterData] = {}


func _ready() -> void:
	for character in CHARACTER_LIST:
		if character.id.is_empty():
			push_error("CharacterDatabase : personnage sans id (%s)" % character.resource_path)
		elif characters.has(character.id):
			push_error("CharacterDatabase : id de personnage en double '%s'" % character.id)
		else:
			characters[character.id] = character
	_validate()


# Renvoie un personnage par son ID (null si inconnu).
func get_character(character_id: String) -> CharacterData:
	if not characters.has(character_id):
		push_error("CharacterDatabase : personnage inconnu '%s'" % character_id)
		return null
	return characters[character_id]


# Renvoie les CharacterData d'une équipe.
func get_team(team_id: String) -> Array[CharacterData]:
	var result: Array[CharacterData] = []
	if not TEAMS.has(team_id):
		push_error("CharacterDatabase : équipe inconnue '%s'" % team_id)
		return result
	for character_id: String in TEAMS[team_id]:
		var character: CharacterData = get_character(character_id)
		if character != null:
			result.append(character)
	return result


# Vérifie le contenu : PV positifs, équipes de 1 à MAX_TEAM_SIZE
# personnages connus, sans doublon.
func _validate() -> void:
	for character: CharacterData in characters.values():
		if character.max_hp < 1:
			push_error("CharacterDatabase : '%s' a %d PV max" % [character.id, character.max_hp])
	for team_id: String in TEAMS:
		var team: Array = TEAMS[team_id]
		if team.is_empty() or team.size() > MAX_TEAM_SIZE:
			push_error(
				(
					"CharacterDatabase : l'équipe '%s' a %d personnages (1 à %d)"
					% [team_id, team.size(), MAX_TEAM_SIZE]
				)
			)
		for character_id: String in team:
			if not characters.has(character_id):
				push_error(
					(
						"CharacterDatabase : personnage inconnu '%s' dans l'équipe '%s'"
						% [character_id, team_id]
					)
				)
			elif team.count(character_id) > 1:
				push_error(
					(
						"CharacterDatabase : '%s' en double dans l'équipe '%s'"
						% [character_id, team_id]
					)
				)
