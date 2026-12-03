# CardData.gd
class_name CardData
extends Resource

@export var id: String = ""
@export var name: String = ""
@export var description: String = ""
# Cible de la carte, qui décide du clic qui la joue :
# - ENEMY : clic sur l'ennemi visé ;
# - ALL_ENEMIES : clic sur n'importe quel ennemi, la carte les touche tous ;
# - SELF : clic sur le lanceur (premier personnage sélectionné).
enum TargetType { ENEMY, ALL_ENEMIES, SELF }

# Coût = nombre de personnages à mobiliser pour jouer la carte.
@export var cost_value: int = 1
@export var target_type: TargetType = TargetType.ENEMY
@export var texture: Texture2D
# Effets appliqués dans l'ordre ; chacun choisit son destinataire
# (cible de la carte, lanceur ou personnages mobilisés).
@export var effects: Array[Effect] = []

# Valeur affichée sur la carte : celle de son premier effet (0 si aucun).
# Calculée à partir des effets pour ne jamais diverger de l'effet réel.
func get_display_value() -> int:
	if effects.is_empty():
		return 0
	return effects[0].value
