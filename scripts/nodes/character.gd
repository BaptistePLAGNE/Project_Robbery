class_name Character extends Combatant

# false une fois mobilisé ce tour (le personnage passe en niveaux de gris).
var available: bool = true
var data: CharacterData

@onready var character_image: Sprite2D = $CharacterImage


func init_character(character_data: CharacterData) -> void:
	data = character_data
	setup_stats(data.max_hp)
	# Le sprite de la scène sert de placeholder tant que le personnage n'a pas de texture.
	if data.texture != null:
		character_image.texture = data.texture


func get_display_name() -> String:
	return tr(data.name)


# Mobilisé (false) ou de nouveau disponible (true) ; le shader grise le
# personnage indisponible.
func set_available(value: bool) -> void:
	available = value
	character_image.material.set_shader_parameter("active", not value)


# Les clics sont signalés même si le personnage est déjà mobilisé : il peut
# être la cible d'une carte alliée. FightManager décide quoi en faire.
func _on_area_2d_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if not is_alive:
		return
	if event.is_action_pressed("select"):
		EventBus.character_pressed.emit(self)
	elif event.is_action_pressed("deselect"):
		EventBus.character_deselect_pressed.emit(self)
