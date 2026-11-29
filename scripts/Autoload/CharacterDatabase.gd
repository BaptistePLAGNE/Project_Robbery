# CharacterDatabase.gd
extends Node

# Dictionnaire regroupant chaque CharacterData par son ID
@export var characters: Dictionary = {
	"brain": preload("res://Ressources/Characters/Brain.tres"),
	"muscle": preload("res://Ressources/Characters/Muscle.tres"),
	"driver": preload("res://Ressources/Characters/Driver.tres")
}

# Équipes prédéfinies (3 personnages maximum : 3 points d'apparition).
var teams: Dictionary = {
	"starter": ["brain", "muscle", "driver"]
}

# Renvoie un personnage par son ID (null si inconnu).
func get_character(character_id: String) -> CharacterData:
	if not characters.has(character_id):
		push_error("CharacterDatabase : personnage inconnu '%s'" % character_id)
		return null
	return characters[character_id]

# Renvoie les CharacterData d'une équipe.
func get_team(team_id: String) -> Array[CharacterData]:
	var result: Array[CharacterData] = []
	if not teams.has(team_id):
		push_error("CharacterDatabase : équipe inconnue '%s'" % team_id)
		return result
	for character_id in teams[team_id]:
		var character: CharacterData = get_character(character_id)
		if character != null:
			result.append(character)
	return result
