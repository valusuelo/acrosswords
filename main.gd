extends Node3D
## Across Words — jogo de palavras cruzadas infinitas (Godot 4.7 / GDScript).
##
## Organizacao deste arquivo:
##   1. Constantes, paleta e estado
##   2. Inicializacao, idioma e banco de palavras
##   3. Regioes do tabuleiro (circulos do Diario) e dificuldade
##   4. Menu-tabuleiro e transicoes em onda
##   5. Inicio de partida e planejamento das etapas
##   6. Nucleo: selecao de ancora, previa, rascunhos, digitacao e confirmacao
##   7. Coletaveis, palavra-alvo e inimigos
##   8. Renderizacao (estado de cada casa -> BoardView)
##   9. Etapas do Diario, resultado, placares e compartilhamento
##  10. Interface (HUD, paineis, tutorial)
##  11. Entrada (toque, mouse, teclado) e camera
## Modulos auxiliares: scripts/board_view.gd (renderizacao em MultiMesh),
## scripts/stats_store.gd (placares), scripts/i18n.gd (textos PT/EN),
## scripts/tutorial_scene.gd (cards ilustrados do tutorial).

const BoardView := preload("res://scripts/board_view.gd")
const StatsStore := preload("res://scripts/stats_store.gd")
const I18n := preload("res://scripts/i18n.gd")
const TutorialScene := preload("res://scripts/tutorial_scene.gd")

# =============================================================================
# 1. CONSTANTES, PALETA E ESTADO
# =============================================================================
const GAP := 1.02
const ROW_GAP := 1.12
const CAMERA_BACK_OFFSET := 9.60
const CAMERA_PITCH := -69.0
const VISIBLE_RADIUS_X := 9
const VISIBLE_RADIUS_Y := 15
const WORD_TIME := 38.0
const INFINITE_MAP_TIME := 360.0
const ENERGY_MAX := 10
const ENERGY_PER_LEVEL := 2
const ENERGY_FINISH_BONUS := 25
const HINTS_PER_LEVEL := 3
const MAP_VISION_MOVES := 4
const CAMPAIGN_LEVELS := 5
const LEVEL_SAFE_RADIUS := 35
const LEVEL_INTRO_SECONDS := 3.6
const LEVEL_INTRO_HOLD_SECONDS := 1.0
const WORD_FLASH_DURATION := 0.40
const CHUNK := 7
const TARGET_FRAGMENTS := 3
const SITE_URL := "valusuelo.github.io/acrosswords"

const BG := Color("#111522")
const DECK := Color("#252b3d")
const BASE := Color("#4f5772")
const OUTER_TILE := Color("#2e3342")
const OUTER_SKIRT := Color("#242936")
const ACTIVE := Color("#999988")
const SELECTED := Color("#ffffe3")
const SOLVED := Color("#af9bcc")
const CURRENT_WORD := Color("#eadb91")
const CURRENT_WORD_SIDE := Color("#9a8749")
const CURRENT_LETTER := Color("#ffffe3")
const SIDE_EMPTY := Color("#30374d")
const SIDE_SOLVED := Color("#75658f")
const SIDE_ACTIVE := Color("#aaa48d")
const SIDE_PREVIEW := Color("#656557")
const SIDE_EXIT := Color("#2d6b24")
const EXIT_TOP := Color("#56aa35")
const TILE_LETTER := Color("#424242")
const GOLD := Color("#f4d787")
const RED := Color("#e97d9c")
const SUCCESS := Color("#67cf76")
const ERROR := Color("#e66a82")
const DANGER := Color("#d9415f")
const TEXT := Color("#e9eafa")
const TEXT_DIM := Color("#bfc8e8")
const PANEL := Color("#252b40")
const PANEL_EDGE := Color("#7886ad")
const KEY := Color("#343b55")

# Modos de tela
enum Mode { MENU, DAILY, INFINITE }
var mode: int = Mode.MENU
var practice: bool = false # Diario de treino (nao conta no placar)

# Modulos
var board: BoardView
var stats := StatsStore.new()
var lang: String = "pt"

# Estado do tabuleiro e das palavras
var words: Array[Dictionary] = []
var used: Dictionary = {}
var occupied_cache: Dictionary = {}
var solved_index: Dictionary = {} # Vector2i -> Array[int] (palavras resolvidas na casa)
var tile_state: Dictionary = {}
var pickups: Dictionary = {}
var generated_chunks: Dictionary = {}
var pending_delays: Dictionary = {} # Vector2i -> [atraso, duracao] da proxima transicao
var pending_destroy: Dictionary = {} # casas de palavras ja destruidas aguardando o golpe
var fading_letters: Dictionary = {}
var menu_actions: Dictionary = {} # indice da palavra -> acao do menu

# Pontuacao e recursos
var points: int = 0
var coins: int = 0
var crowns: int = 0
var energy: int = ENERGY_MAX
var combo: int = 0
## Pontos por cruzamento, multiplicados pelo contador de cruzamentos seguidos.
const CROSSING_POINTS: int = 50
## Duracao do pulo de ataque do inimigo (preparo, salto, impacto, volta).
const ENEMY_ATTACK_TIME: float = 1.32
var hints_remaining: int = HINTS_PER_LEVEL
var elapsed: float = 0.0
var stage_elapsed: float = 0.0
var time_penalty_banked: int = 0
var path_time: float = INFINITE_MAP_TIME
var map_vision_moves: int = 0
var game_over: bool = false
var run_stats: Dictionary = {}
var stage_records: Array[Dictionary] = []

# Diario
var level_mode: bool = false
var level_number: int = 1
var zones: Array[Dictionary] = [] # {center: Vector2i, radius: float}
var exit_cell := Vector2i(999999, 999999)
var level_route: Array[Vector2i] = []
var fixed_branch_answers: Dictionary = {}
var current_category: String = "GERAL"
var daily_seed: String = ""
var resume_saved_at: float = 0.0
var daily_day: int = -1 # dia local do desafio em jogo (hoje ou um Diario anterior)
var level_intro_remaining: float = 0.0
var level_intro_start_size: float = 18.0
var result_data: Dictionary = {}

# Infinito: palavra-alvo revelada por pergaminhos de dica
var target_word: Dictionary = {}
var target_fragments: int = 0
var run_seed: int = 0

# Inimigos: {kind, cell, node, body, letter, charged, phase}
var enemies: Array[Dictionary] = []

# Selecao e previa (nucleo da mecanica de ramificacao)
var preview: Dictionary = {}
var drafts: Dictionary = {}
var preview_parent: int = -1
var preview_anchor: int = -1
var preview_dir := Vector2i.ZERO
var preview_choices: Array[Dictionary] = []
var preview_choice_index: int = 0
var chosen: int = -1
var last_solved_word: int = -1
var preferred_branch_direction := Vector2i.ZERO
var last_navigation_arrow := Vector2i.ZERO
var typed_buffer: String = ""
var input_syncing: bool = false
var wave_origin := Vector2i.ZERO
var wave_started_at: float = 0.0

# Camera e visibilidade
var camera: Camera3D
var camera_target := Vector3(0, 25, CAMERA_BACK_OFFSET)
var camera_pan_offset := Vector2.ZERO
var camera_zoom_factor: float = 1.0
var camera_size_override: float = -1.0
var visible_origin := Vector2i(999999, 999999)
var visible_radius := Vector2i(-1, -1)
var visible_view_size := Vector2.ZERO
var emerge_origin := Vector2i.ZERO
var emerge_until: float = -1.0
var transition_busy: bool = false
var clock: float = 0.0
var menu_idle_timer: float = 2.0

# Gestos
var pointer_start := Vector2.ZERO
var pointer_cell := Vector2i.ZERO
var pointer_down: bool = false
var pointer_dragged: bool = false
var panning_board: bool = false
var pan_last_screen := Vector2.ZERO
var gesture_cursor := Vector2.ZERO
var active_touches: Dictionary = {}
var pinch_last_distance: float = 0.0
var suppress_touch_until_release: bool = false
var hud_gesture_fade: bool = false
var hud_restore_delay: float = 0.0
const HUD_IDLE_ALPHA := 0.94
const HUD_GESTURE_ALPHA := 0.10

# Banco de palavras
var word_bank: Array[Dictionary] = []
var words_by_initial: Dictionary = {}
var rng := RandomNumberGenerator.new()
var game_font: FontVariation

# Interface
var ui: Control
var hud_top: PanelContainer
var hud_bottom: PanelContainer
var hud_keyboard: VBoxContainer
var header_buttons: HBoxContainer
var restart_button: Button
var menu_button: Button
var time_label: Label
var stage_label: Label
var energy_label: Label
var score_label: Label
var clue_label: Label
var next_clue_button: Button
var hint_count_label: Label
var target_panel: PanelContainer
var target_label: Label
var target_pips: HBoxContainer
var confirm_button: Button
var message_label: Label
var entry: LineEdit
var toast_label: Label
var menu_ui: Control
var menu_card_title: Label
var menu_card_body: Label
var menu_card_button: Button
var menu_archive_button: Button
var menu_footer: Control
var overlay_layer: CanvasLayer
var dim: ColorRect
var pause_panel: PanelContainer
var pause_stats: Label
var pause_warning: Label
var result_panel: PanelContainer
var result_box: VBoxContainer
var result_peek_button: Button
var tutorial_panel: PanelContainer
var tutorial_scene: Control
var tutorial_title: Label
var tutorial_body: Label
var tutorial_dots: HBoxContainer
var tutorial_index: int = 0
var tutorial_swipe_start: float = 0.0
var tutorial_then: Callable = Callable()
var stats_panel: PanelContainer
var stats_box: VBoxContainer
var countdown_labels: Array[Label] = []

# =============================================================================
# 2. INICIALIZACAO, IDIOMA E BANCO DE PALAVRAS
# =============================================================================
func _ready() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	rng.randomize()
	var chunky := FontVariation.new()
	chunky.base_font = ThemeDB.fallback_font
	chunky.variation_embolden = 1.0
	game_font = chunky
	stats.load_data()
	lang = String(stats.get_setting("lang", _detect_language()))
	stats.resolve_abandoned("pt")
	stats.resolve_abandoned("en")
	_load_word_bank()
	_make_world()
	_make_ui()
	get_viewport().size_changed.connect(_layout_hud)
	_layout_hud()
	_show_menu(false)

func T(key: String) -> String:
	return I18n.text(lang, key)

func _load_word_bank() -> void:
	word_bank.clear()
	words_by_initial.clear()
	var path: String = "res://data/words.json" if lang == "pt" else "res://data/words_en.json"
	var file := FileAccess.open(path, FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary and parsed.has("words") and parsed["words"] is Array:
			for record in parsed["words"]:
				if not record is Dictionary:
					continue
				var answer: String = String(record.get("answer", "")).to_upper()
				var clue: String = String(record.get("clue", "")).strip_edges()
				if answer.length() < 2 or clue.is_empty():
					continue
				# Variantes no plural, marcadas com "(pl.)", nao sao candidatas.
				if clue.to_lower().ends_with("(pl.)"):
					continue
				var valid: bool = true
				for letter in answer:
					if letter < "A" or letter > "Z":
						valid = false
						break
				if not valid:
					continue
				word_bank.append({
					"answer": answer, "clue": clue,
					"category": String(record.get("category", "GERAL")),
					"difficulty": clampi(int(record.get("difficulty", 1)), 1, 3)
				})
	for item in word_bank:
		var initial: String = String(item["answer"]).substr(0, 1)
		if not words_by_initial.has(initial):
			words_by_initial[initial] = []
		words_by_initial[initial].append(item)
	print("Across Words: %d palavras (%s)" % [word_bank.size(), lang])

const LANGUAGES := [["pt", "PORTUGUÊS"], ["en", "ENGLISH"]]
const UI_SIZES := ["small", "medium", "large"]
const UI_SCALE_LARGE := 0.70
const MENU_CARD_TOP := 250.0

## Idioma inicial: o do navegador (Web) ou o do sistema. Sem suporte -> ingles.
func _detect_language() -> String:
	var code: String = OS.get_locale_language()
	if OS.has_feature("web"):
		var browser: Variant = JavaScriptBridge.eval("(navigator.languages && navigator.languages[0]) || navigator.language || ''", true)
		if browser is String and String(browser) != "":
			code = String(browser).substr(0, 2).to_lower()
	for entry in LANGUAGES:
		if String(entry[0]) == code:
			return code
	return "en"

func _set_language(new_lang: String) -> void:
	if new_lang == lang:
		return
	lang = new_lang
	stats.set_setting("lang", lang)
	_load_word_bank()
	_apply_ui_language()

# =============================================================================
# 3. REGIOES DO TABULEIRO E DIFICULDADE
# =============================================================================
# O Diario e formado por circulos ("zonas") feitos dos mesmos blocos. Cada
# etapa abre um circulo maior centrado na palavra que alcancou a saida; os
# circulos antigos permanecem e formam o rastro da partida.
const STAGE_RADII := [6.5, 7.5, 9.5, 11.5, 13.5]
const STAGE_PROGRESSION := [1, 2, 5, 7, 10]

func _progression_level() -> int:
	return int(STAGE_PROGRESSION[clampi(level_number, 1, CAMPAIGN_LEVELS) - 1])

func _zone_contains(zone: Dictionary, cell: Vector2i) -> bool:
	var c: Vector2i = zone["center"]
	var r: float = float(zone["radius"])
	var dx: float = float(cell.x - c.x)
	var dy: float = float(cell.y - c.y)
	return dx * dx + dy * dy <= r * r

func _inside_level(cell: Vector2i) -> bool:
	if not level_mode:
		return true
	for zone in zones:
		if _zone_contains(zone, cell):
			return true
	return false

func _current_zone() -> Dictionary:
	return zones.back() if not zones.is_empty() else {"center": Vector2i.ZERO, "radius": 6.5}

func _zone_cells(zone: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var c: Vector2i = zone["center"]
	var r: int = ceili(float(zone["radius"]))
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var cell := Vector2i(x, y)
			if _zone_contains(zone, cell):
				result.append(cell)
	return result

## Dificuldade maxima/minima permitida para uma nova palavra.
## Diario: cresce com a etapa. Infinito: cresce com a distancia da origem.
func _difficulty_window(anchor_cell: Vector2i) -> Vector2i:
	if mode == Mode.DAILY:
		var stage: int = _progression_level()
		var allowed: int = 1 if stage <= 2 else (2 if stage <= 5 else 3)
		return Vector2i(2 if stage >= 9 else 1, allowed)
	if mode == Mode.INFINITE:
		var d: int = absi(anchor_cell.x) + absi(anchor_cell.y)
		if d < 10:
			return Vector2i(1, 1)
		if d < 22:
			return Vector2i(1, 2)
		if d < 36:
			return Vector2i(1, 3)
		return Vector2i(2, 3)
	return Vector2i(1, 3)

func _choose_start_word() -> Dictionary:
	var pool: Array[Dictionary] = []
	for item in word_bank:
		var length: int = String(item["answer"]).length()
		if length < 4 or length > 7 or int(item["difficulty"]) != 1:
			continue
		pool.append(item)
	if pool.is_empty():
		return word_bank[rng.randi_range(0, word_bank.size() - 1)]
	return pool[rng.randi_range(0, pool.size() - 1)]

# =============================================================================
# 4. MUNDO, MENU-TABULEIRO E TRANSICOES EM ONDA
# =============================================================================
func _make_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.68
	environment.environment = env
	add_child(environment)
	# Superficie continua sob os blocos, como a base de um teclado.
	var deck := MeshInstance3D.new()
	var deck_mesh := PlaneMesh.new()
	deck_mesh.size = Vector2(10000.0, 10000.0)
	deck.mesh = deck_mesh
	deck.position = Vector3(0.0, -0.31, 0.0)
	var deck_material := StandardMaterial3D.new()
	deck_material.albedo_color = DECK
	deck_material.roughness = 0.75
	deck.material_override = deck_material
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(deck)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, 25, 15)
	light.light_energy = 1.12
	add_child(light)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 20.0
	camera.position = camera_target
	camera.rotation_degrees = Vector3(CAMERA_PITCH, 0, 0)
	camera.current = true
	add_child(camera)
	board = BoardView.new()
	add_child(board)
	board.setup(game_font)
	board.default_top = BASE
	board.default_skirt = SIDE_EMPTY

# Layouts do menu: cada botao e uma palavra cruzada no proprio tabuleiro.
# Gerados por busca para que nenhuma letra encoste em outra palavra.
const MENU_LAYOUTS := {
	"pt": {"offset": Vector2i(5, 6), "words": [
		["ACROSS", 0, 1, "H", "title"], ["WORDS", 3, 0, "V", "title"],
		["DIARIO", 3, 3, "H", "daily"], ["INFINITO", 7, 3, "V", "infinite"],
		["TUTORIAL", 2, 6, "H", "tutorial"], ["OPCOES", 5, 6, "V", "options"],
		["PLACAR", 9, 5, "V", "stats"]]},
	"en": {"offset": Vector2i(4, 6), "words": [
		["ACROSS", 1, 1, "H", "title"], ["WORDS", 4, 0, "V", "title"],
		["DAILY", 4, 3, "H", "daily"], ["STATS", 0, 4, "H", "stats"],
		["TUTORIAL", 3, 4, "V", "tutorial"], ["OPTIONS", 1, 6, "H", "options"],
		["ENDLESS", 0, 11, "H", "infinite"]]},
}

func _build_menu_words() -> void:
	words.clear()
	used.clear()
	menu_actions.clear()
	pickups.clear()
	var layout: Dictionary = MENU_LAYOUTS[lang]
	var offset: Vector2i = layout["offset"]
	var daily_index: int = 0
	for spec in layout["words"]:
		var answer: String = String(spec[0])
		var direction := Vector2i(1, 0) if String(spec[3]) == "H" else Vector2i(0, 1)
		words.append({"answer": answer, "clue": "", "category": "MENU", "difficulty": 1,
			"start": Vector2i(int(spec[1]), int(spec[2])) - offset, "dir": direction,
			"state": "solved", "spawned": true})
		menu_actions[words.size() - 1] = String(spec[4])
		if String(spec[4]) == "daily":
			daily_index = words.size() - 1
	_rebuild_word_index()
	# Itens decorativos espalhados pelo tabuleiro do menu.
	var decor := {Vector2i(-4, -5): "crown", Vector2i(4, -3): "coin", Vector2i(-5, 4): "scroll", Vector2i(5, 6): "energy", Vector2i(-3, 7): "time"}
	for cell in decor.keys():
		# So em celulas soltas: um item colado numa palavra parece uma letra dela.
		var free: bool = true
		for n in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if occupied_cache.has(cell + n):
				free = false
		if free:
			pickups[cell] = decor[cell]
	last_solved_word = daily_index
	preview_parent = -1
	preview_anchor = -1

func _show_menu(animated: bool = true) -> void:
	if transition_busy:
		return
	var origin: Vector2i = _screen_center_cell() if animated else Vector2i.ZERO
	_hide_overlays()
	_run_transition(origin, func() -> void:
		mode = Mode.MENU
		level_mode = false
		practice = false
		game_over = false
		zones.clear()
		_clear_enemies()
		_reset_selection_state()
		_build_menu_words()
		_spawn_enemy_at("seeker", _free_menu_cell(Vector2i(4, -2)), true)
		camera_zoom_factor = 1.0
		camera_pan_offset = Vector2.ZERO
		camera_target = _menu_camera_target()
		camera_size_override = _menu_camera_size()
		_set_hud_visible(false)
		menu_ui.visible = true
		_select_anchor(last_solved_word, 0)
		_update_menu_card()
		menu_idle_timer = 2.5
	, animated)

## Enquadramento do menu: as palavras ficam na faixa livre entre o topo da
## tela e o cartao de baixo, para o cartao nao cobrir opcoes como o TUTORIAL.
## Devolve [alvo da camera, tamanho da camera].
func _menu_frame() -> Array:
	var view: Vector2 = get_viewport().get_visible_rect().size
	view = Vector2(maxf(view.x, 1.0), maxf(view.y, 1.0))
	var lo := Vector2i(999999, 999999)
	var hi := Vector2i(-999999, -999999)
	for w in words:
		for c in _cells(w):
			lo = lo.min(c)
			hi = hi.max(c)
	if lo.x > hi.x:
		lo = Vector2i(-5, -6)
		hi = Vector2i(5, 6)
	var cols: float = float(hi.x - lo.x + 1) + 2.0
	var rows: float = float(hi.y - lo.y + 1) + 1.6
	var top_px: float = 64.0
	var bottom_px: float = view.y - MENU_CARD_TOP - 14.0
	var avail: float = maxf(view.y * 0.35, bottom_px - top_px)
	var row_world: float = ROW_GAP * sin(deg_to_rad(-CAMERA_PITCH))
	var size_h: float = rows * row_world * view.y / avail
	var size_w: float = cols * GAP * view.y / view.x
	var size: float = clampf(maxf(size_h, size_w), 12.0, 32.0)
	# Desloca a camera para baixo: o centro da faixa livre fica acima do meio da tela.
	var shift_px: float = view.y * 0.5 - (top_px + bottom_px) * 0.5
	var shift_rows: float = shift_px * size / view.y / row_world
	var center := Vector2(float(lo.x + hi.x) * 0.5, float(lo.y + hi.y) * 0.5 + shift_rows)
	return [Vector3(center.x * GAP, 25.0, center.y * ROW_GAP + CAMERA_BACK_OFFSET), size]

func _menu_camera_size() -> float:
	return float(_menu_frame()[1])

func _menu_camera_target() -> Vector3:
	return _menu_frame()[0]

func _free_menu_cell(preferred: Vector2i) -> Vector2i:
	for radius in range(0, 6):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var cell: Vector2i = preferred + Vector2i(dx, dy)
				if not occupied_cache.has(cell) and not pickups.has(cell):
					return cell
	return preferred

func _menu_action_for(index: int) -> String:
	return String(menu_actions.get(index, ""))

func _update_menu_card() -> void:
	if mode != Mode.MENU or not is_instance_valid(menu_card_title):
		return
	var action: String = _menu_action_for(last_solved_word)
	var title: String = String(words[last_solved_word]["answer"]) if last_solved_word >= 0 and last_solved_word < words.size() else ""
	var body: String = ""
	var button_text: String = T("menu_open")
	match action:
		"daily":
			title = T("menu_daily_title") % StatsStore.puzzle_number()
			if stats.played_today(lang):
				var last: Dictionary = stats.daily(lang)["last_result"]
				body = T("menu_daily_done") % [int(last.get("stage", 1)), CAMPAIGN_LEVELS, int(last.get("score", 0)), _format_clock(StatsStore.seconds_to_next_day())]
				button_text = T("menu_see_result")
			else:
				var saved: Dictionary = stats.resume_snapshot(lang, StatsStore.local_day())
				if saved.is_empty():
					body = T("menu_daily_body")
					button_text = T("menu_play")
				else:
					var shown_points: int = maxi(0, int(saved.get("points", 0)) - int(saved.get("penalty", 0)))
					body = T("menu_daily_progress") % [int(saved.get("level", 1)), CAMPAIGN_LEVELS, _format_int(shown_points)]
					button_text = T("menu_continue")
		"infinite":
			title = T("menu_infinite_title")
			body = T("menu_infinite_body") % stats.infinite(lang)["best_score"]
			button_text = T("menu_play")
		"tutorial":
			title = T("menu_tutorial_title")
			body = T("menu_tutorial_body")
		"stats":
			title = T("menu_stats_title")
			body = T("menu_stats_body")
		"options":
			title = T("menu_options_title")
			body = T("menu_options_body")
			button_text = T("menu_options_button")
		_:
			title = "ACROSS WORDS"
			body = T("menu_title_body")
			button_text = T("menu_shake")
	menu_card_title.text = title
	menu_card_body.text = body
	menu_card_button.text = button_text
	if is_instance_valid(menu_archive_button):
		menu_archive_button.text = T("archive_short")
		menu_archive_button.visible = action == "daily"

func _activate_menu_word(index: int) -> void:
	if transition_busy or index < 0 or index >= words.size():
		return
	var cells: Array[Vector2i] = _cells(words[index])
	for i in range(cells.size()):
		board.flash(cells[i], SUCCESS, float(i) * 0.03, WORD_FLASH_DURATION)
		board.ripple(cells[i], float(i) * 0.03, 0.08)
	var action: String = _menu_action_for(index)
	_analytics_event("menu_select", {"action": action})
	if action in ["daily", "infinite"] and not (action == "daily" and stats.played_today(lang)):
		# A camera centraliza a palavra escolhida antes da onda levar o menu.
		_focus_cell(_word_center(index))
	var timer := get_tree().create_timer(0.42 if action in ["daily", "infinite"] else 0.32)
	timer.timeout.connect(func() -> void:
		if mode != Mode.MENU:
			return
		match action:
			"daily":
				if stats.played_today(lang):
					_show_daily_stats_panel(true)
				elif not bool(stats.get_setting("tutorial_seen", false)):
					_show_tutorial(func() -> void: _start_daily(false))
				else:
					_start_daily(false)
			"infinite":
				if not bool(stats.get_setting("tutorial_seen", false)):
					_show_tutorial(func() -> void: _start_infinite())
				else:
					_start_infinite()
			"tutorial":
				_show_tutorial()
			"stats":
				_show_daily_stats_panel(false)
			"options":
				_show_options_panel()
			_:
				board.ripple_area(cells[cells.size() / 2], 9, 0.16, 0.06)
	)

func _switch_language_from_menu(new_lang: String) -> void:
	_hide_overlays()
	if new_lang == lang:
		return
	var origin: Vector2i = _word_center(last_solved_word)
	_run_transition(origin, func() -> void:
		_set_language(new_lang)
		_clear_enemies()
		_reset_selection_state()
		_build_menu_words()
		camera_target = _menu_camera_target()
		camera_size_override = _menu_camera_size()
		_spawn_enemy_at("seeker", _free_menu_cell(Vector2i(4, -2)), true)
		_select_anchor(last_solved_word, 0)
		_update_menu_card()
	)

## Transicao em onda: os blocos atuais afundam a partir de "origin" e o novo
## tabuleiro emerge do abismo, bloco a bloco, a partir do novo centro.
func _run_transition(origin: Vector2i, setup: Callable, animated: bool = true) -> void:
	transition_busy = true
	if animated:
		board.clear_all(true, origin, TRANSITION_FALL_STEP)
		fading_letters.clear()
		# Espera so ate o ultimo bloco visivel afundar sob a mesa: a tela fica
		# lisa e a camera pode trocar de lugar sem que se perceba o salto.
		var timer := get_tree().create_timer(_fall_clear_time(origin))
		await timer.timeout
	else:
		board.clear_all(false)
	var previous_size: float = camera.size
	# O novo tabuleiro emerge em onda a partir do centro (0,0) desde o primeiro
	# bloco criado dentro do setup, sem "pipocar" de uma vez.
	emerge_origin = Vector2i.ZERO
	emerge_until = clock + 2.4
	setup.call()
	emerge_origin = _emerge_center()
	visible_origin = Vector2i(999999, 999999)
	camera.position = camera_target + Vector3(camera_pan_offset.x, 0.0, camera_pan_offset.y)
	if animated and mode != Mode.MENU:
		if level_intro_remaining > 0.0:
			level_intro_start_size = previous_size
		elif camera_size_override <= 0.0:
			_ease_camera_size(previous_size, _normal_camera_size(), 1.1)
	_apply_camera_zoom()
	_sync_visible_board(true)
	_refresh_board()
	transition_busy = false

const TRANSITION_FALL_STEP := 0.016

## Tempo ate o bloco visivel mais distante da origem sumir sob a mesa.
func _fall_clear_time(origin: Vector2i) -> float:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var far: int = 0
	for corner in [Vector2(0, 0), Vector2(view.x, 0), Vector2(0, view.y), view]:
		var cell: Vector2i = _screen_to_cell(corner)
		far = maxi(far, absi(cell.x - origin.x) + absi(cell.y - origin.y))
	return clampf(float(far) * TRANSITION_FALL_STEP + 0.36, 0.4, 0.75)

func _ease_camera_size(from_size: float, to_size: float, duration: float) -> void:
	camera_size_override = from_size
	var tw := create_tween()
	tw.tween_property(self, "camera_size_override", to_size, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if is_equal_approx(camera_size_override, to_size):
			camera_size_override = -1.0)

func _word_center(index: int) -> Vector2i:
	if index < 0 or index >= words.size():
		return Vector2i.ZERO
	var cells: Array[Vector2i] = _cells(words[index])
	return cells[cells.size() / 2]

func _screen_center_cell() -> Vector2i:
	var view: Vector2 = get_viewport().get_visible_rect().size
	return _screen_to_cell(view * 0.5)

func _emerge_center() -> Vector2i:
	if last_solved_word >= 0 and last_solved_word < words.size():
		var cells: Array[Vector2i] = _cells(words[last_solved_word])
		return cells[cells.size() / 2]
	return Vector2i.ZERO

func _reset_selection_state() -> void:
	preview.clear()
	drafts.clear()
	fixed_branch_answers.clear()
	preview_parent = -1
	preview_anchor = -1
	preview_dir = Vector2i.ZERO
	preview_choices.clear()
	preview_choice_index = 0
	chosen = -1
	last_solved_word = -1
	preferred_branch_direction = Vector2i.ZERO
	last_navigation_arrow = Vector2i.ZERO
	typed_buffer = ""
	pending_delays.clear()
	pending_destroy.clear()
	fading_letters.clear()
	tile_state.clear()
	if is_instance_valid(entry):
		_assign_entry("")

# =============================================================================
# 5. INICIO DE PARTIDA E PLANEJAMENTO DAS ETAPAS
# =============================================================================
func _camera_for_cell(cell: Vector2i) -> Vector3:
	return Vector3(float(cell.x) * GAP, 25.0, float(cell.y) * ROW_GAP + CAMERA_BACK_OFFSET)

func _reset_run() -> void:
	_clear_enemies()
	_reset_selection_state()
	words.clear()
	used.clear()
	pickups.clear()
	generated_chunks.clear()
	zones.clear()
	stage_records.clear()
	occupied_cache.clear()
	solved_index.clear()
	points = 0
	coins = 0
	crowns = 0
	combo = 0
	energy = ENERGY_MAX
	hints_remaining = HINTS_PER_LEVEL
	elapsed = 0.0
	stage_elapsed = 0.0
	time_penalty_banked = 0
	path_time = INFINITE_MAP_TIME
	map_vision_moves = 0
	level_number = 1
	exit_cell = Vector2i(999999, 999999)
	target_word = {}
	target_fragments = 0
	game_over = false
	result_data = {}
	camera_zoom_factor = 1.0
	camera_pan_offset = Vector2.ZERO
	camera_size_override = -1.0
	run_stats = {"words": 0, "crossings": 0, "crowns": 0, "coins": 0, "hints_used": 0,
		"targets": 0, "destroyed": 0, "max_combo": 0, "letters": 0, "distance": 0, "errors": 0}

func _place_start_word() -> void:
	var initial: Dictionary = _choose_start_word()
	current_category = String(initial["category"])
	var answer: String = String(initial["answer"])
	words.append({"answer": answer, "clue": String(initial["clue"]), "category": current_category,
		"difficulty": int(initial["difficulty"]), "start": Vector2i(-int(answer.length() / 2), 0),
		"dir": Vector2i(1, 0), "state": "solved", "spawned": false})
	used[answer] = true
	last_solved_word = 0
	_rebuild_word_index()

func _start_daily(practice_run: bool, day: int = -1) -> void:
	_hide_overlays()
	var origin: Vector2i = _emerge_center() if mode == Mode.MENU else _screen_center_cell()
	_run_transition(origin, func() -> void:
		mode = Mode.DAILY
		level_mode = true
		practice = practice_run
		_reset_run()
		daily_day = StatsStore.local_day() if day < 0 else day
		daily_seed = "%s-%d" % [lang, daily_day] if not practice_run else "%s-p%d" % [lang, randi()]
		var snapshot: Dictionary = {} if practice_run else stats.resume_snapshot(lang, daily_day)
		if not snapshot.is_empty():
			_restore_snapshot(snapshot)
		else:
			rng.seed = hash(daily_seed + "-start")
			_place_start_word()
			zones.append({"center": Vector2i.ZERO, "radius": float(STAGE_RADII[0])})
			_begin_stage()
			energy = _energy_capacity()
		_enter_game_ui()
		var focus_word: int = last_solved_word
		camera_target = _camera_for_cell(_word_center(focus_word))
		emerge_origin = _word_center(focus_word)
		level_intro_start_size = camera.size
		camera_size_override = level_intro_start_size
		level_intro_remaining = LEVEL_INTRO_SECONDS
		_select_anchor(focus_word, _best_restart_anchor(focus_word))
		if snapshot.is_empty():
			_message(T("msg_daily_start") % String(words[0]["answer"]))
		else:
			_message(T("msg_resumed") % [level_number, CAMPAIGN_LEVELS])
		if _counts_as_today():
			stats.mark_daily_started(lang, _daily_progress(false))
		_save_resume()
		_analytics_event("game_start", {"level": 1, "practice": practice})
	)

func _start_infinite() -> void:
	_hide_overlays()
	var origin: Vector2i = _emerge_center() if mode == Mode.MENU else _screen_center_cell()
	_run_transition(origin, func() -> void:
		mode = Mode.INFINITE
		level_mode = false
		practice = false
		_reset_run()
		run_seed = randi()
		rng.seed = run_seed
		_place_start_word()
		_pick_target_word()
		_enter_game_ui()
		camera_target = _camera_for_cell(Vector2i.ZERO)
		_select_anchor(0, _best_restart_anchor(0))
		_message(T("msg_infinite_start") % String(words[0]["answer"]))
		_analytics_event("game_start", {"level": 1})
	)

func _restart_current() -> void:
	if transition_busy:
		return
	if mode == Mode.INFINITE:
		_start_infinite()
	elif mode == Mode.DAILY and practice:
		_start_daily(true)
	elif mode == Mode.DAILY and not _counts_as_today():
		_start_daily(false, daily_day)

func _enter_game_ui() -> void:
	menu_ui.visible = false
	_set_hud_visible(true)
	restart_button.visible = false # o progresso e salvo; nao ha reinicio
	target_panel.visible = mode == Mode.INFINITE
	_update_target_slot()
	_layout_hud()

func _energy_capacity() -> int:
	return ENERGY_MAX + (_progression_level() - 1) * ENERGY_PER_LEVEL if level_mode else ENERGY_MAX

## Prepara a etapa atual do Diario: rota possivel, saida, coroas, recursos
## e inimigos. Tudo e sorteado com semente do dia + etapa (igual para todos).
func _begin_stage() -> void:
	rng.seed = hash(daily_seed + "-stage-%d" % level_number)
	crowns = 0
	hints_remaining = HINTS_PER_LEVEL
	stage_elapsed = 0.0
	map_vision_moves = 0
	for cell in pickups.keys():
		pickups.erase(cell)
	_plan_level()
	_place_level_resources()
	var progression: int = _progression_level()
	var zone: Dictionary = _current_zone()
	if progression >= 7:
		_spawn_enemy_in_zone("seeker" if progression < 10 else "hunter", zone)
		_spawn_enemy_in_zone("zigzag" if progression < 10 else "jumper", zone)

func _stage_route_steps() -> int:
	return [2, 2, 3, 4, 5][clampi(level_number, 1, CAMPAIGN_LEVELS) - 1]

## Simula uma cadeia de ramificacoes validas a partir da palavra atual para
## garantir que a saida seja alcancavel. A simulacao e desfeita; somente as
## respostas usadas na rota ficam fixadas para aqueles ramos.
func _plan_level() -> void:
	level_route.clear()
	var zone: Dictionary = _current_zone()
	var center: Vector2i = zone["center"]
	var radius: float = float(zone["radius"])
	var base_count: int = words.size()
	var start_index: int = last_solved_word
	var start_cells: Array[Vector2i] = _cells(words[start_index])
	var saved_words: Array[Dictionary] = []
	for w in words:
		saved_words.append(w.duplicate(true))
	var saved_used: Dictionary = used.duplicate()
	var best_route: Array[Vector2i] = []
	var best_exit: Vector2i = start_cells.back()
	var best_score: float = -1.0
	var best_pins: Dictionary = {}
	var best_route_words: Array = []
	var steps: int = _stage_route_steps()
	for attempt in range(28):
		words.resize(base_count)
		for i in range(base_count):
			words[i] = saved_words[i].duplicate(true)
		used = saved_used.duplicate()
		_rebuild_word_index()
		var occupied: Dictionary = occupied_cache.duplicate()
		var route: Array[Vector2i] = []
		var route_words: Array = []
		var parent_idx: int = start_index
		var pins: Dictionary = {}
		for depth in range(steps):
			var parent: Dictionary = words[parent_idx]
			var parent_cells: Array[Vector2i] = _cells(parent)
			var dirs: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1)]
			if Vector2i(parent["dir"]).x == 0:
				dirs = [Vector2i(-1, 0), Vector2i(1, 0)]
			var candidates: Array[Dictionary] = []
			for anchor in range(parent_cells.size()):
				if not _inside_level(parent_cells[anchor]):
					continue
				for direction in dirs:
					for option in _possible_children(parent_idx, anchor, direction, occupied):
						candidates.append({"word": option, "anchor": anchor, "direction": direction})
			if candidates.is_empty():
				break
			var choice: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
			var selected: Dictionary = (choice["word"] as Dictionary).duplicate(true)
			var chosen_dir: Vector2i = choice["direction"]
			pins["%d:%d:%d:%d" % [parent_idx, int(choice["anchor"]), chosen_dir.x, chosen_dir.y]] = String(selected["answer"])
			selected["state"] = "solved"
			words.append(selected)
			used[String(selected["answer"])] = true
			parent_idx = words.size() - 1
			var sel_cells: Array[Vector2i] = _cells(selected)
			var sel_answer: String = String(selected["answer"])
			route_words.append(sel_cells)
			for k in range(sel_cells.size()):
				occupied[sel_cells[k]] = sel_answer[k]
				if not route.has(sel_cells[k]):
					route.append(sel_cells[k])
		if words.size() > base_count:
			for cell in _cells(words.back()):
				if start_cells.has(cell) or not _zone_contains(zone, cell):
					continue
				var score: float = Vector2(cell - center).length() + float(absi(cell.x - start_cells[0].x) + absi(cell.y - start_cells[0].y)) * 0.15
				if score > best_score:
					best_score = score
					best_exit = cell
					best_route = route.duplicate()
					best_route_words = route_words.duplicate()
					best_pins = pins.duplicate()
		if best_score >= radius * 0.8:
			break
	words.resize(base_count)
	for i in range(base_count):
		words[i] = saved_words[i]
	used = saved_used
	_rebuild_word_index()
	fixed_branch_answers.merge(best_pins, true)
	exit_cell = best_exit
	level_route = best_route
	if not _zone_contains(zone, exit_cell) or start_cells.has(exit_cell):
		# Sem rota simulada: usa a casa livre mais distante do centro.
		var far: float = -1.0
		for cell in _zone_cells(zone):
			if occupied_cache.has(cell):
				continue
			var d: float = Vector2(cell - center).length()
			if d > far:
				far = d
				exit_cell = cell
	_place_crowns(zone, start_cells, best_route_words)

## Tres coroas por etapa, sempre visiveis e espalhadas: nunca na saida, nem
## colada na palavra de origem, nem na primeira palavra da rota (que costuma
## ser a sugestao inicial e as escondia debaixo da previa), e no maximo uma
## por palavra da rota, para nao serem coletadas varias de uma vez.
func _place_crowns(zone: Dictionary, start_cells: Array[Vector2i], route_words: Array) -> void:
	var blocked: Dictionary = {}
	for cell in start_cells:
		for n in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			blocked[cell + n] = true
	if route_words.size() >= 2:
		for cell in route_words[0]:
			blocked[cell] = true
	var ok := func(cell: Vector2i) -> bool:
		return cell != exit_cell and not occupied_cache.has(cell) and not pickups.has(cell) \
			and not blocked.has(cell) and _inside_level(cell) and _zone_contains(zone, cell)
	var placed: Array[Vector2i] = []
	for i in range(1 if route_words.size() >= 2 else 0, route_words.size()):
		if placed.size() >= 3:
			break
		var options: Array[Vector2i] = []
		for cell in route_words[i]:
			if ok.call(cell):
				options.append(cell)
		if not options.is_empty():
			placed.append(options[rng.randi_range(0, options.size() - 1)])
	# O resto em casas livres da zona, longe umas das outras.
	var free_cells: Array[Vector2i] = []
	for cell in _zone_cells(zone):
		if ok.call(cell):
			free_cells.append(cell)
	_shuffle_with_rng(free_cells)
	for min_gap in [3, 2, 1]:
		for cell in free_cells:
			if placed.size() >= 3:
				break
			var far_enough: bool = true
			for other in placed:
				if absi(cell.x - other.x) + absi(cell.y - other.y) < min_gap:
					far_enough = false
			if far_enough and not placed.has(cell):
				placed.append(cell)
	for cell in placed:
		pickups[cell] = "crown"

func _shuffle_with_rng(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp

func _place_level_resources() -> void:
	var zone: Dictionary = _current_zone()
	var center: Vector2i = zone["center"]
	var options: Array[Vector2i] = []
	for cell in _zone_cells(zone):
		if pickups.has(cell) or cell == exit_cell or occupied_cache.has(cell):
			continue
		if absi(cell.x - center.x) + absi(cell.y - center.y) < 3:
			continue
		options.append(cell)
	_shuffle_with_rng(options)
	var kinds: Array[String] = []
	var stage: int = _progression_level()
	if stage >= 2:
		kinds.append("coin")
	if stage >= 3:
		kinds.append("energy")
	if stage >= 5:
		kinds.append("time")
	if stage >= 6:
		kinds.append("vision")
	if stage >= 9:
		kinds.append("energy")
	for kind in kinds:
		if options.is_empty():
			break
		pickups[options.pop_back()] = kind

func _zone_fit_size(zone: Dictionary) -> float:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = view.x / maxf(1.0, view.y)
	var diameter: float = float(zone["radius"]) * 2.0 + 1.0
	var width: float = diameter * GAP
	var depth: float = diameter * ROW_GAP * sin(deg_to_rad(-CAMERA_PITCH))
	return maxf(_normal_camera_size(), maxf(depth, width / maxf(0.5, aspect)) * 1.25)

func _normal_camera_size() -> float:
	var view: Vector2 = get_viewport().get_visible_rect().size
	return 17.0 if view.x > view.y else 20.0

# =============================================================================
# 6. NUCLEO: CASAS, CANDIDATAS, SELECAO, PREVIA, DIGITACAO E CONFIRMACAO
# =============================================================================
func _cells(word: Dictionary) -> Array[Vector2i]:
	var answer: String = String(word["answer"])
	var start: Vector2i = word["start"]
	var direction: Vector2i = word["dir"]
	var signature: String = "%s|%d|%d|%d|%d" % [answer, start.x, start.y, direction.x, direction.y]
	if word.get("_sig", "") == signature:
		return word["_cells"]
	var result: Array[Vector2i] = []
	for i in range(answer.length()):
		result.append(start + direction * i)
	word["_sig"] = signature
	word["_cells"] = result
	return result

## Indices auxiliares: letras ocupadas e palavras resolvidas por casa.
## Recalculados somente quando a lista de palavras muda (nao por quadro).
func _rebuild_word_index() -> void:
	occupied_cache.clear()
	solved_index.clear()
	for i in range(words.size()):
		var word: Dictionary = words[i]
		var state: String = String(word["state"])
		if state == "destroyed" or state == "expired":
			continue
		var cells: Array[Vector2i] = _cells(word)
		var answer: String = word["answer"]
		for k in range(cells.size()):
			occupied_cache[cells[k]] = answer[k]
			if state == "solved":
				if not solved_index.has(cells[k]):
					solved_index[cells[k]] = []
				solved_index[cells[k]].append(i)

func _occupied_letters() -> Dictionary:
	return occupied_cache

func _solved_words_at_cell(cell: Vector2i) -> Array[int]:
	var result: Array[int] = []
	for i in solved_index.get(cell, []):
		result.append(int(i))
	return result

func _is_solved_cell(cell: Vector2i) -> bool:
	return solved_index.has(cell)

func _enemy_at(cell: Vector2i) -> bool:
	for enemy in enemies:
		if enemy["cell"] == cell and not bool(enemy.get("decor", false)):
			return true
	return false

## Todas as palavras do banco que comecam na letra escolhida, seguem a direcao
## dada e respeitam as letras ja existentes no tabuleiro.
func _possible_children(index: int, anchor: int, direction: Vector2i, precomputed_occupied: Dictionary = {}) -> Array[Dictionary]:
	var choices: Array[Dictionary] = []
	if index < 0 or index >= words.size():
		return choices
	var parent: Dictionary = words[index]
	if parent["state"] != "solved":
		return choices
	var parent_cells: Array[Vector2i] = _cells(parent)
	if anchor < 0 or anchor >= parent_cells.size():
		return choices
	var parent_dir: Vector2i = parent["dir"]
	if direction == Vector2i.ZERO or parent_dir.x * direction.x + parent_dir.y * direction.y != 0:
		return choices
	var crossing: Vector2i = parent_cells[anchor]
	if _enemy_at(crossing):
		return choices
	var occupied: Dictionary = precomputed_occupied if not precomputed_occupied.is_empty() else occupied_cache
	var window: Vector2i = _difficulty_window(crossing)
	var initial_letter: String = String(parent["answer"]).substr(anchor, 1)
	for item in words_by_initial.get(initial_letter, []):
		var difficulty: int = int(item["difficulty"])
		if difficulty < window.x or difficulty > window.y:
			continue
		var answer: String = String(item["answer"])
		if used.has(answer):
			continue
		var valid := true
		var new_count := 0
		for k in range(answer.length()):
			var cell: Vector2i = crossing + direction * k
			if _enemy_at(cell):
				valid = false
				break
			if occupied.has(cell):
				if occupied[cell] != answer[k]:
					valid = false
					break
			else:
				new_count += 1
		if valid and new_count >= 1:
			choices.append({"answer": answer, "clue": String(item["clue"]), "category": String(item["category"]),
				"difficulty": difficulty, "start": crossing, "dir": direction, "state": "active", "spawned": false})
	# Ordem: tema atual primeiro; dentro dele, ordem sorteada. No Diario a
	# ordem depende so da semente do dia, para todos verem as mesmas pistas.
	var keys: Dictionary = {}
	for choice in choices:
		var answer: String = choice["answer"]
		var noise: int = hash(daily_seed + answer) if mode == Mode.DAILY else rng.randi()
		keys[answer] = (0 if String(choice["category"]) == current_category else 1) * 4294967296 + (noise & 0xFFFFFFFF)
	choices.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(keys[a["answer"]]) < int(keys[b["answer"]]))
	return choices

# --- Rascunhos: cada letra de origem guarda seu texto; a direcao nao cria outro.
func _draft_key(parent_idx: int, anchor: int) -> String:
	return "%d:%d" % [parent_idx, anchor]

func _anchor_letter(parent_idx: int, anchor: int) -> String:
	if parent_idx < 0 or parent_idx >= words.size():
		return ""
	var answer: String = words[parent_idx]["answer"]
	if anchor < 0 or anchor >= answer.length():
		return ""
	return answer.substr(anchor, 1)

func _save_preview_draft() -> void:
	if preview_parent < 0 or preview_anchor < 0 or mode == Mode.MENU:
		return
	var value: String = entry.text.strip_edges().to_upper()
	var prefix: String = _anchor_letter(preview_parent, preview_anchor)
	if not value.begins_with(prefix):
		value = prefix
	drafts[_draft_key(preview_parent, preview_anchor)] = {"text": value, "dir": preview_dir}
	typed_buffer = value

func _answer_limit() -> int:
	if not preview.is_empty():
		return String(preview["answer"]).length()
	return 0

func _locked_letters_for_preview() -> Dictionary:
	var locked: Dictionary = {}
	if preview.is_empty():
		return locked
	var cells: Array[Vector2i] = _cells(preview)
	for i in range(cells.size()):
		if occupied_cache.has(cells[i]):
			locked[i] = String(occupied_cache[cells[i]])
	return locked

func _fill_locked_letters(value: String) -> String:
	if preview.is_empty():
		return value
	var locked: Dictionary = _locked_letters_for_preview()
	var result: String = value
	var limit: int = String(preview["answer"]).length()
	while result.length() < limit and locked.has(result.length()):
		result += String(locked[result.length()])
	return result

func _remove_last_editable_letter(value: String) -> String:
	var locked: Dictionary = _locked_letters_for_preview()
	var i: int = value.length() - 1
	while i > 0 and locked.has(i):
		i -= 1
	if i <= 0:
		return value
	return _fill_locked_letters(value.substr(0, i))

func _on_entry_changed(value: String) -> void:
	if input_syncing or mode == Mode.MENU:
		return
	var clean: String = value.strip_edges().to_upper()
	var max_letters: int = _answer_limit()
	if preview_parent >= 0 and preview_anchor >= 0:
		var prefix: String = _anchor_letter(preview_parent, preview_anchor)
		var old_text: String = typed_buffer
		if not clean.begins_with(prefix):
			clean = prefix
		elif not preview.is_empty():
			if clean.length() < old_text.length() and old_text.begins_with(clean):
				clean = _remove_last_editable_letter(old_text)
			elif clean.length() > old_text.length() and clean.begins_with(old_text):
				var appended: String = clean.substr(old_text.length())
				clean = old_text
				for j in range(appended.length()):
					clean = _fill_locked_letters(clean)
					if clean.length() < max_letters:
						clean += appended[j]
			clean = _fill_locked_letters(clean)
	if max_letters > 0 and clean.length() > max_letters:
		clean = clean.substr(0, max_letters)
	if preview_parent >= 0 and preview_anchor >= 0:
		drafts[_draft_key(preview_parent, preview_anchor)] = {"text": clean, "dir": preview_dir}
	if entry.text != clean:
		_assign_entry(clean)
	typed_buffer = clean
	_focus_current_typing_cell()
	_sync_visible_board(true)
	_refresh_board()

func _focus_current_typing_cell() -> void:
	if preview.is_empty():
		return
	var cells: Array[Vector2i] = _cells(preview)
	if cells.is_empty():
		return
	_focus_cell(cells[clampi(entry.text.length(), 0, cells.size() - 1)])

func _assign_entry(value: String) -> void:
	input_syncing = true
	entry.text = value
	entry.caret_column = entry.text.length()
	input_syncing = false
	typed_buffer = value

func _type_character(character: String) -> void:
	if game_over or mode == Mode.MENU or preview_parent < 0:
		return
	var limit: int = _answer_limit()
	if limit <= 0 or entry.text.length() >= limit:
		return
	_on_entry_changed(entry.text + character)

func _erase_character() -> void:
	if game_over or mode == Mode.MENU or preview_parent < 0:
		return
	if entry.text.length() <= 1:
		return
	_on_entry_changed(entry.text.substr(0, entry.text.length() - 1))

func _clear_preview(save: bool = true) -> void:
	if save:
		_save_preview_draft()
	preview.clear()
	preview_parent = -1
	preview_anchor = -1
	preview_dir = Vector2i.ZERO
	preview_choices.clear()
	preview_choice_index = 0

func _preview_default_direction(index: int) -> Vector2i:
	var d: Vector2i = words[index]["dir"]
	return Vector2i(0, 1) if d.x != 0 else Vector2i(1, 0)

## Ao trocar de palavra ativa, a cor dourada percorre a nova palavra a partir
## da letra escolhida e a anterior volta ao lilas de uma vez.
func _begin_word_selection_wave(previous_index: int, selected_index: int, selected_anchor: int) -> void:
	if previous_index >= 0 and previous_index < words.size() and previous_index != selected_index:
		for cell in _cells(words[previous_index]):
			pending_delays[cell] = [0.0, 0.12]
	if selected_index >= 0 and selected_index < words.size():
		var cells: Array[Vector2i] = _cells(words[selected_index])
		for i in range(cells.size()):
			pending_delays[cells[i]] = [float(absi(i - selected_anchor)) * 0.045, 0.28]

func _select_anchor(index: int, anchor: int) -> void:
	if index < 0 or index >= words.size():
		return
	if anchor < 0 or anchor >= _cells(words[index]).size():
		return
	if preview_parent == index and preview_anchor == anchor:
		return
	var previous_active_word: int = last_solved_word
	if previous_active_word != index:
		_begin_word_selection_wave(previous_active_word, index, anchor)
	_save_preview_draft()
	wave_origin = _cells(words[index])[anchor]
	wave_started_at = clock
	_highlight_ripple()
	preview_parent = index
	last_solved_word = index
	preview_anchor = anchor
	chosen = -1
	if mode == Mode.MENU:
		preview.clear()
		preview_choices.clear()
		preview_dir = _preview_default_direction(index)
		_refresh_board()
		_update_menu_card()
		return
	var old: Dictionary = drafts.get(_draft_key(index, anchor), {})
	var remembered_direction: Vector2i = preferred_branch_direction
	var parent_direction: Vector2i = words[index]["dir"]
	if remembered_direction == Vector2i.ZERO or parent_direction.x * remembered_direction.x + parent_direction.y * remembered_direction.y != 0:
		remembered_direction = old.get("dir", _preview_default_direction(index))
	preview_dir = remembered_direction
	preferred_branch_direction = remembered_direction
	_assign_entry(String(old.get("text", _anchor_letter(index, anchor))))
	_reveal_branch_corner_tiles(wave_origin)
	_load_preview_choices()

func _highlight_ripple() -> void:
	# Pequena onda que parte da letra escolhida (efeito de "tecla").
	board.ripple(wave_origin, 0.0, 0.05)

func _move_anchor(step: int) -> void:
	if preview_parent < 0 or preview_parent >= words.size():
		return
	var count: int = _cells(words[preview_parent]).size()
	var next_anchor: int = clampi(preview_anchor + step, 0, count - 1)
	if next_anchor != preview_anchor:
		_select_anchor(preview_parent, next_anchor)

func _load_preview_choices(allow_auto_skip: bool = false) -> void:
	preview.clear()
	preview_choices = _possible_children(preview_parent, preview_anchor, preview_dir)
	# Uma resposta estavel por letra e direcao, sem trocar a cada visita.
	var branch_key: String = "%d:%d:%d:%d" % [preview_parent, preview_anchor, preview_dir.x, preview_dir.y]
	var pinned: String = String(fixed_branch_answers.get(branch_key, ""))
	# Palavra-alvo revelada por pergaminho tem prioridade quando cabe aqui.
	if mode == Mode.INFINITE and target_fragments > 0 and not target_word.is_empty():
		for choice in preview_choices:
			if String(choice["answer"]) == String(target_word["answer"]):
				pinned = String(target_word["answer"])
				fixed_branch_answers[branch_key] = pinned
				break
	if not pinned.is_empty():
		for i in range(preview_choices.size()):
			if String(preview_choices[i]["answer"]) == pinned:
				var pinned_choice: Dictionary = preview_choices[i]
				preview_choices.remove_at(i)
				preview_choices.insert(0, pinned_choice)
				break
	elif not preview_choices.is_empty():
		fixed_branch_answers[branch_key] = String(preview_choices[0]["answer"])
	preview_choice_index = 0
	if preview_choices.is_empty():
		# Sem candidata: so salta para a proxima palavra da linha quando o
		# jogador tocou DELIBERADAMENTE nessa direcao (allow_auto_skip).
		if allow_auto_skip:
			var next_cell: Vector2i = _find_next_solved_cell_in_line(preview_parent, preview_anchor, preview_dir)
			if next_cell != Vector2i(-9999, -9999):
				last_navigation_arrow = preview_dir
				_click_tile(next_cell, preview_dir)
				return
		var anchor_cells: Array[Vector2i] = _cells(words[preview_parent])
		if preview_anchor >= 0 and preview_anchor < anchor_cells.size():
			camera_pan_offset = Vector2.ZERO
			camera_target = _camera_for_cell(anchor_cells[preview_anchor])
		_refresh_board()
		_message(T("msg_no_candidate"))
		return
	_show_preview_choice()

func _find_next_solved_cell_in_line(parent_index: int, anchor_index: int, direction: Vector2i) -> Vector2i:
	var none_found := Vector2i(-9999, -9999)
	if parent_index < 0 or parent_index >= words.size() or direction == Vector2i.ZERO:
		return none_found
	var anchor_cells: Array[Vector2i] = _cells(words[parent_index])
	if anchor_index < 0 or anchor_index >= anchor_cells.size():
		return none_found
	var origin: Vector2i = anchor_cells[anchor_index]
	var next_cell: Vector2i = none_found
	var next_forward: int = -1
	for cell in solved_index.keys():
		if cell == origin or not _inside_level(cell):
			continue
		var offset: Vector2i = cell - origin
		var forward: int = offset.x * direction.x + offset.y * direction.y
		if forward <= 0:
			continue
		if absi(offset.x * direction.y - offset.y * direction.x) != 0:
			continue
		if next_forward == -1 or forward < next_forward:
			next_forward = forward
			next_cell = cell
	return next_cell

func _show_preview_choice() -> void:
	if preview_choices.is_empty():
		return
	preview = preview_choices[preview_choice_index].duplicate(true)
	var key: String = _draft_key(preview_parent, preview_anchor)
	var stored: Dictionary = drafts.get(key, {})
	_assign_entry(_fill_locked_letters(String(stored.get("text", _anchor_letter(preview_parent, preview_anchor)))))
	drafts[key] = {"text": entry.text, "dir": preview_dir}
	_focus_current_typing_cell()
	_sync_visible_board(true)
	_refresh_board()
	if mode == Mode.INFINITE and not target_word.is_empty() and String(preview["answer"]) == String(target_word["answer"]) and target_fragments > 0:
		_message(T("msg_target_here"))
	else:
		_message(T("msg_preview"))

func _next_preview_clue() -> void:
	if preview_choices.size() <= 1 or game_over or mode == Mode.MENU:
		return
	if hints_remaining <= 0:
		_message(T("msg_no_swaps"))
		return
	hints_remaining -= 1
	run_stats["hints_used"] = int(run_stats["hints_used"]) + 1
	_analytics_event("hint_used", {"level": level_number, "hints_remaining": hints_remaining})
	_save_preview_draft()
	preview_choice_index = (preview_choice_index + 1) % preview_choices.size()
	_show_preview_choice()

func _click_tile(p: Vector2i, entry_direction: Vector2i = Vector2i.ZERO) -> void:
	if transition_busy:
		return
	if game_over and mode != Mode.MENU:
		return
	var matches: Array[int] = _solved_words_at_cell(p)
	if not matches.is_empty():
		if mode == Mode.DAILY and not _inside_level(p):
			_message(T("msg_outside"))
			return
		# Por padrao prioriza a palavra mais recente. Num canto (duas palavras),
		# a direcao de chegada do arrasto/seta decide qual continua ativa.
		matches.reverse()
		var chosen_index: int = matches[0]
		if matches.size() > 1 and entry_direction != Vector2i.ZERO:
			for i in matches:
				var axis: Vector2i = Vector2i(words[i]["dir"])
				if axis.x * entry_direction.x + axis.y * entry_direction.y != 0:
					chosen_index = i
					break
		elif matches.size() > 1 and matches.has(last_solved_word):
			chosen_index = last_solved_word
		var anchor: int = _cells(words[chosen_index]).find(p)
		if anchor >= 0:
			if mode == Mode.MENU and entry_direction == Vector2i.ZERO and chosen_index == preview_parent and not pointer_dragged:
				_activate_menu_word(chosen_index)
				return
			last_navigation_arrow = Vector2i.ZERO
			_select_anchor(chosen_index, anchor)
			return
	if mode != Mode.MENU:
		_message(T("msg_tap_letter"))

func _submit() -> void:
	if transition_busy:
		return
	if mode == Mode.MENU:
		_activate_menu_word(last_solved_word)
		return
	if game_over:
		return
	if preview.is_empty():
		_message(T("msg_select_first"))
		return
	if energy <= 0:
		_message(T("msg_no_energy"))
		return
	var word: Dictionary = preview.duplicate(true)
	var typed: String = entry.text.strip_edges().to_upper()
	var previous_word_index: int = preview_parent
	if not typed.begins_with(_anchor_letter(preview_parent, preview_anchor)):
		_message(T("msg_must_start"))
		return
	if typed != String(word["answer"]):
		for cell in _cells(word):
			board.flash(cell, ERROR)
		board.ripple(_cells(word)[mini(typed.length(), _cells(word).size() - 1)], 0.0, -0.06)
		combo = 0
		run_stats["errors"] = int(run_stats["errors"]) + 1
		_message(T("msg_wrong"))
		_update_hud()
		return
	var still_valid := false
	for option in _possible_children(preview_parent, preview_anchor, preview_dir):
		if option["answer"] == word["answer"]:
			still_valid = true
			break
	if not still_valid or (mode == Mode.INFINITE and path_time <= 0.0):
		_message(T("msg_unavailable"))
		return
	words[preview_parent]["spawned"] = true
	word["state"] = "solved"
	word.erase("_sig")
	words.append(word)
	last_solved_word = words.size() - 1
	last_navigation_arrow = Vector2i.ZERO
	used[String(word["answer"])] = true
	_rebuild_word_index()
	var confirmed_cells: Array[Vector2i] = _cells(word)
	var reaches_exit: bool = level_mode and confirmed_cells.has(exit_cell)
	if not reaches_exit:
		for i in range(confirmed_cells.size()):
			board.flash(confirmed_cells[i], SUCCESS, float(i) * 0.02)
	# A palavra anterior fica dourada durante o flash e volta ao lilas letra a letra.
	if previous_word_index >= 0 and previous_word_index < words.size():
		var previous_cells: Array[Vector2i] = _cells(words[previous_word_index])
		for letter_index in range(previous_cells.size()):
			var old_cell: Vector2i = previous_cells[letter_index]
			if confirmed_cells.has(old_cell):
				continue
			pending_delays[old_cell] = [WORD_FLASH_DURATION + float(letter_index) * 0.075, 0.24]
	if map_vision_moves > 0:
		map_vision_moves -= 1
		if map_vision_moves == 0:
			_apply_camera_zoom()
	energy -= 1
	# Cruzamentos: a primeira letra vem da palavra de origem e nao conta. Cada
	# outra letra aproveitada de uma palavra ja resolvida e um cruzamento, e o
	# contador (combo) sobe a cada um, mesmo trocando de palavra; so zera num erro.
	var crossed_words: int = 0
	for letter_index in range(1, confirmed_cells.size()):
		for i in solved_index.get(confirmed_cells[letter_index], []):
			if int(i) != last_solved_word:
				crossed_words += 1
				break
	points += 100
	for k in range(crossed_words):
		combo += 1
		points += CROSSING_POINTS * mini(combo, 20)
	run_stats["words"] = int(run_stats["words"]) + 1
	run_stats["crossings"] = int(run_stats["crossings"]) + crossed_words
	run_stats["max_combo"] = maxi(int(run_stats["max_combo"]), combo)
	run_stats["letters"] = int(run_stats["letters"]) + confirmed_cells.size()
	for cell in confirmed_cells:
		run_stats["distance"] = maxi(int(run_stats["distance"]), absi(cell.x) + absi(cell.y))
	_analytics_event("word_solved", {"level": level_number, "crossings": crossed_words, "word_length": confirmed_cells.size()})
	var is_target: bool = mode == Mode.INFINITE and not target_word.is_empty() and String(word["answer"]) == String(target_word["answer"])
	_clear_preview(false)
	_focus_word(words[last_solved_word])
	drafts.clear()
	_assign_entry("")
	if crossed_words > 0:
		_toast(T("toast_cross") % combo)
	if is_target:
		_complete_target_word(confirmed_cells)
	if level_mode:
		var last_cell: Vector2i = confirmed_cells.back()
		var dist: int = absi(last_cell.x - exit_cell.x) + absi(last_cell.y - exit_cell.y)
		if dist > LEVEL_SAFE_RADIUS:
			points = maxi(0, points - (dist - LEVEL_SAFE_RADIUS) * 15)
			stage_elapsed += 3.0
			elapsed += 3.0
		if reaches_exit:
			_collect_pickups()
			camera_pan_offset = Vector2.ZERO
			camera_target = _camera_for_cell(exit_cell)
			var exit_index: int = confirmed_cells.find(exit_cell)
			for i in range(confirmed_cells.size()):
				board.flash(confirmed_cells[i], SUCCESS, 0.38 + float(absi(i - exit_index)) * 0.20, WORD_FLASH_DURATION, true)
			_refresh_board()
			_finish_at_portal()
			return
	_collect_pickups()
	if not enemies.is_empty():
		_enemy_turn()
	if mode == Mode.INFINITE:
		_maybe_spawn_infinite_enemy()
	if _counts_as_today():
		stats.save_daily_progress(lang, _daily_progress(false))
	_save_resume()
	_refresh_board()
	if not game_over:
		_message(T("msg_confirmed"))

# =============================================================================
# 7. COLETAVEIS, PALAVRA-ALVO E INIMIGOS
# =============================================================================
func _collect_pickups() -> void:
	var collected: Array[String] = []
	for p in pickups.keys():
		if not solved_index.has(p):
			continue
		var kind: String = pickups[p]
		match kind:
			"coin":
				coins += 1
				points += 50
				run_stats["coins"] = int(run_stats["coins"]) + 1
			"crown":
				crowns += 1
				points += 500
				run_stats["crowns"] = int(run_stats["crowns"]) + 1
			"energy":
				energy = mini(_energy_capacity(), energy + 3)
			"time":
				if level_mode:
					stage_elapsed = maxf(0.0, stage_elapsed - 12.0)
					elapsed = maxf(0.0, elapsed - 12.0)
				else:
					path_time += 12.0
			"hint":
				hints_remaining = mini(HINTS_PER_LEVEL, hints_remaining + 1)
			"vision":
				map_vision_moves = MAP_VISION_MOVES + 1
				_apply_camera_zoom()
			"scroll":
				target_fragments = mini(TARGET_FRAGMENTS, target_fragments + 1)
				_update_target_slot(true)
		collected.append(T("pickup_" + kind))
		pickups.erase(p)
		board.ripple(p, 0.0, 0.14)
		board.flash(p, GOLD if kind in ["coin", "crown"] else Color("#9fd8e6"), 0.0, 0.5)
	if not collected.is_empty():
		_toast(" · ".join(collected))
	# No Diario, um recurso novo pode surgir perto da ultima palavra.
	if mode == Mode.DAILY and rng.randf() < 0.35 and last_solved_word >= 0:
		var around: Array[Vector2i] = _cells(words[last_solved_word])
		var center: Vector2i = around[around.size() / 2]
		for attempt in range(20):
			var p := center + Vector2i(rng.randi_range(-6, 6), rng.randi_range(-6, 6))
			if _inside_level(p) and p != exit_cell and not occupied_cache.has(p) and not pickups.has(p):
				var kinds: Array[String] = ["coin"]
				var stage: int = _progression_level()
				if stage >= 3:
					kinds.append("energy")
				if stage >= 5:
					kinds.append("time")
				if stage >= 6:
					kinds.append("vision")
				pickups[p] = kinds[rng.randi_range(0, kinds.size() - 1)]
				break

## Infinito: o mapa e dividido em blocos de 7x7 casas. Cada bloco recebe seus
## itens na primeira vez que entra na tela (determinado pela semente da
## partida), entao explorar mais longe sempre revela coisas novas.
func _generate_chunk(chunk: Vector2i) -> void:
	if generated_chunks.has(chunk):
		return
	generated_chunks[chunk] = true
	var local := RandomNumberGenerator.new()
	local.seed = hash("%d:%d:%d" % [run_seed, chunk.x, chunk.y])
	var distance: int = absi(chunk.x) + absi(chunk.y)
	var count: int = 1
	if local.randf() < 0.30 + minf(0.35, float(distance) * 0.04):
		count += 1
	var table: Array = [["coin", 28], ["energy", 18], ["time", 20], ["crown", 9], ["vision", 8], ["hint", 7], ["scroll", 16 if target_fragments < TARGET_FRAGMENTS else 4]]
	var total: int = 0
	for row in table:
		total += int(row[1])
	for i in range(count):
		var cell := chunk * CHUNK + Vector2i(local.randi_range(0, CHUNK - 1), local.randi_range(0, CHUNK - 1))
		if occupied_cache.has(cell) or pickups.has(cell) or (absi(cell.y) <= 1 and absi(cell.x) <= 5):
			continue
		var roll: int = local.randi_range(0, total - 1)
		for row in table:
			roll -= int(row[1])
			if roll < 0:
				pickups[cell] = String(row[0])
				break

func _pick_target_word() -> void:
	var pool: Array[Dictionary] = []
	var max_difficulty: int = 1 if int(run_stats.get("words", 0)) < 8 else (2 if int(run_stats.get("targets", 0)) < 2 else 3)
	for item in word_bank:
		var answer: String = item["answer"]
		if used.has(answer) or answer.length() < 4 or answer.length() > 7 or int(item["difficulty"]) > max_difficulty:
			continue
		pool.append(item)
	target_word = pool[rng.randi_range(0, pool.size() - 1)] if not pool.is_empty() else {}
	target_fragments = 0
	_update_target_slot()

func _target_pattern() -> String:
	var answer: String = String(target_word.get("answer", ""))
	var parts: PackedStringArray = []
	for i in range(answer.length()):
		var show: bool = (i == 0 and target_fragments >= 2) or (i == answer.length() - 1 and target_fragments >= 3)
		parts.append(answer[i] if show else "_")
	return " ".join(parts)

func _update_target_slot(pulse: bool = false) -> void:
	if not is_instance_valid(target_label):
		return
	if target_word.is_empty():
		target_label.text = T("target_none")
	elif target_fragments <= 0:
		target_label.text = T("target_locked")
	else:
		target_label.text = "%s  ·  %s" % [String(target_word["clue"]), _target_pattern()]
	for i in range(target_pips.get_child_count()):
		var pip: Control = target_pips.get_child(i)
		pip.modulate = Color(1, 1, 1, 1) if i < target_fragments else Color(1, 1, 1, 0.22)
	if pulse:
		var tw := target_panel.create_tween()
		target_panel.pivot_offset = target_panel.size * 0.5
		tw.tween_property(target_panel, "scale", Vector2(1.06, 1.06), 0.12)
		tw.tween_property(target_panel, "scale", Vector2.ONE, 0.2)

func _complete_target_word(cells: Array[Vector2i]) -> void:
	points += 600
	path_time += 30.0
	hints_remaining = mini(HINTS_PER_LEVEL, hints_remaining + 1)
	run_stats["targets"] = int(run_stats["targets"]) + 1
	for i in range(cells.size()):
		board.flash(cells[i], GOLD, 0.1 + float(i) * 0.06, 0.9)
		board.ripple(cells[i], 0.1 + float(i) * 0.06, 0.14)
	_toast(T("toast_target"))
	_pick_target_word()

# --- Inimigos ----------------------------------------------------------------
# seeker : bloco vermelho que da 1 passo por palavra rumo a palavra mais proxima.
# hunter : carrega uma letra e da 2 passos rumo a casa mais proxima com ela.
# zigzag : menor e rapido; 2 passos alternando eixos, mirando a palavra atual.
# jumper : alterna "carregar" e saltar 3 casas de uma vez em linha reta.
const ENEMY_STYLE := {
	"seeker": {"color": Color("#e97d9c"), "size": Vector3(0.72, 0.40, 0.72)},
	"hunter": {"color": Color("#c94f6f"), "size": Vector3(0.76, 0.46, 0.76)},
	"zigzag": {"color": Color("#ff9db3"), "size": Vector3(0.54, 0.32, 0.54)},
	"jumper": {"color": Color("#b84a8a"), "size": Vector3(0.62, 0.62, 0.62)},
}
const ENEMY_HOVER := 0.72

func _enemy_world(cell: Vector2i, y: float = ENEMY_HOVER) -> Vector3:
	return Vector3(float(cell.x) * GAP, y, float(cell.y) * ROW_GAP)

func _spawn_enemy_at(kind: String, cell: Vector2i, decor: bool = false) -> Dictionary:
	var style: Dictionary = ENEMY_STYLE[kind]
	var root := Node3D.new()
	root.position = _enemy_world(cell)
	add_child(root)
	var body := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = style["size"]
	body.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = style["color"]
	material.emission_enabled = true
	material.emission = style["color"]
	material.emission_energy_multiplier = 0.18
	material.roughness = 0.6
	# O inimigo flutua acima do tabuleiro: e desenhado depois das letras e
	# icones dos blocos (que nao usam teste de profundidade) para cobri-los.
	material.no_depth_test = true
	material.render_priority = 10
	body.material_override = material
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)
	# Sombra no tabuleiro: mostra a casa ocupada mesmo durante o salto.
	var shadow := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.62, 0.62)
	shadow.mesh = quad
	var shadow_material := StandardMaterial3D.new()
	shadow_material.albedo_color = Color(0.05, 0.02, 0.06, 0.45)
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = shadow_material
	shadow.position = Vector3(root.position.x, 0.115, root.position.z)
	add_child(shadow)
	var enemy: Dictionary = {"kind": kind, "cell": cell, "node": root, "body": body, "shadow": shadow,
		"letter": "", "charged": false, "phase": 0, "busy": false, "decor": decor, "seed": rng.randf() * TAU}
	if kind == "hunter":
		var letter: String = _most_common_letter()
		enemy["letter"] = letter
		var label := Label3D.new()
		label.text = letter
		label.font = game_font
		label.font_size = 70
		label.pixel_size = 0.006
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.render_priority = 11
		label.modulate = Color("#fff1f4")
		label.position = Vector3(0, 0.05, 0)
		body.add_child(label)
	enemies.append(enemy)
	# Entrada: cai do alto com um pequeno quique.
	body.position.y = 3.0
	var tw := body.create_tween()
	tw.tween_property(body, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return enemy

func _most_common_letter() -> String:
	var counts: Dictionary = {}
	for cell in occupied_cache.keys():
		var l: String = occupied_cache[cell]
		counts[l] = int(counts.get(l, 0)) + 1
	var best: String = "A"
	var best_count: int = -1
	for l in counts.keys():
		if int(counts[l]) > best_count:
			best_count = int(counts[l])
			best = l
	return best

func _clear_enemies() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy["node"]):
			(enemy["node"] as Node).queue_free()
		if is_instance_valid(enemy["shadow"]):
			(enemy["shadow"] as Node).queue_free()
	enemies.clear()

func _remove_enemy(enemy: Dictionary, animated: bool = true) -> void:
	enemies.erase(enemy)
	var node: Node3D = enemy["node"]
	var shadow: Node3D = enemy["shadow"]
	if not animated:
		node.queue_free()
		shadow.queue_free()
		return
	var tw := node.create_tween().set_parallel(true)
	tw.tween_property(node, "scale", Vector3(0.01, 0.01, 0.01), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(shadow, "scale", Vector3(0.01, 0.01, 0.01), 0.35)
	tw.chain().tween_callback(func() -> void:
		node.queue_free()
		shadow.queue_free())

func _spawn_enemy_in_zone(kind: String, zone: Dictionary) -> void:
	var options: Array[Vector2i] = []
	var start_cells: Array[Vector2i] = _cells(words[last_solved_word])
	for cell in _zone_cells(zone):
		if occupied_cache.has(cell) or pickups.has(cell) or cell == exit_cell or _enemy_at(cell):
			continue
		var near: bool = false
		for s in start_cells:
			if absi(s.x - cell.x) + absi(s.y - cell.y) < 5:
				near = true
				break
		if not near:
			options.append(cell)
	if options.is_empty():
		return
	_spawn_enemy_at(kind, options[rng.randi_range(0, options.size() - 1)])

func _maybe_spawn_infinite_enemy() -> void:
	if points < 400:
		return
	var limit: int = mini(3, 1 + points / 2500)
	var active_count: int = 0
	for enemy in enemies:
		if not bool(enemy["decor"]):
			active_count += 1
	if active_count >= limit or (active_count > 0 and rng.randf() > 0.25):
		return
	var distance: int = int(run_stats["distance"])
	var kinds: Array[String] = ["seeker"]
	if distance >= 12 or points >= 1500:
		kinds.append("zigzag")
	if distance >= 24 or points >= 3000:
		kinds.append("hunter")
		kinds.append("jumper")
	var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	var solved: Array = solved_index.keys()
	for attempt in range(30):
		var base: Vector2i = solved[rng.randi_range(0, solved.size() - 1)]
		var offset := Vector2i(rng.randi_range(-6, 6), rng.randi_range(-6, 6))
		if absi(offset.x) + absi(offset.y) < 5:
			continue
		var cell: Vector2i = base + offset
		if not occupied_cache.has(cell) and not pickups.has(cell) and not _enemy_at(cell):
			_spawn_enemy_at(kind, cell)
			_toast(T("toast_enemy_" + kind))
			return

func _step_toward(from: Vector2i, to: Vector2i, prefer_x: int = -1) -> Vector2i:
	var dx: int = signi(to.x - from.x)
	var dy: int = signi(to.y - from.y)
	if prefer_x == 1 and dx != 0:
		return Vector2i(dx, 0)
	if prefer_x == 0 and dy != 0:
		return Vector2i(0, dy)
	if absi(to.x - from.x) >= absi(to.y - from.y):
		return Vector2i(dx, 0) if dx != 0 else Vector2i(0, dy)
	return Vector2i(0, dy) if dy != 0 else Vector2i(dx, 0)

func _nearest_cell(from: Vector2i, candidates: Array) -> Vector2i:
	var best: Vector2i = from
	var best_d: int = 1 << 30
	for c in candidates:
		var cell: Vector2i = c
		var d: int = absi(cell.x - from.x) + absi(cell.y - from.y)
		if d < best_d:
			best_d = d
			best = cell
	return best

## Calcula o caminho do turno de um inimigo (lista de casas visitadas).
func _enemy_path(enemy: Dictionary) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var cell: Vector2i = enemy["cell"]
	var solved_cells: Array = solved_index.keys()
	if solved_cells.is_empty():
		return path
	match String(enemy["kind"]):
		"seeker":
			path.append(cell + _step_toward(cell, _nearest_cell(cell, solved_cells)))
		"hunter":
			var letter_cells: Array = []
			for c in solved_cells:
				if String(occupied_cache.get(c, "")) == String(enemy["letter"]):
					letter_cells.append(c)
			var goal: Vector2i = _nearest_cell(cell, letter_cells if not letter_cells.is_empty() else solved_cells)
			for i in range(2):
				if cell == goal:
					break
				cell += _step_toward(cell, goal)
				path.append(cell)
		"zigzag":
			var current_cells: Array = []
			if last_solved_word >= 0 and last_solved_word < words.size():
				for c in _cells(words[last_solved_word]):
					current_cells.append(c)
			var goal: Vector2i = _nearest_cell(cell, current_cells if not current_cells.is_empty() else solved_cells)
			for i in range(2):
				if cell == goal:
					break
				var phase: int = int(enemy["phase"])
				cell += _step_toward(cell, goal, phase % 2)
				enemy["phase"] = phase + 1
				path.append(cell)
		"jumper":
			if not bool(enemy["charged"]):
				enemy["charged"] = true
				return path
			enemy["charged"] = false
			var goal: Vector2i = _nearest_cell(cell, solved_cells)
			var step: Vector2i = _step_toward(cell, goal)
			var gap: int = absi(goal.x - cell.x) + absi(goal.y - cell.y)
			var length: int = mini(3, gap)
			if step.x != 0:
				length = mini(length, absi(goal.x - cell.x)) if absi(goal.x - cell.x) > 0 else length
			else:
				length = mini(length, absi(goal.y - cell.y)) if absi(goal.y - cell.y) > 0 else length
			path.append(cell + step * maxi(1, length))
	return path

## Turno dos inimigos (apos cada palavra confirmada). Ao alcancar uma palavra
## o inimigo da um pulo e a destroi; se for a palavra atual, a partida acaba.
func _enemy_turn() -> void:
	for enemy in enemies.duplicate():
		if bool(enemy["decor"]) or game_over:
			continue
		var path: Array[Vector2i] = _enemy_path(enemy)
		if path.is_empty():
			if String(enemy["kind"]) == "jumper":
				_animate_enemy_charge(enemy)
			continue
		var hops: Array[Vector2i] = []
		var hit := Vector2i(999999, 999999)
		var leap: bool = String(enemy["kind"]) == "jumper"
		for step in path:
			hops.append(step)
			if solved_index.has(step):
				hit = step
				break
		enemy["cell"] = hops.back()
		if hit == Vector2i(999999, 999999):
			_animate_enemy_hops(enemy, hops, leap)
			continue
		# Colisao: decide qual palavra sera destruida.
		var hit_words: Array[int] = _solved_words_at_cell(hit)
		var fatal: bool = hit_words.has(last_solved_word)
		var victim: int = last_solved_word if fatal else hit_words[0]
		var victim_cells: Array[Vector2i] = []
		for c in _cells(words[victim]):
			var shared: bool = false
			for other in solved_index.get(c, []):
				if int(other) != victim:
					shared = true
			if not shared:
				victim_cells.append(c)
		for c in victim_cells:
			pending_destroy[c] = true
		words[victim]["state"] = "destroyed"
		if fatal:
			# A palavra atual caiu: a derrota e registrada na hora (sem deixar um
			# progresso salvo para refazer a jogada) e o resultado abre depois do pulo.
			game_over = true
			_clear_preview(false)
			_rebuild_word_index()
			_show_result(false, T("reason_enemy"), ENEMY_ATTACK_TIME + 0.2 * float(hops.size() - 1) + 0.8)
		else:
			points = maxi(0, points - 75)
			run_stats["destroyed"] = int(run_stats["destroyed"]) + 1
			_rebuild_word_index()
			if preview_parent == victim:
				_clear_preview(false)
			_message(T("msg_enemy_destroyed"))
		_animate_enemy_attack(enemy, hops, victim_cells, fatal)

func _hop_tween(tw: Tween, node: Node3D, from: Vector3, to: Vector3, height: float, duration: float) -> void:
	tw.tween_method(func(t: float) -> void:
		node.position = from.lerp(to, t) + Vector3(0.0, sin(t * PI) * height, 0.0), 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE)

func _animate_enemy_hops(enemy: Dictionary, hops: Array[Vector2i], leap: bool) -> void:
	var node: Node3D = enemy["node"]
	var body: MeshInstance3D = enemy["body"]
	var shadow: Node3D = enemy["shadow"]
	enemy["busy"] = true
	body.scale = Vector3.ONE
	var tw := node.create_tween()
	var from: Vector3 = node.position
	for cell in hops:
		var to: Vector3 = _enemy_world(cell)
		_hop_tween(tw, node, from, to, 1.4 if leap else 0.35, 0.42 if leap else 0.2)
		var target_shadow := Vector3(to.x, 0.115, to.z)
		tw.parallel().tween_property(shadow, "position", target_shadow, 0.42 if leap else 0.2)
		from = to
	tw.tween_callback(func() -> void: enemy["busy"] = false)

func _animate_enemy_charge(enemy: Dictionary) -> void:
	var body: MeshInstance3D = enemy["body"]
	var tw := body.create_tween()
	tw.tween_property(body, "scale", Vector3(1.15, 0.6, 1.15), 0.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(body, "scale", Vector3(1.05, 0.8, 1.05), 0.3)
	_toast(T("toast_jumper_charge"))

func _animate_enemy_attack(enemy: Dictionary, hops: Array[Vector2i], victim_cells: Array[Vector2i], fatal: bool) -> void:
	var node: Node3D = enemy["node"]
	var body: MeshInstance3D = enemy["body"]
	var shadow: Node3D = enemy["shadow"]
	enemy["busy"] = true
	enemies.erase(enemy)
	var tw := node.create_tween()
	var from: Vector3 = node.position
	for i in range(hops.size() - 1):
		var to: Vector3 = _enemy_world(hops[i])
		_hop_tween(tw, node, from, to, 0.35, 0.2)
		from = to
	var land: Vector3 = _enemy_world(hops.back(), 0.36)
	# Preparacao: o bloco se encolhe antes do pulo.
	tw.tween_property(body, "scale", Vector3(1.25, 0.55, 1.25), 0.16).set_trans(Tween.TRANS_SINE)
	tw.tween_property(body, "scale", Vector3(0.85, 1.3, 0.85), 0.1)
	_hop_tween(tw, node, from, land, 2.1, 0.55)
	tw.parallel().tween_property(shadow, "position", Vector3(land.x, 0.115, land.z), 0.55)
	tw.tween_property(body, "scale", Vector3(1.45, 0.45, 1.45), 0.08)
	tw.tween_callback(func() -> void:
		_play_word_destruction(victim_cells, hops.back())
		_shake_camera(0.18))
	tw.tween_property(body, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.25)
	tw.tween_callback(func() -> void:
		var dummy: Dictionary = enemy
		enemies.append(dummy)
		_remove_enemy(dummy, true))

## A palavra atingida fica vermelha, treme e se apaga letra por letra.
func _play_word_destruction(cells: Array[Vector2i], impact: Vector2i) -> void:
	board.ripple_area(impact, 4, -0.16, 0.05)
	for i in range(cells.size()):
		var c: Vector2i = cells[i]
		var d: int = absi(c.x - impact.x) + absi(c.y - impact.y)
		board.flash(c, DANGER, float(d) * 0.04, 0.4, true)
	var timer := get_tree().create_timer(0.65)
	timer.timeout.connect(func() -> void:
		for i in range(cells.size()):
			var c: Vector2i = cells[i]
			pending_destroy.erase(c)
			board.clear_flash(c)
			fading_letters[c] = true
			var d: int = absi(c.x - impact.x) + absi(c.y - impact.y)
			pending_delays[c] = [float(d) * 0.06, 0.55]
		_refresh_board())

func _shake_camera(strength: float) -> void:
	var tw := camera.create_tween()
	var base_h: float = camera.h_offset
	for i in range(5):
		tw.tween_property(camera, "h_offset", base_h + randf_range(-strength, strength), 0.04)
	tw.tween_property(camera, "h_offset", base_h, 0.05)

# =============================================================================
# 8. RENDERIZACAO: ESTADO DE CADA CASA -> BOARDVIEW
# =============================================================================
func _branch_side_directions(anchor_cell: Vector2i) -> Array[Vector2i]:
	var seen: Dictionary = {}
	var word_indices: Array[int] = _solved_words_at_cell(anchor_cell)
	if word_indices.is_empty() and preview_parent >= 0 and preview_parent < words.size():
		word_indices = [preview_parent]
	for word_index in word_indices:
		var axis: Vector2i = Vector2i(words[word_index]["dir"])
		var perp: Vector2i = Vector2i(0, 1) if axis.x != 0 else Vector2i(1, 0)
		seen[perp] = true
		seen[-perp] = true
	var directions: Array[Vector2i] = []
	for key in seen.keys():
		directions.append(key)
	return directions

func _reveal_branch_corner_tiles(anchor_cell: Vector2i) -> void:
	for side in _branch_side_directions(anchor_cell):
		var side_cell: Vector2i = anchor_cell + side
		if not board.has(side_cell):
			_create_tile(side_cell, true)

func _create_tile(cell: Vector2i, from_abyss_fast: bool = false) -> void:
	var look: Array = _tile_look(cell, String(tile_state.get(cell, "base")), {})
	if from_abyss_fast:
		board.create(cell, look[0], look[1], look[2], 0.0, -0.65, 0.34)
	elif emerge_until > clock:
		var d: int = absi(cell.x - emerge_origin.x) + absi(cell.y - emerge_origin.y)
		board.create(cell, look[0], look[1], look[2], minf(1.4, float(d) * 0.04), -1.1, 0.8)
	else:
		board.create(cell, look[0], look[1], look[2])

## Cor do topo, cor da saia e altura de cada tipo de casa (mesma paleta do jogo).
func _tile_look(p: Vector2i, kind: String, solved_cells: Dictionary) -> Array:
	var top: Color = BASE
	var skirt: Color = SIDE_EMPTY
	var h: float = 0.0
	match kind:
		"solved":
			top = SOLVED; skirt = SIDE_SOLVED; h = 0.015
		"blocked_outer":
			top = OUTER_TILE; skirt = OUTER_SKIRT; h = -0.01
		"current_word":
			top = CURRENT_WORD; skirt = CURRENT_WORD_SIDE; h = 0.03
		"current_outer":
			top = Color("#b59b45"); skirt = Color("#76632d"); h = 0.0
		"outer_highlight":
			top = Color("#aaa58f"); skirt = Color("#686451"); h = 0.0
		"outer_empty":
			top = OUTER_TILE; skirt = OUTER_SKIRT; h = -0.01
		"preview":
			top = Color("#e8e4cf"); skirt = SIDE_ACTIVE; h = 0.025
		"draft":
			top = Color("#aaa58f"); skirt = Color("#686451"); h = 0.0
		"selected":
			top = SELECTED; skirt = SIDE_ACTIVE; h = 0.045
		"focus", "anchor_focus":
			top = CURRENT_LETTER; skirt = SIDE_ACTIVE; h = 0.065
		"side_option":
			top = ACTIVE; skirt = SIDE_PREVIEW; h = 0.055
		"exit":
			top = EXIT_TOP; skirt = SIDE_EXIT; h = -0.16
		"exit_lit":
			top = EXIT_TOP; skirt = SIDE_EXIT; h = 0.015
		"pickup_gold":
			top = GOLD; skirt = Color("#a58b50"); h = 0.025
		"pickup_blue":
			top = Color("#79bac8"); skirt = Color("#436d7c"); h = 0.025
		"pickup_scroll":
			top = Color("#e3b27a"); skirt = Color("#94653a"); h = 0.025
	return [top, skirt, h]

## Calcula o estado logico de cada casa e envia para o BoardView somente o
## que mudou. Transicoes, ondas e atrasos sao definidos em pending_delays.
func _refresh_board() -> void:
	tile_state.clear()
	var letters: Dictionary = {}
	var solved_cells: Dictionary = {}
	for word in words:
		var state: String = word["state"]
		if state == "destroyed" or state == "expired":
			continue
		var cells: Array[Vector2i] = _cells(word)
		var answer: String = word["answer"]
		for i in range(cells.size()):
			var p: Vector2i = cells[i]
			if state == "solved":
				tile_state[p] = "blocked_outer" if level_mode and not _inside_level(p) else "solved"
				solved_cells[p] = true
				letters[p] = answer[i]
	# Palavras destruidas aguardando o golpe do inimigo continuam visiveis.
	for p in pending_destroy.keys():
		if not tile_state.has(p):
			tile_state[p] = "solved"
			letters[p] = String(_letter_from_any_word(p))
	# Rascunho visual: apenas as letras realmente digitadas na ancora atual.
	if preview_parent >= 0 and preview_anchor >= 0 and mode != Mode.MENU:
		var key: String = _draft_key(preview_parent, preview_anchor)
		if drafts.has(key) and preview.is_empty():
			var d: Vector2i = drafts[key].get("dir", Vector2i.ZERO)
			var typed_draft: String = String(drafts[key].get("text", "")).to_upper()
			if d != Vector2i.ZERO and typed_draft.length() > 1:
				var start: Vector2i = _cells(words[preview_parent])[preview_anchor]
				for j in range(typed_draft.length()):
					var cell: Vector2i = start + d * j
					if tile_state.get(cell, "") != "solved":
						tile_state[cell] = "draft"
						letters[cell] = typed_draft[j]
	var typed: String = entry.text.strip_edges().to_upper()
	if not preview.is_empty():
		var cells: Array[Vector2i] = _cells(preview)
		for i in range(cells.size()):
			var p: Vector2i = cells[i]
			if tile_state.get(p, "") != "blocked_outer":
				tile_state[p] = "selected" if i < typed.length() else "preview"
				if i < typed.length():
					letters[p] = typed[i]
	var focus_cell := Vector2i(999999, 999999)
	if not preview.is_empty():
		var focus_cells: Array[Vector2i] = _cells(preview)
		focus_cell = focus_cells[mini(typed.length(), focus_cells.size() - 1)]
	elif preview_parent >= 0 and preview_anchor >= 0 and preview_parent < words.size():
		focus_cell = _cells(words[preview_parent])[preview_anchor]
	var highlighted_parent: int = preview_parent if preview_parent >= 0 else last_solved_word
	if highlighted_parent >= 0 and highlighted_parent < words.size() and words[highlighted_parent]["state"] == "solved":
		for source_cell in _cells(words[highlighted_parent]):
			var s: String = tile_state.get(source_cell, "")
			if s == "solved":
				tile_state[source_cell] = "current_word"
			elif s == "blocked_outer":
				tile_state[source_cell] = "current_outer"
	if not preview.is_empty():
		for preview_cell in _cells(preview):
			if solved_cells.has(preview_cell):
				tile_state[preview_cell] = "anchor_focus"
	if tile_state.has(focus_cell) or board.has(focus_cell):
		tile_state[focus_cell] = "focus"
	# Blocos laterais: lados ainda livres para onde a palavra pode crescer.
	if mode != Mode.MENU and preview_parent >= 0 and preview_parent < words.size() and preview_anchor >= 0:
		var anchor_cell: Vector2i = _cells(words[preview_parent])[preview_anchor]
		for side_dir in _branch_side_directions(anchor_cell):
			if side_dir == preview_dir:
				continue
			var side_cell: Vector2i = anchor_cell + side_dir
			if (level_mode and side_cell == exit_cell) or solved_cells.has(side_cell):
				continue
			if tile_state.get(side_cell, "base") in ["base", "preview"]:
				tile_state[side_cell] = "side_option"
	# Aplica no BoardView.
	for raw in board.cells():
		var p: Vector2i = raw
		var kind: String = tile_state.get(p, "base")
		var look_kind: String = kind
		var inside: bool = _inside_level(p)
		if level_mode and not inside:
			if kind in ["selected", "preview", "focus", "anchor_focus", "draft"]:
				look_kind = "outer_highlight"
			elif kind == "base" or kind == "side_option":
				look_kind = "outer_empty" if kind == "base" else "outer_highlight"
		if kind == "base" and pickups.has(p):
			var pk: String = pickups[p]
			look_kind = "pickup_gold" if pk in ["coin", "crown"] else ("pickup_scroll" if pk == "scroll" else "pickup_blue")
		if level_mode and p == exit_cell:
			look_kind = "exit_lit" if letters.has(p) else "exit"
		var look: Array = _tile_look(p, look_kind, solved_cells)
		var delay: float = 0.0
		var duration: float = 0.18
		if pending_delays.has(p):
			var timing: Array = pending_delays[p]
			delay = float(timing[0])
			duration = float(timing[1])
		board.set_target(p, look[0], look[1], look[2], delay, duration)
		var letter: String = String(letters.get(p, ""))
		var tile = board.get_tile(p)
		if tile != null and tile.letter != letter:
			if letter.is_empty():
				board.set_letter(p, "", TILE_LETTER, fading_letters.has(p))
			else:
				board.set_letter(p, letter, Color("#34313a") if kind == "draft" else TILE_LETTER)
		# Itens continuam visiveis sob a previa de uma palavra (ate a letra ser digitada).
		var icon: String = String(pickups.get(p, "")) if kind in ["base", "side_option", "preview", "focus"] and letter.is_empty() else ""
		if level_mode and p == exit_cell:
			icon = ""
		if tile != null and tile.icon != icon:
			board.set_icon(p, icon)
		board.set_pulse(p, level_mode and p == exit_cell)
	pending_delays.clear()
	fading_letters.clear()
	_update_hud()

func _letter_from_any_word(cell: Vector2i) -> String:
	for i in range(words.size() - 1, -1, -1):
		var cells: Array[Vector2i] = _cells(words[i])
		var k: int = cells.find(cell)
		if k >= 0:
			return String(words[i]["answer"])[k]
	return ""

## Garante que existam blocos para tudo o que a camera enxerga. No Diario o
## tabuleiro inteiro (todos os circulos) existe de uma vez; no Infinito e no
## menu somente a area visivel, criada/descartada conforme a camera anda.
func _sync_visible_board(force: bool = false) -> void:
	if transition_busy and not force:
		return
	var view_size: Vector2 = get_viewport().get_visible_rect().size
	var center: Vector2i = _screen_to_cell(view_size * 0.5)
	var aspect: float = view_size.x / maxf(1.0, view_size.y)
	var pitch_factor: float = maxf(0.85, sin(deg_to_rad(-CAMERA_PITCH)))
	var radius := Vector2i(maxi(VISIBLE_RADIUS_X, ceili(camera.size * aspect / (2.0 * GAP)) + 3), maxi(VISIBLE_RADIUS_Y, ceili(camera.size / (2.0 * ROW_GAP * pitch_factor)) + 4))
	if not force and center == visible_origin and radius == visible_radius and view_size == visible_view_size:
		return
	visible_origin = center
	visible_radius = radius
	visible_view_size = view_size
	var needed: Dictionary = {}
	if mode == Mode.DAILY:
		for zone in zones:
			for cell in _zone_cells(zone):
				needed[cell] = true
	else:
		for y in range(center.y - radius.y, center.y + radius.y + 1):
			for x in range(center.x - radius.x, center.x + radius.x + 1):
				needed[Vector2i(x, y)] = true
		if mode == Mode.INFINITE:
			var c0 := Vector2i(floori(float(center.x - radius.x) / CHUNK), floori(float(center.y - radius.y) / CHUNK))
			var c1 := Vector2i(floori(float(center.x + radius.x) / CHUNK), floori(float(center.y + radius.y) / CHUNK))
			for cy in range(c0.y, c1.y + 1):
				for cx in range(c0.x, c1.x + 1):
					_generate_chunk(Vector2i(cx, cy))
	for cell in occupied_cache.keys():
		needed[cell] = true
	for cell in pending_destroy.keys():
		needed[cell] = true
	if not preview.is_empty():
		for cell in _cells(preview):
			needed[cell] = true
	if mode != Mode.MENU and preview_parent >= 0 and preview_parent < words.size() and preview_anchor >= 0:
		var anchor_cell: Vector2i = _cells(words[preview_parent])[preview_anchor]
		for side in _branch_side_directions(anchor_cell):
			needed[anchor_cell + side] = true
	for raw in board.cells():
		var p: Vector2i = raw
		if not needed.has(p):
			var outer: bool = level_mode and not _inside_level(p)
			if outer:
				board.remove(p, true, 0.0, 0.72)
			else:
				board.remove(p)
	var created: bool = false
	for p in needed.keys():
		if not board.has(p):
			var outer_new: bool = level_mode and not _inside_level(p)
			_create_tile(p, outer_new)
			created = true
	if created and not force:
		_refresh_board()

# =============================================================================
# 9. ETAPAS DO DIARIO, RESULTADO, PLACARES E COMPARTILHAMENTO
# =============================================================================
# --- Salvar e retomar o Diario -----------------------------------------------------
func _save_resume() -> void:
	if mode != Mode.DAILY or practice or game_over or daily_day < 0:
		return
	stats.save_resume(lang, daily_day, _snapshot())
	resume_saved_at = elapsed

func _snapshot() -> Dictionary:
	var word_list: Array = []
	for w in words:
		word_list.append({"answer": w["answer"], "clue": w.get("clue", ""), "category": w.get("category", "GERAL"),
			"difficulty": int(w.get("difficulty", 1)), "start": w["start"], "dir": w["dir"],
			"state": w["state"], "spawned": bool(w.get("spawned", false))})
	var enemy_list: Array = []
	for e in enemies:
		if not bool(e["decor"]):
			enemy_list.append({"kind": e["kind"], "cell": e["cell"], "letter": e["letter"], "charged": e["charged"], "phase": e["phase"]})
	return {"v": 1, "words": word_list, "used": used.keys(), "zones": zones.duplicate(true), "level": level_number,
		"points": points, "coins": coins, "crowns": crowns, "energy": energy, "combo": combo,
		"hints": hints_remaining, "elapsed": elapsed, "stage_elapsed": stage_elapsed,
		"penalty": time_penalty_banked, "pickups": pickups.duplicate(), "exit": exit_cell,
		"route": Array(level_route), "pins": fixed_branch_answers.duplicate(), "category": current_category,
		"records": Array(stage_records).duplicate(true), "run_stats": run_stats.duplicate(),
		"enemies": enemy_list, "rng": rng.state, "last": last_solved_word}

func _restore_snapshot(snap: Dictionary) -> void:
	words.clear()
	for w in snap.get("words", []):
		words.append((w as Dictionary).duplicate(true))
	used.clear()
	for answer in snap.get("used", []):
		used[answer] = true
	zones.clear()
	for z in snap.get("zones", []):
		zones.append((z as Dictionary).duplicate())
	level_number = int(snap.get("level", 1))
	points = int(snap.get("points", 0))
	coins = int(snap.get("coins", 0))
	crowns = int(snap.get("crowns", 0))
	energy = int(snap.get("energy", ENERGY_MAX))
	combo = int(snap.get("combo", 0))
	hints_remaining = int(snap.get("hints", HINTS_PER_LEVEL))
	elapsed = float(snap.get("elapsed", 0.0))
	stage_elapsed = float(snap.get("stage_elapsed", 0.0))
	time_penalty_banked = int(snap.get("penalty", 0))
	pickups = (snap.get("pickups", {}) as Dictionary).duplicate()
	exit_cell = snap.get("exit", Vector2i(999999, 999999))
	level_route.clear()
	for c in snap.get("route", []):
		level_route.append(c)
	fixed_branch_answers = (snap.get("pins", {}) as Dictionary).duplicate()
	current_category = String(snap.get("category", "GERAL"))
	stage_records.clear()
	for r in snap.get("records", []):
		stage_records.append((r as Dictionary).duplicate())
	run_stats = (snap.get("run_stats", run_stats) as Dictionary).duplicate()
	last_solved_word = clampi(int(snap.get("last", 0)), 0, words.size() - 1)
	_rebuild_word_index()
	for e in snap.get("enemies", []):
		var enemy: Dictionary = _spawn_enemy_at(String(e["kind"]), e["cell"])
		enemy["charged"] = bool(e.get("charged", false))
		enemy["phase"] = int(e.get("phase", 0))
		if String(e["kind"]) == "hunter":
			enemy["letter"] = String(e.get("letter", ""))
			for child in (enemy["body"] as Node).get_children():
				if child is Label3D:
					(child as Label3D).text = enemy["letter"]
	rng.state = int(snap.get("rng", rng.state))
	resume_saved_at = elapsed

## Partida que vale para o placar do dia (nao e treino nem Diario anterior).
func _counts_as_today() -> bool:
	return mode == Mode.DAILY and not practice and daily_day == StatsStore.local_day()

func _stage_penalty() -> int:
	return int(stage_elapsed) * (2 + _progression_level())

func _display_score() -> int:
	if mode == Mode.DAILY:
		return maxi(0, points - time_penalty_banked - _stage_penalty())
	return points

## A saida funciona como um botao: afunda, libera uma onda e abre a proxima etapa.
func _finish_at_portal() -> void:
	game_over = true
	stage_records.append({"stage": level_number, "crowns": crowns, "completed": true, "time": int(stage_elapsed)})
	time_penalty_banked += _stage_penalty()
	stage_elapsed = 0.0
	board.ripple(exit_cell, 0.25, -0.14)
	board.ripple_area(exit_cell, 7, 0.07, 0.07)
	var epoch_words: int = words.size()
	var timer := get_tree().create_timer(2.15)
	timer.timeout.connect(func() -> void:
		if mode != Mode.DAILY or words.size() != epoch_words:
			return
		if level_number < CAMPAIGN_LEVELS:
			_advance_diary_stage()
		else:
			_show_result(true, T("reason_daily_done")))

## Letra da palavra carregada (a partir do meio) que tem candidatas para ramificar.
func _best_restart_anchor(index: int) -> int:
	var cells: Array[Vector2i] = _cells(words[index])
	var middle: int = cells.size() / 2
	var dir: Vector2i = words[index]["dir"]
	var sides: Array[Vector2i] = [Vector2i(dir.y, dir.x), -Vector2i(dir.y, dir.x)]
	for offset in range(cells.size()):
		for anchor in [middle - offset, middle + offset]:
			if anchor < 0 or anchor >= cells.size() or not _inside_level(cells[anchor]):
				continue
			for side in sides:
				if not _possible_children(index, anchor, side).is_empty():
					return anchor
	return middle

## Em vez de recomecar, o tabuleiro cresce: um circulo maior se abre a partir
## da palavra que tocou a saida. Palavras e circulos antigos permanecem.
func _advance_diary_stage() -> void:
	var carried: Dictionary = words[last_solved_word]
	var carried_cells: Array[Vector2i] = _cells(carried)
	# A palavra que tocou a saida piscou e ficou verde; agora o verde se desfaz
	# e ela volta a cor normal de palavra resolvida.
	for i in range(carried_cells.size()):
		board.flash(carried_cells[i], SUCCESS, float(i) * 0.03, 0.9)
	var center: Vector2i = carried_cells[carried_cells.size() / 2]
	var previous_capacity: int = _energy_capacity()
	level_number += 1
	zones.append({"center": center, "radius": float(STAGE_RADII[level_number - 1])})
	_clear_enemies()
	_clear_preview(false)
	drafts.clear()
	preferred_branch_direction = Vector2i.ZERO
	current_category = String(carried.get("category", current_category))
	energy = mini(_energy_capacity(), energy + maxi(1, _energy_capacity() - previous_capacity))
	exit_cell = Vector2i(999999, 999999)
	_begin_stage()
	game_over = false
	emerge_origin = center
	emerge_until = clock + 2.6
	_sync_visible_board(true)
	_refresh_board()
	var keep_word: int = last_solved_word
	last_solved_word = -1
	_select_anchor(keep_word, _best_restart_anchor(keep_word))
	camera_pan_offset = Vector2.ZERO
	camera_target = _camera_for_cell(center)
	var normal: float = _normal_camera_size()
	camera_size_override = normal
	var tw := create_tween()
	tw.tween_property(self, "camera_size_override", _zone_fit_size(_current_zone()), 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(1.15)
	tw.tween_property(self, "camera_size_override", normal, 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: camera_size_override = -1.0)
	_toast(T("toast_stage") % [level_number, CAMPAIGN_LEVELS])
	_message(T("msg_stage") % [level_number, String(carried["answer"])])
	if _counts_as_today():
		stats.save_daily_progress(lang, _daily_progress(false))
	_save_resume()
	_analytics_event("level_start", {"level": level_number})

func _daily_progress(victory: bool) -> Dictionary:
	var stage_list: Array = []
	for record in stage_records:
		stage_list.append({"crowns": int(record["crowns"]), "completed": bool(record["completed"])})
	if not victory and stage_list.size() < level_number:
		stage_list.append({"crowns": crowns, "completed": false})
	var penalty: int = time_penalty_banked + (0 if victory else _stage_penalty())
	var bonus: int = energy * ENERGY_FINISH_BONUS if victory else 0
	return {
		"victory": victory, "stage": level_number, "score": maxi(0, points + bonus - penalty),
		"points": points, "bonus": bonus, "penalty": penalty,
		"words": int(run_stats.get("words", 0)), "crossings": int(run_stats.get("crossings", 0)),
		"crowns": int(run_stats.get("crowns", 0)), "coins": int(run_stats.get("coins", 0)),
		"time": int(elapsed), "hints": int(run_stats.get("hints_used", 0)),
		"destroyed": int(run_stats.get("destroyed", 0)), "max_combo": int(run_stats.get("max_combo", 0)),
		"energy": energy, "stages": stage_list, "number": StatsStore.number_for_day(daily_day), "day": daily_day, "lang": lang,
	}

## delay: espera antes de afastar a camera e abrir o painel (ex.: animacao do
## inimigo). O resultado e gravado imediatamente.
func _show_result(victory: bool, reason: String, delay: float = 0.0) -> void:
	if not result_data.is_empty():
		return
	game_over = true
	var data: Dictionary
	if mode == Mode.DAILY:
		data = _daily_progress(victory)
		data["practice"] = practice
		if not practice:
			stats.clear_resume(lang, daily_day)
		if _counts_as_today():
			stats.record_daily(lang, data)
		elif not practice:
			stats.record_archive(lang, int(data["number"]), data)
	else:
		data = {"victory": false, "score": points, "words": int(run_stats["words"]), "crossings": int(run_stats["crossings"]),
			"crowns": int(run_stats["crowns"]), "coins": int(run_stats["coins"]), "time": int(elapsed),
			"hints": int(run_stats["hints_used"]), "destroyed": int(run_stats["destroyed"]),
			"max_combo": int(run_stats["max_combo"]), "distance": int(run_stats["distance"]),
			"targets": int(run_stats["targets"]), "lang": lang}
		data["record"] = stats.record_infinite(lang, data)
	data["reason"] = reason
	data["mode"] = "daily" if mode == Mode.DAILY else "infinite"
	result_data = data
	_analytics_event("game_end", {"level": level_number, "score": int(data["score"]), "victory": victory, "words": int(data["words"]), "practice": practice})
	# Timer da arvore (nao um tween do inimigo, que some antes de terminar).
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
		if result_data != data:
			return
	_show_trail_camera()
	var timer := get_tree().create_timer(0.9)
	timer.timeout.connect(func() -> void: _build_result_panel(data))

## Afasta a camera para mostrar o rastro inteiro: os circulos e as palavras.
func _show_trail_camera() -> void:
	var min_c := Vector2(INF, INF)
	var max_c := Vector2(-INF, -INF)
	var points_list: Array[Vector2] = []
	for zone in zones:
		var c: Vector2i = zone["center"]
		var r: float = float(zone["radius"])
		points_list.append(Vector2(c) - Vector2(r, r))
		points_list.append(Vector2(c) + Vector2(r, r))
	for cell in occupied_cache.keys():
		points_list.append(Vector2(cell))
	if points_list.is_empty():
		return
	for p in points_list:
		min_c = min_c.min(p)
		max_c = max_c.max(p)
	var mid: Vector2 = (min_c + max_c) * 0.5
	camera_pan_offset = Vector2.ZERO
	camera_target = Vector3(mid.x * GAP, 25.0, mid.y * ROW_GAP + CAMERA_BACK_OFFSET)
	var view: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = view.x / maxf(1.0, view.y)
	var span: Vector2 = max_c - min_c + Vector2(2, 2)
	var fit: float = maxf(span.y * ROW_GAP * sin(deg_to_rad(-CAMERA_PITCH)), span.x * GAP / maxf(0.4, aspect)) * 1.15
	# Parte do tamanho atual (o override pode estar desligado, em -1).
	camera_size_override = camera.size
	camera_zoom_factor = 1.0
	map_vision_moves = 0
	level_intro_remaining = 0.0
	var tw := create_tween()
	tw.tween_property(self, "camera_size_override", clampf(fit, _normal_camera_size(), 90.0), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sync_visible_board(true)
	_refresh_board()

## Texto de compartilhar no estilo dos jogos diarios (term.ooo, Conexo): uma
## frase com o numero e a data do desafio, uma linha de emojis com o resultado
## de cada etapa (sem revelar palavras) e o link do jogo.
func _share_text(data: Dictionary) -> String:
	var lines: PackedStringArray = []
	var url: String = "https://%s/" % SITE_URL
	if String(data.get("mode", "daily")) == "daily":
		var victory: bool = bool(data.get("victory", false))
		var stage: int = int(data.get("stage", 1))
		var number: int = int(data.get("number", StatsStore.puzzle_number()))
		var day: int = int(data.get("day", StatsStore.day_for_number(number)))
		if bool(data.get("practice", false)):
			lines.append(T("share_practice_won") % CAMPAIGN_LEVELS if victory else T("share_practice_lost") % [stage, CAMPAIGN_LEVELS])
		elif victory:
			lines.append(T("share_daily_won") % [number, _format_date(day), CAMPAIGN_LEVELS])
		else:
			lines.append(T("share_daily_lost") % [number, _format_date(day), stage, CAMPAIGN_LEVELS])
		lines.append("")
		var row: String = ""
		var stage_list: Array = data.get("stages", [])
		for i in range(CAMPAIGN_LEVELS):
			if i < stage_list.size():
				row += "🟩" if bool((stage_list[i] as Dictionary).get("completed", false)) else "🟥"
			else:
				row += "⬛"
		lines.append(row)
		lines.append(T("share_daily_line") % [int(data.get("crowns", 0)), CAMPAIGN_LEVELS * 3, _format_int(int(data.get("score", 0))), _format_clock(int(data.get("time", 0)))])
	else:
		lines.append(T("share_infinite") % [_format_int(int(data.get("score", 0))), int(data.get("words", 0))])
		lines.append("")
		lines.append(T("share_infinite_line") % [int(data.get("distance", 0)), int(data.get("targets", 0)), int(data.get("crowns", 0))])
	lines.append("")
	lines.append(url)
	return "\n".join(lines)

func _format_date(day: int) -> String:
	var d: Dictionary = Time.get_date_dict_from_unix_time(day * 86400)
	if lang == "en":
		return "%02d/%02d/%04d" % [int(d["month"]), int(d["day"]), int(d["year"])]
	return "%02d/%02d/%04d" % [int(d["day"]), int(d["month"]), int(d["year"])]

func _share(text: String) -> void:
	DisplayServer.clipboard_set(text)
	if OS.has_feature("web"):
		var payload: String = JSON.stringify(text)
		JavaScriptBridge.eval("(function(t){try{if(navigator.share&&/Android|iPhone|iPad|Mobile/i.test(navigator.userAgent)){navigator.share({text:t}).catch(function(){});}else if(navigator.clipboard){navigator.clipboard.writeText(t);}}catch(e){}})(" + payload + ");", true)
	_toast(T("toast_copied"))
	_analytics_event("share", {"mode": String(result_data.get("mode", "daily"))})

func _format_clock(seconds: int) -> String:
	seconds = maxi(0, seconds)
	if seconds >= 3600:
		return "%d:%02d:%02d" % [seconds / 3600, (seconds / 60) % 60, seconds % 60]
	return "%d:%02d" % [seconds / 60, seconds % 60]

func _format_int(value: int) -> String:
	var s: String = str(absi(value))
	var out: String = ""
	while s.length() > 3:
		out = (" " if lang == "pt" else ",") + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if value < 0 else "") + s + out

func _analytics_event(event_name: String, properties: Dictionary = {}) -> void:
	if not OS.has_feature("web"):
		return
	# Somente dados agregados; nunca envia palavras digitadas ou dados pessoais.
	var payload: Dictionary = properties.duplicate()
	payload["game_mode"] = "daily" if mode == Mode.DAILY else ("infinite" if mode == Mode.INFINITE else "menu")
	payload["language"] = lang
	JavaScriptBridge.eval("if (typeof window.awTrack === 'function') window.awTrack(" + JSON.stringify(event_name) + ", " + JSON.stringify(payload) + ");", true)

# =============================================================================
# 10. INTERFACE: HUD, MENU, PAINEIS, TUTORIAL E PLACAR
# =============================================================================
var hud_layer: CanvasLayer
var menu_layer: CanvasLayer
var toast_layer: CanvasLayer
var toast_tween: Tween

func _panel_style(fill: Color, edge: Color, radius: int = 22, border: int = 2, margin: int = 16) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _key_style(fill: Color, edge: Color) -> StyleBoxFlat:
	# Botoes desenhados como as teclas/blocos do tabuleiro: borda inferior grossa.
	var style := _panel_style(fill, edge, 14, 2, 10)
	style.border_width_bottom = 5
	style.border_color = edge
	return style

## Multiplicador de tamanho usado enquanto um painel grande (resultado, placar,
## Diarios anteriores) e montado. Os tamanhos de fonte e blocos sao maiores de
## verdade, em vez de esticar o painel com "scale", que deixava o texto borrado.
var ui_mult: float = 1.0

func _s(value: float) -> int:
	return roundi(value * ui_mult)

func _make_label(text_value: String, size: int = 23, color: Color = TEXT) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", _s(size))
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _make_button(text_value: String, callback: Callable, style: String = "key", height: float = 48.0) -> Button:
	var button := Button.new()
	button.text = text_value
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = _s(height)
	button.add_theme_font_size_override("font_size", _s(20))
	var fill: Color = KEY
	var edge: Color = Color("#667496")
	var font_color: Color = TEXT
	match style:
		"gold":
			fill = CURRENT_WORD; edge = CURRENT_WORD_SIDE; font_color = Color("#2b2a33")
		"lilac":
			fill = SOLVED; edge = SIDE_SOLVED; font_color = Color("#22202c")
		"green":
			fill = Color("#67cf76"); edge = Color("#2d6b24"); font_color = Color("#15301a")
	button.add_theme_stylebox_override("normal", _key_style(fill, edge))
	button.add_theme_stylebox_override("hover", _key_style(fill.lightened(0.12), edge))
	button.add_theme_stylebox_override("pressed", _key_style(fill.darkened(0.12), edge.darkened(0.1)))
	button.add_theme_stylebox_override("disabled", _key_style(fill.darkened(0.35), edge.darkened(0.35)))
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_name, font_color)
	button.add_theme_color_override("font_disabled_color", font_color.darkened(0.4))
	button.pressed.connect(callback)
	return button

func _make_icon(path: String, icon_size: float, color: Color = TEXT) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = load(path) as Texture2D
	icon.custom_minimum_size = Vector2(_s(icon_size), _s(icon_size))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = color
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

func _apply_ui_language() -> void:
	for layer in [hud_layer, menu_layer, overlay_layer, toast_layer]:
		if is_instance_valid(layer):
			layer.queue_free()
	_make_ui()
	_layout_hud()

func _make_ui() -> void:
	var game_theme := Theme.new()
	game_theme.default_font = game_font
	game_theme.default_font_size = 20
	# --- HUD da partida -------------------------------------------------------
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = game_theme
	hud_layer.add_child(ui)
	hud_top = PanelContainer.new()
	hud_top.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.17, 0.27, 0.30), Color(0.20, 0.25, 0.38, 0.30)))
	ui.add_child(hud_top)
	var top_column := VBoxContainer.new()
	top_column.add_theme_constant_override("separation", 3)
	hud_top.add_child(top_column)
	top_column.add_child(_make_label("ACROSS WORDS", 24))
	var indicators := HBoxContainer.new()
	indicators.alignment = BoxContainer.ALIGNMENT_CENTER
	indicators.add_theme_constant_override("separation", 8)
	top_column.add_child(indicators)
	indicators.add_child(_make_icon("res://assets/icons/time.svg", 20))
	time_label = _make_label("0:00", 19)
	indicators.add_child(time_label)
	indicators.add_child(_make_icon("res://assets/icons/crown.svg", 20))
	stage_label = _make_label("", 19)
	indicators.add_child(stage_label)
	indicators.add_child(_make_icon("res://assets/icons/energy.svg", 20))
	energy_label = _make_label("", 19)
	indicators.add_child(energy_label)
	score_label = _make_label("", 17)
	top_column.add_child(score_label)
	var clue_panel := PanelContainer.new()
	clue_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.26, 0.31, 0.48, 0.42), Color(0.67, 0.72, 0.91, 0.45)))
	top_column.add_child(clue_panel)
	var clue_row := HBoxContainer.new()
	clue_panel.add_child(clue_row)
	clue_label = _make_label("", 21, Color("#fff1d8"))
	clue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clue_label.custom_minimum_size.y = 45
	clue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clue_row.add_child(clue_label)
	next_clue_button = Button.new()
	next_clue_button.custom_minimum_size = Vector2(52.0, 38.0)
	next_clue_button.focus_mode = Control.FOCUS_NONE
	next_clue_button.tooltip_text = T("swap_tooltip")
	next_clue_button.add_theme_stylebox_override("normal", _key_style(KEY, Color("#667496")))
	next_clue_button.add_theme_stylebox_override("hover", _key_style(KEY.lightened(0.1), Color("#667496")))
	next_clue_button.add_theme_stylebox_override("pressed", _key_style(KEY.darkened(0.1), Color("#667496")))
	next_clue_button.add_theme_stylebox_override("disabled", _key_style(KEY.darkened(0.3), Color("#444c66")))
	next_clue_button.pressed.connect(_next_preview_clue)
	var hint_content := HBoxContainer.new()
	hint_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint_content.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_content.add_theme_constant_override("separation", 3)
	hint_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_content.add_child(_make_icon("res://assets/icons/hint.svg", 13))
	hint_count_label = _make_label("3", 16)
	hint_content.add_child(hint_count_label)
	next_clue_button.add_child(hint_content)
	clue_row.add_child(next_clue_button)
	# Slot da palavra-alvo (Infinito): preenchido pelos pergaminhos coletados.
	target_panel = PanelContainer.new()
	target_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.42, 0.30, 0.17, 0.45), Color("#e3b27a"), 16, 2, 12))
	top_column.add_child(target_panel)
	var target_row := HBoxContainer.new()
	target_row.add_theme_constant_override("separation", 8)
	target_panel.add_child(target_row)
	target_row.add_child(_make_icon("res://assets/icons/scroll.svg", 26, Color("#ffe2bd")))
	target_label = _make_label("", 16, Color("#ffe9cf"))
	target_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	target_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	target_row.add_child(target_label)
	target_pips = HBoxContainer.new()
	target_pips.add_theme_constant_override("separation", 3)
	target_row.add_child(target_pips)
	for i in range(TARGET_FRAGMENTS):
		var pip := PanelContainer.new()
		pip.custom_minimum_size = Vector2(12, 18)
		pip.add_theme_stylebox_override("panel", _panel_style(Color("#e3b27a"), Color("#94653a"), 4, 1, 0))
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		target_pips.add_child(pip)
	target_panel.visible = false

	hud_bottom = PanelContainer.new()
	hud_bottom.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.17, 0.27, 0.30), Color(0.20, 0.25, 0.38, 0.30)))
	ui.add_child(hud_bottom)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	hud_bottom.add_child(column)
	entry = LineEdit.new()
	entry.virtual_keyboard_enabled = false
	entry.max_length = 18
	entry.custom_minimum_size = Vector2(1, 1)
	entry.modulate.a = 0.0
	entry.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	entry.add_theme_font_size_override("font_size", 1)
	entry.text_submitted.connect(func(_value: String) -> void: _submit())
	entry.text_changed.connect(_on_entry_changed)
	column.add_child(entry)
	confirm_button = _make_button(T("confirm"), _submit, "key", 44)
	confirm_button.add_theme_font_size_override("font_size", 22)
	column.add_child(confirm_button)
	message_label = _make_label("", 16, TEXT_DIM)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.custom_minimum_size.y = 20
	column.add_child(message_label)
	hud_keyboard = VBoxContainer.new()
	hud_keyboard.add_theme_constant_override("separation", 4)
	column.add_child(hud_keyboard)
	_add_keyboard_row(hud_keyboard, "QWERTYUIOP")
	_add_keyboard_row(hud_keyboard, "ASDFGHJKL")
	_add_keyboard_row(hud_keyboard, "ZXCVBNM", true)
	header_buttons = HBoxContainer.new()
	header_buttons.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	header_buttons.offset_left = -230.0
	header_buttons.offset_right = -8.0
	header_buttons.offset_top = 8.0
	header_buttons.offset_bottom = 44.0
	header_buttons.alignment = BoxContainer.ALIGNMENT_END
	header_buttons.add_theme_constant_override("separation", 6)
	ui.add_child(header_buttons)
	menu_button = _make_button(T("menu"), _toggle_pause, "key", 34)
	menu_button.add_theme_font_size_override("font_size", 16)
	menu_button.custom_minimum_size.x = 80
	header_buttons.add_child(menu_button)
	restart_button = _make_button(T("restart"), _restart_current, "key", 34)
	restart_button.add_theme_font_size_override("font_size", 16)
	restart_button.custom_minimum_size.x = 100
	header_buttons.add_child(restart_button)

	# --- Menu: cartao de descricao da palavra selecionada + rodape ----------
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 2
	add_child(menu_layer)
	menu_ui = Control.new()
	menu_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_ui.theme = game_theme
	menu_layer.add_child(menu_ui)
	var menu_hint := _make_label(T("menu_hint"), 16, TEXT_DIM)
	menu_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	menu_hint.offset_top = 14
	menu_hint.offset_bottom = 44
	menu_ui.add_child(menu_hint)
	var card := PanelContainer.new()
	card.name = "MenuCard"
	card.add_theme_stylebox_override("panel", _panel_style(Color(0.15, 0.18, 0.28, 0.93), Color(0.67, 0.72, 0.91, 0.55)))
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_ui.add_child(card)
	var card_col := VBoxContainer.new()
	card_col.add_theme_constant_override("separation", 8)
	card.add_child(card_col)
	menu_card_title = _make_label("", 28, CURRENT_WORD)
	card_col.add_child(menu_card_title)
	menu_card_body = _make_label("", 17, TEXT)
	menu_card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_card_body.custom_minimum_size.y = 46
	card_col.add_child(menu_card_body)
	menu_card_button = _make_button(T("menu_play"), func() -> void: _activate_menu_word(last_solved_word), "gold", 56)
	menu_card_button.add_theme_font_size_override("font_size", 24)
	var card_buttons := HBoxContainer.new()
	card_buttons.add_theme_constant_override("separation", 8)
	card_col.add_child(card_buttons)
	menu_card_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_card_button.size_flags_stretch_ratio = 1.6
	card_buttons.add_child(menu_card_button)
	menu_archive_button = _make_button(T("archive_short"), func() -> void: _show_archive_panel(), "lilac", 56)
	menu_archive_button.add_theme_font_size_override("font_size", 18)
	menu_archive_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_buttons.add_child(menu_archive_button)
	menu_footer = HBoxContainer.new()
	menu_footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	menu_footer.offset_left = 16
	menu_footer.offset_right = -16
	menu_footer.offset_top = -58
	menu_footer.offset_bottom = -10
	menu_ui.add_child(menu_footer)
	var author := _make_label(T("credits"), 15, TEXT_DIM)
	author.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	author.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	menu_footer.add_child(author)
	for social in [["X", "https://x.com/valus_suelo"], ["IG", "https://www.instagram.com/sueloarts/"]]:
		var url: String = social[1]
		var sb := _make_button(String(social[0]), func() -> void: OS.shell_open(url), "key", 42)
		sb.custom_minimum_size.x = 46
		menu_footer.add_child(sb)

	# --- Paineis sobrepostos --------------------------------------------------
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 10
	add_child(overlay_layer)
	var overlay_root := Control.new()
	overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.theme = game_theme
	overlay_layer.add_child(overlay_root)
	dim = ColorRect.new()
	dim.color = Color(0.07, 0.09, 0.15, 0.80)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.visible = false
	overlay_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.add_child(center)
	pause_panel = _make_overlay_panel(center)
	var pause_col: VBoxContainer = pause_panel.get_child(0)
	pause_col.add_child(_make_label(T("paused"), 30))
	pause_stats = _make_label("", 18)
	pause_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_col.add_child(pause_stats)
	pause_warning = _make_label(T("pause_warning"), 15, TEXT_DIM)
	pause_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_col.add_child(pause_warning)
	pause_col.add_child(_make_button(T("resume"), _close_pause, "gold", 52))
	pause_col.add_child(_make_button(T("tutorial_button"), func() -> void:
		pause_panel.visible = false
		_show_tutorial(func() -> void: _toggle_pause()), "key", 48))
	pause_col.add_child(_make_button(T("back_menu"), _pause_to_main_menu, "key", 48))
	result_panel = _make_overlay_panel(center, true)
	result_box = result_panel.get_child(0).get_child(0)
	stats_panel = _make_overlay_panel(center, true)
	stats_box = stats_panel.get_child(0).get_child(0)
	tutorial_panel = _make_overlay_panel(center)
	_build_tutorial_panel(tutorial_panel.get_child(0))
	result_peek_button = _make_button(T("show_result"), func() -> void:
		result_peek_button.visible = false
		dim.visible = true
		result_panel.visible = true, "gold", 52)
	result_peek_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	result_peek_button.offset_left = -150
	result_peek_button.offset_right = 150
	result_peek_button.offset_top = -80
	result_peek_button.offset_bottom = -24
	result_peek_button.visible = false
	overlay_root.add_child(result_peek_button)
	# --- Avisos rapidos (toasts) ------------------------------------------------
	toast_layer = CanvasLayer.new()
	toast_layer.layer = 12
	add_child(toast_layer)
	toast_label = _make_label("", 20, Color("#1d1c26"))
	toast_label.theme = game_theme
	var toast_style := _panel_style(CURRENT_WORD, CURRENT_WORD_SIDE, 18, 2, 18)
	toast_style.border_width_bottom = 5
	toast_label.add_theme_stylebox_override("normal", toast_style)
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_label.offset_top = 150
	toast_label.modulate.a = 0.0
	toast_layer.add_child(toast_label)
	_set_hud_visible(mode != Mode.MENU)
	menu_ui.visible = mode == Mode.MENU

func _make_overlay_panel(parent: Control, scrollable: bool = false) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(PANEL, PANEL_EDGE, 26, 2, 20))
	panel.visible = false
	parent.add_child(panel)
	if scrollable:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.name = "Scroll"
		panel.add_child(scroll)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 12)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(box)
	else:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 12)
		panel.add_child(col)
	return panel

func _add_keyboard_row(parent: VBoxContainer, letters: String, with_erase: bool = false) -> void:
	var keys := HBoxContainer.new()
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	keys.add_theme_constant_override("separation", 4)
	parent.add_child(keys)
	for i in range(letters.length()):
		var character: String = letters.substr(i, 1)
		var key_button := _make_button(character, _type_character.bind(character), "key", 49)
		key_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		keys.add_child(key_button)
	if with_erase:
		var erase := _make_button(T("erase"), _erase_character, "key", 49)
		erase.custom_minimum_size.x = 92
		erase.add_theme_font_size_override("font_size", 17)
		keys.add_child(erase)

func _set_hud_visible(value: bool) -> void:
	if is_instance_valid(hud_top):
		hud_top.visible = value
		hud_bottom.visible = value
		header_buttons.visible = value

func _layout_hud() -> void:
	if not is_instance_valid(hud_top):
		return
	# Tamanho da interface (OPCOES): a base 720x1280 encolhe para deixar
	# textos, botoes e paineis maiores na mesma janela.
	var win: Window = get_window()
	var k: float = _ui_scale()
	var base := Vector2i(roundi(720.0 * k), roundi(1280.0 * k))
	if win.content_scale_size != base:
		win.content_scale_size = base
	var screen: Vector2 = get_viewport().get_visible_rect().size
	if screen.x < 1.0 or screen.y < 1.0:
		return
	var wide: bool = screen.x > screen.y
	var panel_width: float = minf(screen.x - 12.0, 900.0 if wide else 720.0)
	for panel in [hud_top, hud_bottom]:
		panel.anchor_left = 0.5
		panel.anchor_right = 0.5
		panel.offset_left = -panel_width * 0.5
		panel.offset_right = panel_width * 0.5
	hud_top.anchor_top = 0.0
	hud_top.anchor_bottom = 0.0
	hud_top.offset_top = 0.0
	hud_top.offset_bottom = 0.0
	hud_bottom.anchor_top = 1.0
	hud_bottom.anchor_bottom = 1.0
	hud_bottom.offset_top = -310.0 if wide else -322.0
	hud_bottom.offset_bottom = 0.0
	var card: Control = menu_ui.get_node("MenuCard")
	var card_width: float = minf(screen.x - 24.0, 560.0)
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -card_width * 0.5
	card.offset_right = card_width * 0.5
	card.offset_top = -MENU_CARD_TOP
	card.offset_bottom = -68.0
	for panel in [pause_panel, tutorial_panel]:
		panel.custom_minimum_size.x = minf(screen.x - 24.0, 560.0)
	# Resultado e placar: no computador ficam sempre grandes (escala propria,
	# independente do tamanho da interface) e ocupam a largura em duas colunas.
	_set_big_panel_width(result_panel, true)
	_set_big_panel_width(stats_panel, bool(stats_panel.get_meta("big", true)))
	if mode == Mode.MENU and not transition_busy and not words.is_empty():
		camera_target = _menu_camera_target()
	_apply_camera_zoom()
	_sync_visible_board(true)
	if not words.is_empty():
		_refresh_board()

func _update_hud() -> void:
	if not is_instance_valid(clue_label) or mode == Mode.MENU:
		return
	if not preview.is_empty():
		var is_target: bool = mode == Mode.INFINITE and target_fragments > 0 and String(preview["answer"]) == String(target_word.get("answer", ""))
		clue_label.text = "%s[%s] %s  (%d %s)" % ["» " if is_target else "", _category_name(String(preview.get("category", "GERAL"))), preview["clue"], String(preview["answer"]).length(), T("letters")]
	elif preview_parent >= 0:
		clue_label.text = T("clue_none")
	else:
		clue_label.text = T("clue_pick")
	next_clue_button.disabled = preview_choices.size() <= 1 or hints_remaining <= 0 or game_over
	hint_count_label.text = "%d" % hints_remaining
	if mode == Mode.DAILY:
		time_label.text = _format_clock(int(elapsed))
		stage_label.text = T("hud_stage") % [level_number, CAMPAIGN_LEVELS, crowns]
	else:
		time_label.text = _format_clock(int(ceil(path_time)))
		time_label.add_theme_color_override("font_color", RED if path_time < 30.0 else TEXT)
		stage_label.text = T("hud_infinite") % int(run_stats.get("distance", 0))
	energy_label.text = "%d/%d" % [energy, _energy_capacity()]
	energy_label.add_theme_color_override("font_color", RED if energy <= 2 else TEXT)
	score_label.text = T("hud_score") % [_format_int(_display_score()), coins, combo] + ("  |  " + T("hud_vision") % map_vision_moves if map_vision_moves > 0 else "")

func _category_name(category: String) -> String:
	var key: String = "cat_" + category.to_lower()
	var translated: String = T(key)
	return translated if translated != key else category.capitalize()

func _message(value: String) -> void:
	if is_instance_valid(message_label):
		message_label.text = value

func _toast(value: String) -> void:
	if not is_instance_valid(toast_label):
		return
	toast_label.text = value
	toast_label.reset_size()
	toast_label.offset_left = -toast_label.size.x * 0.5
	toast_label.offset_right = toast_label.size.x * 0.5
	toast_label.offset_top = 170 if mode != Mode.MENU else 60
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	toast_label.modulate.a = 0.0
	toast_label.scale = Vector2(0.9, 0.9)
	toast_label.pivot_offset = toast_label.size * 0.5
	toast_tween = toast_label.create_tween()
	toast_tween.set_parallel(true)
	toast_tween.tween_property(toast_label, "modulate:a", 1.0, 0.15)
	toast_tween.tween_property(toast_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	toast_tween.chain().tween_interval(1.4)
	toast_tween.chain().tween_property(toast_label, "modulate:a", 0.0, 0.35)

func _hide_overlays() -> void:
	if not is_instance_valid(dim):
		return
	dim.visible = false
	for panel in [pause_panel, result_panel, stats_panel, tutorial_panel]:
		panel.visible = false
	result_peek_button.visible = false
	countdown_labels.clear()

func _overlay_open() -> bool:
	return is_instance_valid(dim) and dim.visible

func _show_panel(panel: PanelContainer) -> void:
	_hide_overlays()
	dim.visible = true
	panel.visible = true
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.94, 0.94)
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.94, 0.94)
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK)

## Fator da base virtual para cada tamanho de interface (OPCOES).
## "small" e o tamanho original; "large" deixa tudo ~43% maior.
func _ui_scale() -> float:
	match String(stats.get_setting("ui_size", "small")) if stats != null else "small":
		"medium":
			return 0.84
		"large":
			return UI_SCALE_LARGE
	return 1.0

## Escala extra do resultado e do placar no computador: ficam sempre do tamanho
## da interface GRANDE, qualquer que seja a escolha.
func _big_panel_scale() -> float:
	return _ui_scale() / UI_SCALE_LARGE if _is_wide() else 1.0

## Largura de resultado/placar: larga (duas colunas) no computador; o painel de
## opcoes usa a largura normal, no tamanho de interface escolhido.
func _set_big_panel_width(panel: PanelContainer, big: bool) -> void:
	if not is_instance_valid(panel):
		return
	panel.set_meta("big", big)
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var f: float = _big_panel_scale()
	var width: float = minf(screen.x - 24.0, 560.0)
	if big and _is_wide():
		width = minf(screen.x - 48.0 * f, 1120.0 * f)
	panel.custom_minimum_size.x = width
	var scroll: ScrollContainer = panel.get_child(0)
	scroll.custom_minimum_size.x = width - 40.0
	panel.reset_size()

func _is_wide() -> bool:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return screen.x > screen.y

## No computador, divide o conteudo de um painel em duas colunas: cabecalho no
## topo, itens [header_count, split_at) a esquerda, o resto a direita e os
## ultimos footer_count (botoes) embaixo, ocupando a largura toda.
func _columnize(box: VBoxContainer, header_count: int, split_at: int, footer_count: int) -> void:
	if not _is_wide():
		return
	var kids: Array[Node] = box.get_children()
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 28)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for col in [left, right]:
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", box.get_theme_constant("separation"))
		cols.add_child(col)
	for i in range(header_count, kids.size() - footer_count):
		var kid: Node = kids[i]
		box.remove_child(kid)
		(left if i < split_at else right).add_child(kid)
	box.add_child(cols)
	box.move_child(cols, header_count)
	var footer_kids: Array[Node] = kids.slice(kids.size() - footer_count)
	if footer_count > 1:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		for kid in footer_kids:
			box.remove_child(kid)
			(kid as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(kid)
		box.add_child(row)

func _fit_scroll(panel: PanelContainer) -> void:
	var scroll: ScrollContainer = panel.get_child(0)
	var box: Control = scroll.get_child(0)
	scroll.scroll_vertical = 0
	await get_tree().process_frame
	var screen: Vector2 = get_viewport().get_visible_rect().size
	scroll.custom_minimum_size.y = minf(box.get_combined_minimum_size().y + 4.0, screen.y - 70.0)
	panel.reset_size()

# --- Pausa ---------------------------------------------------------------------
func _toggle_pause() -> void:
	if game_over or mode == Mode.MENU or transition_busy:
		return
	if pause_panel.visible:
		_close_pause()
		return
	pause_stats.text = T("pause_stats") % [T("mode_daily") if mode == Mode.DAILY else T("mode_infinite"), level_number, _format_int(_display_score()), int(run_stats["words"]), int(run_stats["crossings"]), int(run_stats["crowns"]), energy, _energy_capacity(), _format_clock(int(elapsed))]
	pause_warning.visible = mode == Mode.DAILY and not practice
	_show_panel(pause_panel)
	entry.release_focus()

func _close_pause() -> void:
	_hide_overlays()

func _pause_to_main_menu() -> void:
	_analytics_event("game_abandon", {"level": level_number, "elapsed_seconds": int(elapsed)})
	if mode == Mode.DAILY and not practice:
		_save_resume() # o Diario fica salvo; ao voltar, continua de onde parou
	elif mode == Mode.INFINITE:
		stats.record_infinite(lang, {"score": points, "words": int(run_stats["words"]), "distance": int(run_stats["distance"]), "targets": int(run_stats["targets"])})
	_hide_overlays()
	_show_menu()

# --- Resultado -----------------------------------------------------------------
func _clear_box(box: VBoxContainer) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

func _stat_tile(value: String, caption: String, color: Color = SOLVED) -> Control:
	# Cada metrica e desenhada como um bloco do tabuleiro (topo + saia).
	var panel := PanelContainer.new()
	var style := _key_style(color, color.darkened(0.35))
	style.content_margin_top = _s(6)
	style.content_margin_bottom = _s(8)
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	panel.add_child(col)
	col.add_child(_make_label(value, 26, Color("#22202c")))
	var cap := _make_label(caption, 13, Color("#2f2c3a"))
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(cap)
	return panel

func _stat_grid(items: Array, columns: int = 3) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", _s(8))
	grid.add_theme_constant_override("v_separation", _s(8))
	for item in items:
		grid.add_child(_stat_tile(String(item[0]), String(item[1]), item[2] if item.size() > 2 else SOLVED))
	return grid

func _stage_strip(stage_list: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	for i in range(CAMPAIGN_LEVELS):
		var color: Color = OUTER_TILE
		var crown_count: int = -1
		if i < stage_list.size():
			var rec: Dictionary = stage_list[i]
			color = Color("#67cf76") if bool(rec.get("completed", false)) else ERROR
			crown_count = int(rec.get("crowns", 0))
		var block := PanelContainer.new()
		block.custom_minimum_size = Vector2(_s(60), _s(66))
		block.add_theme_stylebox_override("panel", _key_style(color, color.darkened(0.4)))
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 2)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		block.add_child(inner)
		inner.add_child(_make_label(str(i + 1), 18, Color("#1d1c26") if crown_count >= 0 else TEXT_DIM))
		var crowns_row := HBoxContainer.new()
		crowns_row.alignment = BoxContainer.ALIGNMENT_CENTER
		crowns_row.add_theme_constant_override("separation", 1)
		inner.add_child(crowns_row)
		for k in range(3):
			var icon := _make_icon("res://assets/icons/crown.svg", 13, Color("#1d1c26"))
			icon.modulate.a = 1.0 if k < crown_count else 0.18
			crowns_row.add_child(icon)
		row.add_child(block)
	return row

func _distribution(dist: Array, highlight: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var total: int = 1
	for v in dist:
		total = maxi(total, int(v))
	for i in range(dist.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var caption := _make_label(("V" if lang == "pt" else "W") if i == dist.size() - 1 else str(i + 1), 16)
		caption.custom_minimum_size.x = _s(24)
		row.add_child(caption)
		var bar := PanelContainer.new()
		var color: Color = CURRENT_WORD if i == highlight else Color("#4f5772")
		bar.add_theme_stylebox_override("panel", _panel_style(color, color.darkened(0.3), 6, 1, 8))
		bar.custom_minimum_size = Vector2(_s(28.0 + 300.0 * float(dist[i]) / float(total)), _s(26))
		var value := _make_label(str(int(dist[i])), 15, Color("#1d1c26") if i == highlight else TEXT)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bar.add_child(value)
		row.add_child(bar)
		box.add_child(row)
	return box

func _daily_summary_block(box: VBoxContainer, highlight: int) -> void:
	var d: Dictionary = stats.daily(lang)
	var win_rate: int = int(round(100.0 * float(d["wins"]) / float(maxi(1, int(d["played"])))))
	box.add_child(_make_label(T("stats_daily_header"), 20, CURRENT_WORD))
	box.add_child(_stat_grid([[str(d["played"]), T("stat_played")], ["%d%%" % win_rate, T("stat_win")], [str(d["streak"]), T("stat_streak")], [str(d["max_streak"]), T("stat_best_streak")]], 4))
	box.add_child(_make_label(T("stats_distribution"), 16, TEXT_DIM))
	box.add_child(_distribution(d["dist"], highlight))

func _countdown_label() -> Label:
	var label := _make_label("", 17, TEXT_DIM)
	countdown_labels.append(label)
	_update_countdowns()
	return label

func _update_countdowns() -> void:
	for label in countdown_labels:
		if is_instance_valid(label):
			label.text = T("next_daily") % _format_clock(StatsStore.seconds_to_next_day())

func _build_result_panel(data: Dictionary) -> void:
	_clear_box(result_box)
	ui_mult = _big_panel_scale()
	var daily: bool = String(data.get("mode", "daily")) == "daily"
	var victory: bool = bool(data.get("victory", false))
	var title := _make_label(T("result_win") if victory else (T("result_over")), 40, GOLD if victory else RED)
	result_box.add_child(title)
	var subtitle: String = (T("result_daily_sub") % int(data.get("number", 1))) if daily else T("result_infinite_sub")
	if daily and bool(data.get("practice", false)):
		subtitle += " · " + T("practice_tag")
	var sub := _make_label(subtitle + "\n" + String(data.get("reason", "")), 17, TEXT_DIM)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_box.add_child(sub)
	if daily:
		result_box.add_child(_stage_strip(data.get("stages", [])))
		result_box.add_child(_stat_grid([
			["%d/%d" % [int(data["stage"]), CAMPAIGN_LEVELS], T("stat_stage"), CURRENT_WORD],
			[_format_int(int(data["score"])), T("stat_points"), CURRENT_WORD],
			[_format_clock(int(data["time"])), T("stat_time")],
			[str(data["words"]), T("stat_words")], [str(data["crossings"]), T("stat_crossings")],
			[str(data["crowns"]), T("stat_crowns"), GOLD],
			[str(data["max_combo"]), T("stat_combo")], [str(data["hints"]), T("stat_hints")],
			[str(data["destroyed"]), T("stat_destroyed"), RED]]))
		var breakdown := _make_label(T("result_breakdown") % [_format_int(int(data["points"])), _format_int(int(data["bonus"])), _format_int(int(data["penalty"]))], 14, TEXT_DIM)
		breakdown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		result_box.add_child(breakdown)
	else:
		if bool(data.get("record", false)):
			result_box.add_child(_make_label(T("result_record"), 20, GOLD))
		result_box.add_child(_stat_grid([
			[_format_int(int(data["score"])), T("stat_points"), CURRENT_WORD],
			[str(data["words"]), T("stat_words")], [str(data["crossings"]), T("stat_crossings")],
			[str(data["distance"]), T("stat_distance")], [str(data["targets"]), T("stat_targets"), Color("#e3b27a")],
			[str(data["crowns"]), T("stat_crowns"), GOLD],
			[str(data["max_combo"]), T("stat_combo")], [_format_clock(int(data["time"])), T("stat_time")],
			[str(data["destroyed"]), T("stat_destroyed"), RED]]))
	var share_text: String = _share_text(data)
	result_box.add_child(_make_button(T("share"), func() -> void: _share(share_text), "green", 58))
	var split_at: int = result_box.get_child_count()
	var share_preview := _make_label(share_text, 15, TEXT_DIM)
	share_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _is_wide() and not (daily and not bool(data.get("practice", false))):
		result_box.add_child(share_preview)
	if daily and not bool(data.get("practice", false)):
		var highlight: int = CAMPAIGN_LEVELS if victory else clampi(int(data["stage"]) - 1, 0, CAMPAIGN_LEVELS - 1)
		_daily_summary_block(result_box, highlight)
		result_box.add_child(_countdown_label())
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	var peek := _make_button(T("see_trail") if daily else T("see_board"), func() -> void:
		dim.visible = false
		result_panel.visible = false
		result_peek_button.visible = true, "lilac", 50)
	peek.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(peek)
	var again := _make_button(T("practice") if daily else T("play_again"), func() -> void:
		if daily:
			_start_daily(true)
		else:
			_start_infinite(), "key", 50)
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(again)
	result_box.add_child(buttons)
	result_box.add_child(_make_button(T("back_menu"), func() -> void: _show_menu(), "key", 48))
	_columnize(result_box, 2, split_at, 2)
	ui_mult = 1.0
	_set_big_panel_width(result_panel, true)
	_set_hud_visible(false)
	_show_panel(result_panel)
	_fit_scroll(result_panel)

# --- Placar (menu) ---------------------------------------------------------------
func _show_daily_stats_panel(from_daily: bool) -> void:
	_clear_box(stats_box)
	countdown_labels.clear()
	ui_mult = _big_panel_scale()
	stats_box.add_child(_make_label(T("stats_title"), 34, CURRENT_WORD))
	stats_box.add_child(_make_label(T("stats_lang_note"), 15, TEXT_DIM))
	var d: Dictionary = stats.daily(lang)
	var last: Dictionary = d["last_result"]
	var today: bool = stats.played_today(lang)
	var highlight: int = -1
	if today and not last.is_empty():
		highlight = CAMPAIGN_LEVELS if bool(last.get("victory", false)) else clampi(int(last.get("stage", 1)) - 1, 0, CAMPAIGN_LEVELS - 1)
	_daily_summary_block(stats_box, highlight)
	stats_box.add_child(_countdown_label())
	var split_at: int = stats_box.get_child_count()
	if today and not last.is_empty():
		stats_box.add_child(_make_label(T("stats_today") % int(last.get("number", StatsStore.puzzle_number())), 18, CURRENT_WORD))
		stats_box.add_child(_stage_strip(last.get("stages", [])))
		stats_box.add_child(_stat_grid([[_format_int(int(last.get("score", 0))), T("stat_points"), CURRENT_WORD], [str(last.get("words", 0)), T("stat_words")], [str(last.get("crowns", 0)), T("stat_crowns"), GOLD]]))
		var share_data: Dictionary = last.duplicate()
		share_data["mode"] = "daily"
		var share_text: String = _share_text(share_data)
		stats_box.add_child(_make_button(T("share"), func() -> void: _share(share_text), "green", 54))
	var inf: Dictionary = stats.infinite(lang)
	stats_box.add_child(_make_label(T("stats_infinite_header"), 20, CURRENT_WORD))
	stats_box.add_child(_stat_grid([[_format_int(int(inf["best_score"])), T("stat_best"), CURRENT_WORD], [str(inf["best_words"]), T("stat_words")], [str(inf["best_distance"]), T("stat_distance")], [str(inf["games"]), T("stat_played")], [str(inf["targets"]), T("stat_targets"), Color("#e3b27a")], [str(d["total_crowns"]), T("stat_crowns"), GOLD]]))
	if from_daily and today:
		stats_box.add_child(_make_button(T("practice"), func() -> void: _start_daily(true), "lilac", 50))
	var footer_start: int = stats_box.get_child_count()
	stats_box.add_child(_make_button(T("archive_button"), func() -> void: _show_archive_panel(), "lilac", 50))
	stats_box.add_child(_make_button(T("back"), _hide_overlays, "key", 48))
	_columnize(stats_box, 2, split_at, stats_box.get_child_count() - footer_start + (1 if from_daily and today else 0))
	ui_mult = 1.0
	_set_big_panel_width(stats_panel, true)
	_show_panel(stats_panel)
	_fit_scroll(stats_panel)

# --- Diarios anteriores -------------------------------------------------------------
## Grade com todos os desafios ate hoje (o mais recente primeiro). A cor de cada
## bloco diz como terminou: verde venceu, lilas parou numa etapa, escuro nao jogou.
func _show_archive_panel() -> void:
	_clear_box(stats_box)
	countdown_labels.clear()
	ui_mult = _big_panel_scale()
	stats_box.add_child(_make_label(T("archive_title"), 30, CURRENT_WORD))
	var note := _make_label(T("archive_note"), 15, TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_box.add_child(note)
	var grid := GridContainer.new()
	grid.columns = 7 if _is_wide() else 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	stats_box.add_child(grid)
	var today_number: int = StatsStore.puzzle_number()
	for number in range(today_number, 0, -1):
		grid.add_child(_archive_tile(number, number == today_number))
	var legend := _make_label(T("archive_legend"), 13, TEXT_DIM)
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_box.add_child(legend)
	stats_box.add_child(_make_button(T("back"), _hide_overlays, "key", 48))
	ui_mult = 1.0
	_set_big_panel_width(stats_panel, true)
	_show_panel(stats_panel)
	_fit_scroll(stats_panel)

func _archive_tile(number: int, is_today: bool) -> Button:
	var entry_data: Dictionary = stats.archive_entry(lang, number)
	var played: bool = not entry_data.is_empty()
	var status: String = T("archive_today") if is_today and not played else T("archive_new")
	var style: String = "gold" if is_today and not played else "key"
	if played:
		if bool(entry_data.get("victory", false)):
			status = T("archive_won"); style = "green"
		else:
			status = T("archive_lost") % int(entry_data.get("stage", 1)); style = "lilac"
	var button := _make_button("#%d\n%s" % [number, status], func() -> void: _open_archive_day(number), style, 64)
	button.add_theme_font_size_override("font_size", _s(17))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button

func _open_archive_day(number: int) -> void:
	var day: int = StatsStore.day_for_number(number)
	if day == StatsStore.local_day() and stats.played_today(lang):
		_show_daily_stats_panel(true)
		return
	_hide_overlays()
	_start_daily(false, day)

# --- Opcoes: idioma e tamanho da interface ------------------------------------------
func _show_options_panel(animated: bool = true) -> void:
	_clear_box(stats_box)
	countdown_labels.clear()
	stats_box.add_child(_make_label(T("options_title"), 30, CURRENT_WORD))
	stats_box.add_child(_make_label(T("lang_title"), 19, TEXT))
	var note := _make_label(T("lang_note"), 15, TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_box.add_child(note)
	for entry_lang in LANGUAGES:
		var code: String = String(entry_lang[0])
		var label: String = String(entry_lang[1])
		if code == lang:
			label += "  ·  " + T("lang_current")
		stats_box.add_child(_make_button(label, func() -> void: _switch_language_from_menu(code), "gold" if code == lang else "key", 56))
	stats_box.add_child(_make_label(T("ui_size_title"), 19, TEXT))
	var size_note := _make_label(T("ui_size_note"), 15, TEXT_DIM)
	size_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_box.add_child(size_note)
	var sizes := HBoxContainer.new()
	sizes.add_theme_constant_override("separation", 8)
	var current: String = String(stats.get_setting("ui_size", "small"))
	for size_key in UI_SIZES:
		var key: String = size_key
		var button := _make_button(T("ui_size_" + key), func() -> void: _set_ui_size(key), "gold" if key == current else "key", 56)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sizes.add_child(button)
	stats_box.add_child(sizes)
	stats_box.add_child(_make_button(T("back"), _hide_overlays, "key", 48))
	_set_big_panel_width(stats_panel, false)
	if animated:
		_show_panel(stats_panel)
	_fit_scroll(stats_panel)

func _set_ui_size(key: String) -> void:
	if String(stats.get_setting("ui_size", "small")) == key:
		return
	stats.set_setting("ui_size", key)
	_analytics_event("ui_size", {"size": key})
	_layout_hud()
	_show_options_panel(false)

# --- Tutorial ---------------------------------------------------------------------
func _build_tutorial_panel(col: VBoxContainer) -> void:
	var header := HBoxContainer.new()
	col.add_child(header)
	var heading := _make_label(T("tutorial_heading"), 18, TEXT_DIM)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.add_child(heading)
	var skip := _make_button(T("skip"), func() -> void: _finish_tutorial(), "key", 34)
	skip.add_theme_font_size_override("font_size", 15)
	header.add_child(skip)
	var frame := PanelContainer.new()
	var frame_style := _panel_style(BG, Color("#3b4360"), 20, 2, 0)
	frame.add_theme_stylebox_override("panel", frame_style)
	col.add_child(frame)
	tutorial_scene = TutorialScene.new()
	tutorial_scene.custom_minimum_size = Vector2(300, 300)
	tutorial_scene.font = game_font
	tutorial_scene.gui_input.connect(_tutorial_swipe)
	frame.add_child(tutorial_scene)
	tutorial_title = _make_label("", 26, CURRENT_WORD)
	tutorial_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(tutorial_title)
	tutorial_body = _make_label("", 17)
	tutorial_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_body.custom_minimum_size.y = 120
	tutorial_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	col.add_child(tutorial_body)
	tutorial_dots = HBoxContainer.new()
	tutorial_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	tutorial_dots.add_theme_constant_override("separation", 6)
	col.add_child(tutorial_dots)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	col.add_child(nav)
	var prev := _make_button("<", func() -> void: _change_tutorial(-1), "key", 52)
	prev.custom_minimum_size.x = 70
	nav.add_child(prev)
	var next := _make_button(T("next"), func() -> void: _change_tutorial(1), "gold", 52)
	next.name = "Next"
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(next)

func _show_tutorial(then: Callable = Callable()) -> void:
	tutorial_then = then
	tutorial_index = 0
	_render_tutorial()
	_show_panel(tutorial_panel)

func _render_tutorial() -> void:
	var cards: Array = I18n.tutorial_cards(lang)
	var card: Dictionary = cards[tutorial_index]
	tutorial_title.text = String(card["title"])
	tutorial_body.text = String(card["body"])
	tutorial_scene.set_meta("lang", lang)
	tutorial_scene.set_scene(String(card["scene"]))
	for child in tutorial_dots.get_children():
		child.queue_free()
	for i in range(cards.size()):
		var dot := PanelContainer.new()
		dot.custom_minimum_size = Vector2(18 if i == tutorial_index else 9, 9)
		var c: Color = CURRENT_WORD if i == tutorial_index else Color("#4f5772")
		dot.add_theme_stylebox_override("panel", _panel_style(c, c, 5, 0, 0))
		tutorial_dots.add_child(dot)
	var next: Button = tutorial_panel.find_child("Next", true, false)
	next.text = T("start") if tutorial_index == cards.size() - 1 else T("next")

func _change_tutorial(step: int) -> void:
	var count: int = I18n.tutorial_cards(lang).size()
	if tutorial_index + step >= count:
		_finish_tutorial()
		return
	tutorial_index = clampi(tutorial_index + step, 0, count - 1)
	_render_tutorial()

func _finish_tutorial() -> void:
	stats.set_setting("tutorial_seen", true)
	_hide_overlays()
	if tutorial_then.is_valid():
		var callback: Callable = tutorial_then
		tutorial_then = Callable()
		callback.call()

func _tutorial_swipe(event: InputEvent) -> void:
	var pressed: bool = false
	var position := Vector2.ZERO
	if event is InputEventScreenTouch:
		pressed = event.pressed
		position = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		position = event.position
	else:
		return
	if pressed:
		tutorial_swipe_start = position.x
	elif absf(position.x - tutorial_swipe_start) > 45.0:
		_change_tutorial(1 if position.x < tutorial_swipe_start else -1)

# =============================================================================
# 11. ENTRADA (TOQUE, MOUSE, TECLADO), CAMERA E LACO PRINCIPAL
# =============================================================================
func _process(delta: float) -> void:
	clock += delta
	board.process_frame(delta)
	if _overlay_open() and pause_panel.visible:
		return
	_update_hud_fade(delta)
	if mode == Mode.MENU:
		_menu_idle(delta)
	elif not game_over and not transition_busy and not _overlay_open():
		if level_intro_remaining > 0.0:
			level_intro_remaining = maxf(0.0, level_intro_remaining - delta)
			var zoom_duration: float = LEVEL_INTRO_SECONDS - LEVEL_INTRO_HOLD_SECONDS
			var progress: float = 0.0
			if level_intro_remaining <= zoom_duration:
				progress = 1.0 - level_intro_remaining / zoom_duration
			var eased: float = progress * progress * (3.0 - 2.0 * progress)
			camera_size_override = lerpf(level_intro_start_size, _normal_camera_size(), eased)
			if level_intro_remaining <= 0.0:
				camera_size_override = -1.0
		else:
			elapsed += delta
			stage_elapsed += delta
			if mode == Mode.DAILY and elapsed - resume_saved_at >= 10.0:
				_save_resume()
			if energy <= 0:
				_show_result(false, T("reason_energy"))
			if mode == Mode.INFINITE:
				path_time = maxf(0.0, path_time - delta)
				if path_time <= 0.0:
					_show_result(false, T("reason_time"))
		var second: int = int(elapsed)
		if second != int(elapsed - delta) or mode == Mode.INFINITE and int(ceil(path_time)) != int(ceil(path_time + delta)):
			_update_hud()
	if not countdown_labels.is_empty() and int(clock) != int(clock - delta):
		_update_countdowns()
	# Camera segue suavemente o alvo (palavra/letra em foco).
	var desired: Vector3 = camera_target + Vector3(camera_pan_offset.x, 0.0, camera_pan_offset.y)
	camera.position = camera.position.lerp(desired, minf(1.0, delta * (2.0 if game_over else 4.0)))
	_apply_camera_zoom()
	_sync_visible_board()
	# Inimigos flutuam (cada um no seu ritmo) enquanto nao estao saltando.
	for enemy in enemies:
		if bool(enemy["busy"]):
			continue
		var node: Node3D = enemy["node"]
		var speed: float = 6.0 if String(enemy["kind"]) == "zigzag" else 3.0
		node.position.y = ENEMY_HOVER + sin(clock * speed + float(enemy["seed"])) * 0.10
		if String(enemy["kind"]) == "zigzag":
			(enemy["body"] as Node3D).rotation.y += delta * 2.5

func _update_hud_fade(delta: float) -> void:
	if not is_instance_valid(hud_top):
		return
	if hud_gesture_fade:
		hud_restore_delay = 0.45
	elif hud_restore_delay > 0.0:
		hud_restore_delay = maxf(0.0, hud_restore_delay - delta)
	var target_alpha: float = HUD_GESTURE_ALPHA if hud_gesture_fade or hud_restore_delay > 0.0 else HUD_IDLE_ALPHA
	hud_top.modulate.a = move_toward(hud_top.modulate.a, target_alpha, delta * 3.6)
	hud_bottom.modulate.a = move_toward(hud_bottom.modulate.a, target_alpha, delta * 3.6)

## Menu vivo: ondas leves partem de letras aleatorias e o bloco inimigo
## decorativo pula entre casas vazias.
func _menu_idle(delta: float) -> void:
	menu_idle_timer -= delta
	if menu_idle_timer > 0.0 or transition_busy or _overlay_open():
		return
	menu_idle_timer = randf_range(2.6, 4.2)
	var cells: Array = solved_index.keys()
	if not cells.is_empty():
		board.ripple_area(cells[randi() % cells.size()], 5, 0.05, 0.08)
	for enemy in enemies:
		if not bool(enemy["decor"]) or bool(enemy["busy"]):
			continue
		var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		dirs.shuffle()
		for d in dirs:
			var next: Vector2i = Vector2i(enemy["cell"]) + d
			if not occupied_cache.has(next) and absi(next.x) <= 6 and absi(next.y) <= 8:
				enemy["cell"] = next
				_animate_enemy_hops(enemy, [next], false)
				break

func _apply_camera_zoom() -> void:
	if camera == null:
		return
	var size: float
	if camera_size_override > 0.0:
		size = camera_size_override
	elif map_vision_moves > 0:
		var view: Vector2 = get_viewport().get_visible_rect().size
		size = 23.0 if view.x > view.y else 27.0
	else:
		size = _normal_camera_size()
	if mode == Mode.MENU:
		size = _menu_camera_size()
	camera.size = size * (camera_zoom_factor if mode != Mode.MENU else 1.0)

func _focus_cell(cell: Vector2i) -> void:
	camera_pan_offset = Vector2.ZERO
	camera_target = _camera_for_cell(cell)

func _focus_word(word: Dictionary) -> void:
	var cells: Array[Vector2i] = _cells(word)
	if not cells.is_empty():
		_focus_cell(cells[cells.size() / 2])

func _screen_to_cell(screen_pos: Vector2) -> Vector2i:
	var origin := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
	if hit == null:
		return Vector2i(-100000, -100000)
	var point: Vector3 = hit
	return Vector2i(roundi(point.x / GAP), roundi(point.z / ROW_GAP))

func _input_blocked() -> bool:
	return transition_busy or _overlay_open() or (game_over and mode != Mode.MENU)

func _input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_ESCAPE:
		if tutorial_panel.visible:
			_finish_tutorial()
		elif stats_panel.visible:
			_hide_overlays()
		elif mode != Mode.MENU and not game_over:
			_toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if tutorial_panel.visible:
		if key_event.keycode == KEY_RIGHT or key_event.keycode == KEY_ENTER:
			_change_tutorial(1)
		elif key_event.keycode == KEY_LEFT:
			_change_tutorial(-1)
		get_viewport().set_input_as_handled()
		return
	if _input_blocked() or key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed:
		return
	var arrow := Vector2i.ZERO
	match key_event.keycode:
		KEY_UP: arrow = Vector2i(0, -1)
		KEY_DOWN: arrow = Vector2i(0, 1)
		KEY_LEFT: arrow = Vector2i(-1, 0)
		KEY_RIGHT: arrow = Vector2i(1, 0)
	if arrow != Vector2i.ZERO:
		_navigate_arrow_from_anywhere(arrow)
		get_viewport().set_input_as_handled()
		return
	if key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
		if not entry.has_focus():
			_submit()
			get_viewport().set_input_as_handled()
		return
	if entry.has_focus() or mode == Mode.MENU:
		return
	if key_event.keycode == KEY_BACKSPACE:
		_erase_character()
		get_viewport().set_input_as_handled()
		return
	if key_event.unicode > 0:
		var letter: String = String.chr(key_event.unicode).to_upper()
		if letter.length() == 1 and letter >= "A" and letter <= "Z":
			_type_character(letter)
			get_viewport().set_input_as_handled()

func _navigate_arrow_from_anywhere(direction: Vector2i) -> void:
	if preview_parent < 0 or preview_parent >= words.size():
		if last_solved_word < 0 or last_solved_word >= words.size():
			return
		_select_anchor(last_solved_word, 0)
	if _navigate_to_solved_cell(direction):
		return
	if mode == Mode.MENU:
		_menu_jump(direction)
		return
	_apply_direction(direction)

## So anda para a casa IMEDIATAMENTE vizinha, se ela pertencer a uma palavra
## resolvida (igual a tocar numa letra vizinha).
func _navigate_to_solved_cell(direction: Vector2i) -> bool:
	if direction == Vector2i.ZERO or preview_parent < 0 or preview_parent >= words.size():
		return false
	if words[preview_parent]["state"] != "solved":
		return false
	var current_cells: Array[Vector2i] = _cells(words[preview_parent])
	if preview_anchor < 0 or preview_anchor >= current_cells.size():
		return false
	var target: Vector2i = current_cells[preview_anchor] + direction
	if not _inside_level(target) or not solved_index.has(target):
		return false
	last_navigation_arrow = direction
	_click_tile(target, direction)
	return true

## No menu, a seta salta para a palavra mais proxima naquela direcao.
func _menu_jump(direction: Vector2i) -> void:
	var origin: Vector2i = _cells(words[preview_parent])[preview_anchor]
	var best := Vector2i(999999, 999999)
	var best_score: int = 1 << 30
	for raw in solved_index.keys():
		var cell: Vector2i = raw
		var offset: Vector2i = cell - origin
		var forward: int = offset.x * direction.x + offset.y * direction.y
		if forward <= 0:
			continue
		var lateral: int = absi(offset.x * direction.y - offset.y * direction.x)
		var score: int = forward + lateral * 2
		var indices: Array = solved_index[cell]
		if indices.has(preview_parent):
			score += 100
		if score < best_score:
			best_score = score
			best = cell
	if best != Vector2i(999999, 999999):
		_click_tile(best, direction)

func _switch_parent_for_direction(direction: Vector2i) -> bool:
	if preview_parent < 0 or preview_parent >= words.size():
		return false
	var anchor_cells: Array[Vector2i] = _cells(words[preview_parent])
	if preview_anchor < 0 or preview_anchor >= anchor_cells.size():
		return false
	var anchor_cell: Vector2i = anchor_cells[preview_anchor]
	for word_index in _solved_words_at_cell(anchor_cell):
		if word_index == preview_parent:
			continue
		var axis: Vector2i = Vector2i(words[word_index]["dir"])
		if axis.x * direction.x + axis.y * direction.y != 0:
			continue
		var anchor_in_word: int = _cells(words[word_index]).find(anchor_cell)
		if anchor_in_word >= 0:
			_select_anchor(word_index, anchor_in_word)
			return true
	return false

## Troca o lado da nova palavra. Um segundo toque no lado ja escolhido avanca
## para a proxima palavra resolvida naquela linha.
func _apply_direction(direction: Vector2i) -> void:
	if preview_parent < 0 or preview_parent >= words.size() or direction == Vector2i.ZERO or mode == Mode.MENU:
		return
	var parent_dir: Vector2i = words[preview_parent]["dir"]
	if parent_dir.x * direction.x + parent_dir.y * direction.y != 0:
		if not _switch_parent_for_direction(direction):
			return
		_apply_direction(direction)
		return
	if direction == preview_dir:
		var next_cell: Vector2i = _find_next_solved_cell_in_line(preview_parent, preview_anchor, direction)
		if next_cell != Vector2i(-9999, -9999):
			last_navigation_arrow = direction
			_click_tile(next_cell, direction)
		return
	# A trilha antiga apaga do ultimo bloco para o primeiro.
	if not preview.is_empty():
		var outgoing: Array[Vector2i] = _cells(preview)
		for i in range(outgoing.size()):
			pending_delays[outgoing[i]] = [float(outgoing.size() - 1 - i) * 0.035, 0.20]
	_save_preview_draft()
	preview_dir = direction
	wave_started_at = clock
	preferred_branch_direction = direction
	drafts[_draft_key(preview_parent, preview_anchor)] = {"text": entry.text.to_upper(), "dir": direction}
	_load_preview_choices(true)

func _try_tap_branch_arrow(screen_pos: Vector2) -> bool:
	if mode == Mode.MENU or preview_parent < 0 or preview_parent >= words.size() or preview_anchor < 0:
		return false
	var anchor: Vector2i = _cells(words[preview_parent])[preview_anchor]
	for side in _branch_side_directions(anchor):
		var world := Vector3((float(anchor.x) + float(side.x)) * GAP, 0.1, (float(anchor.y) + float(side.y)) * ROW_GAP)
		if camera.unproject_position(world).distance_to(screen_pos) < 38.0:
			_apply_direction(side)
			return true
	return false

func _clamp_camera_pan() -> void:
	var min_v := Vector2(INF, INF)
	var max_v := Vector2(-INF, -INF)
	for raw in occupied_cache.keys():
		var cell: Vector2i = raw
		min_v = min_v.min(Vector2(float(cell.x) * GAP, float(cell.y) * ROW_GAP))
		max_v = max_v.max(Vector2(float(cell.x) * GAP, float(cell.y) * ROW_GAP))
	if min_v.x == INF:
		return
	var margin: float = ROW_GAP * 3.0
	var base := Vector2(camera_target.x, camera_target.z - CAMERA_BACK_OFFSET)
	camera_pan_offset.x = clampf(camera_pan_offset.x, min_v.x - margin - base.x, max_v.x + margin - base.x)
	camera_pan_offset.y = clampf(camera_pan_offset.y, min_v.y - margin - base.y, max_v.y + margin - base.y)

func _pan_camera(screen_delta: Vector2) -> void:
	var scale_factor: float = camera.size / maxf(1.0, get_viewport().get_visible_rect().size.y)
	camera_pan_offset -= Vector2(screen_delta.x, screen_delta.y / sin(deg_to_rad(-CAMERA_PITCH))) * scale_factor
	_clamp_camera_pan()

func _set_camera_zoom(factor: float) -> void:
	camera_zoom_factor = clampf(factor, 0.85, 1.25)
	_apply_camera_zoom()

func _pinch_distance() -> float:
	var ids: Array = active_touches.keys()
	if ids.size() < 2:
		return 0.0
	return Vector2(active_touches[ids[0]]).distance_to(Vector2(active_touches[ids[1]]))

func _unhandled_input(event: InputEvent) -> void:
	if _input_blocked():
		return
	if event is InputEventMouseButton and event.pressed and mode != Mode.MENU:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_camera_zoom(camera_zoom_factor * 0.94)
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_camera_zoom(camera_zoom_factor * 1.06)
			return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_start_pointer(event.position)
			else:
				_stop_pointer()
	elif event is InputEventMouseMotion and (pointer_down or panning_board):
		_move_pointer(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			active_touches[event.index] = event.position
			if active_touches.size() >= 2:
				suppress_touch_until_release = true
				pointer_down = false
				panning_board = false
				pointer_dragged = true
				pinch_last_distance = _pinch_distance()
				hud_gesture_fade = true
			elif not suppress_touch_until_release:
				_start_pointer(event.position)
		else:
			active_touches.erase(event.index)
			if active_touches.is_empty():
				if not suppress_touch_until_release:
					_stop_pointer()
				suppress_touch_until_release = false
				pinch_last_distance = 0.0
				pointer_down = false
				panning_board = false
				hud_gesture_fade = false
			elif active_touches.size() == 1:
				pinch_last_distance = 0.0
	elif event is InputEventScreenDrag:
		if active_touches.has(event.index):
			active_touches[event.index] = event.position
		if active_touches.size() >= 2:
			var new_distance: float = _pinch_distance()
			if pinch_last_distance > 1.0 and new_distance > 1.0 and mode != Mode.MENU:
				_set_camera_zoom(camera_zoom_factor * pinch_last_distance / new_distance)
			pinch_last_distance = new_distance
		elif not suppress_touch_until_release and (pointer_down or panning_board):
			_move_pointer(event.position)

func _start_pointer(screen_pos: Vector2) -> void:
	pointer_start = screen_pos
	gesture_cursor = screen_pos
	pointer_cell = _screen_to_cell(screen_pos)
	pointer_down = false
	pointer_dragged = false
	panning_board = mode != Mode.MENU
	pan_last_screen = screen_pos
	if _is_solved_cell(pointer_cell):
		pointer_down = true
		panning_board = false
		return
	if _try_tap_branch_arrow(screen_pos):
		panning_board = false

func _stop_pointer() -> void:
	panning_board = false
	hud_gesture_fade = false
	if pointer_down and not pointer_dragged:
		if not _try_tap_branch_arrow(pointer_start):
			_click_tile(pointer_cell)
	pointer_down = false

func _move_pointer(screen_pos: Vector2) -> void:
	if panning_board:
		if screen_pos.distance_to(pointer_start) >= 18.0:
			hud_gesture_fade = true
			_pan_camera(screen_pos - pan_last_screen)
		pan_last_screen = screen_pos
		return
	if not pointer_down or game_over:
		return
	if screen_pos.distance_to(pointer_start) < 30.0 and not pointer_dragged:
		return
	if not pointer_dragged:
		pointer_dragged = true
		hud_gesture_fade = true
		_click_tile(pointer_cell)
		gesture_cursor = pointer_start
	# Amostra o caminho do dedo e seleciona cada letra resolvida atravessada.
	var movement: Vector2 = screen_pos - gesture_cursor
	var sample_count: int = maxi(1, ceili(movement.length() / 12.0))
	for sample_index in range(1, sample_count + 1):
		var hovered: Vector2i = _screen_to_cell(gesture_cursor.lerp(screen_pos, float(sample_index) / float(sample_count)))
		if hovered == pointer_cell:
			continue
		var previous_cell: Vector2i = pointer_cell
		pointer_cell = hovered
		if mode != Mode.MENU and preview_parent >= 0 and preview_parent < words.size() and preview_anchor >= 0:
			var anchor_cell: Vector2i = _cells(words[preview_parent])[preview_anchor]
			var side_offset: Vector2i = hovered - anchor_cell
			if side_offset in _branch_side_directions(anchor_cell):
				_apply_direction(side_offset)
				continue
		if _is_solved_cell(hovered):
			_click_tile(hovered, hovered - previous_cell)
	gesture_cursor = screen_pos
