class_name Enemy extends Combatant

@onready var enemy_image: Sprite2D = $EnemyImage

var data: EnemyData

var current_action : EnemyActionData = null
# Nombre d'actions déjà planifiées : sert d'index dans possible_actions.
var turn_count: int = 0

# Intention : action prévue au prochain tour, affichée au-dessus de l'ennemi.
# Nœuds créés par code (voir _create_intent_nodes()), faute de nœuds dans Enemy.tscn.
var intent_icon: Sprite2D
var intent_label: Label

func _ready() -> void:
	super()
	_create_intent_nodes()
	# Les dégâts annoncés incluent le modificateur d'attaque.
	attack_modifier_changed.connect(func(_value: int): _update_intent_ui())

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

func execute_turn(target: Combatant) -> void:
	# Début du tour de l'ennemi : son bouclier disparaît avant qu'il n'agisse
	# (même règle que les personnages au début du tour du joueur).
	reset_shield()
	if current_action:
		current_action.execute(self, target)
	plan_next_turn()

func _on_area_2d_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				EventBus.enemy_pressed.emit(self)
