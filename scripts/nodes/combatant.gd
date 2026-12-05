# combatant.gd
# Classe de base commune aux personnages (Character) et aux ennemis (Enemy) :
# PV, bouclier, modificateur d'attaque et mort. C'est le « contrat » attendu
# par les effets (Effect.apply() : take_damage, defend, apply_buff, apply_debuff,
# attack_modifier).
#
# La logique ne touche pas à l'affichage : elle émet des signaux, écoutés par
# les labels de la scène (voir _ready()). Une sous-classe qui veut réagir à un
# changement se connecte au signal correspondant.
class_name Combatant
extends Node2D

signal hp_changed(current_hp: int, max_hp: int)
signal shield_changed(current_shield: int)
signal attack_modifier_changed(attack_modifier: int)

# Émis une seule fois, quand les PV tombent à 0. Le nœud est retiré de la
# scène juste après (queue_free).
signal died(combatant: Combatant)

var max_hp: int = 1
var current_hp: int = 1

# Bouclier : absorbe les dégâts avant les PV.
var current_shield: int = 0

# Bonus/malus d'attaque propre à cette instance (jamais stocké dans une
# ressource partagée), actif tout le combat.
var attack_modifier: int = 0

# false dès la mort : à tester plutôt que is_queued_for_deletion().
var is_alive: bool = true

# Labels communs à character.tscn et enemy.tscn.
@onready var hp_label: Label = $HP/HPLabel
@onready var shield_label: Label = $ShieldLabel


func _ready() -> void:
	hp_changed.connect(_on_hp_changed)
	shield_changed.connect(_on_shield_changed)


# À appeler à l'initialisation (init_character / init_enemy).
func setup_stats(new_max_hp: int) -> void:
	max_hp = new_max_hp
	current_hp = new_max_hp
	current_shield = 0
	attack_modifier = 0
	is_alive = true
	hp_changed.emit(current_hp, max_hp)
	shield_changed.emit(current_shield)


# Le bouclier absorbe les dégâts en premier, le reste est retiré des PV.
func take_damage(amount: int) -> void:
	if not is_alive:
		return
	current_hp = maxi(0, current_hp + mini(0, current_shield - amount))
	current_shield = maxi(0, current_shield - amount)
	hp_changed.emit(current_hp, max_hp)
	shield_changed.emit(current_shield)
	if current_hp == 0:
		_die()


func defend(amount: int) -> void:
	current_shield += amount
	shield_changed.emit(current_shield)


func reset_shield() -> void:
	current_shield = 0
	shield_changed.emit(current_shield)


func apply_buff(amount: int) -> void:
	attack_modifier += amount
	attack_modifier_changed.emit(attack_modifier)


func apply_debuff(amount: int) -> void:
	attack_modifier -= amount
	attack_modifier_changed.emit(attack_modifier)


# Nom affiché au joueur (intention ennemie, messages). Redéfini par
# Character et Enemy, qui lisent le nom de leurs données.
func get_display_name() -> String:
	return name


# Mort : signalée puis le nœud quitte la scène (comportement actuel : le
# combattant disparaît du plateau).
func _die() -> void:
	is_alive = false
	died.emit(self)
	queue_free()


func _on_hp_changed(new_hp: int, _max_hp: int) -> void:
	hp_label.set_text(str(new_hp))


func _on_shield_changed(new_shield: int) -> void:
	shield_label.set_text(tr("Bouclier : %d") % new_shield)
