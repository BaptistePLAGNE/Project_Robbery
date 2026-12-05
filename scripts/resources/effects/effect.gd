# effect.gd
# Classe de base des effets de cartes et d'ennemis (pattern Strategy) :
# chaque sous-classe (DamageEffect, ShieldEffect, BuffEffect, DebuffEffect)
# implémente apply(). Ajouter un effet = ajouter une sous-classe, sans
# toucher aux autres fichiers.
class_name Effect
extends Resource

# Qui reçoit l'effet :
# - DEFAULT : le choix par défaut de l'effet (voir _default_recipient()) ;
# - TARGET : la ou les cibles de la carte (ennemi cliqué, tous les ennemis…) ;
# - CASTER : le lanceur (premier personnage sélectionné, ou l'ennemi qui agit) ;
# - MOBILIZED : tous les personnages mobilisés pour la carte (pour un ennemi :
#   lui-même).
# DEFAULT existe pour qu'une sous-classe ait son propre défaut : Godot
# n'enregistre pas dans le .tres une valeur égale au défaut du script, un
# défaut changé dans _init() serait donc perdu au rechargement.
enum Recipient { DEFAULT, TARGET, CASTER, MOBILIZED }

@export var recipient: Recipient = Recipient.DEFAULT
@export var value: int = 0
@export var icon: Texture2D


# Applique l'effet à chaque destinataire encore en vie (une cible tuée par
# un effet précédent de la même carte est ignorée).
func execute(caster: Combatant, mobilized: Array[Combatant], targets: Array[Combatant]) -> void:
	for receiver in get_receivers(caster, mobilized, targets):
		if receiver.is_alive:
			apply(caster, receiver)


# Destinataire effectif (DEFAULT remplacé par le défaut de la sous-classe).
func get_recipient() -> Recipient:
	if recipient == Recipient.DEFAULT:
		return _default_recipient()
	return recipient


func get_receivers(
	caster: Combatant, mobilized: Array[Combatant], targets: Array[Combatant]
) -> Array[Combatant]:
	var receivers: Array[Combatant] = []
	# Copies : un effet ne modifie jamais les listes de l'appelant.
	match get_recipient():
		Recipient.TARGET:
			receivers.assign(targets)
		Recipient.CASTER:
			receivers.append(caster)
		Recipient.MOBILIZED:
			receivers.assign(mobilized)
	return receivers


# true si l'effet vise la cible : l'ennemi qui le joue doit alors choisir
# (et annoncer) un personnage.
func needs_target() -> bool:
	return get_recipient() == Recipient.TARGET


# --- À redéfinir dans les sous-classes ---


func _default_recipient() -> Recipient:
	return Recipient.TARGET


func apply(_source: Combatant, _receiver: Combatant) -> void:
	push_error("Effect.apply() non redéfini dans %s" % resource_path)


# Texte court de l'intention ennemie (ex. « Attaque 10 »). source = celui
# qui jouera l'effet (ses modificateurs sont pris en compte).
func describe(_source: Combatant) -> String:
	return "?"
