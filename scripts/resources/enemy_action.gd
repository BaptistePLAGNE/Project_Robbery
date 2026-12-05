# enemy_action.gd
# Action d'un ennemi pour un tour : une liste d'effets appliqués dans l'ordre,
# comme une carte (« Attaque 6 + Défense 4 »). Pour un ennemi, lanceur et
# mobilisés sont lui-même ; la cible est le personnage annoncé.
class_name EnemyAction
extends Resource

const DESCRIPTION_SEPARATOR: String = " + "

@export var effects: Array[Effect] = []


# Applique chaque effet. target peut être null si aucun effet ne vise
# personne (needs_target() faux).
func execute(source: Combatant, target: Combatant) -> void:
	var self_list: Array[Combatant] = [source]
	var targets: Array[Combatant] = []
	if target != null:
		targets.append(target)
	for effect in effects:
		effect.execute(source, self_list, targets)


# true si au moins un effet vise la cible : l'ennemi doit en annoncer une.
func needs_target() -> bool:
	return effects.any(func(effect: Effect) -> bool: return effect.needs_target())


# Intention affichée : la description de chaque effet, dans l'ordre.
func describe(source: Combatant) -> String:
	var parts: PackedStringArray = []
	for effect in effects:
		parts.append(effect.describe(source))
	return DESCRIPTION_SEPARATOR.join(parts)


# Icône de l'intention : celle du premier effet qui en a une (null sinon).
func get_icon() -> Texture2D:
	for effect in effects:
		if effect.icon != null:
			return effect.icon
	return null
