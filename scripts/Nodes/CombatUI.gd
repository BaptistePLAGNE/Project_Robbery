extends Control
@onready var node_2d: Control = $"."
@onready var card_scene: PackedScene = preload("res://scenes/CardUI.tscn")
@onready var HandManager: Control = $HandManager
@onready var enemy_scene: PackedScene = preload("res://scenes/Enemy.tscn")
@onready var end_turn_button: Button = $EndTurnButton
@onready var energy_label: Label = $EnergyLabel
@onready var draw_pile: CardPile = $DrawPile
@onready var discard_pile: CardPile = $DiscardPile
@onready var selection_hint: Label = $SelectionHint

func _ready() -> void:
	EventBus.piles_changed.connect(_on_piles_changed)

func _on_piles_changed(draw_count: int, discard_count: int) -> void:
	draw_pile.set_count(draw_count)
	discard_pile.set_count(discard_count)

# Énergie = nombre de personnages encore disponibles ce tour.
func update_energy(available: int, total: int) -> void:
	energy_label.set_text("Énergie : %d / %d" % [available, total])

# Message d'aide non bloquant, en rouge en haut au centre. Texte vide = masqué.
func set_selection_hint(text: String) -> void:
	selection_hint.set_text(text)
	selection_hint.visible = text != ""


# Le bouton « Fin de tour » n'est cliquable que pendant le tour du joueur.
func set_end_turn_enabled(enabled: bool) -> void:
	end_turn_button.disabled = not enabled

func _on_end_turn_button_pressed() -> void:
	EventBus.end_turn_pressed.emit()
	EventBus.card_selected.emit(null)
