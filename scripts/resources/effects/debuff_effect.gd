# debuff_effect.gd
# Diminue le modificateur d'attaque de value. Par défaut sur la cible.
class_name DebuffEffect
extends Effect


func apply(_source: Combatant, receiver: Combatant) -> void:
	receiver.apply_debuff(value)


func describe(_source: Combatant) -> String:
	return tr("Malus d'attaque -%d") % value
