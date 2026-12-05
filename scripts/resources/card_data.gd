# card_data.gd
class_name CardData
extends Resource

# Cible de la carte, qui décide du clic qui la joue :
# - ENEMY : clic sur l'ennemi visé ;
# - ALL_ENEMIES : clic sur n'importe quel ennemi, la carte les touche tous ;
# - SELF : clic sur le lanceur (premier personnage sélectionné) ;
# - ALLY : clic sur le personnage visé (mobilisé ou non) ;
# - ALL_ALLIES : clic sur n'importe quel personnage, la carte touche toute
#   l'équipe vivante.
# Pour les cibles alliées, le clic joue la carte dès que la sélection est
# complète (au lieu de sélectionner le personnage) : on retire un
# personnage de la sélection par un clic droit.
# Nouvelles valeurs toujours ajoutées à la fin : les .tres stockent l'entier.
enum TargetType { ENEMY, ALL_ENEMIES, SELF, ALLY, ALL_ALLIES }

@export var id: String = ""
@export var name: String = ""
@export var description: String = ""

# Coût = nombre de personnages à mobiliser pour jouer la carte.
@export var cost_value: int = 1
@export var target_type: TargetType = TargetType.ENEMY
@export var texture: Texture2D

# Effets appliqués dans l'ordre ; chacun choisit son destinataire
# (cible de la carte, lanceur ou personnages mobilisés).
@export var effects: Array[Effect] = []


func get_display_value() -> int:
	if effects.is_empty():
		return 0
	return effects[0].value
