# damage_effect.gd
# Inflige value + modificateur d'attaque de la source (jamais négatif).
class_name DamageEffect
extends Effect


func get_damage(source: Combatant) -> int:
	return max(0, value + source.attack_modifier)


func apply(source: Combatant, receiver: Combatant) -> void:
	receiver.take_damage(get_damage(source))


func describe(source: Combatant) -> String:
	return tr("Attaque %d") % get_damage(source)
