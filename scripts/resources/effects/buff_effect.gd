# buff_effect.gd
# Augmente le modificateur d'attaque de value. Par défaut sur le lanceur.
class_name BuffEffect
extends Effect


func _default_recipient() -> Recipient:
	return Recipient.CASTER


func apply(_source: Combatant, receiver: Combatant) -> void:
	receiver.apply_buff(value)


func describe(_source: Combatant) -> String:
	return tr("Bonus d'attaque +%d") % value
