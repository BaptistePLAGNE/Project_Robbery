# EventBus.gd
extends Node

signal card_pressed(card: Card)
signal card_selected(card : Card)
# Émis quand une carte est jouée, juste avant sa destruction (→ défausse).
signal card_played(card_data: CardData)
# Émis par HandManager quand la taille de la pioche ou de la défausse change.
signal piles_changed(draw_count: int, discard_count: int)

signal hand_update()

signal character_pressed(character: Character)

signal enemy_pressed(enemy: Enemy)

signal end_turn_pressed()
