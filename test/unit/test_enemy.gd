# Tests d'Enemy : actions à plusieurs effets (EnemyAction), intention
# affichée et rotation des actions.
extends GutTest

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")
const CHARACTER_SCENE: PackedScene = preload("res://scenes/character.tscn")
const MAX_HP: int = 50

var enemy: Enemy
var target: Character


func _make_action(effects: Array[Effect]) -> EnemyAction:
	var action := EnemyAction.new()
	action.effects = effects
	return action


func _damage(value: int) -> DamageEffect:
	var effect := DamageEffect.new()
	effect.value = value
	return effect


func _shield(value: int) -> ShieldEffect:
	var effect := ShieldEffect.new()
	effect.value = value
	return effect


func _spawn_enemy(actions: Array[EnemyAction]) -> void:
	var data := EnemyData.new()
	data.name = "Ennemi test"
	data.max_hp = MAX_HP
	data.possible_actions = actions
	enemy = ENEMY_SCENE.instantiate()
	add_child_autofree(enemy)
	enemy.init_enemy(data)


func before_each() -> void:
	target = CHARACTER_SCENE.instantiate()
	add_child_autofree(target)
	var data := CharacterData.new()
	data.name = "Cible"
	data.max_hp = MAX_HP
	target.init_character(data)


func test_action_a_plusieurs_effets() -> void:
	_spawn_enemy([_make_action([_damage(6), _shield(4)])])
	assert_true(enemy.needs_target())
	enemy.set_planned_target(target)
	assert_eq(enemy.intent_label.text, "Attaque 6 + Défense 4 → Cible")
	enemy.execute_turn(target)
	assert_eq(target.current_hp, MAX_HP - 6, "la cible subit l'attaque")
	assert_eq(enemy.current_shield, 4, "l'ennemi se protège")


func test_action_sans_cible() -> void:
	_spawn_enemy([_make_action([_shield(7)])])
	assert_false(enemy.needs_target(), "un bouclier sur soi ne vise personne")
	assert_eq(enemy.intent_label.text, "Défense 7")
	enemy.execute_turn(null)
	assert_eq(enemy.current_shield, 7)


func test_les_actions_tournent_en_boucle() -> void:
	_spawn_enemy([_make_action([_damage(1)]), _make_action([_shield(2)])])
	assert_eq(enemy.intent_label.text, "Attaque 1")
	enemy.execute_turn(target)
	assert_eq(enemy.intent_label.text, "Défense 2")
	enemy.execute_turn(null)
	assert_eq(enemy.intent_label.text, "Attaque 1")


func test_l_intention_suit_le_modificateur_d_attaque() -> void:
	_spawn_enemy([_make_action([_damage(6), _damage(2)])])
	enemy.apply_buff(3)
	assert_eq(enemy.intent_label.text, "Attaque 9 + Attaque 5")
