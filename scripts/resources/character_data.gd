# character_data.gd
# Données d'un personnage jouable (braqueur). Construite sur le modèle
# d'EnemyData, sans la partie « IA » (possible_actions / get_next_action) :
# les personnages agissent via les cartes du deck commun, pas par des
# actions propres.
class_name CharacterData
extends Resource

@export var id: String = ""
@export var name: String = ""
@export var max_hp: int = 50
# Sprite du personnage ; null = garder le sprite par défaut de character.tscn.
@export var texture: Texture2D
