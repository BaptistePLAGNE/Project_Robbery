# card_pile.gd
# Affichage d'une pile de cartes face cachée (pioche ou défausse).
# Les cartes sont dessinées en couches légèrement décalées pour donner du
# volume ; le nombre de couches suit le nombre de cartes (plafonné).
# Le dos de carte est un placeholder (rectangle coloré) en attendant un visuel.
class_name CardPile
extends Control

# Placement du label sous la pile, et style des couches.
const LABEL_GAP: float = 4.0
const LABEL_HEIGHT: float = 20.0
const BORDER_WIDTH: int = 2
const CORNER_RADIUS: int = 6

# Opacité du contour d'une pile vide.
const EMPTY_BORDER_ALPHA: float = 0.4

@export var pile_name: String = "Pile"
@export var card_size: Vector2 = Vector2(90, 127)

# Décalage entre deux couches successives (vers le bas à droite).
@export var layer_offset: Vector2 = Vector2(2, 2)

# Nombre maximal de couches dessinées, quel que soit le nombre de cartes.
@export var max_layers: int = 6
@export var back_color: Color = Color(0.45, 0.1, 0.1)
@export var border_color: Color = Color(0.9, 0.8, 0.5)

var _layers_root: Control
var _count_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers_root = Control.new()
	_layers_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layers_root)

	_count_label = Label.new()
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.position = Vector2(0, card_size.y + layer_offset.y * max_layers + LABEL_GAP)
	_count_label.size = Vector2(card_size.x, LABEL_HEIGHT)
	add_child(_count_label)

	set_count(0)


# Met à jour l'affichage pour une pile de `count` cartes.
func set_count(count: int) -> void:
	for layer: Node in _layers_root.get_children():
		layer.queue_free()

	if count <= 0:
		# Pile vide : simple contour estompé.
		_layers_root.add_child(_make_layer(Vector2.ZERO, true))
	else:
		var nb_layers: int = mini(count, max_layers)
		# Des couches du fond (les plus décalées) vers celle du dessus.
		for i in range(nb_layers - 1, -1, -1):
			_layers_root.add_child(_make_layer(layer_offset * i, false))

	_count_label.set_text(tr("%s : %d") % [tr(pile_name), count])


func _make_layer(offset: Vector2, empty: bool) -> Panel:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0) if empty else back_color
	style.border_color = Color(border_color, EMPTY_BORDER_ALPHA) if empty else border_color
	style.set_border_width_all(BORDER_WIDTH)
	style.set_corner_radius_all(CORNER_RADIUS)

	var layer := Panel.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_theme_stylebox_override("panel", style)
	layer.position = offset
	layer.size = card_size
	return layer
