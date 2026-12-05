# Tests de PlayerSelection : carte jouable avec exactement cost_value
# personnages disponibles, lanceur et message d'aide.
extends GutTest

const CHARACTER_SCENE: PackedScene = preload("res://scenes/character.tscn")
const CARD_SCENE: PackedScene = preload("res://scenes/card_ui.tscn")

var selection: PlayerSelection
var characters: Array[Character] = []


func _make_character(character_name: String) -> Character:
	var character: Character = CHARACTER_SCENE.instantiate()
	add_child_autofree(character)
	var data := CharacterData.new()
	data.name = character_name
	data.max_hp = 10
	character.init_character(data)
	return character


func _make_card(cost: int, target_type: CardData.TargetType) -> Card:
	var data := CardData.new()
	data.name = "Test"
	data.cost_value = cost
	data.target_type = target_type
	data.effects = [DamageEffect.new()]
	var card: Card = CARD_SCENE.instantiate()
	add_child_autofree(card)
	card.init_card(data)
	return card


func before_each() -> void:
	var root := Node2D.new()
	add_child_autofree(root)
	var pin := Sprite2D.new()
	root.add_child(pin)
	selection = PlayerSelection.new()
	selection.pin_template = pin
	root.add_child(selection)
	characters = [_make_character("A"), _make_character("B"), _make_character("C")]


func test_jouable_avec_exactement_le_cout() -> void:
	selection.set_card(_make_card(2, CardData.TargetType.ENEMY))
	selection.toggle_character(characters[0])
	assert_false(selection.is_card_playable(), "pas assez")
	selection.toggle_character(characters[1])
	assert_true(selection.is_card_playable(), "compte exact")
	selection.toggle_character(characters[2])
	assert_false(selection.is_card_playable(), "trop")


func test_personnage_indisponible() -> void:
	selection.set_card(_make_card(1, CardData.TargetType.ENEMY))
	characters[0].set_available(false)
	selection.toggle_character(characters[0])
	assert_false(selection.is_card_playable())


func test_le_premier_selectionne_est_le_lanceur() -> void:
	selection.toggle_character(characters[2])
	selection.toggle_character(characters[0])
	assert_eq(selection.get_caster(), characters[2])


func test_toggle_retire_un_personnage_deja_selectionne() -> void:
	selection.toggle_character(characters[0])
	selection.toggle_character(characters[0])
	assert_true(selection.characters.is_empty())
	assert_null(selection.get_caster())


func test_messages_d_aide() -> void:
	assert_eq(selection.get_hint(3), "", "aucune carte : aucun message")
	selection.set_card(_make_card(2, CardData.TargetType.ENEMY))
	assert_string_contains(selection.get_hint(1), "Pas assez")
	assert_string_contains(selection.get_hint(3), "encore 2")
	selection.toggle_character(characters[0])
	selection.toggle_character(characters[1])
	assert_eq(selection.get_hint(3), "", "compte exact : aucun message")
	selection.toggle_character(characters[2])
	assert_string_contains(selection.get_hint(3), "retirez-en 1")


func test_carte_soi_meme() -> void:
	selection.set_card(_make_card(1, CardData.TargetType.SELF))
	selection.toggle_character(characters[0])
	assert_true(selection.is_target_click(characters[0]))
	assert_false(selection.is_target_click(characters[1]))
	assert_string_contains(selection.get_hint(3), "Cliquez sur A")


func test_clear_vide_tout() -> void:
	selection.set_card(_make_card(1, CardData.TargetType.ENEMY))
	selection.toggle_character(characters[0])
	watch_signals(selection)
	selection.clear()
	assert_null(selection.card)
	assert_true(selection.characters.is_empty())
	assert_signal_emitted_with_parameters(selection, "card_changed", [null])


func test_carte_alliee_tout_personnage_est_une_cible() -> void:
	selection.set_card(_make_card(1, CardData.TargetType.ALLY))
	selection.toggle_character(characters[0])
	characters[2].set_available(false)
	assert_true(selection.is_target_click(characters[0]), "le lanceur lui-même")
	assert_true(selection.is_target_click(characters[2]), "même déjà mobilisé")
	assert_string_contains(selection.get_hint(3), "personnage à cibler")


func test_carte_alliee_incomplete_ne_cible_pas() -> void:
	selection.set_card(_make_card(2, CardData.TargetType.ALL_ALLIES))
	selection.toggle_character(characters[0])
	assert_false(selection.is_target_click(characters[1]), "il manque un personnage")


func test_carte_ennemie_ne_cible_jamais_un_personnage() -> void:
	selection.set_card(_make_card(1, CardData.TargetType.ENEMY))
	selection.toggle_character(characters[0])
	assert_false(selection.is_target_click(characters[1]))


func test_remove_character() -> void:
	selection.toggle_character(characters[0])
	selection.toggle_character(characters[1])
	selection.remove_character(characters[0])
	selection.remove_character(characters[2])
	assert_eq(selection.characters, [characters[1]] as Array[Character])
