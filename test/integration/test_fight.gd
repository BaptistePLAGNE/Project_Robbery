# Tests d'intégration : un combat complet (fight_manager.tscn) piloté par les
# signaux d'entrée de l'EventBus, comme le feraient les clics du joueur.
# Rencontre « act1_easy_1 » : un gobelin (30 PV, attaque 10) ; deck de
# pistolets (15 dégâts, coût 1) ; équipe de 3 personnages.
extends GutTest

const FIGHT_SCENE: PackedScene = preload("res://scenes/fight_manager.tscn")
const SEED: int = 1234

var fight: FightManager
var results: Array = []


func before_each() -> void:
	Rng.start_run(SEED)
	results.clear()
	fight = FIGHT_SCENE.instantiate()
	# Sans écouteur, la fin du combat fermerait le jeu (et donc les tests).
	fight.fight_end.connect(func(result: FightManager.CombatState) -> void: results.append(result))
	add_child_autofree(fight)


func _hand() -> HandManager:
	return fight.combat_ui.hand


func _first_card() -> Card:
	return _hand().get_child(0)


func _goblin() -> Enemy:
	return fight._get_alive_enemies()[0]


# Joue la première carte de la main avec ce personnage sur le gobelin.
func _play_pistol(character: Character) -> void:
	EventBus.card_pressed.emit(_first_card())
	EventBus.character_pressed.emit(character)
	EventBus.enemy_pressed.emit(_goblin())
	await wait_process_frames(1)


func test_debut_de_combat() -> void:
	assert_eq(fight.state, FightManager.CombatState.PLAYER_TURN)
	assert_eq(_hand().get_child_count(), FightManager.HAND_SIZE)
	assert_eq(_hand().draw_pile.size(), 10 - FightManager.HAND_SIZE)
	assert_eq(fight._get_alive_characters().size(), 3)
	assert_eq(fight._get_alive_enemies().size(), 1)


func test_jouer_une_carte() -> void:
	var character: Character = fight._get_alive_characters()[0]
	await _play_pistol(character)
	assert_eq(_goblin().current_hp, 15)
	assert_false(character.available, "le personnage mobilisé est grisé")
	assert_eq(_hand().get_child_count(), FightManager.HAND_SIZE - 1)
	assert_eq(_hand().discard_pile.size(), 1)
	assert_null(fight.selection.card, "sélection vidée")


func test_carte_sans_personnage_ne_se_joue_pas() -> void:
	EventBus.card_pressed.emit(_first_card())
	EventBus.enemy_pressed.emit(_goblin())
	await wait_process_frames(1)
	assert_eq(_goblin().current_hp, _goblin().max_hp)


func test_tour_ennemi_puis_retour_au_joueur() -> void:
	var team: Array[Character] = fight._get_alive_characters()
	await _play_pistol(team[0])
	EventBus.end_turn_pressed.emit()
	assert_eq(fight.state, FightManager.CombatState.ENEMY_TURN)
	# Un second clic pendant le tour ennemi est ignoré.
	EventBus.end_turn_pressed.emit()
	await wait_seconds(FightManager.ENEMY_ACTION_DELAY + 0.2)
	assert_eq(fight.state, FightManager.CombatState.PLAYER_TURN)
	var lost_hp: int = 0
	for character in team:
		lost_hp += character.max_hp - character.current_hp
		assert_true(character.available, "personnages réactivés")
	assert_eq(lost_hp, 10, "le gobelin a frappé une fois")
	assert_eq(_hand().get_child_count(), FightManager.HAND_SIZE, "main complétée")


func test_victoire() -> void:
	var team: Array[Character] = fight._get_alive_characters()
	await _play_pistol(team[0])
	await _play_pistol(team[1])
	assert_eq(fight.state, FightManager.CombatState.VICTORY)
	assert_eq(fight.end_fight_label.text, "VICTOIRE")
	await wait_seconds(FightManager.END_FIGHT_DELAY + 0.2)
	assert_eq(results, [FightManager.CombatState.VICTORY])


func test_defaite_et_etat_terminal() -> void:
	for character in fight._get_alive_characters():
		character.take_damage(character.max_hp)
	assert_true(fight._test_end_fight())
	assert_eq(fight.state, FightManager.CombatState.DEFEAT)
	assert_eq(fight.end_fight_label.text, "DÉFAITE")
	# Plus aucune transition depuis un état terminal.
	fight._set_state(FightManager.CombatState.PLAYER_TURN)
	assert_eq(fight.state, FightManager.CombatState.DEFEAT)
	await wait_seconds(FightManager.END_FIGHT_DELAY + 0.2)
	assert_eq(results, [FightManager.CombatState.DEFEAT])


func test_l_intention_annonce_la_cible() -> void:
	var target: Combatant = _goblin().planned_target
	assert_not_null(target, "le gobelin attaque : une cible est annoncée")
	assert_has(fight._get_alive_characters(), target)
	assert_string_contains(_goblin().intent_label.text, "→ " + target.get_display_name())


func test_l_ennemi_frappe_la_cible_annoncee() -> void:
	var target: Combatant = _goblin().planned_target
	EventBus.end_turn_pressed.emit()
	await wait_seconds(FightManager.ENEMY_ACTION_DELAY + 0.2)
	for character in fight._get_alive_characters():
		var lost_hp: int = character.max_hp - character.current_hp
		assert_eq(lost_hp, 10 if character == target else 0, character.get_display_name())


func test_nouvelle_cible_annoncee_a_chaque_tour() -> void:
	EventBus.end_turn_pressed.emit()
	await wait_seconds(FightManager.ENEMY_ACTION_DELAY + 0.2)
	assert_not_null(_goblin().planned_target, "cible du tour suivant annoncée")


func test_cible_morte_remplacee() -> void:
	var target: Combatant = _goblin().planned_target
	target.take_damage(target.max_hp)
	assert_null(_goblin().planned_target, "annonce retirée")
	assert_false(_goblin().intent_label.text.contains("→"))
	EventBus.end_turn_pressed.emit()
	await wait_seconds(FightManager.ENEMY_ACTION_DELAY + 0.2)
	var lost_hp: int = 0
	for character in fight._get_alive_characters():
		lost_hp += character.max_hp - character.current_hp
	assert_eq(lost_hp, 10, "le gobelin a frappé un autre personnage")


# Remplace les données de la première carte de la main par une carte de
# bouclier (5) visant ce type de cible.
func _shield_card(target_type: CardData.TargetType) -> Card:
	var data := CardData.new()
	data.name = "Bouclier test"
	data.target_type = target_type
	var shield := ShieldEffect.new()
	shield.value = 5
	shield.recipient = Effect.Recipient.TARGET
	data.effects = [shield]
	var card: Card = _first_card()
	card.init_card(data)
	return card


func test_carte_alliee_sur_un_coequipier() -> void:
	var team: Array[Character] = fight._get_alive_characters()
	EventBus.card_pressed.emit(_shield_card(CardData.TargetType.ALLY))
	EventBus.character_pressed.emit(team[0])
	EventBus.character_pressed.emit(team[2])
	await wait_process_frames(1)
	assert_eq(team[2].current_shield, 5, "la cible reçoit le bouclier")
	assert_eq(team[0].current_shield, 0, "pas le lanceur")
	assert_false(team[0].available, "le lanceur est mobilisé")
	assert_true(team[2].available, "la cible n'est pas mobilisée")


func test_carte_alliee_sur_toute_l_equipe() -> void:
	var team: Array[Character] = fight._get_alive_characters()
	EventBus.card_pressed.emit(_shield_card(CardData.TargetType.ALL_ALLIES))
	EventBus.character_pressed.emit(team[1])
	EventBus.character_pressed.emit(team[1])
	await wait_process_frames(1)
	for character in team:
		assert_eq(character.current_shield, 5, character.get_display_name())


func test_clic_droit_retire_un_personnage() -> void:
	var team: Array[Character] = fight._get_alive_characters()
	EventBus.card_pressed.emit(_first_card())
	EventBus.character_pressed.emit(team[0])
	EventBus.character_deselect_pressed.emit(team[0])
	assert_true(fight.selection.characters.is_empty())
	EventBus.enemy_pressed.emit(_goblin())
	await wait_process_frames(1)
	assert_eq(_goblin().current_hp, _goblin().max_hp, "la carte ne s'est pas jouée")


func test_un_personnage_mobilise_ne_paie_plus() -> void:
	var team: Array[Character] = fight._get_alive_characters()
	await _play_pistol(team[0])
	EventBus.card_pressed.emit(_first_card())
	EventBus.character_pressed.emit(team[0])
	assert_true(fight.selection.characters.is_empty())
