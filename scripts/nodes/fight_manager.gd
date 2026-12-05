# fight_manager.gd
# Orchestre un combat : apparition des combattants, machine à états des
# tours, jeu des cartes et fin de combat. La sélection du joueur (carte +
# personnages mobilisés) est déléguée à PlayerSelection.
class_name FightManager
extends Node2D

# Émis une fois, à la fin du combat (VICTORY ou DEFEAT), après l'affichage
# du résultat. Sans personne pour l'écouter (démo lancée seule), le jeu se
# ferme ; le futur World_Manager s'y branchera pour enchaîner.
signal fight_end(result: CombatState)

# Machine à états du combat. Les actions du joueur (cartes, personnages,
# ennemis, fin de tour) ne sont acceptées qu'en PLAYER_TURN ; VICTORY et
# DEFEAT sont terminaux : plus aucune transition n'en sort.
enum CombatState { PLAYER_TURN, ENEMY_TURN, VICTORY, DEFEAT }

# Taille de la main au début de chaque tour du joueur.
const HAND_SIZE: int = 5

# Pause entre les actions de deux ennemis.
const ENEMY_ACTION_DELAY: float = 0.5

# Durée d'affichage du résultat avant fight_end.
const END_FIGHT_DELAY: float = 1.0

# Équipe, rencontre et deck de ce combat (provisoire : viendront du World_Manager).
@export var team_id: String = "starter"
@export var encounter_id: String = "act1_easy_1"
@export var deck_id: String = "starter"

var enemy_scene: PackedScene = preload("res://scenes/enemy.tscn")
var character_scene: PackedScene = preload("res://scenes/character.tscn")
var state: CombatState = CombatState.PLAYER_TURN

@onready var enemy_spawn_points: Node2D = $EnemySpawnPoints
@onready var character_spawn_points: Node2D = $CharacterSpawnPoints
@onready var enemy_container: Node2D = $EnemyContainer
@onready var character_container: Node2D = $CharacterContainer
@onready var end_fight_label: Label = $UI/EndFightLabel
@onready var combat_ui: CombatUI = $UI/CombatUI
@onready var selection: PlayerSelection = $PlayerSelection


func _ready() -> void:
	EventBus.card_pressed.connect(_on_card_pressed)
	EventBus.character_pressed.connect(_on_character_pressed)
	EventBus.character_deselect_pressed.connect(_on_character_deselect_pressed)
	EventBus.enemy_pressed.connect(_on_enemy_pressed)
	EventBus.end_turn_pressed.connect(_on_end_turn_pressed)
	selection.changed.connect(_update_selection_hint)
	selection.card_changed.connect(combat_ui.hand.show_selected)

	_spawn_enemies(encounter_id)
	_spawn_team(team_id)
	_plan_enemy_targets()
	combat_ui.hand.setup_deck(deck_id)
	_refill_hand()

	_update_energy()
	# Aligne l'interface (bouton « Fin de tour ») sur l'état initial.
	_set_state(CombatState.PLAYER_TURN)


# --- Apparition ---


func _spawn_enemies(id: String) -> void:
	var enemy_datas: Array[EnemyData] = EnemyDatabase.get_encounter(id)
	var spawn_points: Array[Node] = enemy_spawn_points.get_children()
	for i in range(mini(enemy_datas.size(), spawn_points.size())):
		var new_enemy: Enemy = enemy_scene.instantiate()
		enemy_container.add_child(new_enemy)
		new_enemy.init_enemy(enemy_datas[i])
		new_enemy.global_position = spawn_points[i].global_position


func _spawn_team(id: String) -> void:
	var team: Array[CharacterData] = CharacterDatabase.get_team(id)
	var spawn_points: Array[Node] = character_spawn_points.get_children()
	for i in range(mini(team.size(), spawn_points.size())):
		var new_character: Character = character_scene.instantiate()
		character_container.add_child(new_character)
		new_character.init_character(team[i])
		new_character.global_position = spawn_points[i].global_position


# --- Combattants vivants ---


# Personnages encore en vie (un mort reste enfant du conteneur jusqu'à la
# fin de l'image, à cause de queue_free : on teste is_alive).
func _get_alive_characters() -> Array[Character]:
	var alive: Array[Character] = []
	for character: Character in character_container.get_children():
		if character.is_alive:
			alive.append(character)
	return alive


# Ennemis encore en vie (même remarque que _get_alive_characters()).
func _get_alive_enemies() -> Array[Enemy]:
	var alive: Array[Enemy] = []
	for enemy: Enemy in enemy_container.get_children():
		if enemy.is_alive:
			alive.append(enemy)
	return alive


func _count_available_characters() -> int:
	return _get_alive_characters().filter(func(c: Character) -> bool: return c.available).size()


# --- Interface ---


# Énergie = personnages vivants encore disponibles ce tour.
func _update_energy() -> void:
	combat_ui.update_energy(_count_available_characters(), _get_alive_characters().size())


# Message rouge non bloquant tant que la sélection ne permet pas de jouer.
func _update_selection_hint() -> void:
	combat_ui.set_selection_hint(selection.get_hint(_count_available_characters()))


# --- Actions du joueur ---


func _on_card_pressed(card: Card) -> void:
	if state != CombatState.PLAYER_TURN:
		return
	selection.toggle_card(card)


# Clic sur un personnage : joue la carte s'il en est la cible (carte SELF,
# ALLY ou ALL_ALLIES avec une sélection complète), sinon l'ajoute à la
# sélection ou l'en retire (plusieurs personnages peuvent être mobilisés).
func _on_character_pressed(character: Character) -> void:
	if state != CombatState.PLAYER_TURN:
		return
	if selection.is_target_click(character):
		_play_selected_card(_get_ally_targets(character))
		return
	# Un personnage déjà mobilisé ce tour ne peut plus payer de carte.
	if not character.available:
		return
	selection.toggle_character(character)


# Clic droit sur un personnage : il quitte la sélection.
func _on_character_deselect_pressed(character: Character) -> void:
	if state != CombatState.PLAYER_TURN:
		return
	selection.remove_character(character)


# Cibles d'une carte alliée selon son target_type (clicked = personnage cliqué).
func _get_ally_targets(clicked: Character) -> Array[Combatant]:
	var targets: Array[Combatant] = []
	match selection.card.data.target_type:
		CardData.TargetType.SELF:
			targets.append(selection.get_caster())
		CardData.TargetType.ALLY:
			targets.append(clicked)
		CardData.TargetType.ALL_ALLIES:
			targets.assign(_get_alive_characters())
	return targets


# Clic sur un ennemi : joue la carte si elle vise un ou tous les ennemis.
func _on_enemy_pressed(enemy: Enemy) -> void:
	if state != CombatState.PLAYER_TURN or not selection.is_card_playable():
		return
	var targets: Array[Combatant] = []
	match selection.card.data.target_type:
		CardData.TargetType.ENEMY:
			targets.append(enemy)
		CardData.TargetType.ALL_ENEMIES:
			targets.assign(_get_alive_enemies())
		_:
			# Cartes SELF / ALLY / ALL_ALLIES : elles se jouent en cliquant
			# sur un personnage.
			return
	_play_selected_card(targets)


# Joue la carte sélectionnée sur les cibles données (déjà choisies selon son
# target_type). À n'appeler que si selection.is_card_playable(). Le premier
# sélectionné est le lanceur ; tous les mobilisés deviennent indisponibles.
func _play_selected_card(targets: Array[Combatant]) -> void:
	var played_card: Card = selection.card
	var caster: Character = selection.get_caster()
	var mobilized: Array[Combatant] = []
	mobilized.assign(selection.characters)
	for character: Character in mobilized:
		character.set_available(false)
	# La carte jouée est détruite en fin d'image (queue_free) et marquée
	# is_played : vider la sélection ensuite ne la fait pas revenir dans la
	# main. Plus aucune référence n'est gardée sur elle.
	played_card.execute_card(caster, mobilized, targets)
	selection.clear()
	_update_energy()
	_test_end_fight()


func _on_end_turn_pressed() -> void:
	# Verrou de tour : un second clic pendant le tour ennemi est ignoré.
	if state != CombatState.PLAYER_TURN:
		return
	_set_state(CombatState.ENEMY_TURN)
	selection.clear()

	await _play_enemy_turn()
	# Toute l'équipe est morte pendant le tour ennemi : défaite, on ne
	# repioche pas et on ne rend pas la main au joueur.
	if _test_end_fight():
		return
	_start_player_turn()


# --- Tours ---


# Chaque ennemi vivant joue son action sur la cible qu'il a annoncée.
func _play_enemy_turn() -> void:
	for enemy in _get_alive_enemies():
		var alive_characters: Array[Character] = _get_alive_characters()
		# Équipe entièrement morte : les ennemis restants ne jouent pas.
		if alive_characters.is_empty():
			break
		# Cible annoncée ; si elle est morte entre-temps, une autre au hasard.
		var target: Combatant = enemy.planned_target
		if target == null or not is_instance_valid(target) or not target.is_alive:
			target = Rng.pick(alive_characters)
		enemy.execute_turn(target)
		await get_tree().create_timer(ENEMY_ACTION_DELAY).timeout


# Début du tour du joueur : main complétée, personnages de nouveau
# disponibles et boucliers remis à zéro (le bouclier ne protège que pendant
# le tour ennemi qui suit le moment où il a été posé).
func _start_player_turn() -> void:
	_refill_hand()
	for character in _get_alive_characters():
		character.set_available(true)
		character.reset_shield()
	_plan_enemy_targets()
	_update_energy()
	_set_state(CombatState.PLAYER_TURN)


# Chaque ennemi dont l'action vise un personnage en tire un au hasard parmi
# les vivants et l'annonce dans son intention : le joueur sait qui protéger.
func _plan_enemy_targets() -> void:
	var alive_characters: Array[Character] = _get_alive_characters()
	for enemy in _get_alive_enemies():
		var target: Character = null
		if enemy.needs_target():
			target = Rng.pick(alive_characters)
		enemy.set_planned_target(target)


# Complète la main jusqu'à HAND_SIZE (moins si pioche et défausse sont vides).
func _refill_hand() -> void:
	var cards_to_draw: int = HAND_SIZE - combat_ui.hand.get_child_count()
	for i in range(cards_to_draw):
		if not combat_ui.hand.draw_card():
			break


# --- États et fin de combat ---


# Change l'état du combat et synchronise l'interface (bouton « Fin de tour »).
func _set_state(new_state: CombatState) -> void:
	if state == CombatState.VICTORY or state == CombatState.DEFEAT:
		push_warning(
			"Transition anormale : changement d'état depuis %s" % CombatState.keys()[state]
		)
		return
	state = new_state
	combat_ui.set_end_turn_enabled(state == CombatState.PLAYER_TURN)


# Teste la fin du combat. Renvoie true si le combat est terminé (VICTORY ou
# DEFEAT), y compris s'il l'était déjà : l'appelant doit alors s'arrêter.
func _test_end_fight() -> bool:
	if state == CombatState.VICTORY or state == CombatState.DEFEAT:
		return true
	var result: CombatState
	if _get_alive_characters().is_empty():
		result = CombatState.DEFEAT
		end_fight_label.set_text(tr("DÉFAITE"))
	elif _get_alive_enemies().is_empty():
		result = CombatState.VICTORY
		end_fight_label.set_text(tr("VICTOIRE"))
	else:
		return false
	_set_state(result)
	_finish_fight(result)
	return true


# Laisse le résultat affiché, puis émet fight_end. Si personne n'écoute
# (combat lancé seul, sans World_Manager), le jeu se ferme.
func _finish_fight(result: CombatState) -> void:
	await get_tree().create_timer(END_FIGHT_DELAY).timeout
	if fight_end.get_connections().is_empty():
		get_tree().quit()
		return
	fight_end.emit(result)
