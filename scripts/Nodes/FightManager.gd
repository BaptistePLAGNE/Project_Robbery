extends Node2D

@onready var node_2d: Node2D = $"."

@onready var enemy_spawn_point: Node2D = $Enemy_SpawnPoints/Enemy_SpawnPoint
@onready var enemy_spawn_point_2: Node2D = $Enemy_SpawnPoints/Enemy_SpawnPoint2
@onready var enemy_spawn_point_3: Node2D = $Enemy_SpawnPoints/Enemy_SpawnPoint3
@onready var enemy_spawn_point_4: Node2D = $Enemy_SpawnPoints/Enemy_SpawnPoint4
@onready var enemy_spawn_point_5: Node2D = $Enemy_SpawnPoints/Enemy_SpawnPoint5

@onready var enemy_spawn_point_array: Array[Node2D] = [enemy_spawn_point,enemy_spawn_point_2,enemy_spawn_point_3,enemy_spawn_point_4,enemy_spawn_point_5]

@onready var charcter_spawn_point: Node2D = $Character_SpawnPoints/Charcter_SpawnPoint
@onready var charcter_spawn_point_2: Node2D = $Character_SpawnPoints/Charcter_SpawnPoint2
@onready var charcter_spawn_point_3: Node2D = $Character_SpawnPoints/Charcter_SpawnPoint3
@onready var character_spawn_point_array: Array[Node2D] = [charcter_spawn_point,charcter_spawn_point_2,charcter_spawn_point_3]

@onready var end_fight_label: Label = $End_Fight_Label
@onready var CombatUI: Control = $CombatUI
@onready var character_selected_pin: Sprite2D = $Character_Selected_Pin

@onready var enemy_scene: PackedScene = preload("res://scenes/Enemy.tscn")
@onready var character_scene: PackedScene = preload("res://scenes/Character.tscn")
@onready var enemy_container: Node2D = $Enemy_Container
@onready var character_container: Node2D = $Character_Container

# Équipe jouée dans ce combat (provisoire : viendra du World_Manager).
@export var team_id: String = "starter"

signal fight_end(int)

# Machine à états du combat. Les actions du joueur (cartes, personnages,
# ennemis, fin de tour) ne sont acceptées qu'en PLAYER_TURN ; VICTORY et
# DEFEAT sont terminaux : plus aucune transition n'en sort.
enum CombatState { PLAYER_TURN, ENEMY_TURN, VICTORY, DEFEAT }
var state: CombatState = CombatState.PLAYER_TURN

# Personnages mobilisés pour la carte sélectionnée (énergie = nb de personnages).
var selected_characters: Array[Character] = []
# Un pin (copie de Character_Selected_Pin) par personnage sélectionné.
var _selection_pins: Dictionary = {}
var card_selected : Card
var enemy_selected : Enemy

func _on_card_selected(card: Card):
	if state != CombatState.PLAYER_TURN:
		return
	if card != card_selected:
		card_selected = card
	else:
		card_selected = null
	EventBus.card_selected.emit(card_selected)
	_update_selection_hint()
	
	
# null = vider la sélection ; sinon, ajoute ou retire le personnage de la
# sélection (plusieurs personnages peuvent être mobilisés pour une carte).
func _on_character_selected(character: Character):
	# Vider la sélection (null) reste toujours permis ; sélectionner un
	# personnage seulement pendant le tour du joueur.
	if character != null and state != CombatState.PLAYER_TURN:
		return
	if character == null:
		_clear_character_selection()
		return
	# Carte « soi-même » : une fois la sélection complète, cliquer sur le
	# lanceur (premier sélectionné) joue la carte au lieu de le désélectionner.
	if _is_card_playable() and card_selected.data.target_type == CardData.TargetType.SELF 			and character == selected_characters[0]:
		_play_selected_card([character])
		return
	if selected_characters.has(character):
		selected_characters.erase(character)
		_selection_pins[character].queue_free()
		_selection_pins.erase(character)
	else:
		selected_characters.append(character)
		var pin: Sprite2D = character_selected_pin.duplicate()
		add_child(pin)
		pin.position = Vector2(character.position.x, character.position.y-100)
		pin.visible = true
		_selection_pins[character] = pin
	_update_selection_hint()

func _clear_character_selection() -> void:
	for pin in _selection_pins.values():
		pin.queue_free()
	_selection_pins.clear()
	selected_characters.clear()
	_update_selection_hint()

# Tant qu'une carte est sélectionnée et que le nombre de personnages ne
# correspond pas à son coût, un message rouge (non bloquant) l'indique.
func _update_selection_hint() -> void:
	if card_selected == null:
		CombatUI.set_selection_hint("")
		return

	var cost: int = card_selected.data.cost_value
	var selected: int = selected_characters.size()
	var available: int = _get_alive_characters().filter(func(c: Character): return c.available).size()

	if available < cost:
		CombatUI.set_selection_hint("Pas assez de personnages disponibles : « %s » en demande %d (%d disponible(s))" % [card_selected.data.name, cost, available])
	elif selected < cost:
		CombatUI.set_selection_hint("Sélectionnez encore %d personnage(s) pour jouer « %s »" % [cost - selected, card_selected.data.name])
	elif selected > cost:
		CombatUI.set_selection_hint("Trop de personnages : retirez-en %d pour jouer « %s »" % [selected - cost, card_selected.data.name])
	elif card_selected.data.target_type == CardData.TargetType.SELF:
		CombatUI.set_selection_hint("Cliquez sur %s pour jouer « %s »" % [selected_characters[0].data.name, card_selected.data.name])
	else:
		CombatUI.set_selection_hint("")

# Énergie = personnages vivants encore disponibles ce tour.
func _update_energy() -> void:
	var alive: Array[Character] = _get_alive_characters()
	var available: int = alive.filter(func(c: Character): return c.available).size()
	CombatUI.update_energy(available, alive.size())
		
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	EventBus.card_pressed.connect(_on_card_selected)
	EventBus.character_pressed.connect(_on_character_selected)
	EventBus.enemy_pressed.connect(_on_enemy_pressed)
	EventBus.end_turn_pressed.connect(_on_end_round_pressed)
	
	character_selected_pin.visible = false
	
	setup_battle("act1_easy_1")

	CombatUI.HandManager.setup_deck("starter")
	for i in range(5):
		CombatUI.HandManager.draw_card()
		
	var team: Array[CharacterData] = CharacterDatabase.get_team(team_id)
	for i in range(mini(team.size(), character_spawn_point_array.size())):
		var new_character: Character = character_scene.instantiate()
		character_container.add_child(new_character)
		
		var id: int
		id = character_container.get_child_count() - 1
		
		new_character.init_character(team[i], id)
		new_character.visible = true
		
		new_character.global_position = character_spawn_point_array[id].global_position

	_update_energy()
	# Aligne l'interface (bouton « Fin de tour ») sur l'état initial.
	_set_state(CombatState.PLAYER_TURN)


func setup_battle(encounter_id) -> void:
	var enemy_datas: Array[EnemyData] = EnemyDatabase.get_encounter(encounter_id)
	
	for i in range(enemy_datas.size()):
		var new_enemy = enemy_scene.instantiate()
		enemy_container.add_child(new_enemy)
		new_enemy.init_enemy(enemy_datas[i])
		new_enemy.global_position = enemy_spawn_point_array[i].global_position
	
func enemy_turn() -> bool:
	for enemy in enemy_container.get_children():
		# On ne cible que les personnages encore en vie : si l'équipe est
		# entièrement morte, les ennemis restants ne jouent pas.
		var alive_characters: Array[Character] = _get_alive_characters()
		if alive_characters.is_empty():
			break
		var character: Character = alive_characters[randi_range(0, alive_characters.size() - 1)]
		enemy.execute_turn(character)
		await get_tree().create_timer(0.5).timeout
	return true

# Personnages encore présents et non marqués pour destruction (queue_free).
func _get_alive_characters() -> Array[Character]:
	var alive: Array[Character] = []
	for _character in character_container.get_children():
		if not _character.is_queued_for_deletion():
			alive.append(_character)
	return alive

# Une carte se joue si exactement cost_value personnages disponibles sont
# sélectionnés. Le premier sélectionné est le lanceur (son attack_modifier
# s'applique) ; tous les personnages mobilisés deviennent indisponibles.
func _on_enemy_pressed(_Enemy: Enemy):
	if state != CombatState.PLAYER_TURN or not _is_card_playable():
		return
	var targets: Array[Node2D] = []
	match card_selected.data.target_type:
		CardData.TargetType.ENEMY:
			targets.append(_Enemy)
		CardData.TargetType.ALL_ENEMIES:
			targets.assign(_get_alive_enemies())
		_:
			# Carte « soi-même » : elle se joue en cliquant sur le lanceur.
			return
	_play_selected_card(targets)

# Une carte sélectionnée est jouable si exactement cost_value personnages
# disponibles (et encore en vie) sont sélectionnés.
func _is_card_playable() -> bool:
	if card_selected == null:
		return false
	if selected_characters.size() != card_selected.data.cost_value:
		return false
	for _character in selected_characters:
		if not is_instance_valid(_character) or not _character.available:
			return false
	return true

# Joue la carte sélectionnée sur les cibles données (déjà choisies selon son
# target_type). À n'appeler que si _is_card_playable().
func _play_selected_card(targets: Array[Node2D]) -> void:
	var caster: Character = selected_characters[0]
	var mobilized: Array[Character] = []
	mobilized.assign(selected_characters)
	var played_card: Card = card_selected
	# La sélection est vidée AVANT l'attente : la carte jouée va être
	# détruite, elle ne doit plus jamais être référencée.
	card_selected = null
	for _character in mobilized:
		_character.available = false
		_character.character_image.material.set_shader_parameter("active", true)
	EventBus.character_pressed.emit(null)
	_update_energy()
	played_card.execute_card(caster, targets)
	await get_tree().create_timer(0.1).timeout
	_test_end_fight()
	
func _on_end_round_pressed() -> void:
	# Verrou de tour : un second clic pendant le tour ennemi est ignoré.
	if state != CombatState.PLAYER_TURN:
		return
	_set_state(CombatState.ENEMY_TURN)
	# Fin de tour : on vide la sélection (CombatUI désélectionne déjà les
	# cartes visuellement via EventBus.card_selected).
	card_selected = null
	EventBus.character_pressed.emit(null)
	_update_selection_hint()

	#Enemy Turn
	await enemy_turn()
	# Toute l'équipe est morte pendant le tour ennemi : défaite, on ne
	# repioche pas et on ne rend pas la main au joueur.
	if _test_end_fight():
		return

	var cards_to_draw: int = 5 - CombatUI.HandManager.get_child_count()
	for i in range(cards_to_draw):
		if not CombatUI.HandManager.draw_card():
			break
	# Début du tour du joueur : personnages de nouveau disponibles et
	# boucliers remis à zéro (le bouclier ne protège que pendant le tour
	# ennemi qui suit le moment où il a été posé).
	for _character in character_container.get_children():
		_character.available = true
		_character.character_image.material.set_shader_parameter("active", false)
		_character.reset_shield()
	_update_energy()
	_set_state(CombatState.PLAYER_TURN)

# Change l'état du combat et synchronise l'interface (bouton « Fin de tour »).
func _set_state(new_state: CombatState) -> void:
	if state == CombatState.VICTORY or state == CombatState.DEFEAT:
		push_warning("Transition anormale : changement d'état depuis %s" % CombatState.keys()[state])
		return
	else:
		state = new_state
		CombatUI.set_end_turn_enabled(state == CombatState.PLAYER_TURN)
		
# Teste la fin du combat. Renvoie true si le combat est terminé (VICTORY ou
# DEFEAT), y compris s'il l'était déjà : l'appelant doit alors s'arrêter.
func _test_end_fight() -> bool:
	if state == CombatState.VICTORY or state == CombatState.DEFEAT:
		return true
	var result: CombatState
	if _get_alive_characters().is_empty():
		result = CombatState.DEFEAT
		end_fight_label.set_text('LOSS')
	elif _get_alive_enemies().is_empty():
		result = CombatState.VICTORY
		end_fight_label.set_text('VICTORY')
	else:
		return false
	_set_state(result)
	_finish_fight(result)
	return true

# Ennemis encore présents et non marqués pour destruction (queue_free).
func _get_alive_enemies() -> Array[Enemy]:
	var alive: Array[Enemy] = []
	for _enemy in enemy_container.get_children():
		if not _enemy.is_queued_for_deletion():
			alive.append(_enemy)
	return alive

# Laisse le résultat affiché une seconde puis ferme le jeu (provisoire :
# fight_end sera écouté par le World_Manager).
func _finish_fight(result: CombatState) -> void:
	await get_tree().create_timer(1).timeout
	fight_end.emit(1 if result == CombatState.VICTORY else 0)
	get_tree().quit()
