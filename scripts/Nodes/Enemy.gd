class_name Enemy extends Node2D

@onready var enemy_image: Sprite2D = $EnemyImage
@onready var hp_label: Label = $HP/HPLabel
@onready var shield_label: Label = $ShieldLabel

var current_hp: int
var current_shield : int
# Bonus/malus d'attaque propre à cette instance, actif tout le combat.
var attack_modifier: int = 0
var data: EnemyData

var current_action : EnemyActionData = null
# Nombre d'actions déjà planifiées : sert d'index dans possible_actions.
var turn_count: int = 0

# Intention : action prévue au prochain tour, affichée au-dessus de l'ennemi.
# Nœuds créés par code (voir _create_intent_nodes()), faute de nœuds dans Enemy.tscn.
var intent_icon: Sprite2D
var intent_label: Label

func _ready() -> void:
	_create_intent_nodes()

func _create_intent_nodes() -> void:
	intent_icon = Sprite2D.new()
	intent_icon.position = Vector2(-55, -80)
	intent_icon.visible = false
	add_child(intent_icon)

	intent_label = Label.new()
	intent_label.position = Vector2(-47, -88)
	var settings := LabelSettings.new()
	settings.font_size = 8
	intent_label.label_settings = settings
	add_child(intent_label)

func init_enemy(enemy_data: EnemyData) -> void:
	data = enemy_data
	current_hp = data.max_hp
	current_shield = 0
	# Le sprite de la scène sert de placeholder tant que l'ennemi n'a pas de texture.
	if data.texture != null:
		enemy_image.texture = data.texture
	hp_label.set_text("Health = "+str(current_hp))
	_update_shield_ui()
	plan_next_turn()

# Prépare l'action du prochain tour. On lit l'index AVANT de l'incrémenter :
# la première action planifiée (dans init_enemy) est donc possible_actions[0].
func plan_next_turn() -> void:
	current_action = data.get_next_action(turn_count)
	turn_count += 1
	_update_intent_ui()

func _update_intent_ui() -> void:
	if not current_action:
		intent_icon.visible = false
		intent_label.set_text("")
		return

	# L'icône n'est affichée que si l'action en a une (aucune pour l'instant).
	intent_icon.texture = current_action.icon
	intent_icon.visible = current_action.icon != null

	var value: int = current_action.base_value
	match current_action.action_type:
		ActionData.ActionType.ATTACK:
			# Mêmes dégâts que ceux calculés par ActionData.execute().
			intent_label.set_text("Attaque %d" % max(0, value + attack_modifier))
		ActionData.ActionType.DEFEND:
			intent_label.set_text("Défense %d" % value)
		ActionData.ActionType.BUFF:
			intent_label.set_text("Buff +%d" % value)
		ActionData.ActionType.DEBUFF:
			intent_label.set_text("Débuff -%d" % value)
		_:
			intent_label.set_text("?")

func execute_turn(player_node: Node2D):
	# Début du tour de l'ennemi : son bouclier disparaît avant qu'il n'agisse
	# (même règle que les personnages au début du tour du joueur).
	reset_shield()
	if current_action:
		current_action.execute(self, player_node)
	
	plan_next_turn()

func take_damage(base_value: int) -> void:
	current_shield = current_shield - base_value
	if current_shield < 0:
		current_hp = current_hp + current_shield
		current_shield = 0
	
	if current_hp <= 0:
		queue_free()
	hp_label.set_text("Health = "+str(current_hp))
	_update_shield_ui()

func defend(base_value: int) -> void:
	current_shield = current_shield + base_value
	_update_shield_ui()

func reset_shield() -> void:
	current_shield = 0
	_update_shield_ui()

# Indication du bouclier, sous l'ennemi.
func _update_shield_ui() -> void:
	shield_label.set_text("Bouclier : %d" % current_shield)
	
func apply_buff(base_value: int) -> void:
	attack_modifier += base_value
	_update_intent_ui()

func apply_debuff(base_value: int) -> void:
	attack_modifier -= base_value
	_update_intent_ui()


func _on_area_2d_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				EventBus.enemy_pressed.emit(self)
