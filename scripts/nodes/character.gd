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
	return data.name


# Mobilisé (false) ou de nouveau disponible (true) ; le shader grise le
# personnage indisponible.
func set_available(value: bool) -> void:
	available = value
	character_image.material.set_shader_parameter("active", not value)


func _on_area_2d_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if available:
					EventBus.character_pressed.emit(self)
