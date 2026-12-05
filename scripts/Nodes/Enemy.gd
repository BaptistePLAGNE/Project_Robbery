class_name Enemy extends Combatant

var data: EnemyData
var current_action: Effect = null

# Nombre d'actions déjà planifiées : sert d'index dans possible_actions.
var turn_count: int = 0

@onready var enemy_image: Sprite2D = $EnemyImage

# Intention : action prévue au prochain tour, affichée au-dessus de l'ennemi.
@onready var intent_icon: Sprite2D = $IntentIcon
@onready var intent_label: Label = $IntentLabel


func _ready() -> void:
	super()
	# Les dégâts annoncés incluent le modificateur d'attaque.
	attack_modifier_changed.connect(func(_value: int) -> void: _update_intent_ui())


func init_enemy(enemy_data: EnemyData) -> void:
	data = enemy_data
	setup_stats(data.max_hp)
	# Le sprite de la scène sert de placeholder tant que l'ennemi n'a pas de texture.
	if data.texture != null:
		enemy_image.texture = data.texture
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

	# Chaque effet décrit son intention (dégâts modificateur compris).
	intent_label.set_text(current_action.describe(self))


func execute_turn(target: Combatant) -> void:
	# Début du tour de l'ennemi : son bouclier disparaît avant qu'il n'agisse
	# (même règle que les personnages au début du tour du joueur).
	reset_shield()
	if current_action:
		# Pour un ennemi, lanceur = mobilisés = lui-même.
		current_action.execute(self, [self], [target])
	plan_next_turn()


func _on_area_2d_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				EventBus.enemy_pressed.emit(self)
