class_name Card
extends Control

# Émis quand la carte est jouée, juste avant sa destruction (la main la
# met dans la défausse).
signal played(card_data: CardData)

# Ordre d'affichage : carte survolée au-dessus de ses voisines, carte
# sélectionnée au-dessus de tout.
const HOVER_Z_INDEX: int = 10
const SELECTED_Z_INDEX: int = 100

@export var hover_scale: float = 1.03
@export var hover_up: float = -10
@export var scale_duration: float = 0.3

# Échelle de la carte sélectionnée, envoyée au centre de l'écran.
@export var selected_scale: float = 1.3

var data: CardData
var tween: Tween
var x_position_base: float
var y_position_base: float
var is_selected: bool = false

# true une fois jouée : la carte va être détruite, elle ne réagit plus.
var is_played: bool = false

# Souris au-dessus de la carte (suivi même pendant la sélection, pour que la
# carte reprenne le bon état de survol en revenant dans la main).
var is_hovered: bool = false

# Position affichée à l'image précédente (repère de la main). Au rangement,
# le HBoxContainer place la carte d'un coup : on la remet ici et on l'anime
# vers sa nouvelle place, pour qu'elle glisse au lieu de se téléporter.
var _displayed_position: Vector2

# false tant que la main n'a jamais placé la carte (carte qui vient d'être
# piochée : elle apparaît directement à sa place).
var _has_rest_position: bool = false

@onready var card_image: TextureRect = $CardImage
@onready var value_label: Label = $ValueLabel
@onready var cost_label: Label = $CostLabel
@onready var card_label: Label = $CardLabel
@onready var card_description: Label = $CardDescription


func _process(_delta: float) -> void:
	# Hors de la main (top_level), position est dans le repère de l'écran :
	# on ne la mémorise pas.
	if not top_level:
		_displayed_position = position


# Appelé par la main (HandManager.show_selected()). Sélectionnée, la carte
# sort de la main (top_level) et rejoint le centre de l'écran ;
# désélectionnée, elle revient à sa place dans la main.
func set_selected(selected: bool) -> void:
	if is_played:
		return
	if selected:
		if is_selected:
			return
		is_selected = true
		z_index = SELECTED_Z_INDEX
		_leave_hand()
		var screen_center: Vector2 = get_viewport_rect().size / 2.0
		# Le pivot est au centre de la carte : l'agrandissement ne la décale pas.
		_animate_to(Vector2.ONE * selected_scale, screen_center - size / 2.0)
	elif is_selected:
		is_selected = false
		z_index = 0
		_return_to_hand()


# Une carte top_level n'est plus placée par le HBoxContainer : sa position
# devient celle de l'écran (canvas). On convertit `position` entre les deux
# repères pour éviter un saut. (global_position ne convient pas : avec un
# pivot au centre et une échelle ≠ 1, il inclut le décalage dû à l'échelle.)
func _leave_hand() -> void:
	var start: Vector2 = get_parent().get_global_transform() * position
	top_level = true
	position = start
	get_parent().queue_sort()


func _return_to_hand() -> void:
	var start: Vector2 = position
	top_level = false
	position = get_parent().get_global_transform().affine_inverse() * start
	get_parent().queue_sort()
	# Attend que la main ait replacé ses cartes (on_hand_sorted() a alors
	# mis à jour la position de repos), puis anime depuis le centre vers cette place.
	await get_parent().sort_children
	if is_selected:
		return
	position = get_parent().get_global_transform().affine_inverse() * start
	_animate_to_rest()


# Mémorise la position de repos donnée par la main, puis anime la carte vers
# elle si besoin :
# - la main l'a déplacée (une carte est sortie ou revenue) : elle repart de
#   sa position affichée et glisse vers sa nouvelle place ;
# - elle est survolée ou en cours d'animation : son tween visait l'ancienne
#   place et écraserait le rangement, on le relance vers la nouvelle.
# Ignoré pendant la sélection (carte hors de la main).
# Appelé par la main après chaque rangement (HandManager._on_sort_children()).
func on_hand_sorted() -> void:
	if is_selected:
		return
	x_position_base = position.x
	y_position_base = position.y
	var moved_by_hand: bool = (
		_has_rest_position and not position.is_equal_approx(_displayed_position)
	)
	_has_rest_position = true
	if moved_by_hand:
		position = _displayed_position
	if moved_by_hand or is_hovered or (tween and tween.is_running()):
		_animate_to_rest()


# Anime la carte vers sa position de repos, levée si elle est survolée.
func _animate_to_rest() -> void:
	if is_hovered:
		_animate_to(Vector2.ONE * hover_scale, Vector2(x_position_base, y_position_base + hover_up))
	else:
		_animate_to(Vector2.ONE, Vector2(x_position_base, y_position_base))


func init_card(card_data: CardData) -> void:
	data = card_data
	cost_label.set_text(str(card_data.cost_value))
	value_label.set_text(str(card_data.get_display_value()))
	card_label.set_text(card_data.name)
	card_description.set_text(card_data.description)
	# L'illustration de la scène sert de placeholder tant que la carte n'a pas de texture.
	if card_data.texture != null:
		card_image.texture = card_data.texture
	# Pivot au centre : survol et sélection agrandissent la carte autour de son centre.
	set_pivot_offset_ratio(Vector2(0.5, 0.5))


# Un seul tween à la fois : le précédent est arrêté pour que deux
# animations ne se disputent pas la position ou l'échelle.
func _animate_to(target_scale: Vector2, target_position: Vector2) -> void:
	if tween and tween.is_valid():
		tween.kill()
	tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", target_scale, scale_duration)
	tween.parallel().tween_property(self, "position", target_position, scale_duration)


func _on_mouse_entered() -> void:
	is_hovered = true
	if is_selected:
		return
	z_index = HOVER_Z_INDEX
	_animate_to_rest()


func _on_mouse_exited() -> void:
	is_hovered = false
	if is_selected:
		return
	_animate_to_rest()
	z_index = 0


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				EventBus.card_pressed.emit(self)


# caster : premier personnage sélectionné ; mobilized : tous les personnages
# mobilisés ; targets : les cibles choisies selon data.target_type. Chaque
# effet choisit lui-même ses destinataires parmi eux.
func execute_card(
	caster: Combatant, mobilized: Array[Combatant], targets: Array[Combatant]
) -> void:
	is_played = true
	for effect in data.effects:
		effect.execute(caster, mobilized, targets)
	played.emit(data)
	queue_free()
