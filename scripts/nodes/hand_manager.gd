class_name HandManager
extends HBoxContainer

# Émis quand la taille de la pioche ou de la défausse change.
signal piles_changed(draw_count: int, discard_count: int)

const CARD_SCENE: PackedScene = preload("res://scenes/card_ui.tscn")

# Largeur maximale de la main, en fraction de la largeur de l'écran : au-delà,
# les cartes se chevauchent.
@export var max_width_ratio: float = 2.0 / 3.0

# Espacement entre les cartes quand elles tiennent sans se chevaucher.
@export var default_separation: int = 4

# Pioche et défausse du combat en cours (données uniquement, pas de nœuds).
var draw_pile: Array[CardData] = []
var discard_pile: Array[CardData] = []

# Largeur d'une carte, mesurée une seule fois (voir _get_card_width()).
var _card_width: float = -1.0


func _ready() -> void:
	# Recalcule l'espacement chaque fois qu'une carte quitte la main
	# (carte jouée et détruite par queue_free()).
	child_exiting_tree.connect(_on_child_exiting_tree)


# Prépare la pioche à partir d'un deck de départ, mélangée.
func setup_deck(deck_id: String) -> void:
	draw_pile = CardDatabase.get_deck(deck_id)
	Rng.shuffle(draw_pile)
	discard_pile.clear()
	_emit_piles_changed()


# Pioche une carte et l'ajoute à la main. Si la pioche est vide, la défausse
# est mélangée pour former une nouvelle pioche. Renvoie false si les deux
# sont vides (aucune carte piochée).
func draw_card() -> bool:
	if draw_pile.is_empty():
		if discard_pile.is_empty():
			return false
		draw_pile.append_array(discard_pile)
		discard_pile.clear()
		Rng.shuffle(draw_pile)

	var new_card: Card = CARD_SCENE.instantiate()
	add_child(new_card)
	new_card.played.connect(_on_card_played)
	new_card.init_card(draw_pile.pop_back())
	_update_separation()
	_emit_piles_changed()
	return true


# Une carte jouée part dans la défausse.
func _on_card_played(card_data: CardData) -> void:
	discard_pile.append(card_data)
	_emit_piles_changed()


func _emit_piles_changed() -> void:
	piles_changed.emit(draw_pile.size(), discard_pile.size())


# Au moment de ce signal, la carte est encore comptée parmi les enfants :
# le recalcul est donc différé à la fin de l'image, une fois qu'elle est partie.
func _on_child_exiting_tree(_node: Node) -> void:
	_update_separation.call_deferred()


func _update_separation() -> void:
	var nb_cards: int = get_child_count()

	var overflow: int = int(
		nb_cards * _get_card_width() - get_viewport_rect().size.x * max_width_ratio
	)
	if overflow > 0:
		add_theme_constant_override("separation", -overflow / nb_cards)
	else:
		add_theme_constant_override("separation", default_separation)


# Mesure la largeur d'une carte sur une instance temporaire, libérée aussitôt,
# puis la garde en cache pour les appels suivants.
func _get_card_width() -> float:
	if _card_width < 0.0:
		var sample_card: Card = CARD_SCENE.instantiate()
		_card_width = sample_card.size.x
		sample_card.free()
	return _card_width


# Carte à mettre en avant (null = aucune) : chaque carte de la main sait
# si elle est la carte sélectionnée et s'anime en conséquence.
func show_selected(selected_card: Card) -> void:
	for card: Card in get_children():
		card.set_selected(card == selected_card)


# À chaque rangement, chaque carte mémorise sa nouvelle position de repos.
func _on_sort_children() -> void:
	for card: Card in get_children():
		card.on_hand_sorted()
