# Tests de Combatant (via character.tscn, qui fournit les labels obligatoires) :
# PV, bouclier, modificateur d'attaque et mort.
extends GutTest

const CHARACTER_SCENE: PackedScene = preload("res://scenes/character.tscn")
const MAX_HP: int = 30

var fighter: Character


func before_each() -> void:
	fighter = CHARACTER_SCENE.instantiate()
	add_child_autofree(fighter)
	var data := CharacterData.new()
	data.max_hp = MAX_HP
	fighter.init_character(data)


func test_setup_stats_remplit_les_pv() -> void:
	assert_eq(fighter.current_hp, MAX_HP)
	assert_eq(fighter.current_shield, 0)
	assert_eq(fighter.attack_modifier, 0)
	assert_true(fighter.is_alive)


func test_degats_sans_bouclier() -> void:
	fighter.take_damage(8)
	assert_eq(fighter.current_hp, MAX_HP - 8)


func test_le_bouclier_absorbe_les_degats_en_premier() -> void:
	fighter.defend(5)
	fighter.take_damage(8)
	assert_eq(fighter.current_shield, 0, "bouclier entièrement consommé")
	assert_eq(fighter.current_hp, MAX_HP - 3, "seul le surplus touche les PV")


func test_bouclier_plus_grand_que_les_degats() -> void:
	fighter.defend(10)
	fighter.take_damage(4)
	assert_eq(fighter.current_shield, 6)
	assert_eq(fighter.current_hp, MAX_HP)


func test_reset_shield() -> void:
	fighter.defend(7)
	fighter.reset_shield()
	assert_eq(fighter.current_shield, 0)


func test_buff_et_debuff_se_cumulent() -> void:
	fighter.apply_buff(3)
	fighter.apply_debuff(5)
	assert_eq(fighter.attack_modifier, -2)


func test_mort_une_seule_fois_et_pv_bloques_a_zero() -> void:
	watch_signals(fighter)
	fighter.take_damage(MAX_HP + 50)
	fighter.take_damage(10)
	assert_eq(fighter.current_hp, 0)
	assert_false(fighter.is_alive)
	assert_signal_emit_count(fighter, "died", 1)
	assert_true(fighter.is_queued_for_deletion())


func test_les_labels_suivent_les_signaux() -> void:
	fighter.take_damage(5)
	fighter.defend(4)
	assert_eq(fighter.hp_label.text, str(MAX_HP - 5))
	assert_eq(fighter.shield_label.text, "Bouclier : 4")
