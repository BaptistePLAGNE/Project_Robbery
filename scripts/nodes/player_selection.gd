# player_selection.gd
# Sélection du joueur pendant son tour : la carte choisie et les personnages
# mobilisés pour la jouer (énergie = nombre de personnages). Affiche un pin
# au-dessus de chaque personnage sélectionné et calcule le message d'aide.
#
# Ne connaît ni l'état du combat ni l'interface : FightManager décide quand
# la sélection est permise et affiche le message (signal changed).
class_name PlayerSelection
extends Node

# Émis à chaque changement de carte ou de personnages.
signal changed
# Émis quand la carte sélectionnée change (null = plus de carte).
signal card_changed(card: Card)

# Modèle caché, dupliqué pour chaque personnage sélectionné.
@export var pin_template: Sprite2D
# Position du pin par rapport au personnage.
@export var pin_offset: Vector2 = Vector2(0, -100)

var card: Card = null
# Ordre de sélection : le premier est le lanceur.
var characters: Array[Character] = []
var _pins: Dictionary[Character, Sprite2D] = {}


func _ready() -> void:
	if pin_template:
		pin_template.visible = false


# Sélectionne la carte, ou la désélectionne si c'était déjà elle.
func toggle_card(new_card: Card) -> void:
	set_card(null if new_card == card else new_card)


func set_card(new_card: Card) -> void:
	if new_card == card:
		return
	card = new_card
	card_changed.emit(card)
	changed.emit()


# Ajoute le personnage à la sélection, ou l'en retire s'il y était déjà.
func toggle_character(character: Character) -> void:
	if characters.has(character):
		characters.erase(character)
		_pins[character].queue_free()
		_pins.erase(character)
	else:
		characters.append(character)
		var pin: Sprite2D = pin_template.duplicate()
		pin_template.get_parent().add_child(pin)
		pin.position = character.position + pin_offset
		pin.visible = true
		_pins[character] = pin
	changed.emit()


# Retire le personnage de la sélection s'il y était (clic droit).
func remove_character(character: Character) -> void:
	if characters.has(character):
		toggle_character(character)


func clear_characters() -> void:
	for pin: Sprite2D in _pins.values():
		pin.queue_free()
	_pins.clear()
	characters.clear()
	changed.emit()


# Vide toute la sélection (carte et personnages).
func clear() -> void:
	set_card(null)
	clear_characters()


# Lanceur = premier personnage sélectionné (null si aucun).
func get_caster() -> Character:
	return characters[0] if not characters.is_empty() else null


# Jouable si exactement cost_value personnages disponibles et vivants sont
# sélectionnés.
func is_card_playable() -> bool:
	if card == null or characters.size() != card.data.cost_value:
		return false
	for character in characters:
		if not is_instance_valid(character) or not character.is_alive or not character.available:
			return false
	return true


# true si ce clic sur un personnage joue la carte (au lieu de le
# sélectionner) : carte jouable qui vise le lanceur (SELF, clic sur le
# lanceur) ou un allié (ALLY / ALL_ALLIES, clic sur n'importe quel
# personnage vivant, mobilisé ou non).
func is_target_click(character: Character) -> bool:
	if not is_card_playable() or not character.is_alive:
		return false
	match card.data.target_type:
		CardData.TargetType.SELF:
			return character == get_caster()
		CardData.TargetType.ALLY, CardData.TargetType.ALL_ALLIES:
			return true
	return false


# Message d'aide (vide = rien à signaler). available = personnages vivants
# encore disponibles ce tour.
func get_hint(available: int) -> String:
	if card == null:
		return ""
	var card_name: String = tr(card.data.name)
	var cost: int = card.data.cost_value
	var selected: int = characters.size()
	if available < cost:
		return (
			tr("Pas assez de personnages disponibles : « %s » en demande %d (%d disponible(s))")
			% [card_name, cost, available]
		)
	if selected < cost:
		return (
			tr("Sélectionnez encore %d personnage(s) pour jouer « %s »")
			% [cost - selected, card_name]
		)
	if selected > cost:
		return (
			tr("Trop de personnages : retirez-en %d (clic droit) pour jouer « %s »")
			% [selected - cost, card_name]
		)
	return _get_target_hint()


# Sélection complète : rappelle comment jouer une carte qui vise un
# personnage (vide pour les cartes qui visent un ennemi, déjà évidentes).
func _get_target_hint() -> String:
	var card_name: String = tr(card.data.name)
	match card.data.target_type:
		CardData.TargetType.SELF:
			return (
				tr("Cliquez sur %s pour jouer « %s »")
				% [get_caster().get_display_name(), card_name]
			)
		CardData.TargetType.ALLY:
			return tr("Cliquez sur le personnage à cibler avec « %s »") % card_name
		CardData.TargetType.ALL_ALLIES:
			return tr("Cliquez sur un personnage pour jouer « %s » sur toute l'équipe") % card_name
	return ""
