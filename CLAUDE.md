# CLAUDE.md

Ce fichier guide Claude Code (et tout contributeur) sur le projet **Project_Robbery** (nom Godot : « Rob »).

> **Règle obligatoire : tenir ce fichier à jour.** À chaque modification du projet (code, scènes, ressources, architecture, conventions, correction d'un bug listé…), mettre à jour `CLAUDE.md` en conséquence, dans le même commit : ajouter ce qui est nouveau, corriger ce qui a changé, retirer des « Points d'attention connus » les bugs corrigés. Ce fichier doit toujours refléter l'état actuel du projet.

## Le projet

Projet solo. Jeu de cartes 2D au tour par tour, de type *deckbuilder roguelike*.

### Vision
- **Pitch** : le joueur dirige une **équipe de braqueurs** et enchaîne les casses, de plus en plus difficiles (de la supérette à la banque nationale).
- **Mondes** : chaque « Monde » a pour thème un pays.
- **Casse = plateau** : chaque casse est un plateau de jeu à la *Slay the Spire*, composé de combats et d'autres activités.
- **Deck commun** à toute l'équipe ; certaines cartes nécessitent **plusieurs personnages** pour être jouées.
- Les sprites actuels (pack craftpix « desert enemy ») sont des **placeholders** hors thème, à remplacer quand la démo technique sera plus aboutie : ne pas s'appuyer dessus pour des choix de design.

### État actuel
**Démo technique d'un seul combat.** Le joueur pioche dans un deck de départ (pioche mélangée, défausse remélangée quand la pioche est vide) et contrôle une équipe de 3 braqueurs (Le Cerveau, Le Gros Bras, Le Chauffeur, définis en `CharacterData`) face à des ennemis. À chaque tour, il sélectionne une carte, autant de personnages disponibles que son coût, puis un ennemi cible. **L'énergie est le nombre de personnages disponibles** : chaque personnage ne peut être mobilisé qu'une fois par tour (il passe en niveaux de gris une fois utilisé). Quand le joueur termine son tour, chaque ennemi joue son action, puis la main est complétée jusqu'à 5 cartes. En fin de combat (« VICTOIRE » / « DÉFAITE »), `FightManager` émet `fight_end(result)` ; personne ne l'écoute encore, donc le jeu se ferme. Pas encore de plateau, ni de deck qui évolue entre les combats.

### Architecture prévue (pas encore implémentée)
- **`World_Manager`** : à l'image de `FightManager`, il gérera un **monde**, c'est-à-dire une suite de combats et d'autres événements. `FightManager` deviendra une scène instanciée par `World_Manager` pour chaque combat.
- **Deck du joueur** : il appartiendra au niveau du monde (`World_Manager`) et non au combat. Il sera **dynamique** : le joueur pourra ajouter, supprimer et modifier ses cartes au fil du monde. Représentation décidée : `Array[CardData]` de copies ; un deck de départ par monde (ressource `WorldData`).
- **Équipe** : de la même façon, l'équipe de braqueurs viendra du `World_Manager` ; aujourd'hui `FightManager.team_id` (`"starter"`, exporté comme `encounter_id` et `deck_id`) la lit dans `CharacterDatabase`.
- **À adapter** : aujourd'hui `FightManager._ready()` crée le deck avec `HandManager.setup_deck(deck_id)` (deck de départ de `CardDatabase`). Il faudra le remplacer par le deck fourni par son parent (`World_Manager`). Comme les cartes pourront être modifiées, le combat devra travailler sur des copies, ou le deck devra stocker des `CardData` propres au joueur, pour ne pas altérer les ressources `.tres` partagées.

## Stack

- **Godot 4.6**, renderer Forward Plus, physique Jolt, driver D3D12 sous Windows.
- **GDScript** uniquement (pas de C#/.NET).
- **Affichage** (`project.godot`) : résolution de base **1152×648**, `stretch/mode = viewport`, `stretch/aspect = keep` (bandes noires si l'écran n'est pas en 16:9) : la résolution et `keep` sont les valeurs par défaut de Godot 4, l'éditeur ne les écrit donc pas dans `project.godot` (seuls `stretch/mode` et le filtre y figurent) ; filtre de texture par défaut **Nearest** (pixel art net). Les positions des scènes sont pensées pour 1152×648.
- **Tests automatisés avec GUT 9.6.1** (addon `addons/gut/`, versionné ; la 9.7 vise Godot 4.7). Plugin activé dans `project.godot` (panneau GUT en bas de l'éditeur). Configuration : `.gutconfig.json` (dossier `res://test/`, sous-dossiers inclus, préfixe `test_`). Voir « Tests » ci-dessous.
- **Style vérifié par gdtoolkit 4.5** (`gdlint` et `gdformat`, outils Python installés avec `pip install --user gdtoolkit==4.5.0`). Configuration de `gdlint` : `gdlintrc` (seulement ce qui diffère des défauts : `addons/` exclu). Voir « Conventions ».
- **CI GitHub Actions** (`.github/workflows/ci.yml`), à chaque pull request et à chaque push sur `main` : job **Style** (`gdformat --check scripts test`, `gdlint .`) et job **Tests GUT** (Godot 4.6.2 Linux téléchargé depuis `godotengine/godot-builds`, empreinte SHA-512 vérifiée, `--import` puis les tests). Versions fixées en haut du fichier (`GODOT_VERSION`, `GDTOOLKIT_VERSION`) : les changer en même temps que la version locale. La CI tourne sous **Linux, sensible à la casse** : un chemin `res://` dont les majuscules diffèrent du vrai fichier marche sous Windows mais échoue en CI.
- Lancement : ouvrir `project.godot` dans l'éditeur Godot 4.6 et lancer (F5). Scène principale : `scenes/fight_manager.tscn`.
  En ligne de commande (si Godot est installé) : `godot --path . ` ou vérification de parsing : `godot --headless --path . --quit`.

## Arborescence

```
project.godot            Config moteur + autoloads
scenes/                  Scènes .tscn (+ shader character.gdshader)
scripts/nodes/           Scripts attachés aux nœuds des scènes (fight_manager, player_selection, combat_ui, hand_manager, card_ui, card_pile, combatant, enemy, character)
scripts/autoload/        Singletons (fichiers event_bus, rng, card_database, enemy_database, character_database ; nœuds EventBus, Rng…)
scripts/resources/      Classes Resource de données (card_data, enemy_data, enemy_action, character_data) ; `effects/` : effect et ses sous-classes
resources/cards/        Instances .tres de cartes (ex. pistol.tres)
resources/enemies/      Instances .tres d'ennemis (ex. goblin.tres)
resources/characters/   Instances .tres de personnages jouables (brain, muscle, driver)
sprite/                  Assets graphiques : nos images (snake_case) + pack craftpix « desert enemy » (placeholder tiers, noms d'origine conservés)
addons/gut/              Addon GUT (tests), copie de la version officielle : ne pas modifier
test/unit/               Tests unitaires GUT (une classe ou un autoload par fichier)
test/integration/        Tests d'intégration GUT (combat complet, fight_manager.tscn)
.gutconfig.json          Configuration de GUT (ligne de commande et panneau de l'éditeur)
gdlintrc                 Configuration de gdlint (addons/ exclu)
.github/workflows/ci.yml CI GitHub Actions (style + tests GUT)
```

## Tests

- **Lancer les tests** : dans l'éditeur, panneau **GUT** (en bas) → *Run All*. En ligne de commande : `godot --headless --path . -s addons/gut/gut_cmdln.gd` (code de sortie 0 si tout passe, 1 sinon).
- **Écrire un test** : un fichier `test_<sujet>.gd` dans `test/unit/` (une classe isolée) ou `test/integration/` (scène complète), qui `extends GutTest` ; chaque fonction `test_...()` est un test. Nœuds créés avec `add_child_autofree()` (libérés après chaque test). Les autoloads (`Rng`, bases de données, `EventBus`) sont disponibles comme en jeu.
- **Combattants** : instancier `character.tscn` (les labels `$HP/HPLabel` et `$ShieldLabel` sont obligatoires) puis `init_character()` avec une `CharacterData.new()`.
- **Combat complet** (`test_fight.gd`) : instancier `fight_manager.tscn` **en branchant `fight_end`** (sinon la fin du combat ferme le jeu, donc les tests), fixer la graine (`Rng.start_run()`), puis simuler les clics en émettant les signaux de l'`EventBus` ; attendre avec `wait_process_frames()` / `wait_seconds()` (délais `ENEMY_ACTION_DELAY`, `END_FIGHT_DELAY`).
- **Erreurs attendues** : un `push_error` voulu se vérifie avec `assert_push_error("texte")`, sinon GUT le compte comme un échec.


## Architecture

### Arbre de scènes du combat
```
FightManager (Node2D, fight_manager.gd, class_name FightManager)  ← scène principale, orchestre le combat
├── UI (CanvasLayer)     ← toute l'interface, dessinée au-dessus du monde, ancrée sur l'écran
│   ├── CombatUI (Control plein écran, combat_ui.gd, class_name CombatUI ; mouse_filter Ignore)
│   │   ├── EndTurnButton
│   │   ├── HandManager (HBoxContainer, hand_manager.gd)  ← contient les CardUI
│   │   ├── EnergyLabel      ← « Énergie : disponibles / vivants », via CombatUI.update_energy()
│   │   ├── DrawPile    (Control, card_pile.gd)  pioche face cachée, en bas à gauche
│   │   ├── DiscardPile (Control, card_pile.gd)  défausse face cachée, en bas à droite (au-dessus du bouton)
│   │   └── SelectionHint (Label)  message rouge non bloquant, en haut au centre, via CombatUI.set_selection_hint()
│   └── EndFightLabel  ← résultat (« VICTOIRE » / « DÉFAITE »), plein écran et centré, au-dessus de CombatUI
├── EnemyContainer      ← instances de enemy.tscn (Enemy hérite de Combatant)
├── CharacterContainer  ← instances de character.tscn (une par CharacterData de l'équipe ; Character hérite de Combatant)
├── EnemySpawnPoints (5) / CharacterSpawnPoints (3)
├── CharacterSelectedPin   ← modèle caché, dupliqué pour chaque personnage sélectionné
└── PlayerSelection (Node, player_selection.gd)  ← carte + personnages sélectionnés, pins, message d'aide
```
Le monde (combattants, pins, fond) reste sous le `Node2D` ; l'interface est sous le `CanvasLayer` `UI`, dont les `Control` s'ancrent sur la taille de l'écran (pas de largeur en dur). Les `Control` plein écran (`CombatUI`, `EndFightLabel`) ont `mouse_filter = Ignore` pour laisser passer les clics vers les `Area2D` des combattants.

### Arbre de la main de jeu
```
HandManager (HBoxContainer « Hand », hand_manager.gd, scenes/hand_manager.tscn)
│   alignment = center ; placé dans le tiers bas de l'écran par CombatUI
│   class_name HandManager ; CombatUI y accède par sa variable `hand`
│   signal sort_children → _on_sort_children() → card.on_hand_sorted() sur chaque carte
│   draw_pile / discard_pile : Array[CardData] (données, pas de nœuds)
└── Card × N (Control, card_ui.gd, scenes/card_ui.tscn)  ← instanciées par draw_card()
    ├── CardBase         (TextureRect)  fond de carte (s_l400.jpg)
    ├── CostBaseSprite    (TextureRect)  pastille de coût (mana.png)
    ├── ValueBaseSprite   (TextureRect)  pastille de valeur (mana.png)
    ├── CardImage         (TextureRect)  ← CardData.texture (web_700.png par défaut)
    ├── CostLabel         (Label)        ← CardData.cost_value (centré sur sa pastille, sans retour à la ligne)
    ├── CardLabel         (Label)        ← CardData.name
    ├── ValueLabel        (Label)        ← CardData.get_display_value() (idem)
    └── CardDescription   (Label)        ← CardData.description
```

**`hand_manager.gd`**
- `setup_deck(deck_id)` : remplit `draw_pile` avec `CardDatabase.get_deck(deck_id)`, la mélange (`Rng.shuffle()`) et vide la défausse. Appelé par `FightManager._ready()` avec `deck_id` (`"starter"`) (provisoire : le deck viendra du `World_Manager`, voir « Architecture prévue »).
- `draw_card() -> bool` : prend la carte du dessus de la pioche, instancie `card_ui.tscn`, l'ajoute à la main et recalcule l'espacement. Pioche vide → la défausse est remélangée dans la pioche. Renvoie `false` si pioche et défausse sont vides.
- `_on_card_played(card_data)` (sur le signal `played` de chaque carte, connecté dans `draw_card()`) : ajoute la carte jouée à la défausse.
- `show_selected(card)` (appelé par `FightManager` sur `PlayerSelection.card_changed`) : appelle `set_selected()` sur chaque carte de la main (`true` pour la carte donnée, `false` pour les autres ; `null` = aucune).
- **La main n'a pas de liste propre** : ce sont les nœuds `Card` enfants du `HandManager`. Une carte jouée se détruit elle-même (`queue_free()` dans `Card.execute_card()`) et sort donc de la main automatiquement ; seule sa `CardData` part dans la défausse.
- `_on_child_exiting_tree()` (signal `child_exiting_tree`) : quand une carte quitte la main, relance `_update_separation()` en différé (la carte est encore comptée au moment du signal).
- `_update_separation()` : si la largeur totale des cartes dépasse `max_width_ratio` (2/3, `@export`) de la largeur du viewport, applique une séparation négative pour les faire se chevaucher ; sinon `default_separation` (4 px, `@export`). La largeur d'une carte est mesurée une seule fois par `_get_card_width()` (instance temporaire aussitôt libérée), puis mise en cache.
- `_on_sort_children()` : à chaque réagencement du conteneur, appelle `on_hand_sorted()` sur chaque carte pour qu'elle mémorise sa position de repos.

**`card_pile.gd` (classe `CardPile`)** : affichage d'une pile face cachée (pioche ou défausse). `set_count(n)` dessine jusqu'à `max_layers` couches décalées de `layer_offset` pour donner du volume, un contour estompé si la pile est vide, et un label « Pioche : n ». Le dos de carte est un placeholder (`Panel` + `StyleBoxFlat`, couleurs exportées), construit par code. `CombatUI` met les deux piles à jour sur le signal `HandManager.piles_changed`, émis à chaque `setup_deck()`, `draw_card()` et carte défaussée.

**`card_ui.gd` (classe `Card`)** : comportement d'une carte dans la main.
- `on_hand_sorted()` (appelé par la main) → mémorise `x_position_base` / `y_position_base` (position de repos), sauf pendant la sélection (carte hors de la main). Si la main l'a déplacée (une carte est sortie ou revenue, l'espacement a changé), elle repart de sa position affichée à l'image précédente (`_displayed_position`, mémorisée dans `_process()` hors sélection) et **glisse** vers sa nouvelle place au lieu de s'y téléporter ; une carte qui vient d'être piochée (`_has_rest_position` faux) apparaît directement à sa place. Si elle est survolée (`is_hovered`) ou en cours d'animation, elle relance aussi son animation vers la nouvelle position (`_animate_to_rest()`) : sinon son tween, qui visait l'ancienne position, écraserait le rangement de la main.
- Pivot au centre (`set_pivot_offset_ratio(0.5, 0.5)` dans `init_card()`) : survol et sélection agrandissent la carte autour de son centre.
- `_animate_to(scale, position)` : **un seul tween à la fois**, le précédent est arrêté (`kill()`).
- Survol (`mouse_entered/exited`) → met à jour `is_hovered` (même pendant la sélection) puis `_animate_to_rest()` : échelle `hover_scale` et hauteur `hover_up` si survolée, `z_index` à `HOVER_Z_INDEX` (10).
- Clic gauche (action `select`, dans `gui_input`) → `EventBus.card_pressed`.
- `set_selected(selected)` (appelé par la main, ignoré une fois la carte jouée : `is_played`) → la carte sélectionnée sort de la main (`top_level = true`, le `HBoxContainer` ne la place plus et les autres cartes se resserrent), passe au premier plan (`z_index` à `SELECTED_Z_INDEX`, 100) et rejoint le **centre de l'écran** (calculé depuis `get_viewport_rect()`), agrandie à `selected_scale`. Désélectionnée, elle repasse dans la main (`top_level = false`), attend le `sort_children` de la main puis s'anime vers sa nouvelle position de repos. `position` est convertie entre le repère de la main et celui de l'écran (pas `global_position`, faussé par l'échelle autour du pivot).
- `execute_card(caster, mobilized, targets)` (tous `Combatant`) → appelle `effect.execute(caster, mobilized, targets)` pour chaque effet de `data.effects`, dans l'ordre (chaque effet choisit ses destinataires) ; passe `is_played` à `true`, émet son signal `played(data)` (→ défausse), puis `queue_free()`.

### Autoloads (singletons)
- **`EventBus`** : bus de signaux global, réservé aux **événements d'entrée** du joueur émis loin de `FightManager` qui les traite : `card_pressed`, `character_pressed` (clic gauche), `character_deselect_pressed` (clic droit), `enemy_pressed`, `end_turn_pressed`. Un signal décrit ce qui s'est passé, jamais un ordre. Le reste suit « appeler vers le bas, signaler vers le haut » : un parent appelle ses enfants (`HandManager.show_selected()`, `card.on_hand_sorted()`), un enfant émet ses propres signaux (`Card.played`, `HandManager.piles_changed`, `PlayerSelection.changed`).
- **`Rng`** : générateur aléatoire central avec graine (`RandomNumberGenerator`). **Tout le hasard passe par lui** : `Rng.randi_range()`, `Rng.pick(array)`, `Rng.shuffle(array)` (Fisher-Yates) ; jamais `randi()`, `randi_range()` ni `Array.shuffle()`, qui utilisent le générateur global. La graine est tirée au hasard au lancement et affichée (« Graine de la partie : N ») ; pour rejouer une partie : `godot --path . -- --seed=N`. `start_run(seed)` (null = aléatoire) sera appelé par le `World_Manager` à chaque partie. Utilisé pour le mélange de la pioche (`HandManager`) et la cible des ennemis (`FightManager._plan_enemy_targets()`, et `_play_enemy_turn()` si la cible annoncée est morte).
- **Bases de données** (`CardDatabase`, `EnemyDatabase`, `CharacterDatabase`) : même structure. Une liste constante de ressources (`CARD_LIST`, `ENEMY_LIST`, `CHARACTER_LIST`, en `preload`) est indexée au démarrage dans un dictionnaire typé (`cards: Dictionary[String, CardData]`, `enemies`, `characters`) **par l'`id` de chaque ressource** : la clé n'est jamais recopiée à la main. Un id vide ou en double déclenche un `push_error`. Puis `_validate()` vérifie le contenu et signale chaque problème par un `push_error` (visible dans le débogueur) au lieu d'un plantage en plein combat. Toute recherche d'un id inconnu fait aussi un `push_error`.
  - **`CardDatabase`** : `get_card(id)` ; decks de départ `STARTER_DECKS` (liste d'ids, une entrée par exemplaire), via `get_deck(id)`. Seul le deck `"starter"` existe (10 `pistol`). Validation : coût ≥ 1, au moins un effet, aucun effet vide, decks sans carte inconnue.
  - **`EnemyDatabase`** : rencontres `ENCOUNTER_GROUPS` via `get_encounter(id)`. Seul `goblin` existe : il remplit toutes les rencontres en attendant d'autres ennemis. Validation : PV max ≥ 1, au moins une action, chaque action avec au moins un effet et aucun effet vide, rencontres de 1 à `MAX_ENEMIES_PER_ENCOUNTER` (5, les points d'apparition) ennemis connus.
  - **`CharacterDatabase`** : `get_character(id)` ; équipes `TEAMS` via `get_team(id)`. Équipe `"starter"` : `brain`, `muscle`, `driver`. Validation : PV max ≥ 1, équipes de 1 à `MAX_TEAM_SIZE` (3, les points d'apparition) personnages connus, sans doublon. Déclaré dans `project.godot` par chemin (`res://…`), comme `Rng` : l'éditeur pourra le remplacer par un uid.

### Données (pattern Resource)
Le contenu du jeu est défini en **données**, pas en code :
- `CardData` : `id`, `name`, `description`, `cost_value` (= nombre de personnages à mobiliser, 1 par défaut), `target_type` (`ENEMY` par défaut, `ALL_ENEMIES`, `SELF`, `ALLY`, `ALL_ALLIES` : décide du clic qui joue la carte ; nouvelles valeurs toujours ajoutées **à la fin** de l'enum, car les `.tres` stockent l'entier), `texture`, `effects: Array[Effect]` ; `get_display_value()` renvoie la `value` du premier effet (valeur affichée sur la carte).
- `EnemyData` : `id`, `name`, `max_hp`, `texture` (null = sprite par défaut d'`enemy.tscn`, même règle que `CharacterData`), `possible_actions: Array[EnemyAction]` (une action par tour ; la cible de ses effets `TARGET` est un personnage vivant tiré au hasard et annoncé à l'avance, voir « Intention ennemie ») ; `get_next_action(turn_number)` fait tourner les actions en boucle (tour 0 → première action).
- `EnemyAction` (`scripts/resources/enemy_action.gd`) : `effects: Array[Effect]`, appliqués dans l'ordre comme ceux d'une carte (« Attaque 6 + Défense 4 »), avec l'ennemi comme lanceur et mobilisé et le personnage annoncé comme cible. `execute(source, target)` (target null si aucun effet ne vise personne), `needs_target()` (au moins un effet `TARGET`), `describe(source)` (descriptions des effets jointes par « + »), `get_icon()` (icône du premier effet qui en a une). Dans un `.tres` d'ennemi, chaque action est une sous-ressource `EnemyAction` qui contient ses effets en sous-ressources. `Enemy.plan_next_turn()` lit l'action à l'index `turn_count` puis l'incrémente.
- `CharacterData` : `id`, `name`, `max_hp`, `texture` (null = sprite par défaut de `character.tscn`). Calquée sur `EnemyData`, sans `possible_actions` / `get_next_action()` : un personnage agit par les cartes du deck commun. `Character.init_character(data)` l'applique au nœud.
- **Intention ennemie** : `Enemy` affiche au-dessus de lui l'action prévue au prochain tour (« Attaque 10 », « Défense 5 », « Bonus d'attaque +2 »…, dégâts modificateur compris ; plusieurs effets joints par « + ») et son `icon` si elle en a une, suivie du **personnage visé** (« Attaque 10 → Le Cerveau »). Les nœuds `IntentIcon` / `IntentLabel` sont dans `enemy.tscn` ; mis à jour à chaque `plan_next_turn()`, buff/debuff et changement de cible.
- **Cible annoncée** : `Enemy.plan_next_turn()` choisit l'action et efface la cible (`planned_target = null`) ; `FightManager._plan_enemy_targets()`, appelé en fin de `_ready()` et dans `_start_player_turn()`, tire pour chaque ennemi dont l'action vise quelqu'un (`Enemy.needs_target()`, c'est-à-dire un effet `TARGET` : `Effect.needs_target()`) un personnage vivant via `Rng.pick()`, et l'annonce avec `set_planned_target()`. L'ennemi écoute le signal `died` de sa cible : si elle meurt, l'annonce est retirée, et `_play_enemy_turn()` tire alors une autre cible au moment d'agir. Les noms affichés viennent de `Combatant.get_display_name()` (redéfini par `Character` et `Enemy` : `data.name`).
- **Effets** (`scripts/resources/effects/`, pattern Strategy) : `Effect` (classe de base, `Resource`) porte `value`, `icon` et `recipient` ; chaque sous-classe redéfinit `apply(source, receiver)` et `describe(source)` (texte de l'intention ennemie) :
  - `DamageEffect` : `max(0, value + source.attack_modifier)` dégâts (`get_damage()`) ; défaut `TARGET` ;
  - `ShieldEffect` : `defend(value)` ; défaut `CASTER` ;
  - `BuffEffect` : `apply_buff(value)` ; défaut `CASTER` ;
  - `DebuffEffect` : `apply_debuff(value)` ; défaut `TARGET`.
  `recipient` (enum `Effect.Recipient`) choisit qui reçoit l'effet : `TARGET` (les cibles de la carte), `CASTER` (le lanceur), `MOBILIZED` (tous les personnages mobilisés ; pour un ennemi, lui-même) ou `DEFAULT` (le défaut de la sous-classe, via `_default_recipient()`). `DEFAULT` existe parce que Godot n'écrit pas dans le `.tres` une valeur égale au défaut du script : un défaut changé dans `_init()` serait perdu au rechargement. `execute(caster, mobilized, targets)` applique l'effet à chaque destinataire (`get_receivers()`) encore en vie.

**Classe de base `Combatant`** (`scripts/nodes/combatant.gd`, `extends Node2D`) : `Character` et `Enemy` en héritent. Elle porte `max_hp`, `current_hp`, `current_shield`, `attack_modifier`, `is_alive` et les méthodes appelées par les effets (`Effect.apply()`) : `take_damage`, `defend`, `reset_shield`, `apply_buff`, `apply_debuff`. `setup_stats(max_hp)` initialise le tout (appelé par `init_character` / `init_enemy`).
- **Signaux, pas d'affichage dans la logique** : `hp_changed(current_hp, max_hp)`, `shield_changed(current_shield)`, `attack_modifier_changed(attack_modifier)`, `died(combatant)`. `Combatant._ready()` branche les deux premiers sur `$HP/HPLabel` (le nombre de PV seul) et `$ShieldLabel` : ces deux nœuds sont donc obligatoires dans toute scène de combattant. `Enemy` se branche sur `attack_modifier_changed` pour mettre à jour son intention. Une sous-classe qui redéfinit `_ready()` doit appeler `super()`.
- **Mort** : `take_damage` bloque les PV à 0 et appelle `_die()` : `is_alive = false`, `died` émis une seule fois, puis `queue_free()` (le combattant disparaît du plateau). Pour savoir qui est vivant, tester `is_alive` (jamais `is_queued_for_deletion()`) : c'est ce que font `FightManager._get_alive_characters()` / `_get_alive_enemies()`.
- `Character` ajoute `available` et `set_available(bool)` (qui grise le sprite via le shader) ; `Enemy` ajoute l'intention, la cible annoncée (`planned_target`, `set_planned_target()`, `needs_target()`) et `execute_turn(target: Combatant)`.

**Bouclier** : `current_shield` (personnages et ennemis) absorbe les dégâts avant les PV ; `defend()` l'augmente. Le bouclier des **personnages disparaît au début de chaque tour du joueur** (`Character.reset_shield()`, appelé par `FightManager._start_player_turn()` après le tour ennemi) : un bouclier posé pendant le tour du joueur protège donc pendant le tour ennemi qui suit. Symétriquement, le bouclier d'un **ennemi disparaît au début de son tour** (`Enemy.reset_shield()`, appelé au début d'`Enemy.execute_turn()`, avant son action) : un bouclier posé par un ennemi protège pendant le tour du joueur qui suit. Il est affiché en bleu sous chaque combattant (nœud `ShieldLabel` de `character.tscn` / `enemy.tscn`, « Bouclier : N », mis à jour sur le signal `shield_changed`).

**Buffs / debuffs** : chaque combattant a un `attack_modifier` propre à son instance (jamais stocké dans la ressource `EnemyData`, partagée entre ennemis du même type). `apply_buff` l'augmente, `apply_debuff` le diminue ; il reste actif tout le combat. Un `DamageEffect` inflige `max(0, value + source.attack_modifier)`.

### Machine à états du combat
`FightManager.state` (enum `CombatState`) : `PLAYER_TURN` → `ENEMY_TURN` → `PLAYER_TURN`…, ou `VICTORY` / `DEFEAT` (terminaux). Tout changement passe par `_set_state()`, qui refuse de quitter un état terminal (`push_warning`) et n'active le bouton « Fin de tour » qu'en `PLAYER_TURN` (`CombatUI.set_end_turn_enabled()`). `_ready()` se termine par `_set_state(PLAYER_TURN)` pour aligner l'interface sur l'état. Hors de `PLAYER_TURN`, les clics sur carte, personnage, ennemi et le bouton de fin de tour sont ignorés. Le code de `FightManager` est rangé par sections : apparition (`_spawn_enemies()`, `_spawn_team()`), combattants vivants, interface, actions du joueur, tours (`_play_enemy_turn()`, `_start_player_turn()`, `_refill_hand()`), états et fin de combat. Constantes : `HAND_SIZE` (5), `ENEMY_ACTION_DELAY` (0,5 s), `END_FIGHT_DELAY` (1 s). `_test_end_fight() -> bool` compte les combattants **vivants** (`_get_alive_characters()` / `_get_alive_enemies()`), passe en `VICTORY` / `DEFEAT` puis `_finish_fight()` attend `END_FIGHT_DELAY` (1 s) et émet `fight_end(result: CombatState)` ; si aucun nœud n'est connecté à ce signal (combat lancé seul, sans `World_Manager`), le jeu se ferme (`get_tree().quit()`) ; elle renvoie `true` si le combat est terminé (y compris s'il l'était déjà).

### Sélection du joueur (`PlayerSelection`)
Nœud enfant de `FightManager` qui ne connaît ni l'état du combat ni l'interface : `FightManager` décide quand la sélection est permise et affiche le message. Il porte `card` (carte sélectionnée), `characters` (personnages mobilisés, dans l'ordre : le premier est le lanceur, `get_caster()`) et un pin par personnage (copie de `pin_template` = `CharacterSelectedPin`, décalée de `pin_offset`). Méthodes : `toggle_card()`, `set_card()`, `toggle_character()`, `remove_character()` (clic droit), `clear_characters()`, `clear()`, `is_card_playable()` (exactement `cost_value` personnages vivants et disponibles), `is_target_click(character)` (ce clic joue-t-il la carte ? cartes `SELF`, `ALLY`, `ALL_ALLIES`), `get_hint(available)`. Signaux : `changed` (→ `FightManager._update_selection_hint()`) et `card_changed(card)`.

### Flux d'un tour
1. Clic sur une carte → `EventBus.card_pressed` → `FightManager` appelle `selection.toggle_card()` ; `card_changed` → `HandManager.show_selected()` (les cartes s'animent).
2. Clic gauche sur un personnage → `character_pressed` → s'il est la cible d'une carte prête (`selection.is_target_click()`), la carte se joue (étape 3) ; sinon, s'il est **disponible**, `selection.toggle_character()` l'ajoute à la sélection (ou l'en retire s'il y était déjà) et un pin s'affiche au-dessus de lui. **Clic droit** → `character_deselect_pressed` → `selection.remove_character()` : il quitte la sélection (seul moyen de retirer un personnage quand le clic gauche sert à choisir une cible alliée). Un personnage mort ne réagit plus aux clics ; un personnage déjà mobilisé ce tour ne peut plus payer, mais reste ciblable par une carte alliée.
3. La carte se joue quand elle est **jouable** (`_is_card_playable()` : **exactement `cost_value`** personnages disponibles sélectionnés), par un clic qui dépend de son `target_type` :
   - `ENEMY` : clic sur un ennemi (`enemy_pressed`) → cible = cet ennemi ;
   - `ALL_ENEMIES` : clic sur n'importe quel ennemi → cibles = tous les ennemis vivants ;
   - `SELF` : clic sur le lanceur (premier sélectionné) → cible = le lanceur. Ce clic joue la carte au lieu de désélectionner le personnage ; un clic sur un ennemi est ignoré.
   - `ALLY` : clic sur n'importe quel personnage vivant (mobilisé ou non, sélectionné ou non) → cible = ce personnage ;
   - `ALL_ALLIES` : clic sur n'importe quel personnage vivant → cibles = toute l'équipe vivante.
   Pour ces trois types, `FightManager._get_ally_targets()` construit la liste des cibles. Les cibles ne sont pas mobilisées : seuls les personnages sélectionnés le sont.
   `_play_selected_card(targets)` : la sélection est vidée, tous les personnages mobilisés deviennent indisponibles, l'énergie est mise à jour, puis `card.execute_card(premier_sélectionné, mobilisés, targets)` (le premier sélectionné est le lanceur), test de fin de combat. Sinon, rien ne se passe.
   - **Message d'aide** : tant qu'une carte est sélectionnée et que le nombre de personnages ne correspond pas à son coût, `PlayerSelection.get_hint()` calcule et `FightManager._update_selection_hint()` affiche en rouge, en haut au centre, « Sélectionnez encore N personnage(s)… », « Trop de personnages : retirez-en N (clic droit)… » ou « Pas assez de personnages disponibles… » ; quand la sélection est complète, pour une carte qui vise un personnage (`_get_target_hint()`) : « Cliquez sur <lanceur> pour jouer… » (`SELF`), « Cliquez sur le personnage à cibler… » (`ALLY`), « Cliquez sur un personnage pour jouer … sur toute l'équipe » (`ALL_ALLIES`). Le message disparaît dès que le compte est bon ou que la carte est désélectionnée. Il est recalculé à chaque sélection/désélection de carte ou de personnage.
4. Bouton fin de tour → `end_turn_pressed` → passage en `ENEMY_TURN` (bouton grisé, clics ignorés) → sélection vidée → `_play_enemy_turn()` (chaque ennemi perd son bouclier puis joue son action sur la cible annoncée, ou sur un autre personnage vivant tiré au hasard si elle est morte, 0,5 s entre chaque ; la boucle s'arrête si toute l'équipe est morte), test de fin de combat (en cas de défaite, on s'arrête là), puis `_start_player_turn()` : main re-complétée à `HAND_SIZE` depuis la pioche, personnages réactivés et boucliers des personnages remis à zéro, nouvelles cibles ennemies tirées et annoncées (`_plan_enemy_targets()`), énergie mise à jour, retour en `PLAYER_TURN`.

### Ajouter du contenu
- **Nouvelle carte** : créer un `.tres` de type `CardData` dans `resources/cards/` avec un **`id` unique en snake_case** (avec ses effets en sous-ressources, chacun avec son `recipient`, et son `target_type`), l'ajouter à `CardDatabase.CARD_LIST`, puis à des decks de `STARTER_DECKS`. Lancer le jeu : `_validate()` signale les oublis.
- **Nouvel ennemi** : créer un `.tres` `EnemyData` dans `resources/enemies/` avec un `id` unique et ses actions (`EnemyAction`, chacune avec un ou plusieurs effets), l'ajouter à `EnemyDatabase.ENEMY_LIST`, puis le référencer dans `ENCOUNTER_GROUPS`.
- **Nouveau personnage** : créer un `.tres` `CharacterData` dans `resources/characters/` avec un `id` unique, l'ajouter à `CharacterDatabase.CHARACTER_LIST`, puis à une équipe de `TEAMS`.
- **Hasard** : toujours via l'autoload `Rng` (voir ci-dessus), pour que la graine rende la partie reproductible.
- **Nouvel effet** : créer une sous-classe d'`Effect` dans `scripts/resources/effects/` qui redéfinit `apply()`, `describe()` et, si besoin, `_default_recipient()`. Si l'effet demande une nouvelle capacité aux combattants, l'ajouter dans `Combatant`.

## Conventions

- Langue : commentaires et messages de commit **en français** ; identifiants de code en anglais.
- **Textes affichés en français, via `tr()`** (préparation d'une traduction) : tout texte construit par le code passe par `tr()` (`tr("Bouclier : %d") % n`, la mise en forme **après** `tr()`). Les textes des données (`name`, `description` des `.tres`) sont écrits en français et servent de clés : un `Label` qui les affiche tels quels les traduit tout seul (traduction automatique des `Control`) ; insérés dans une phrase, ils passent par `tr()` (`tr(card.data.name)`, `get_display_name()`). Les textes des scènes (« Fin de tour ») sont traduits automatiquement par leur nœud. Les messages pour le développeur (`push_error`, `push_warning`, `print`) ne sont pas traduits. Aucune traduction n'est encore chargée : `tr()` renvoie le texte français. Pour traduire plus tard : générer un fichier `.pot` (Projet → Paramètres du projet → Localisation → POT), le traduire, l'ajouter aux traductions du projet. `test_translation.gd` vérifie le branchement avec une traduction anglaise de test.
- Nommage (guide de style GDScript) : `class_name` et **noms de nœuds** en PascalCase (`EnemySpawnPoint1`, `EndFightLabel`) ; fonctions, variables et propriétés exportées en `snake_case` ; constantes en MAJUSCULES. **Fichiers et dossiers en snake_case** : un script porte le nom de sa classe (`fight_manager.gd` ↔ `class_name FightManager`), une scène celui de son script racine (`fight_manager.tscn`), une ressource celui de son `id` (`goblin.tres` ↔ `id = "goblin"`). Exceptions : le code et les assets tiers (`addons/`, pack craftpix dans `sprite/`), laissés tels quels.
- **Pas de nombre magique** : une valeur de réglage devient un `@export` (à ajuster dans l'inspecteur) ou une `const` nommée en MAJUSCULES ; un nœud fixe se place dans la scène plutôt que d'être créé par code.
- **Typage statique obligatoire** (`var x: int`, `-> void`, `Array[CardData]`, `Dictionary[String, CardData]`, variables de boucle sur un tableau non typé, retour des lambdas) : l'avertissement `untyped_declaration` est activé dans `project.godot` (section `[debug]`), l'éditeur signale tout oubli.
- **Entrées par l'Input Map** (`project.godot`, section `[input]`), jamais de bouton testé en dur : `select` (clic gauche) et `deselect` (clic droit), testées avec `event.is_action_pressed("select")`. Ajouter une action dans l'éditeur (Projet → Paramètres du projet → Contrôles) plutôt qu'à la main.
- Nœuds référencés par `@onready var ... = $Chemin` ; les signaux d'éditeur sont connectés dans les `.tscn` (`_on_<node>_<signal>`).
- Communication : « appeler vers le bas, signaler vers le haut » (un parent appelle les méthodes de ses enfants, un enfant émet des signaux que son parent écoute) ; **`EventBus`** seulement pour les événements d'entrée émis loin de celui qui les traite. Jamais de signal utilisé comme un ordre.
- Les fichiers `.uid` et `.import` sont versionnés : toujours les committer avec leur fichier source. Ne pas éditer à la main les `uid://` dans les `.tscn`/`.tres`.
- Préférer modifier les scènes `.tscn` via l'éditeur Godot ; une édition texte doit rester minimale et préserver les `uid`/`unique_id`.
- Rangement des scripts : `scripts/nodes/` pour les scripts attachés à des nœuds, `scripts/autoload/` pour les singletons, `scripts/resources/` pour les classes `Resource`. Pas de script directement à la racine de `scripts/`. Pour déplacer un script, déplacer aussi son `.gd.uid` et mettre à jour le `path` des `ext_resource` qui le référencent (ou le faire depuis l'éditeur Godot, qui s'en charge pour les scènes et ressources). **Attention, deux pièges** : l'éditeur ne met **pas** à jour les chemins écrits dans les scripts (`preload("res://...")`, chemins d'autoload dans `project.godot`) : les chercher avec `git grep "res://ancien"` ; et sous Windows, git ignore un changement de **casse seule** (`Enemy.gd` → `enemy.gd`) : renommer avec `git mv` en deux temps (`git mv Enemy.gd tmp.gd` puis `git mv tmp.gd enemy.gd`), sinon le dépôt garde l'ancien nom et la CI (Linux) échoue.
- **Style vérifié par les outils** : `gdformat` met en forme (indentation, espaces autour des opérateurs, **deux lignes vides entre les fonctions**, lignes de 100 caractères au plus) et `gdlint` vérifie les noms et **l'ordre des déclarations** du guide officiel : `signal`, `enum`, `const`, `@export var`, `var` publiques, `var _privées`, puis `@onready var`, puis les fonctions. Avant chaque commit, depuis la racine du projet : `gdformat scripts test` puis `gdlint .` (doit afficher « Success: no problems found ») ; `gdformat --check scripts test` vérifie sans modifier. Ne jamais lancer `gdformat` sur `addons/` (code tiers). **Sous Windows, `gdformat` réécrit les fichiers en CRLF** : `.gitattributes` les remet en LF au commit, mais la copie de travail reste en CRLF jusque-là (Git affiche un avertissement) ; pour la remettre en LF tout de suite : `git add` puis `git checkout -- <fichiers>`.
- **Fins de ligne LF** partout, imposées par `.gitattributes` (`* text=auto eol=lf`, images et `.psd` en binaire) et `.editorconfig` : indépendant du réglage `core.autocrlf` de la machine.
- Ne jamais versionner `.godot/` (cache de l'éditeur) ni les fichiers `*.tmp` (sauvegardes temporaires de l'éditeur) : ils sont dans `.gitignore`.

## Méthode de travail (préférences du propriétaire du projet)

- **Langue** : échanger en français. Le propriétaire est débutant avec Claude Code : expliquer les commandes git et Godot à lancer, une commande par bloc.
- **Branches** : une branche par lot de travail, créée depuis `main` à jour, avec un nom explicite (`fix/...`, `feat/...`). Jamais de commit direct sur `main`.
- **Commits** : **un commit par point traité**. Le message (en français) contient le problème, la **réflexion** (pourquoi cette solution, alternatives écartées, limites) et la liste des modifications. `CLAUDE.md` est mis à jour dans le même commit.
- **Choix de design** : ne pas trancher seul une règle de jeu (fin de tour, ciblage, équilibrage…). Proposer une recommandation, appliquer ce qui est demandé et signaler explicitement ce qui reste à décider.
- **Pull requests** : ne les créer que quand le propriétaire le demande. Description en français avec :
  - un tableau récapitulatif des points traités (criticité, point, **lien vers le commit** `https://github.com/BaptistePLAGNE/Project_Robbery/pull/<n>/commits/<sha>`, résumé) ;
  - une section « Choix faits, à valider » ;
  - une checklist « À vérifier dans Godot ».
  Mettre la description à jour quand de nouveaux commits arrivent. La CI doit être verte (Style et Tests GUT) avant la fusion. Fusion par **merge commit** (pas de squash) pour garder les commits et leurs liens.
- **Fichiers `.uid`** : Godot les génère à l'ouverture du projet. Quand un script est créé hors de l'éditeur : si la session a accès à Godot (session locale), elle lance elle-même l'import (`godot --headless --path . --import`), vérifie les `.uid` générés (et les `.tres` / `.tscn` / `project.godot` éventuellement réenregistrés) et les committe dans le même commit que le script. Sinon (session cloud sans Godot), le propriétaire ouvre Godot et les committe lui-même. Godot n'écrit pas les valeurs par défaut dans les `.tres` : une ligne qui disparaît pour cette raison est normale.
- **Changer de branche** : fermer Godot avant (`git switch`, `git pull`), sinon l'éditeur peut garder les anciennes versions en mémoire et les réenregistrer par-dessus.
- **Tester avant de présenter** : quand Godot est disponible en ligne de commande, lancer au minimum `godot --headless --path . --quit` (erreurs de script) puis les tests GUT (`godot --headless --path . -s addons/gut/gut_cmdln.gd`) et le style (`gdformat --check scripts test`, `gdlint .`) avant de présenter une modification ; ajouter ou adapter les tests concernés dans le même commit. Sous Windows, utiliser l'exécutable `Godot_v4.6.2-stable_win64_console.exe` (version 4.6.2, rangé dans le dossier `Desktop/Godot` du propriétaire), qui affiche la sortie dans le terminal. Le visuel (positions, animations) est vérifié par le propriétaire, ou par des captures d'écran faites depuis le jeu.

## Feuille de route et décisions en cours

**Ordre de travail décidé** (suite à l'audit complet de la base de code, avant tout ajout de contenu) :
1. **Accès à Godot** pour tester (session Claude Code locale sur le PC du propriétaire) : **fait**.
2. **Corrections P0** sur la branche `fix/audit-p0` (**fait**, fusionné) : verrou de tour via une **machine à états du combat** (`PLAYER_TURN`, `ENEMY_TURN`, `VICTORY`, `DEFEAT` : actions du joueur et bouton « Fin de tour » actifs seulement en `PLAYER_TURN`, plus aucune transition après `VICTORY` / `DEFEAT`), première action ennemie sautée, animations des cartes, fin de combat double, ciblage des cartes, réglages d'affichage.
3. **Architecture** (branche `refactor/architecture`, **fait**, fusionné) : classe de base `Combatant` (**fait**), effets extensibles (**fait**), découpage de `FightManager` (**fait**), EventBus (**fait**), RNG avec graine (**fait**), `CanvasLayer` (**fait**), bases de données (**fait**).
4. **Conventions et outillage**, en trois PR :
   - **Conventions dans le code** (branche `chore/conventions`, **fait**, fusionné) : `.gitattributes` (**fait**), code mort (**fait**), typage et avertissements (**fait**), nombres magiques (**fait**), noms de variables et de nœuds (**fait**).
   - **Outillage** (branche `chore/tooling`, **fait**, fusionné) : tests automatisés avec **GUT** (**fait**), `gdlint` / `gdformat` (**fait**), CI GitHub Actions (**fait**).
   - **Renommage des fichiers et dossiers en snake_case** (branche `chore/snake-case-files`, **fait**, fusionné) : fait avec `git mv` plutôt que dans l'éditeur (casse seule ignorée par git sous Windows, `preload` non mis à jour par l'éditeur) ; `Ressources/` devient `resources/` ; pack craftpix laissé tel quel.
5. **Mécaniques de combat** (branche `feat/combat-mechanics`, **fait**, PR à valider), sans contenu visible : vérifiées par les tests GUT.
   - Cible ennemie tirée et **annoncée à l'avance** dans l'intention (**fait**).
   - **Cible alliée** (`ALLY`, `ALL_ALLIES`) et **clic droit** pour retirer un personnage de la sélection (**fait**, avec les actions `select` / `deselect` de l'Input Map).
   - **Actions ennemies à plusieurs effets** (**fait** : ressource `EnemyAction`).
   - **Textes affichés en français, via `tr()`** (**fait**).
6. **`WorldManager`** : ressource `WorldData` par monde, deck du monde en `Array[CardData]` de copies, enchaînement des combats.
7. **Contenu** (cartes, ennemis, personnages) avec les visuels du propriétaire.

**Décisions prises :**
- Énergie = nombre de personnages à mobiliser ; une carte se joue avec **exactement** `cost_value` personnages, le premier sélectionné est le lanceur.
- Bouclier : celui des personnages disparaît au début du tour du joueur, celui des ennemis au début de leur tour.
- Buffs / debuffs : actifs tout le combat.
- Équipe de départ fixe de 3 braqueurs (`CharacterDatabase`, équipe `"starter"`).
- **Fichiers et dossiers en snake_case** (guide officiel Godot) ; `class_name` en PascalCase. Tests avec GUT.
- **Fin de tour** : la main est **complétée jusqu'à 5** cartes ; les cartes non jouées restent en main (règle actuelle conservée, pas de défausse de la main façon *Slay the Spire*).
- **Cible des ennemis** : tirée au hasard parmi les personnages vivants **au moment où l'ennemi planifie son action** (début du tour du joueur), et **affichée** avec l'intention (« Attaque 10 → Le Cerveau ») : le joueur peut protéger le personnage visé. Si la cible meurt avant l'action, l'ennemi en tire une autre au moment d'agir.
- **Cible alliée** : quand la sélection est complète (`cost_value` personnages), le clic suivant sur un personnage le désigne comme cible au lieu de le (dé)sélectionner (règle généralisée des cartes `SELF`) ; un **clic droit** sur un personnage le retire de la sélection.
- **Actions ennemies** : une action peut contenir **plusieurs effets** (« Attaque 6 + Bouclier 4 »), comme une carte.
- **Textes affichés** : **en français**, chacun passé par `tr()` pour préparer une traduction.
- **Deck** : appartient au **`WorldManager`**, avec un **deck de départ propre à chaque monde** (quelques cartes spécifiques par monde) ; ajouts, suppressions et **améliorations** au fil du monde. Représentation : **`Array[CardData]` de copies** (`duplicate()`), pour qu'une amélioration ne touche jamais la ressource `.tres` partagée. Le combat reçoit ce deck de son parent.
- **Mondes** : une **ressource `WorldData`** par monde (id, pays, deck de départ, rencontres, cartes spécifiques), répertoriée dans une `WorldDatabase`.
- **Rôles des personnages** : interchangeables pour l'instant ; une identité mécanique (carte réservée à un rôle…) sera décidée plus tard, après avoir joué.
- **Contenu et visuels** : ennemis, cartes et personnages seront conçus par le propriétaire avec leurs visuels. En attendant, **aucun contenu de test visible** : les nouvelles mécaniques sont vérifiées par les tests GUT uniquement.
- **Carte sélectionnée centrée** (validé, implémenté) : `top_level = true` pendant la sélection, centre calculé depuis la taille de l'écran (pas de nœud repère `SelectedCardAnchor` : inutile tant que le centre exact convient).

**Questions encore ouvertes :**
- Forme d'une **amélioration** de carte (valeurs augmentées, coût réduit, nouvel effet ?) et d'un **plateau** de monde (carte de nœuds façon *Slay the Spire* ?) : à décider avec le `WorldManager`.
- Texte des cartes : description écrite à la main (actuel) ou **générée à partir des effets** (évite qu'elle se désynchronise des valeurs, utile avec les améliorations).
- Nom de la ressource personnage : `CharacterData` choisi (convention anglaise) alors que le propriétaire avait proposé « PersonnageData » ; il a validé la PR sans demander de renommage.

## Points d'attention connus

Criticité notée de **1 à 5** (5 = le plus critique) :
- **5** : plantage ou blocage en jeu normal.
- **4** : plantage latent (dès qu'un contenu prévu est ajouté) ou corruption de données.
- **3** : comportement faux visible par le joueur, ou fuite de ressources.
- **2** : fonctionnalité incomplète, incohérence ou dette technique sans impact immédiat.
- **1** : cosmétique, propreté du code.

Liste triée par criticité décroissante. Retirer une ligne dès que le point est corrigé.

| Crit. | Point |
|:---:|---|
| 2 | **Cibles et affichage des effets** : `get_display_value()` ne reflète que le premier effet. |
| 1 | **Divers** : paramètre de shader `active` qui signifie « grisé » ; images placeholder d'origine inconnue (`s_l400.jpg`, `web_700.png`) à ne jamais publier dans une build. |
