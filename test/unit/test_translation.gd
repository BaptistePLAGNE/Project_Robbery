# Vérifie que les textes affichés passent par tr() : une traduction anglaise
# de test est chargée le temps de chaque test, puis retirée.
extends GutTest

const CHARACTER_SCENE: PackedScene = preload("res://scenes/character.tscn")

var translation: Translation
var previous_locale: String


func before_each() -> void:
	previous_locale = TranslationServer.get_locale()
	translation = Translation.new()
	translation.locale = "en"
	translation.add_message("Bouclier : %d", "Shield: %d")
	translation.add_message("Attaque %d", "Attack %d")
	translation.add_message("Le Cerveau", "The Brain")
	TranslationServer.add_translation(translation)
	TranslationServer.set_locale("en")


func after_each() -> void:
	TranslationServer.remove_translation(translation)
	TranslationServer.set_locale(previous_locale)


func test_label_de_bouclier_traduit() -> void:
	var character: Character = CHARACTER_SCENE.instantiate()
	add_child_autofree(character)
	var data := CharacterData.new()
	data.name = "Le Cerveau"
	data.max_hp = 10
	character.init_character(data)
	character.defend(3)
	assert_eq(character.shield_label.text, "Shield: 3")
	assert_eq(character.get_display_name(), "The Brain")


func test_intention_traduite() -> void:
	var damage := DamageEffect.new()
	damage.value = 10
	var source: Character = CHARACTER_SCENE.instantiate()
	add_child_autofree(source)
	source.init_character(CharacterData.new())
	assert_eq(damage.describe(source), "Attack 10")
