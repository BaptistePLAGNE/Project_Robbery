# Tests des effets (pattern Strategy) : valeur, modificateur d'attaque et
# choix des destinataires (recipient).
extends GutTest

const CHARACTER_SCENE: PackedScene = preload("res://scenes/Character.tscn")
const MAX_HP: int = 50

var caster: Character
var ally: Character
var target: Character


func _make_fighter() -> Character:
	var fighter: Character = CHARACTER_SCENE.instantiate()
	add_child_autofree(fighter)
	var data := CharacterData.new()
	data.max_hp = MAX_HP
	fighter.init_character(data)
	return fighter


func _mobilized() -> Array[Combatant]:
	return [caster, ally]


func _targets() -> Array[Combatant]:
	return [target]


func before_each() -> void:
	caster = _make_fighter()
	ally = _make_fighter()
	target = _make_fighter()


func test_destinataires_par_defaut() -> void:
	assert_eq(DamageEffect.new().get_recipient(), Effect.Recipient.TARGET)
	assert_eq(ShieldEffect.new().get_recipient(), Effect.Recipient.CASTER)
	assert_eq(BuffEffect.new().get_recipient(), Effect.Recipient.CASTER)
	assert_eq(DebuffEffect.new().get_recipient(), Effect.Recipient.TARGET)


func test_degats_avec_modificateur() -> void:
	var damage := DamageEffect.new()
	damage.value = 10
	caster.apply_buff(3)
	damage.execute(caster, _mobilized(), _targets())
	assert_eq(target.current_hp, MAX_HP - 13)
	assert_eq(damage.describe(caster), "Attaque 13")


func test_degats_jamais_negatifs() -> void:
	var damage := DamageEffect.new()
	damage.value = 2
	caster.apply_debuff(5)
	assert_eq(damage.get_damage(caster), 0)
	damage.execute(caster, _mobilized(), _targets())
	assert_eq(target.current_hp, MAX_HP)


func test_bouclier_aux_mobilises() -> void:
	var shield := ShieldEffect.new()
	shield.value = 4
	shield.recipient = Effect.Recipient.MOBILIZED
	shield.execute(caster, _mobilized(), _targets())
	assert_eq(caster.current_shield, 4)
	assert_eq(ally.current_shield, 4)
	assert_eq(target.current_shield, 0)


func test_buff_au_lanceur_seulement() -> void:
	var buff := BuffEffect.new()
	buff.value = 2
	buff.execute(caster, _mobilized(), _targets())
	assert_eq(caster.attack_modifier, 2)
	assert_eq(ally.attack_modifier, 0)


func test_debuff_sur_la_cible() -> void:
	var debuff := DebuffEffect.new()
	debuff.value = 3
	debuff.execute(caster, _mobilized(), _targets())
	assert_eq(target.attack_modifier, -3)


func test_une_cible_morte_est_ignoree() -> void:
	target.take_damage(MAX_HP)
	var debuff := DebuffEffect.new()
	debuff.value = 3
	debuff.execute(caster, _mobilized(), _targets())
	assert_eq(target.attack_modifier, 0)


func test_get_receivers_ne_modifie_pas_les_listes() -> void:
	var damage := DamageEffect.new()
	var targets: Array[Combatant] = _targets()
	var receivers: Array[Combatant] = damage.get_receivers(caster, _mobilized(), targets)
	receivers.clear()
	assert_eq(targets.size(), 1)
