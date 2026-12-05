# Tests des bases de données (autoloads) : contenu indexé par id, decks,
# rencontres et équipes valides.
extends GutTest


func test_carte_pistolet() -> void:
	var pistol: CardData = CardDatabase.get_card("pistol")
	assert_not_null(pistol)
	assert_eq(pistol.id, "pistol")
	assert_gte(pistol.cost_value, 1)
	assert_false(pistol.effects.is_empty())


func test_deck_de_depart() -> void:
	var deck: Array[CardData] = CardDatabase.get_deck("starter")
	assert_eq(deck.size(), 10)
	assert_false(deck.has(null))


func test_carte_inconnue() -> void:
	assert_null(CardDatabase.get_card("carte_qui_n_existe_pas"))
	assert_push_error("carte inconnue")


func test_toutes_les_rencontres_sont_valides() -> void:
	for encounter_id: String in EnemyDatabase.ENCOUNTER_GROUPS:
		var enemies: Array[EnemyData] = EnemyDatabase.get_encounter(encounter_id)
		assert_between(enemies.size(), 1, EnemyDatabase.MAX_ENEMIES_PER_ENCOUNTER, encounter_id)


func test_les_ennemis_ont_des_actions() -> void:
	for enemy: EnemyData in EnemyDatabase.enemies.values():
		assert_false(enemy.possible_actions.is_empty(), enemy.id)
		assert_gte(enemy.max_hp, 1, enemy.id)
		for action: EnemyAction in enemy.possible_actions:
			assert_false(action.effects.is_empty(), enemy.id)


func test_equipe_de_depart() -> void:
	var team: Array[CharacterData] = CharacterDatabase.get_team("starter")
	var ids: Array = team.map(func(c: CharacterData) -> String: return c.id)
	assert_eq(ids, ["brain", "muscle", "driver"])
