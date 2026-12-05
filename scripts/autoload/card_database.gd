# card_database.gd
# Toutes les cartes du jeu, indexées par leur CardData.id, et les decks de
# départ. Le contenu est vérifié au démarrage (_validate()) : une erreur
# apparaît dans le débogueur au lieu d'un plantage en plein combat.
extends Node

# Une entrée par carte : sa clé dans `cards` est son id (CardData.id),
# jamais recopiée à la main.
const CARD_LIST: Array[CardData] = [
	preload("res://resources/cards/pistol.tres"),
]

# Decks de départ : liste d'ids de cartes (une entrée = un exemplaire).
# Seul le Pistolet existe pour l'instant.
const STARTER_DECKS: Dictionary[String, Array] = {
	"starter":
	[
		"pistol",
		"pistol",
		"pistol",
		"pistol",
		"pistol",
		"pistol",
		"pistol",
		"pistol",
		"pistol",
		"pistol"
	],
}

var cards: Dictionary[String, CardData] = {}


func _ready() -> void:
	for card in CARD_LIST:
		if card.id.is_empty():
			push_error("CardDatabase : carte sans id (%s)" % card.resource_path)
		elif cards.has(card.id):
			push_error("CardDatabase : id de carte en double '%s'" % card.id)
		else:
			cards[card.id] = card
	_validate()


# Renvoie une carte par son ID (null si inconnue).
func get_card(card_id: String) -> CardData:
	if not cards.has(card_id):
		push_error("CardDatabase : carte inconnue '%s'" % card_id)
		return null
	return cards[card_id]


# Renvoie le contenu d'un deck de départ (une entrée par exemplaire).
func get_deck(deck_id: String) -> Array[CardData]:
	var result: Array[CardData] = []
	if not STARTER_DECKS.has(deck_id):
		push_error("CardDatabase : deck inconnu '%s'" % deck_id)
		return result
	for card_id: String in STARTER_DECKS[deck_id]:
		var card: CardData = get_card(card_id)
		if card != null:
			result.append(card)
	return result


# Vérifie le contenu : effets présents et non vides, coût positif, decks
# qui ne référencent que des cartes existantes.
func _validate() -> void:
	for card: CardData in cards.values():
		if card.cost_value < 1:
			push_error(
				"CardDatabase : '%s' a un coût de %d (minimum 1)" % [card.id, card.cost_value]
			)
		if card.effects.is_empty():
			push_error("CardDatabase : '%s' n'a aucun effet" % card.id)
		if card.effects.has(null):
			push_error("CardDatabase : '%s' a un effet vide" % card.id)
	for deck_id: String in STARTER_DECKS:
		for card_id: String in STARTER_DECKS[deck_id]:
			if not cards.has(card_id):
				push_error(
					"CardDatabase : carte inconnue '%s' dans le deck '%s'" % [card_id, deck_id]
				)
