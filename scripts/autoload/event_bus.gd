# event_bus.gd
# Bus de signaux global, réservé aux ÉVÉNEMENTS d'entrée du joueur, émis
# par des nœuds éloignés de celui qui les traite (cartes dans la main,
# combattants, bouton) et écoutés par FightManager.
#
# Règles :
# - un signal décrit ce qui s'est passé (« carte cliquée »), jamais un
#   ordre (« désélectionne ») : pour agir sur un nœud, on l'appelle ;
# - « appeler vers le bas, signaler vers le haut » : un parent appelle les
#   méthodes de ses enfants, un enfant émet ses propres signaux, que son
#   parent écoute. L'EventBus ne sert que quand ce chemin serait trop long.
extends Node

signal card_pressed(card: Card)

signal character_pressed(character: Character)

# Clic droit (action « deselect ») sur un personnage.
signal character_deselect_pressed(character: Character)

signal enemy_pressed(enemy: Enemy)

signal end_turn_pressed
