# shield_effect.gd
# Ajoute value au bouclier. Par défaut sur le lanceur.
class_name ShieldEffect
extends Effect


func _default_recipient() -> Recipient:
	return Recipient.CASTER


func apply(_source: Combatant, receiver: Combatant) -> void:
	receiver.defend(value)


func describe(_source: Combatant) -> String:
	return tr("Défense %d") % value
