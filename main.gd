extends Node3D

# Across Words v0.10 — Godot 4.7, resposta única sincronizada entre teclado, slots e tabuleiro.
const VISIBLE_RADIUS_X := 9
const VISIBLE_RADIUS_Y := 15
const GAP := 1.02 # passo entre colunas
const ROW_GAP := 1.12 # linhas um pouco mais afastadas para compensar a perspectiva
# Pequena inclinacao para mostrar as laterais dos blocos, preservando a leitura do tabuleiro.
const CAMERA_BACK_OFFSET := 9.60
const WORD_TIME := 38.0
const STORY_MAP_TIME := 300.0
const INFINITE_MAP_TIME := 360.0
const ENERGY_MAX := 10
const ENERGY_PER_LEVEL := 2
const ENERGY_FINISH_BONUS := 25
const REGEN_SECONDS := 20.0
# Paleta medida diretamente da imagem de referencia enviada pelo criador.
const BG := Color("#111522")
const BASE := Color("#4f5772")
const OUTER_TILE := Color("#2e3342")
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
const TILE_LETTER := Color("#424242")
const MAP_VISION_MOVES := 4
const GOLD := Color("#f4d787")
const RED := Color("#e97d9c")

const DICTIONARY := [
    ["CASA", "Lugar onde moramos"], ["SOL", "Estrela que ilumina a Terra"],
    ["LUA", "Satélite natural da Terra"], ["MAR", "Grande extensão de água salgada"],
    ["RIO", "Curso natural de água"], ["FLOR", "Parte colorida de muitas plantas"],
    ["GATO", "Felino doméstico"], ["PATO", "Ave de bico largo"],
    ["ROSA", "Flor frequentemente associada ao amor"], ["VENTO", "Ar em movimento"],
    ["TERRA", "Planeta em que vivemos"], ["PEDRA", "Fragmento sólido de rocha"],
    ["PORTA", "Entrada que pode ser aberta"], ["LIVRO", "Obra formada por páginas"],
    ["PONTE", "Construção para atravessar um obstáculo"], ["TEMPO", "Pode ser medido em segundos"],
    ["NUVEM", "Conjunto de gotículas suspensas no céu"], ["AREIA", "Grãos finos encontrados na praia"],
    ["NOITE", "Período sem luz solar direta"], ["FOLHA", "Parte verde de muitas plantas"],
    ["RATO", "Pequeno roedor"], ["BOLO", "Doce comum em aniversários"],
    ["MESA", "Móvel com tampo e pernas"], ["JANELA", "Abertura que deixa entrar luz"],
    ["CAMPO", "Área aberta de terreno"], ["ESTRELA", "Astro que emite luz própria"],
    ["LAGO", "Corpo de água cercado por terra"], ["MATO", "Vegetação espontânea"],
    ["SAPO", "Anfíbio que costuma saltar"], ["FARO", "Sentido associado ao olfato"],
    ["PENA", "Revestimento do corpo das aves"], ["PRAIA", "Faixa de areia junto ao mar"],
    ["FONTE", "Local de onde brota água"], ["CARTA", "Mensagem escrita em papel"],
    ["TRIGO", "Cereal utilizado para fazer farinha"], ["NORTE", "Um dos pontos cardeais"],
    ["SUL", "Ponto cardeal oposto ao norte"], ["OESTE", "Direção em que o Sol se põe"],
    ["LESTE", "Direção em que o Sol nasce"], ["COROA", "Adorno usado sobre a cabeça"],
    ["OURO", "Metal precioso amarelo"], ["REDE", "Conjunto de fios entrelaçados"],
    ["MUNDO", "O planeta e tudo que nele existe"], ["MURAL", "Pintura feita em uma parede"],
    ["DOCE", "Alimento de sabor açucarado"], ["BARCO", "Embarcação pequena"],
    ["NAVIO", "Embarcação de grande porte"], ["MOTOR", "Máquina que produz movimento"],
    ["TREVO", "Planta associada à sorte"], ["LIMAO", "Fruta cítrica azeda"],
    ["MELAO", "Fruta grande e doce"], ["CINTO", "Acessório usado na cintura"],
    ["PULSO", "Região entre a mão e o antebraço"], ["CANTO", "Ato de cantar"],
    ["BANCO", "Assento comprido ou instituição financeira"], ["BOLSA", "Objeto para carregar pertences"],
    ["LAPIS", "Objeto usado para escrever e desenhar"], ["PAPEL", "Material usado para escrever"],
    ["LINHA", "Traço comprido e estreito"], ["PONTO", "Pequena marca ou sinal"],
    ["TINTA", "Substância usada para pintar"], ["FESTA", "Comemoração com convidados"],
    ["DANCA", "Movimentos do corpo ao ritmo da música"], ["MUSICA", "Arte de organizar sons"],
    ["PRATO", "Utensílio usado para servir comida"], ["GARFO", "Talher com pontas"],
    ["COLHER", "Talher usado para líquidos"], ["FACA", "Utensílio com lâmina cortante"],
    ["AMOR", "Sentimento profundo"], ["AMIGO", "Pessoa de quem se gosta"],
    ["AGUA", "Líquido essencial à vida"], ["ASA", "Parte usada pelas aves para voar"],
    ["AR", "Mistura de gases que respiramos"], ["ANEL", "Joia usada no dedo"],
    ["ABELHA", "Inseto que produz mel"], ["ARTE", "Expressão criativa"],
    ["ANJO", "Ser alado de tradição religiosa"], ["ACERTO", "Resposta correta"],
    ["BOLA", "Objeto redondo usado em jogos"], ["BICO", "Parte da boca de uma ave"],
    ["BEBE", "Criança muito pequena"], ["BRISA", "Vento leve"],
    ["CAMA", "Móvel usado para dormir"], ["COPO", "Recipiente para beber"],
    ["CEU", "Espaço acima da Terra"], ["CUBO", "Sólido de seis faces quadradas"],
    ["DADO", "Cubo usado em jogos"], ["DEDO", "Parte da mão"],
    ["DENTE", "Estrutura usada para mastigar"], ["DIA", "Período de luz solar"],
    ["ECO", "Reflexão de um som"], ["ERVA", "Planta de caule macio"],
    ["ESCOLA", "Lugar de aprender"], ["ESTADO", "Divisão de um país"],
    ["FADA", "Ser mágico dos contos"], ["FOGO", "Chama que aquece"],
    ["FRIO", "Temperatura baixa"], ["FITA", "Faixa de tecido ou papel"],
    ["GEMA", "Parte amarela do ovo"], ["GELO", "Água congelada"],
    ["GALO", "Ave que canta de manhã"], ["GOTA", "Pequena porção de líquido"],
    ["HORA", "Unidade de tempo"], ["HINO", "Canção oficial"],
    ["ILHA", "Terra cercada de água"], ["IMA", "Objeto que atrai ferro"],
    ["IDEIA", "Pensamento ou plano"], ["IOIO", "Brinquedo que sobe e desce"],
    ["JOGO", "Atividade com regras"], ["JARRA", "Recipiente com alça"],
    ["JOIA", "Objeto precioso de adorno"], ["JUIZ", "Pessoa que julga"],
    ["KIWI", "Fruta de casca marrom e polpa verde"], ["KART", "Veículo pequeno de corrida"],
    ["LADO", "Uma das faces ou direções"], ["LEAO", "Grande felino de juba"],
    ["LUZ", "Permite enxergar"], ["LOBO", "Canídeo selvagem"],
    ["MAO", "Extremidade do braço"], ["MALA", "Bagagem de viagem"],
    ["MEL", "Alimento doce produzido por abelhas"], ["MOEDA", "Peça de dinheiro"],
    ["NOME", "Palavra que identifica"], ["NARIZ", "Órgão usado para cheirar"],
    ["OVO", "Produzido por muitas aves"], ["OLHO", "Órgão da visão"],
    ["ONDA", "Movimento do mar"], ["OSSO", "Parte do esqueleto"],
    ["PIPA", "Brinquedo que voa com vento"], ["PEIXE", "Animal aquático"],
    ["PE", "Extremidade inferior da perna"], ["PAZ", "Ausência de guerra"],
    ["QUEIJO", "Alimento feito de leite"], ["QUADRO", "Objeto pendurado na parede"],
    ["QUEDA", "Ato de cair"], ["QUENTE", "De temperatura elevada"],
    ["RUA", "Via pública"], ["REI", "Soberano de um reino"],
    ["RODA", "Peça circular de veículos"], ["RAIZ", "Parte subterrânea da planta"],
    ["SALA", "Cômodo de estar"], ["SELO", "Pequena etiqueta postal"],
    ["SINO", "Objeto que toca ao ser balançado"], ["SUCO", "Bebida de frutas"],
    ["TETO", "Parte superior de um cômodo"], ["TREM", "Veículo que anda em trilhos"],
    ["TATU", "Mamífero de carapaça"], ["TOCA", "Abrigo de animais"],
    ["UVA", "Fruta em cachos"], ["URSO", "Mamífero grande e peludo"],
    ["UNHA", "Estrutura na ponta do dedo"], ["UNIAO", "Ato de juntar"],
    ["VIDA", "Existência de um ser"], ["VACA", "Fêmea do boi"],
    ["VALE", "Região baixa entre elevações"], ["VELA", "Objeto de cera com pavio"],
    ["WEB", "A rede mundial de páginas"], ["WIFI", "Conexão sem fio"],
    ["XADREZ", "Jogo de tabuleiro com peças"], ["XALE", "Peça de tecido sobre os ombros"],
    ["XICARA", "Recipiente para café"], ["XAROPE", "Líquido espesso e doce"],
    ["YOGA", "Prática corporal e meditativa"], ["YAKISOBA", "Prato de macarrão com vegetais"],
    ["ZEBRA", "Animal listrado"], ["ZERO", "Número que representa ausência"],
    ["ZONA", "Região ou área"], ["ZINCO", "Elemento químico metálico"]
]


var board: Dictionary = {}               # Vector2i -> MeshInstance3D
var tile_state: Dictionary = {}          # Vector2i -> String
var visual_nodes: Array[Node3D] = []
var words: Array[Dictionary] = []
var used: Dictionary = {}
var chosen: int = -1
var points: int = 0
var coins: int = 0
var crowns: int = 0
var energy: int = ENERGY_MAX
var combo: int = 0
const HINTS_PER_LEVEL := 3
var hints_remaining: int = HINTS_PER_LEVEL
var regen: float = 0.0
var elapsed: float = 0.0
var enemy_cell := Vector2i(-100, -100)
var enemy_node: MeshInstance3D
var pickups: Dictionary = {}
var game_over: bool = false
var rng := RandomNumberGenerator.new()
var camera: Camera3D
var hud_top: PanelContainer
var hud_bottom: PanelContainer
var hud_keyboard: VBoxContainer
var hud_menu_panel: PanelContainer
var hud_menu_title: Label
var hud_menu_subtitle: Label
var hud_menu_hint: Label
var hud_story_button: Button
var hud_infinite_button: Button
var ui: Control
var score_label: Label
var status_label: Label
var time_label: Label
var crown_label: Label
var energy_label: Label
var clue_label: Label
var entry: LineEdit
var message_label: Label
var selected_info: Label
var letter_slots: HBoxContainer
var material_cache: Dictionary = {}
var wave_origin: Vector2i = Vector2i.ZERO
var wave_sequence: int = 0
var wave_started_at: float = 0.0
var tile_target_heights: Dictionary = {}
var tile_visual_signatures: Dictionary = {}
var tile_pedestals: Dictionary = {}
var flash_cells: Dictionary = {}
var flash_started_at: float = 0.0
var word_fade_cells: Dictionary = {}
var word_selection_wave: Dictionary = {} # Transicao lilas/dourado independente
var direction_fade_cells: Dictionary = {}
var direction_transition_cells: Dictionary = {}
var direction_transition_order: Dictionary = {}
var round_epoch: int = 0
var last_expire_update: int = -1
var last_hud_second: int = -1
var map_vision_moves: int = 0
var path_time: float = STORY_MAP_TIME
var menu_overlay: ColorRect
var pause_overlay: ColorRect
var pause_stats: Label
var help_overlay: ColorRect
var help_card_container: VBoxContainer
var help_page_label: Label
var help_index: int = 0
var help_swipe_start: float = 0.0
const HELP_PAGES := [
    ["MODOS DE JOGO", "DIÁRIO: avance por 5 etapas contínuas, formando palavras até encontrar a saída. A cada transição, a última palavra permanece e o tabuleiro se expande. Coroas são opcionais e aumentam sua pontuação.\n\nINFINITO: forme palavras, crie cruzamentos e sobreviva pelo maior tempo possivel, acumulando pontos."],
    ["COMO JOGAR", "Toque em qualquer letra da palavra atual para iniciar um novo caminho. Use as setas do teclado ou arraste o dedo para percorrer as letras dessa palavra. Somente a palavra mais recente pode gerar novas palavras. As setas ao lado da letra mudam o lado da nova palavra.\n\nA origem fica lilas, a letra escolhida e a nova palavra ficam creme. Os blocos sobem em ondas. Acertos piscam em verde; erros, em vermelho."],
    ["TEMPO", "DIÁRIO: o relógio conta para cima. Voce nao perde por demorar, mas cada segundo reduz a pontuacao final. O item de tempo desconta 12 segundos.\n\nINFINITO: o relogio conta para baixo; quando acaba, a partida termina."],
    ["ENERGIA", "Cada palavra confirmada consome 1 ponto de energia. Se a energia acabar, a partida termina.\n\nNo Diário, a capacidade cresce conforme a progressão (10 a 28). Ao avançar, você mantém a energia restante e recebe energia adicional. Cada energia restante no portal vale 25 pontos extras. No infinito, o limite e 10."],
    ["COLECIONAVEIS E INIMIGOS", "COROAS: aparecem pelo tabuleiro, são opcionais e valem pontos; não há limite de coleta.\nENERGIA: recupera raios.\nRELÓGIO: reduz o tempo no Diário.\nVISAO: amplia a area visivel.\nMOEDAS: aumentam a pontuacao.\nDICAS: recuperam usos do botao DICA.\n\nNo penúltimo nível, inimigos aparecem no mapa desde o início e tornam o percurso mais perigoso."],
    ["DICAS", "O botao DICA, ao lado da definicao, permite trocar a palavra sugerida para a letra e direcao escolhidas.\n\nNo Diário, você tem 3 trocas por etapa, renovadas ao avançar. No modo infinito, colete itens de dica para recuperar usos (ate 3). O botao exige alternativas validas."]
]
var mode_button: Button
var typed_buffer: String = ""
var camera_target: Vector3 = Vector3(0, 25, CAMERA_BACK_OFFSET)
var visible_origin: Vector2i = Vector2i(999999, 999999)
var visible_camera_position: Vector3 = Vector3(INF, INF, INF)
var visible_camera_size: float = -1.0
var visible_viewport_size: Vector2 = Vector2.ZERO
var visible_radius_x: int = -1
var visible_radius_y: int = -1
var shared_tile_mesh: ArrayMesh
var shared_skirt_mesh: ArrayMesh
var game_font: FontVariation
var pointer_start: Vector2 = Vector2.ZERO
var pointer_cell: Vector2i = Vector2i.ZERO
var pointer_down: bool = false
var pointer_dragged: bool = false
var pointer_pan: bool = false
var level_mode: bool = false
var exit_cell := Vector2i(0, -24)
const LEVEL_SAFE_RADIUS := 35
const CAMPAIGN_LEVELS := 5
const LEVEL_HALO := 100
const LEVEL_INTRO_SECONDS := 3.6
const LEVEL_INTRO_HOLD_SECONDS := 1.0
var level_intro_remaining: float = 0.0
var level_intro_start_size: float = 18.0
var stage_wave_active: bool = false
var stage_anchor_idle: bool = false # A ancora herdada fica lilas ate o jogador seleciona-la
var stage_wave_remaining: float = 0.0
var stage_open_tiles: Array[Dictionary] = []
var stage_fall_tiles: Array[Dictionary] = [] # Blocos antigos que descem para o abismo
var stage_wave_start_colors: Dictionary = {} # Aparencia exibida antes da transicao entre etapas
var level_origin: Vector2i = Vector2i.ZERO

func _progression_level() -> int:
    # Mantem os marcos de progressao dos niveis originais 1, 2, 5, 7 e 10.
    var progression: Array[int] = [1, 2, 5, 7, 10]
    return progression[clampi(level_number, 1, CAMPAIGN_LEVELS) - 1]

func _level_half_size() -> int:
    return 5 + _progression_level() - 1

func _level_black_margin() -> int:
    # A borda escura aumenta junto com a progressao, sem alterar limites jogaveis.
    return 2 + (level_number - 1) * 2

func _level_outer_half_size() -> int:
    return _level_half_size() + _level_black_margin()

func _campaign_camera_base_size(wide: bool) -> float:
    # Mantem o zoom normal fixo; a expansao ocorre na malha escura,
    # sem reduzir visualmente a area jogavel a cada nivel.
    return 17.0 if wide else 20.0

func _campaign_intro_camera_size(wide: bool) -> float:
    # Ajusta o enquadramento para caber somente a area jogavel.
    var radius: float = float(_level_half_size())
    var diameter: float = radius * 2.0 + 1.0
    var board_width: float = diameter * GAP
    var board_depth_projected: float = diameter * ROW_GAP * sin(deg_to_rad(69.0))
    var viewport_size: Vector2 = get_viewport().get_visible_rect().size
    var aspect: float = viewport_size.x / maxf(1.0, viewport_size.y)
    var fit_size: float = maxf(board_depth_projected, board_width / maxf(0.5, aspect)) * 1.28
    return maxf(_campaign_camera_base_size(wide), fit_size)

func _inside_level(cell: Vector2i) -> bool:
    if not level_mode:
        return true
    var radius: int = _level_half_size()
    var relative: Vector2i = cell - level_origin
    return absi(relative.x) <= radius and absi(relative.y) <= radius

func _inside_level_halo(cell: Vector2i) -> bool:
    if not level_mode:
        return true
    # A area preta acompanha exatamente a expansao da area jogavel,
    # mantendo o raio adicional definido pela margem preta.
    var radius: int = _level_outer_half_size() + LEVEL_HALO
    var relative: Vector2i = cell - level_origin
    return absi(relative.x) <= radius and absi(relative.y) <= radius

# Uma tentativa não altera words, used nem o tabuleiro permanente.
var preview: Dictionary = {}
var drafts: Dictionary = {}  # chave parent:anchor -> {text, dir}; permanece até CONFIRMAR
var preview_parent: int = -1
var preview_anchor: int = -1
var preview_dir := Vector2i.ZERO
var preview_choices: Array[Dictionary] = []
var preview_choice_index: int = 0
var direction_left: Button
var direction_right: Button
var next_clue_button: Button
var hint_count_label: Label
var input_syncing: bool = false
var last_solved_word: int = -1  # palavra mais recente para navegação sem clique
# Direção de ramificação e direção da última varredura de letras.
var preferred_branch_direction: Vector2i = Vector2i.ZERO
var last_navigation_arrow: Vector2i = Vector2i.ZERO
# Acumulador de deslocamento para gestos contínuos, em qualquer casa da área 3D.
var gesture_cursor: Vector2 = Vector2.ZERO
var result_overlay: ColorRect
var result_title: Label
var result_stats: Label
var result_action: Button
var level_number: int = 1
var run_points: int = 0
var completed_levels: Array[Dictionary] = []
var level_route: Array[Vector2i] = []
var word_bank: Array[Dictionary] = []
var words_by_initial: Dictionary = {}
var current_category: String = "GERAL"
var fixed_branch_answers: Dictionary = {}
var camera_pan_offset: Vector2 = Vector2.ZERO
var camera_zoom_factor: float = 1.0
var active_touches: Dictionary = {}
var pinch_last_distance: float = 0.0
var suppress_touch_until_release: bool = false
var panning_board: bool = false
var pan_last_screen: Vector2 = Vector2.ZERO
var hud_gesture_fade: bool = false
var hud_restore_delay: float = 0.0
const HUD_IDLE_ALPHA := 0.92
const HUD_GESTURE_ALPHA := 0.10

func _ready() -> void:
    get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
    rng.randomize()
    var chunky_font := FontVariation.new()
    chunky_font.base_font = ThemeDB.fallback_font
    chunky_font.variation_embolden = 1.0
    game_font = chunky_font
    _load_word_bank()
    _make_world()
    _make_ui()
    get_viewport().size_changed.connect(_layout_hud)
    _layout_hud()
    _new_game()
    _show_main_menu()

func _load_word_bank() -> void:
    word_bank.clear()
    words_by_initial.clear()
    var file := FileAccess.open("res://data/words.json", FileAccess.READ)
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
                # O banco de palavras traz variantes no plural marcadas com
                # "(pl.)" na propria dica (ex.: "CASAS" / "Lugar onde
                # moramos (pl.)"). Elas nao entram como candidatas de
                # ramificacao — o jogador reclamou de respostas no plural
                # aparecendo ao ramificar a partir da letra inicial.
                if clue.to_lower().ends_with("(pl.)"):
                    continue
                var valid: bool = true
                for letter in answer:
                    if letter < "A" or letter > "Z":
                        valid = false
                        break
                if not valid:
                    continue
                var item: Dictionary = {
                    "answer": answer,
                    "clue": clue,
                    "category": String(record.get("category", "GERAL")),
                    "difficulty": clampi(int(record.get("difficulty", 1)), 1, 3)
                }
                word_bank.append(item)
    if word_bank.is_empty():
        for pair in DICTIONARY:
            word_bank.append({"answer": String(pair[0]), "clue": String(pair[1]), "category": "GERAL", "difficulty": 1})
    for item in word_bank:
        var initial: String = String(item["answer"]).substr(0, 1)
        if not words_by_initial.has(initial):
            words_by_initial[initial] = []
        words_by_initial[initial].append(item)
    print("Across Words: %d palavras carregadas" % word_bank.size())

func _word_difficulty_allowed(item: Dictionary) -> bool:
    if not level_mode:
        return true
    var stage: int = _progression_level()
    var allowed: int = 1 if stage <= 2 else (2 if stage <= 5 else 3)
    var difficulty: int = int(item.get("difficulty", 1))
    if stage >= 9:
        return difficulty >= 2 and difficulty <= allowed
    # O branch "stage >= 7" era identico a este fallback (nao mudava nenhum
    # comportamento) e foi removido. Se a intencao original era dar um
    # tratamento proprio as etapas 7-8, falta decidir essa regra.
    return difficulty <= allowed

func _choose_start_word() -> Dictionary:
    var pool: Array[Dictionary] = []
    for item in word_bank:
        var length: int = String(item["answer"]).length()
        if length < 4 or length > 8 or not _word_difficulty_allowed(item):
            continue
        if level_mode and _progression_level() <= 2 and int(item["difficulty"]) != 1:
            continue
        if level_mode and _progression_level() >= 7 and int(item["difficulty"]) < 2:
            continue
        pool.append(item)
    if pool.is_empty():
        return word_bank[rng.randi_range(0, word_bank.size() - 1)]
    return pool[rng.randi_range(0, pool.size() - 1)]

func _material_cached(name: String, color: Color, glow: bool = false) -> StandardMaterial3D:
    if material_cache.has(name):
        return material_cache[name]
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.75
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    if glow:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = 0.12
    material_cache[name] = mat
    return mat

func _make_tile_animation_materials(tile: MeshInstance3D, top_color: Color, skirt_color: Color) -> Dictionary:
    # Materiais independentes evitam alterar outros blocos que compartilham
    # o cache; cada animacao cria estas tres copias apenas uma vez.
    var top_source: StandardMaterial3D = tile.get_surface_override_material(0) as StandardMaterial3D
    var edge_source: StandardMaterial3D = tile.get_surface_override_material(1) as StandardMaterial3D
    var skirt_source: StandardMaterial3D = (tile.get_node("Skirt") as MeshInstance3D).material_override as StandardMaterial3D
    if top_source == null:
        top_source = _material_cached("tile_top_" + top_color.to_html(), top_color)
    if edge_source == null:
        edge_source = _material_cached("tile_edge_" + top_color.to_html(), top_color.darkened(0.22))
    if skirt_source == null:
        skirt_source = _material_cached("skirt_" + skirt_color.to_html(), skirt_color)
    var top_material: StandardMaterial3D = top_source.duplicate() as StandardMaterial3D
    var edge_material: StandardMaterial3D = edge_source.duplicate() as StandardMaterial3D
    var skirt_material: StandardMaterial3D = skirt_source.duplicate() as StandardMaterial3D
    tile.set_surface_override_material(0, top_material)
    tile.set_surface_override_material(1, edge_material)
    (tile.get_node("Skirt") as MeshInstance3D).material_override = skirt_material
    return {"top": top_material, "edge": edge_material, "skirt": skirt_material}

func _apply_tile_animation_materials(materials: Dictionary, top_color: Color, skirt_color: Color) -> void:
    (materials["top"] as StandardMaterial3D).albedo_color = top_color
    (materials["edge"] as StandardMaterial3D).albedo_color = top_color.darkened(0.22)
    (materials["skirt"] as StandardMaterial3D).albedo_color = skirt_color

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
    # Superficie continua: os botoes ficam encaixados nela, como teclas de um teclado.
    var keyboard_deck := MeshInstance3D.new()
    var deck_mesh := BoxMesh.new()
    deck_mesh.size = Vector3(10000.0, 0.18, 10000.0)
    keyboard_deck.mesh = deck_mesh
    keyboard_deck.position = Vector3(0.0, -0.40, 0.0)
    keyboard_deck.material_override = _material_cached("keyboard_deck", Color("#252b3d"))
    keyboard_deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(keyboard_deck)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-55, 25, 15)
    light.light_energy = 1.12
    # Relevo aparente por iluminacao direcional; evita o custo de sombras dinamicas no celular.
    add_child(light)
    camera = Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 20.0
    camera.position = Vector3(0, 25, CAMERA_BACK_OFFSET)
    camera.rotation_degrees = Vector3(-69.0, 0, 0)
    camera.current = true
    add_child(camera)
    # As malhas sao reutilizadas por todas as celulas (sem centenas de recursos unicos).
    shared_tile_mesh = _make_rounded_tile_mesh(0.94, 1.00, 0.20, 0.105)
    shared_skirt_mesh = _make_rounded_tile_mesh(0.88, 0.94, 0.32, 0.085)
    # O topo usa a cor do estado; a base inferior tem uma tinta mais escura.

# Retangulo com quatro cantos de raio real e pequena borda chanfrada.
# A malha e geometria 3D de verdade, e nao uma textura que simula arredondamento.
func _rounded_outline(half_w: float, half_d: float, radius: float) -> Array[Vector2]:
    var points: Array[Vector2] = []
    var corners: Array[Vector2] = [
        Vector2(half_w - radius, -half_d + radius),
        Vector2(half_w - radius, half_d - radius),
        Vector2(-half_w + radius, half_d - radius),
        Vector2(-half_w + radius, -half_d + radius)
    ]
    for corner in range(4):
        for segment in range(6):
            var angle: float = -PI * 0.5 + float(corner) * PI * 0.5 + float(segment) * PI / 10.0
            points.append(corners[corner] + Vector2(cos(angle), sin(angle)) * radius)
    return points

func _mesh_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
    st.set_normal(normal)
    st.add_vertex(a)
    st.set_normal(normal)
    st.add_vertex(b)
    st.set_normal(normal)
    st.add_vertex(c)

func _make_rounded_tile_mesh(width: float, depth: float, height: float, radius: float) -> ArrayMesh:
    # Duas superficies: topo limpo e laterais mais escuras, como uma tecla moldada.
    var top_st := SurfaceTool.new()
    var side_st := SurfaceTool.new()
    top_st.begin(Mesh.PRIMITIVE_TRIANGLES)
    side_st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var outer: Array[Vector2] = _rounded_outline(width * 0.5, depth * 0.5, radius)
    var inset: float = 0.025
    var inner: Array[Vector2] = _rounded_outline(width * 0.5 - inset, depth * 0.5 - inset, radius - inset)
    var top_y: float = height * 0.5
    var edge_y: float = top_y - 0.03
    var bottom_y: float = -height * 0.5
    for i in range(outer.size()):
        var j: int = (i + 1) % outer.size()
        var a: Vector2 = outer[i]
        var b: Vector2 = outer[j]
        var ia: Vector2 = inner[i]
        var ib: Vector2 = inner[j]
        _mesh_triangle(top_st, Vector3(0.0, top_y, 0.0), Vector3(ib.x, top_y, ib.y), Vector3(ia.x, top_y, ia.y), Vector3.UP)
        var tangent: Vector2 = b - a
        var side_normal := Vector3(tangent.y, 0.0, -tangent.x).normalized()
        var bevel_normal := (Vector3.UP + side_normal * 0.50).normalized()
        _mesh_triangle(top_st, Vector3(ia.x, top_y, ia.y), Vector3(ib.x, top_y, ib.y), Vector3(a.x, edge_y, a.y), bevel_normal)
        _mesh_triangle(top_st, Vector3(a.x, edge_y, a.y), Vector3(ib.x, top_y, ib.y), Vector3(b.x, edge_y, b.y), bevel_normal)
        _mesh_triangle(side_st, Vector3(a.x, edge_y, a.y), Vector3(b.x, edge_y, b.y), Vector3(a.x, bottom_y, a.y), side_normal)
        _mesh_triangle(side_st, Vector3(a.x, bottom_y, a.y), Vector3(b.x, edge_y, b.y), Vector3(b.x, bottom_y, b.y), side_normal)
    var mesh := ArrayMesh.new()
    top_st.commit(mesh)
    side_st.commit(mesh)
    return mesh

func _panel_style(fill: Color, edge: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = edge
    style.set_border_width_all(2)
    style.set_corner_radius_all(22)
    style.content_margin_left = 16
    style.content_margin_right = 16
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    return style

func _make_label(text_value: String, size: int = 23) -> Label:
    var label := Label.new()
    label.text = text_value
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", Color("#e9eafa"))
    return label

func _make_hud_icon(path: String, icon_size: float) -> TextureRect:
    var icon := TextureRect.new()
    icon.texture = load(path) as Texture2D
    icon.custom_minimum_size = Vector2(icon_size, icon_size)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return icon

func _layout_hud() -> void:
    if not is_instance_valid(hud_top) or not is_instance_valid(hud_bottom):
        return
    var screen: Vector2 = get_viewport().get_visible_rect().size
    if screen.x < 1.0 or screen.y < 1.0:
        return
    var wide: bool = screen.x > screen.y
    var compact: bool = screen.x < 660.0
    hud_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    hud_top.offset_left = 0.0
    hud_top.offset_right = 0.0
    hud_top.offset_top = 0.0
    hud_top.offset_bottom = 112.0 if wide else 145.0

    # Teclado centralizado, com largura maxima (como no Termo).
    # Nao estica as teclas ate as bordas de monitores ultrawide.
    var keyboard_width: float = minf(screen.x - 12.0, 900.0 if wide else 720.0)
    hud_bottom.anchor_left = 0.5
    hud_bottom.anchor_right = 0.5
    hud_bottom.anchor_top = 1.0
    hud_bottom.anchor_bottom = 1.0
    hud_bottom.offset_left = -keyboard_width * 0.5
    hud_bottom.offset_right = keyboard_width * 0.5
    hud_bottom.offset_top = -310.0 if wide else -330.0
    hud_bottom.offset_bottom = 0.0

    var key_height: float = 48.0 if wide else 49.0
    var key_font: int = 20 if wide else 21
    for key_row in hud_keyboard.get_children():
        for key_button in key_row.get_children():
            if key_button is Button:
                key_button.custom_minimum_size.y = key_height
                key_button.add_theme_font_size_override("font_size", key_font)

    if is_instance_valid(hud_menu_panel):
        # Tamanho maior no computador, limitado pelo viewport para nao cortar no celular.
        var menu_width: float = minf(screen.x - 28.0, 900.0 if wide else 590.0)
        var menu_height: float = minf(screen.y - 28.0, 620.0 if wide else 530.0)
        hud_menu_panel.custom_minimum_size = Vector2(menu_width, menu_height)
        hud_menu_title.add_theme_font_size_override("font_size", 56 if wide else 40)
        hud_menu_subtitle.add_theme_font_size_override("font_size", 28 if wide else 23)
        hud_menu_hint.add_theme_font_size_override("font_size", 20 if wide else 17)
        hud_story_button.custom_minimum_size.y = 92.0 if wide else 75.0
        hud_infinite_button.custom_minimum_size.y = 92.0 if wide else 75.0
        hud_story_button.add_theme_font_size_override("font_size", 25 if wide else 20)
        hud_infinite_button.add_theme_font_size_override("font_size", 25 if wide else 20)

    _apply_camera_zoom()
    visible_origin = Vector2i(999999, 999999)
    _sync_visible_board(true)

func _make_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    ui = Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var game_theme := Theme.new()
    game_theme.default_font = game_font
    game_theme.default_font_size = 20
    ui.theme = game_theme
    layer.add_child(ui)

    var top := PanelContainer.new()
    hud_top = top
    top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    top.offset_bottom = 152.0
    top.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.17, 0.27, 0.22), Color(0.20, 0.25, 0.38, 0.28)))
    ui.add_child(top)
    var top_column := VBoxContainer.new()
    top_column.add_theme_constant_override("separation", 3)
    top.add_child(top_column)
    var title := _make_label("ACROSS WORDS", 24)
    top_column.add_child(title)
    var indicators := HBoxContainer.new()
    indicators.alignment = BoxContainer.ALIGNMENT_CENTER
    indicators.add_theme_constant_override("separation", 10)
    top_column.add_child(indicators)
    time_label = _make_label("TEMPO 0:38", 19)
    crown_label = _make_label("ETAPA 1/5", 19)
    energy_label = _make_label("ENERGIA 10/10", 19)
    var time_icon := _make_hud_icon("res://assets/icons/time.svg", 22)
    time_icon.modulate = Color("#e9eafa")
    indicators.add_child(time_icon)
    indicators.add_child(time_label)
    var crown_icon := _make_hud_icon("res://assets/icons/crown.svg", 22)
    crown_icon.modulate = Color("#e9eafa")
    indicators.add_child(crown_icon)
    indicators.add_child(crown_label)
    var energy_icon := _make_hud_icon("res://assets/icons/energy.svg", 22)
    energy_icon.modulate = Color("#e9eafa")
    indicators.add_child(energy_icon)
    indicators.add_child(energy_label)
    score_label = _make_label("PONTOS 0  |  0 MOEDAS  |  COMBO 0", 17)
    top_column.add_child(score_label)
    var clue_panel := PanelContainer.new()
    clue_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.26, 0.31, 0.48, 0.38), Color(0.67, 0.72, 0.91, 0.45)))
    top_column.add_child(clue_panel)
    clue_label = _make_label("Resolva a palavra destacada para começar.", 22)
    clue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    clue_label.custom_minimum_size.y = 45
    clue_label.add_theme_color_override("font_color", Color("#fff1d8"))
    var clue_row := HBoxContainer.new()
    clue_panel.add_child(clue_row)
    clue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    clue_row.add_child(clue_label)
    next_clue_button = Button.new()
    next_clue_button.custom_minimum_size = Vector2(44.0, 34.0)
    next_clue_button.focus_mode = Control.FOCUS_NONE
    next_clue_button.tooltip_text = "Trocar pista (3 por fase)"
    next_clue_button.pressed.connect(_next_preview_clue)
    var hint_content := HBoxContainer.new()
    hint_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hint_content.alignment = BoxContainer.ALIGNMENT_CENTER
    hint_content.add_theme_constant_override("separation", 3)
    hint_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var hint_icon := TextureRect.new()
    hint_icon.texture = load("res://assets/icons/hint.svg") as Texture2D
    hint_icon.custom_minimum_size = Vector2(12.0, 12.0)
    hint_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    hint_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    hint_icon.modulate = Color("#e9eafa")
    hint_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hint_content.add_child(hint_icon)
    hint_count_label = _make_label("3", 16)
    hint_count_label.custom_minimum_size = Vector2(10.0, 0.0)
    hint_content.add_child(hint_count_label)
    next_clue_button.add_child(hint_content)
    clue_row.add_child(next_clue_button)

    var bottom := PanelContainer.new()
    hud_bottom = bottom
    bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    bottom.offset_top = -430.0
    bottom.add_theme_stylebox_override("panel", _panel_style(Color(0.13, 0.17, 0.27, 0.22), Color(0.20, 0.25, 0.38, 0.28)))
    ui.add_child(bottom)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 3)
    bottom.add_child(column)
    selected_info = _make_label("TOQUE NUMA PALAVRA OU LETRA", 16)
    selected_info.visible = false
    column.add_child(selected_info)
    entry = LineEdit.new()
    entry.placeholder_text = "Entrada interna"
    entry.virtual_keyboard_enabled = false
    entry.max_length = 18
    entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
    # Entrada interna: não é exibida como caixa de texto.
    # No Android, o botão de teclado pode focá-la para abrir o teclado nativo.
    entry.custom_minimum_size = Vector2(1, 1)
    entry.modulate.a = 0.0
    entry.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    entry.add_theme_font_size_override("font_size", 1)
    entry.text_submitted.connect(func(_value: String): _submit())
    entry.text_changed.connect(_on_entry_changed)
    column.add_child(entry)
    letter_slots = HBoxContainer.new()
    letter_slots.alignment = BoxContainer.ALIGNMENT_CENTER
    letter_slots.add_theme_constant_override("separation", 4)
    letter_slots.visible = false
    column.add_child(letter_slots)
    var direction_row := HBoxContainer.new()
    direction_row.add_theme_constant_override("separation", 8)
    column.add_child(direction_row)
    direction_left = Button.new()
    direction_left.text = "↑ CIMA"
    direction_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    direction_left.custom_minimum_size.y = 44
    direction_left.pressed.connect(func(): _set_preview_direction(-1))
    direction_row.add_child(direction_left)
    direction_right = Button.new()
    direction_right.text = "↓ BAIXO"
    direction_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    direction_right.custom_minimum_size.y = 44
    direction_right.pressed.connect(func(): _set_preview_direction(1))
    direction_row.add_child(direction_right)
    if preview_parent >= 0 and preview_parent < words.size():
        var source: Dictionary = words[preview_parent]
        var source_name: String = String(source["answer"])
        selected_info.text = "ORIGEM: %s  ·  LETRA %d/%d" % [source_name, preview_anchor + 1, source_name.length()]
    direction_left.visible = false
    direction_right.visible = false
    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 12)
    column.add_child(actions)
    var confirm := Button.new()
    confirm.text = "CONFIRMAR"
    confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    confirm.custom_minimum_size.y = 42
    confirm.add_theme_font_size_override("font_size", 22)
    confirm.pressed.connect(_submit)
    actions.add_child(confirm)
    message_label = _make_label("", 17)
    message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message_label.custom_minimum_size.y = 20
    column.add_child(message_label)
    # Teclado integrado à HUD: sempre visível durante a partida.
    var keyboard := VBoxContainer.new()
    hud_keyboard = keyboard
    keyboard.add_theme_constant_override("separation", 4)
    column.add_child(keyboard)
    _add_keyboard_row(keyboard, "QWERTYUIOP")
    _add_keyboard_row(keyboard, "ASDFGHJKL")
    _add_keyboard_row(keyboard, "ZXCVBNM", true)
    # Controles de sessao no topo, fora do teclado.
    var header_buttons := HBoxContainer.new()
    header_buttons.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    header_buttons.offset_left = -215.0
    header_buttons.offset_right = -8.0
    header_buttons.offset_top = 8.0
    header_buttons.offset_bottom = 44.0
    header_buttons.add_theme_constant_override("separation", 6)
    ui.add_child(header_buttons)
    mode_button = Button.new()
    mode_button.text = "MENU"
    mode_button.focus_mode = Control.FOCUS_NONE
    mode_button.custom_minimum_size = Vector2(92, 34)
    mode_button.pressed.connect(_toggle_pause)
    header_buttons.add_child(mode_button)
    var restart := Button.new()
    restart.text = "REINICIAR"
    restart.focus_mode = Control.FOCUS_NONE
    restart.custom_minimum_size = Vector2(106, 34)
    restart.pressed.connect(_new_game)
    header_buttons.add_child(restart)
    status_label = _make_label("Arraste para selecionar", 14)
    status_label.visible = false

    # Tela modal acima da HUD. Só é exibida no fim da partida.
    var result_layer := CanvasLayer.new()
    result_layer.layer = 10
    add_child(result_layer)
    result_overlay = ColorRect.new()
    result_overlay.color = Color(0.07, 0.09, 0.15, 0.91)
    result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    result_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    result_layer.add_child(result_overlay)
    var result_center := CenterContainer.new()
    result_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    result_overlay.add_child(result_center)
    var result_panel := PanelContainer.new()
    result_panel.custom_minimum_size = Vector2(560, 390)
    result_panel.add_theme_stylebox_override("panel", _panel_style(Color("#252b40"), Color("#7886ad")))
    result_center.add_child(result_panel)
    var result_column := VBoxContainer.new()
    result_column.add_theme_constant_override("separation", 22)
    result_panel.add_child(result_column)
    result_title = _make_label("FIM DE JOGO", 42)
    result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_column.add_child(result_title)
    result_stats = _make_label("", 25)
    result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    result_column.add_child(result_stats)
    result_action = Button.new()
    result_action.text = "JOGAR NOVAMENTE"
    result_action.custom_minimum_size.y = 72
    result_action.pressed.connect(_result_continue)
    result_column.add_child(result_action)
    var result_menu := Button.new()
    result_menu.text = "VOLTAR AO MENU"
    result_menu.custom_minimum_size.y = 56
    result_menu.pressed.connect(_show_main_menu)
    result_column.add_child(result_menu)
    result_overlay.hide()

    # Menu inicial separado da HUD e da tela de resultado.
    var menu_layer := CanvasLayer.new()
    menu_layer.layer = 20
    add_child(menu_layer)
    menu_overlay = ColorRect.new()
    menu_overlay.color = Color("#111522")
    menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    menu_layer.add_child(menu_overlay)
    var menu_center := CenterContainer.new()
    menu_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_overlay.add_child(menu_center)
    var menu_panel := PanelContainer.new()
    hud_menu_panel = menu_panel
    menu_panel.custom_minimum_size = Vector2(590, 540)
    menu_panel.add_theme_stylebox_override("panel", _panel_style(Color("#252b40"), Color("#7886ad")))
    menu_center.add_child(menu_panel)
    var menu_col := VBoxContainer.new()
    menu_col.add_theme_constant_override("separation", 22)
    menu_panel.add_child(menu_col)
    var menu_title := _make_label("ACROSS WORDS", 42)
    hud_menu_title = menu_title
    menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    menu_col.add_child(menu_title)
    var subtitle := _make_label("Escolha sua aventura", 23)
    hud_menu_subtitle = subtitle
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    menu_col.add_child(subtitle)
    var story := Button.new()
    hud_story_button = story
    story.text = "DIÁRIO  ·  ENCONTRE A SAÍDA"
    story.custom_minimum_size.y = 80
    story.pressed.connect(func() -> void: _start_mode(true))
    menu_col.add_child(story)
    var infinite := Button.new()
    hud_infinite_button = infinite
    infinite.text = "INFINITO  ·  SOBREVIVA"
    infinite.custom_minimum_size.y = 80
    infinite.pressed.connect(func() -> void: _start_mode(false))
    menu_col.add_child(infinite)
    var how_button := Button.new()
    how_button.text = "COMO JOGAR"
    how_button.custom_minimum_size.y = 52
    how_button.pressed.connect(_show_help)
    menu_col.add_child(how_button)
    var hint := _make_label("Diário: encontre a saída. Infinito: sobreviva ao relógio.", 18)
    hud_menu_hint = hint
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    menu_col.add_child(hint)
    # Rodape do menu: autoria a esquerda e redes sociais com e-mail abaixo, a direita.
    var footer := HBoxContainer.new()
    footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    footer.offset_left = 18.0
    footer.offset_right = -18.0
    footer.offset_top = -82.0
    footer.offset_bottom = -10.0
    footer.add_theme_constant_override("separation", 8)
    menu_overlay.add_child(footer)
    var author := _make_label("criado por valus_suelo", 15)
    author.add_theme_color_override("font_color", Color("#bfc8e8"))
    author.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    author.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    author.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    footer.add_child(author)

    var contact_column := VBoxContainer.new()
    contact_column.alignment = BoxContainer.ALIGNMENT_END
    contact_column.add_theme_constant_override("separation", 2)
    footer.add_child(contact_column)

    var social_buttons := HBoxContainer.new()
    social_buttons.alignment = BoxContainer.ALIGNMENT_END
    social_buttons.add_theme_constant_override("separation", 8)
    contact_column.add_child(social_buttons)
    _menu_social_button(social_buttons, "X", "Twitter / X", "https://x.com/valus_suelo")
    _menu_social_button(social_buttons, "◎", "Instagram", "https://www.instagram.com/sueloarts/")

    var email_address := _make_label("joao.valansuelo.abreu@gmail.com", 11)
    email_address.add_theme_color_override("font_color", Color("#bfc8e8"))
    email_address.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    email_address.size_flags_horizontal = Control.SIZE_SHRINK_END
    contact_column.add_child(email_address)
    _make_help_and_pause(menu_layer)

func _menu_social_button(parent: HBoxContainer, symbol: String, service: String, url: String) -> void:
    var button := Button.new()
    button.text = symbol
    button.tooltip_text = service
    button.custom_minimum_size = Vector2(42, 42)
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", 21)
    button.add_theme_color_override("font_color", Color("#f0ecff"))
    button.add_theme_stylebox_override("normal", _panel_style(Color("#343b55"), Color("#7886ad")))
    button.add_theme_stylebox_override("hover", _panel_style(Color("#4c587a"), Color("#a6b8e4")))
    button.add_theme_stylebox_override("pressed", _panel_style(Color("#6b79a1"), Color("#d6c8e8")))
    button.pressed.connect(func() -> void: OS.shell_open(url))
    parent.add_child(button)

func _add_keyboard_row(parent: VBoxContainer, letters: String, with_erase: bool = false) -> void:
    var keys := HBoxContainer.new()
    keys.alignment = BoxContainer.ALIGNMENT_CENTER
    keys.add_theme_constant_override("separation", 4)
    parent.add_child(keys)
    for i in range(letters.length()):
        var character: String = letters.substr(i, 1)
        var key_button := Button.new()
        key_button.text = character
        key_button.focus_mode = Control.FOCUS_NONE
        key_button.custom_minimum_size.y = 52
        key_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        key_button.add_theme_font_size_override("font_size", 22)
        key_button.add_theme_stylebox_override("normal", _panel_style(Color("#343b55"), Color("#667496")))
        key_button.add_theme_stylebox_override("hover", _panel_style(Color("#4c587a"), Color("#a8b8df")))
        key_button.add_theme_stylebox_override("pressed", _panel_style(Color("#6b79a1"), Color("#d6c8e8")))
        key_button.pressed.connect(_type_character.bind(character))
        keys.add_child(key_button)
    if with_erase:
        var erase_button := Button.new()
        erase_button.text = "APAGAR"
        erase_button.tooltip_text = "Apagar última letra"
        erase_button.focus_mode = Control.FOCUS_NONE
        erase_button.custom_minimum_size = Vector2(88, 43)
        erase_button.add_theme_font_size_override("font_size", 24)
        erase_button.pressed.connect(_erase_character)
        keys.add_child(erase_button)

func _make_help_and_pause(layer: CanvasLayer) -> void:
    pause_overlay = ColorRect.new()
    pause_overlay.color = Color(0.07, 0.09, 0.15, 0.95)
    pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    layer.add_child(pause_overlay)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    pause_overlay.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size.x = 310
    panel.add_theme_stylebox_override("panel", _panel_style(Color("#252b40"), Color("#7886ad")))
    center.add_child(panel)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 15)
    panel.add_child(content)
    content.add_child(_make_label("JOGO PAUSADO", 30))
    pause_stats = _make_label("", 19)
    pause_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(pause_stats)
    var resume := Button.new()
    resume.text = "CONTINUAR"
    resume.custom_minimum_size.y = 52
    resume.pressed.connect(_close_pause)
    content.add_child(resume)
    var back := Button.new()
    back.text = "VOLTAR AO MENU INICIAL"
    back.custom_minimum_size.y = 52
    back.pressed.connect(_pause_to_main_menu)
    content.add_child(back)
    pause_overlay.hide()

    help_overlay = ColorRect.new()
    help_overlay.color = Color("#111522")
    help_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    help_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    layer.add_child(help_overlay)
    var help_center := CenterContainer.new()
    help_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    help_overlay.add_child(help_center)
    var help_panel := PanelContainer.new()
    help_panel.custom_minimum_size.x = 300
    help_panel.add_theme_stylebox_override("panel", _panel_style(Color("#252b40"), Color("#7886ad")))
    help_center.add_child(help_panel)
    var help_col := VBoxContainer.new()
    help_col.add_theme_constant_override("separation", 9)
    help_panel.add_child(help_col)
    help_col.add_child(_make_label("COMO JOGAR", 30))
    var card_panel := PanelContainer.new()
    card_panel.custom_minimum_size = Vector2(310, 410)
    card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card_panel.add_theme_stylebox_override("panel", _panel_style(Color("#353c53"), Color("#7886ad")))
    help_col.add_child(card_panel)
    help_card_container = VBoxContainer.new()
    help_card_container.add_theme_constant_override("separation", 20)
    help_card_container.gui_input.connect(_help_swipe_input)
    card_panel.add_child(help_card_container)
    var navigation := HBoxContainer.new()
    navigation.alignment = BoxContainer.ALIGNMENT_CENTER
    navigation.add_theme_constant_override("separation", 18)
    help_col.add_child(navigation)
    var previous := Button.new()
    previous.text = "<"
    previous.custom_minimum_size = Vector2(58, 48)
    previous.pressed.connect(func() -> void: _change_help_page(-1))
    navigation.add_child(previous)
    help_page_label = _make_label("1 / 6", 20)
    navigation.add_child(help_page_label)
    var next := Button.new()
    next.text = ">"
    next.custom_minimum_size = Vector2(58, 48)
    next.pressed.connect(func() -> void: _change_help_page(1))
    navigation.add_child(next)
    var close := Button.new()
    close.text = "VOLTAR"
    close.custom_minimum_size.y = 48
    close.pressed.connect(func() -> void: help_overlay.hide())
    help_col.add_child(close)
    _render_help_page()
    help_overlay.hide()

func _render_help_page() -> void:
    if not is_instance_valid(help_card_container):
        return
    for child in help_card_container.get_children():
        child.queue_free()
    var page: Array = HELP_PAGES[help_index]
    var heading := _make_label(String(page[0]), 25)
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    heading.mouse_filter = Control.MOUSE_FILTER_PASS
    help_card_container.add_child(heading)
    var body := _make_label(String(page[1]), 19)
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.mouse_filter = Control.MOUSE_FILTER_PASS
    help_card_container.add_child(body)
    help_page_label.text = "%d / %d" % [help_index + 1, HELP_PAGES.size()]

func _change_help_page(step: int) -> void:
    help_index = posmod(help_index + step, HELP_PAGES.size())
    _render_help_page()

func _help_swipe_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            help_swipe_start = event.position.x
        elif absf(event.position.x - help_swipe_start) > 45.0:
            _change_help_page(-1 if event.position.x < help_swipe_start else 1)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            help_swipe_start = event.position.x
        elif absf(event.position.x - help_swipe_start) > 45.0:
            _change_help_page(-1 if event.position.x < help_swipe_start else 1)

func _show_help() -> void:
    help_index = 0
    _render_help_page()
    help_overlay.show()

func _toggle_pause() -> void:
    if game_over or menu_overlay.visible:
        return
    if pause_overlay.visible:
        _close_pause()
        return
    pause_stats.text = "Modo: %s\nFase: %d\nPontos: %d  |  Moedas: %d\nPalavras: %d  |  Cruzamentos: %d\nCoroas: %d  |  Energia: %d/%d\nTempo: %d:%02d  |  Dicas: %d\nFases concluidas: %d" % ["Diário" if level_mode else "Infinito", level_number, points, coins, _solved_count(), combo, crowns, energy, _energy_capacity(), int(elapsed) / 60, int(elapsed) % 60, hints_remaining, completed_levels.size()]
    pause_overlay.show()
    if is_instance_valid(entry):
        entry.release_focus()

func _close_pause() -> void:
    pause_overlay.hide()

func _pause_to_main_menu() -> void:
    _analytics_event("game_abandon", {"level": level_number, "elapsed_seconds": int(elapsed), "score": points})
    pause_overlay.hide()
    _show_main_menu()

func _show_main_menu() -> void:
    game_over = true
    if is_instance_valid(result_overlay):
        result_overlay.hide()
    if is_instance_valid(pause_overlay):
        pause_overlay.hide()
    if is_instance_valid(help_overlay):
        help_overlay.hide()
    if is_instance_valid(menu_overlay):
        menu_overlay.show()
    if is_instance_valid(entry):
        entry.release_focus()

func _analytics_event(event_name: String, properties: Dictionary = {}) -> void:
    if not OS.has_feature("web"):
        return
    # Dados agregados do jogo; nunca envia palavras digitadas ou dados pessoais.
    var payload: Dictionary = properties.duplicate()
    payload["game_mode"] = "campaign" if level_mode else "infinite"
    var name_json: String = JSON.stringify(event_name)
    var data_json: String = JSON.stringify(payload)
    JavaScriptBridge.eval("if (typeof window.awTrack === 'function') window.awTrack(" + name_json + ", " + data_json + ");", true)

func _start_mode(story: bool) -> void:
    level_mode = story
    level_number = 1
    run_points = 0
    completed_levels.clear()
    _new_game()
    menu_overlay.hide()
    _analytics_event("game_start", {"level": level_number})
    _message("DIÁRIO: encontre a saída!" if story else "INFINITO: sobreviva e acumule pontos!")

func _run_summary() -> String:
    var summary: String = "Fases concluídas: %d  |  Pontos totais: %d" % [completed_levels.size(), run_points + points]
    if level_mode:
        for record in completed_levels:
            summary += "\nEtapa %d: %d coroas · %d pontos" % [record["level"], record["crowns"], record["points"]]
    return summary

func _energy_capacity() -> int:
    return ENERGY_MAX + (_progression_level() - 1) * ENERGY_PER_LEVEL if level_mode else ENERGY_MAX

func _energy_finish_bonus() -> int:
    return energy * ENERGY_FINISH_BONUS

func _show_result(victory: bool, reason: String) -> void:
    if game_over and result_overlay.visible:
        return
    game_over = true
    if victory and level_mode:
        var time_penalty: int = int(elapsed) * (2 + _progression_level())
        points = maxi(0, points + _energy_finish_bonus() - time_penalty)
        completed_levels.append({"level": level_number, "crowns": crowns, "points": points})
    _analytics_event("level_complete" if victory and level_mode else "game_end", {"level": level_number, "score": points, "elapsed_seconds": int(elapsed), "crowns": crowns, "energy_remaining": energy, "words_solved": _solved_count(), "victory": victory})
    result_title.text = "FASE CONCLUÍDA!" if victory else "GAME OVER"
    result_title.add_theme_color_override("font_color", Color("#f4d787") if victory else Color("#e97d9c"))
    if level_mode:
        result_stats.text = "%s\n\nCoroas coletadas: %d · Bônus: %d pontos\nEnergia restante: %d/%d · Bônus: %d pontos\nTempo: %d:%02d · Penalidade de tempo: %d pontos\n\n%s\n\nPalavras nesta fase: %d" % [reason, crowns, crowns * 500, energy, _energy_capacity(), _energy_finish_bonus(), int(elapsed) / 60, int(elapsed) % 60, int(elapsed) * (2 + _progression_level()), _run_summary(), _solved_count()]
    else:
        result_stats.text = "%s\n\nPontuação: %d\nPalavras: %d  ·  Combo: %d" % [reason, points, _solved_count(), combo]
    result_action.text = ("RECOMEÇAR DIÁRIO" if level_number >= CAMPAIGN_LEVELS else "PRÓXIMO NÍVEL") if victory and level_mode else ("NOVA PARTIDA" if not victory else "CONTINUAR")
    result_overlay.show()

func _result_continue() -> void:
    if result_title.text == "FASE CONCLUÍDA!":
        run_points += points
        level_number += 1
        if level_number > CAMPAIGN_LEVELS:
            level_number = 1
            run_points = 0
            completed_levels.clear()
    else:
        level_number = 1
        run_points = 0
        completed_levels.clear()
    _new_game()
    _analytics_event("game_start" if not level_mode else "level_start", {"level": level_number})

func _new_game() -> void:
    level_origin = Vector2i.ZERO
    stage_open_tiles.clear()
    stage_wave_start_colors.clear()
    stage_wave_active = false
    stage_anchor_idle = false
    for node in visual_nodes:
        if is_instance_valid(node):
            var visual_parent: Node = node.get_parent()
            if visual_parent != null:
                visual_parent.remove_child(node)
            node.queue_free()
    visual_nodes.clear()
    if is_instance_valid(enemy_node): enemy_node.queue_free()
    enemy_node = null
    words.clear()
    used.clear()
    pickups.clear()
    chosen = -1
    last_solved_word = -1
    preferred_branch_direction = Vector2i.ZERO
    last_navigation_arrow = Vector2i.ZERO
    if is_instance_valid(result_overlay):
        result_overlay.hide()
    preview.clear()
    drafts.clear()
    fixed_branch_answers.clear()
    preview_parent = -1
    preview_anchor = -1
    preview_dir = Vector2i.ZERO
    preview_choices.clear()
    preview_choice_index = 0
    points = 0
    coins = 0
    crowns = 0
    energy = _energy_capacity()
    combo = 0
    hints_remaining = HINTS_PER_LEVEL
    regen = 0.0
    elapsed = 0.0
    last_hud_second = -1
    wave_started_at = 0.0
    wave_origin = Vector2i.ZERO
    tile_target_heights.clear()
    tile_visual_signatures.clear()
    flash_cells.clear()
    word_fade_cells.clear()
    direction_fade_cells.clear()
    direction_transition_cells.clear()
    round_epoch += 1
    path_time = STORY_MAP_TIME if level_mode else INFINITE_MAP_TIME
    map_vision_moves = 0
    _layout_hud()
    typed_buffer = ""
    camera_pan_offset = Vector2.ZERO
    camera_zoom_factor = 1.0
    active_touches.clear()
    pinch_last_distance = 0.0
    suppress_touch_until_release = false
    hud_gesture_fade = false
    hud_restore_delay = 0.0
    if is_instance_valid(hud_top):
        hud_top.modulate.a = HUD_IDLE_ALPHA
    if is_instance_valid(hud_bottom):
        hud_bottom.modulate.a = HUD_IDLE_ALPHA
    camera_target = Vector3(0, 25, CAMERA_BACK_OFFSET)
    camera.position = camera_target
    level_intro_remaining = 0.0
    camera.size = 18.0
    game_over = false
    enemy_cell = Vector2i(-100, -100)
    var initial: Dictionary = _choose_start_word()
    current_category = String(initial["category"])
    var first_answer: String = String(initial["answer"])
    var first: Dictionary = {"answer": first_answer, "clue": String(initial["clue"]), "category": current_category, "difficulty": int(initial["difficulty"]), "start": Vector2i(-int(first_answer.length() / 2), 0), "dir": Vector2i(1, 0), "time": WORD_TIME, "state": "solved", "spawned": false}
    words.append(first)
    used[first_answer] = true
    if level_mode:
        _plan_level()
        _place_campaign_objectives()
    if not level_mode:
        _spawn_pickup(Vector2i(4, -2), "coin")
        _spawn_pickup(Vector2i(-4, 3), "energy")
        _spawn_pickup(Vector2i(-5, -3), "vision")
        _spawn_pickup(Vector2i(5, 3), "hint")
    else:
        _place_level_resources()
        if _progression_level() >= 7:
            _spawn_enemy()
    if not level_mode:
        _spawn_pickup(Vector2i(3, 4), "crown")
    # A palavra inicial ja aparece resolvida nos dois modos.
    # Seleciona automaticamente sua primeira letra para liberar as setas,
    # as pistas de ramificacao e a digitacao sem clicar no tabuleiro.
    _assign_entry("")
    entry.release_focus()
    _sync_visible_board(true)
    last_navigation_arrow = Vector2i.ZERO
    last_solved_word = 0
    _focus_word(words[0])
    if level_mode:
        level_intro_remaining = LEVEL_INTRO_SECONDS
        var wide_intro: bool = get_viewport().get_visible_rect().size.x > get_viewport().get_visible_rect().size.y
        level_intro_start_size = _campaign_intro_camera_size(wide_intro)
        camera.size = level_intro_start_size
        camera.position = Vector3(0.0, 25.0, 0.0)
        # Forca a criacao de tiles apos o zoom inicial: o cache anterior
        # podia manter apenas a area do zoom normal e deixar o mapa incompleto.
        _sync_visible_board(true)
    _refresh_board()
    _message("A palavra %s ja esta pronta. Toque em uma letra e escolha o lado pelos blocos vizinhos!" % first_answer)

# Constrói uma rota possível sem revelar nem fixar as palavras no mapa.
# A simulação é revertida; o jogador continua livre para escolher seus ramos.
func _place_first_level_objectives() -> void:
    # Tres coroas distintas em casas livres do quadrado 11x11.
    # A saida fica na regiao de um canto, longe da palavra inicial.
    var corners: Array[Vector2i] = [
        Vector2i(-5, -5), Vector2i(-5, 5),
        Vector2i(5, -5), Vector2i(5, 5)
    ]
    exit_cell = corners[rng.randi_range(0, corners.size() - 1)]
    var occupied_start: Array[Vector2i] = _cells(words[0])
    var available: Array[Vector2i] = []
    for y in range(-5, 6):
        for x in range(-5, 6):
            var cell: Vector2i = Vector2i(x, y)
            if cell == exit_cell or occupied_start.has(cell):
                continue
            available.append(cell)
    available.shuffle()
    for i in range(3):
        _spawn_pickup(available[i], "crown")
    level_route = occupied_start.duplicate()

# Objetivos independentes do planejador de rotas: presentes em todas as fases.
func _place_campaign_objectives() -> void:
    # Remove coroas de uma simulacao anterior; nao interfere com outros itens.
    for cell in pickups.keys():
        if pickups[cell] == "crown":
            pickups.erase(cell)
    var radius: int = _level_half_size()
    var start_cells: Array[Vector2i] = _cells(words[0])
    var corners: Array[Vector2i] = [
        level_origin + Vector2i(-radius, -radius), level_origin + Vector2i(radius, -radius),
        level_origin + Vector2i(-radius, radius), level_origin + Vector2i(radius, radius)
    ]
    corners.shuffle()
    var corner: Vector2i = corners[0]
    var exit_options: Array[Vector2i] = []
    var inset: int = 1 if _progression_level() <= 3 else 2
    for dy in range(inset + 1):
        for dx in range(inset + 1):
            var relative_corner: Vector2i = corner - level_origin
            var candidate: Vector2i = corner + Vector2i(-signi(relative_corner.x) * dx, -signi(relative_corner.y) * dy)
            if not start_cells.has(candidate):
                exit_options.append(candidate)
    exit_cell = exit_options[rng.randi_range(0, exit_options.size() - 1)]
    # Cada coroa ocupa uma regiao diferente e nao sobrepoe saida/origem.
    var regions: Array[Vector2i] = corners.slice(1)
    var occupied: Dictionary = {exit_cell: true}
    for cell in start_cells:
        occupied[cell] = true
    for region in regions:
        var candidates: Array[Vector2i] = []
        for y in range(level_origin.y - radius, level_origin.y + radius + 1):
            for x in range(level_origin.x - radius, level_origin.x + radius + 1):
                var cell: Vector2i = Vector2i(x, y)
                var relative_cell: Vector2i = cell - level_origin
                var relative_region: Vector2i = region - level_origin
                if occupied.has(cell):
                    continue
                if signi(relative_cell.x) != signi(relative_region.x) or signi(relative_cell.y) != signi(relative_region.y):
                    continue
                if absi(relative_cell.x) + absi(relative_cell.y) < 3 + _progression_level():
                    continue
                candidates.append(cell)
        if candidates.is_empty():
            continue
        var chosen: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
        _spawn_pickup(chosen, "crown")
        occupied[chosen] = true
    # Reserva para o caso de alguma regiao nao ter candidatos.
    var fallback: Array[Vector2i] = []
    for y in range(level_origin.y - radius, level_origin.y + radius + 1):
        for x in range(level_origin.x - radius, level_origin.x + radius + 1):
            var cell: Vector2i = Vector2i(x, y)
            if not occupied.has(cell):
                fallback.append(cell)
    fallback.shuffle()
    while pickups.size() < 3 and not fallback.is_empty():
        var chosen: Vector2i = fallback.pop_back()
        _spawn_pickup(chosen, "crown")

func _place_level_resources() -> void:
    # Distribui recursos em casas diferentes das coroas, da saida e da origem.
    var options: Array[Vector2i] = []
    for y in range(level_origin.y - _level_half_size(), level_origin.y + _level_half_size() + 1):
        for x in range(level_origin.x - _level_half_size(), level_origin.x + _level_half_size() + 1):
            var cell: Vector2i = Vector2i(x, y)
            if pickups.has(cell) or cell == exit_cell or _cells(words[0]).has(cell):
                continue
            var relative_cell: Vector2i = cell - level_origin
            if absi(relative_cell.x) + absi(relative_cell.y) < 3 + _progression_level():
                continue
            options.append(cell)
    options.shuffle()
    var kinds: Array[String] = []
    var stage: int = _progression_level()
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
        _spawn_pickup(options.pop_back(), kind)

func _plan_level() -> void:
    level_route.clear()
    if _progression_level() == 1:
        _place_first_level_objectives()
        return
    if _progression_level() == 2:
        # Tutorial: uma unica ramificacao, com saida e coroas perto da origem.
        var first: Dictionary = words[0]
        var possible: Array[Dictionary] = []
        var directions: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1)]
        for anchor in range(String(first["answer"]).length()):
            for direction in directions:
                var options: Array[Dictionary] = _possible_children(0, anchor, direction)
                for option in options:
                    var cells: Array[Vector2i] = _cells(option)
                    if cells.size() >= (7 if _progression_level() == 1 else 8) and cells.size() <= (9 if _progression_level() == 1 else 10):
                        possible.append({"word": option, "anchor": anchor, "direction": direction})
        if not possible.is_empty():
            var chosen_route: Dictionary = possible[rng.randi_range(0, possible.size() - 1)]
            var route_word: Dictionary = chosen_route["word"]
            var route_cells: Array[Vector2i] = _cells(route_word)
            var route_direction: Vector2i = chosen_route["direction"]
            var route_anchor: int = int(chosen_route["anchor"])
            var route_key: String = "%d:%d:%d:%d" % [0, route_anchor, route_direction.x, route_direction.y]
            fixed_branch_answers[route_key] = String(route_word["answer"])
            level_route = _cells(first)
            for cell in route_cells:
                if not level_route.has(cell):
                    level_route.append(cell)
            exit_cell = route_cells.back()
            # Espalha as coroas ao longo da rota, sem tres casas consecutivas.
            # Fase 1: indices 1, 3 e 5; fase 2: 1, 4 e 6.
            var crown_positions: Array[int] = [1, 3, 5] if _progression_level() == 1 else [1, 4, 6]
            for crown_index in crown_positions:
                _spawn_pickup(route_cells[crown_index], "crown")
            return
    _plan_advanced_level()

func _plan_advanced_level() -> void:
    level_route.clear()
    var first_word: Dictionary = words[0].duplicate(true)
    var best_route: Array[Vector2i] = []
    var best_exit: Vector2i = level_origin + Vector2i(0, -6)
    var best_distance: int = -1
    var best_pins: Dictionary = {}
    var stage: int = _progression_level()
    var target_steps: int = mini(maxi(2, stage), 10)
    for attempt in range(28):
        words.resize(1)
        words[0] = first_word.duplicate(true)
        words[0]["state"] = "solved"
        var route: Array[Vector2i] = _cells(words[0])
        var parent_idx: int = 0
        var trial_pins: Dictionary = {}
        for depth in range(target_steps):
            var parent: Dictionary = words[parent_idx]
            var candidates: Array[Dictionary] = []
            var parent_cells: Array[Vector2i] = _cells(parent)
            var directions: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1)] if Vector2i(parent["dir"]).x != 0 else [Vector2i(-1, 0), Vector2i(1, 0)]
            var occupied_this_depth: Dictionary = _occupied_letters()
            for anchor in range(parent_cells.size()):
                for direction in directions:
                    for option in _possible_children(parent_idx, anchor, direction, occupied_this_depth):
                        candidates.append({"word": option, "anchor": anchor, "direction": direction})
            if candidates.is_empty():
                break
            var choice: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
            var selected: Dictionary = choice["word"]
            selected = selected.duplicate(true)
            var chosen_dir: Vector2i = choice["direction"]
            var pin_key: String = "%d:%d:%d:%d" % [parent_idx, int(choice["anchor"]), chosen_dir.x, chosen_dir.y]
            trial_pins[pin_key] = String(selected["answer"])
            selected["state"] = "solved"
            parent["spawned"] = true
            words[parent_idx] = parent
            words.append(selected)
            parent_idx = words.size() - 1
            for cell in _cells(selected):
                if not route.has(cell):
                    route.append(cell)
        if words.size() > 1:
            var start_cells: Array[Vector2i] = _cells(words[0])
            for cell in _cells(words.back()):
                if start_cells.has(cell):
                    continue
                var relative_cell: Vector2i = cell - level_origin
                var distance: int = absi(relative_cell.x) + absi(relative_cell.y)
                if _inside_level(cell) and distance > best_distance:
                    best_distance = distance
                    best_exit = cell
                    best_route = route.duplicate()
                    best_pins = trial_pins.duplicate()
        if best_distance >= 4 + _progression_level() * 3:
            break
    words.resize(1)
    words[0] = first_word
    fixed_branch_answers.merge(best_pins, true)
    exit_cell = best_exit
    level_route = best_route
    if level_route.is_empty():
        level_route = _cells(first_word)
    if not _inside_level(exit_cell):
        for cell in level_route:
            if _inside_level(cell) and not _cells(first_word).has(cell):
                exit_cell = cell
    # As coroas ficam em casas alcançáveis pela rota planejada.
    var candidates: Array[Vector2i] = []
    var initial_cells: Array[Vector2i] = _cells(first_word)
    for cell in level_route:
        if not initial_cells.has(cell) and cell != exit_cell:
            candidates.append(cell)
    if candidates.size() < 3:
        for cell in level_route:
            if cell != exit_cell and not candidates.has(cell):
                candidates.append(cell)
    candidates.shuffle()
    if candidates.size() < 3:
        for cell in _cells(first_word):
            if cell != exit_cell and not candidates.has(cell):
                candidates.append(cell)
    for i in range(mini(3, candidates.size())):
        _spawn_pickup(candidates[i], "crown")

func _cells(word: Dictionary) -> Array[Vector2i]:
    var answer: String = String(word["answer"])
    var start: Vector2i = word["start"]
    var direction: Vector2i = word["dir"]
    var signature: String = "%s|%d|%d|%d|%d" % [answer, start.x, start.y, direction.x, direction.y]
    if word.get("_cells_cache_signature", "") == signature:
        var cached: Variant = word.get("_cells_cache", null)
        if cached is Array:
            return cached

    var result: Array[Vector2i] = []
    for i in range(answer.length()):
        result.append(start + direction * i)
    word["_cells_cache_signature"] = signature
    word["_cells_cache"] = result
    return result

func _inside(_p: Vector2i) -> bool:
    # O tabuleiro é logicamente infinito; só a região visível é desenhada.
    return true

func _occupied_letters() -> Dictionary:
    var occupied: Dictionary = {}
    for word in words:
        if word["state"] == "destroyed" or word["state"] == "expired":
            continue
        var cells := _cells(word)
        var answer: String = word["answer"]
        for i in range(cells.size()):
            occupied[cells[i]] = answer[i]
    return occupied

# Retorna os caminhos que usam precisamente a letra escolhida do pai.
# Todas as opções válidas começam na letra selecionada, na direção escolhida.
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
    var parent_answer: String = parent["answer"]
    # Chamadores em lote (como _plan_advanced_level) ja calculam isto uma vez
    # por nivel de profundidade e reaproveitam para todas as combinacoes de
    # ancora x direcao, evitando recalcular o mesmo dicionario repetidas vezes.
    var occupied: Dictionary = precomputed_occupied if not precomputed_occupied.is_empty() else _occupied_letters()
    # Impedimento por inimigo: não é permitido traçar uma palavra sobre ele.
    if enemy_cell == crossing:
        return choices
    var initial_letter: String = parent_answer.substr(anchor, 1)
    var source: Array = words_by_initial.get(initial_letter, [])
    for item in source:
        if not _word_difficulty_allowed(item):
            continue
        var answer: String = String(item["answer"])
        if used.has(answer):
            continue
        var trial: Dictionary = {
            "answer": answer, "clue": String(item["clue"]), "category": String(item["category"]), "difficulty": int(item["difficulty"]), "start": crossing,
            "dir": direction, "time": WORD_TIME,
            "state": "active", "spawned": false
        }
        var cells: Array[Vector2i] = _cells(trial)
        var valid := true
        var new_count := 0
        for k in range(cells.size()):
            var cell: Vector2i = cells[k]
            if not _inside_level_halo(cell) or cell == enemy_cell:
                valid = false
                break
            if occupied.has(cell):
                if occupied[cell] != answer[k]:
                    valid = false
                    break
            else:
                new_count += 1
        # Permite cruzamentos múltiplos e comprimentos curtos; não há limite de mapa.
        if valid and new_count >= 1:
            choices.append(trial)
    # Sorteia alternativas validas: a ordem do JSON nao define a resposta.
    # O tema da fase continua tendo uma preferencia leve.
    choices.shuffle()
    choices.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        var a_theme: bool = String(a.get("category", "")) == current_category
        var b_theme: bool = String(b.get("category", "")) == current_category
        return a_theme and not b_theme)
    return choices

# Cada letra de origem guarda SEU rascunho; direção não cria outro rascunho.
# Ex.: ABELHA à direita e à esquerda são o mesmo texto, apenas as coordenadas mudam.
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
    if preview_parent < 0 or preview_anchor < 0:
        return
    var key: String = _draft_key(preview_parent, preview_anchor)
    var value: String = entry.text.strip_edges().to_upper()
    var prefix: String = _anchor_letter(preview_parent, preview_anchor)
    if not value.begins_with(prefix):
        value = prefix
    drafts[key] = {"text": value, "dir": preview_dir}
    typed_buffer = value

func _answer_limit() -> int:
    if not preview.is_empty():
        return String(preview["answer"]).length()
    if chosen >= 0 and chosen < words.size() and words[chosen]["state"] == "active":
        return String(words[chosen]["answer"]).length()
    return 0

# Letras resolvidas do tabuleiro nao precisam ser digitadas novamente.
# A entrada armazena apenas o texto ate a ultima casa preenchida.
func _locked_letters_for_preview() -> Dictionary:
    var locked: Dictionary = {}
    if preview.is_empty():
        return locked
    var occupied: Dictionary = _occupied_letters()
    var cells: Array[Vector2i] = _cells(preview)
    for i in range(cells.size()):
        if occupied.has(cells[i]):
            locked[i] = String(occupied[cells[i]])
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
    if input_syncing:
        return
    var clean: String = value.strip_edges().to_upper()
    var max_letters: int = _answer_limit()
    if preview_parent >= 0 and preview_anchor >= 0:
        var prefix: String = _anchor_letter(preview_parent, preview_anchor)
        var old_text: String = entry.text.to_upper()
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
    # Cria imediatamente as casas externas da previa, sem esperar a camera
    # terminar de acompanhar a digitacao para iniciar a animacao do abismo.
    _sync_visible_board(true)
    _refresh_board()

func _focus_current_typing_cell() -> void:
    if preview.is_empty():
        return
    var cells: Array[Vector2i] = _cells(preview)
    if cells.is_empty():
        return
    # A proxima casa vazia e o destino; ao completar, fica na ultima.
    var next_index: int = clampi(entry.text.length(), 0, cells.size() - 1)
    _focus_cell(cells[next_index])

func _assign_entry(value: String) -> void:
    input_syncing = true
    entry.text = value
    entry.caret_column = entry.text.length()
    input_syncing = false

# O teclado físico envia caracteres diretamente para os quadrados, sem clicar na entrada.
# O LineEdit invisível ainda é usado somente para receber o teclado virtual no Android.
func _type_character(character: String) -> void:
    if game_over or (preview_parent < 0 and chosen < 0):
        return
    var limit: int = _answer_limit()
    if limit <= 0 or entry.text.length() >= limit:
        return
    _on_entry_changed(entry.text + character)

func _erase_character() -> void:
    if game_over or (preview_parent < 0 and chosen < 0):
        return
    if entry.text.is_empty():
        return
    var minimum: int = 1 if preview_parent >= 0 else 0
    if entry.text.length() <= minimum:
        return
    _on_entry_changed(entry.text.substr(0, entry.text.length() - 1))

func _open_mobile_keyboard() -> void:
    # Campo transparente: o usuário vê apenas os espaços da palavra.
    entry.grab_focus()
    if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
        DisplayServer.virtual_keyboard_show(entry.text)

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

func _begin_word_selection_wave(previous_index: int, selected_index: int, selected_anchor: int) -> void:
    # Captura as cores atuais e propaga a troca de destaque letra a letra.
    var transition_words: Array[int] = []
    if previous_index >= 0 and previous_index < words.size() and previous_index != selected_index:
        transition_words.append(previous_index)
    if selected_index >= 0 and selected_index < words.size():
        transition_words.append(selected_index)
    # Se uma onda anterior ainda estava em andamento (troca muito rapida
    # entre as duas direcoes de um canto, por exemplo), as celulas que nao
    # fazem parte desta nova transicao ficariam "congeladas" numa cor
    # intermediaria para sempre, pois nunca mais seriam visitadas pelo loop
    # de atualizacao da onda. Antes de descartar a onda anterior, forcamos
    # essas celulas a mostrar sua cor final correta.
    var transition_cells: Dictionary = {}
    for word_index in transition_words:
        for cell in _cells(words[word_index]):
            transition_cells[cell] = true
    var stale_cells: Array[Vector2i] = []
    for cell in word_selection_wave.keys():
        if not transition_cells.has(cell):
            stale_cells.append(cell)
    word_selection_wave.clear()
    if not stale_cells.is_empty():
        _refresh_board(stale_cells)
    for word_index in transition_words:
        var cells: Array[Vector2i] = _cells(words[word_index])
        var is_selected: bool = word_index == selected_index
        for letter_index in range(cells.size()):
            var cell: Vector2i = cells[letter_index]
            if not board.has(cell):
                continue
            var tile: MeshInstance3D = board[cell]
            var current_top: Color = SOLVED
            var current_skirt: Color = SIDE_SOLVED
            var top_material: Material = tile.get_surface_override_material(0)
            var skirt_material: Material = (tile.get_node("Skirt") as MeshInstance3D).material_override
            if top_material is StandardMaterial3D:
                current_top = (top_material as StandardMaterial3D).albedo_color
            if skirt_material is StandardMaterial3D:
                current_skirt = (skirt_material as StandardMaterial3D).albedo_color
            # A palavra que esta SAINDO de selecao nao usa atraso em cascata
            # nem duracao longa: se ela demorasse para perder o dourado, uma
            # troca rapida entre as duas direcoes de um canto a pegaria ainda
            # "arrastando" a cor antiga e pareceria que as duas palavras
            # ficaram destacadas ao mesmo tempo. A palavra que esta ENTRANDO
            # mantem a cascata, que e o efeito visual desejado.
            word_selection_wave[cell] = {
                "from_top": current_top, "from_skirt": current_skirt,
                "to_top": CURRENT_WORD if is_selected else SOLVED,
                "to_skirt": CURRENT_WORD_SIDE if is_selected else SIDE_SOLVED,
                "start_at": elapsed + (float(absi(letter_index - selected_anchor)) * 0.045 if is_selected else 0.0),
                "duration": 0.28 if is_selected else 0.12
            }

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
    stage_anchor_idle = false
    _save_preview_draft()
    wave_origin = _cells(words[index])[anchor]
    wave_sequence += 1
    wave_started_at = elapsed
    preview_parent = index
    last_solved_word = index
    # Nao zerar last_navigation_arrow aqui: esta funcao e usada pelas setas.
    preview_anchor = anchor
    chosen = -1
    var key: String = _draft_key(index, anchor)
    var old: Dictionary = drafts.get(key, {})
    # O lado escolhido tem prioridade ao avançar para outra letra.
    var remembered_direction: Vector2i = preferred_branch_direction
    var parent_direction: Vector2i = words[index]["dir"]
    if remembered_direction == Vector2i.ZERO or parent_direction.x * remembered_direction.x + parent_direction.y * remembered_direction.y != 0:
        remembered_direction = old.get("dir", _preview_default_direction(index))
    preview_dir = remembered_direction
    preferred_branch_direction = remembered_direction
    var text_value: String = String(old.get("text", _anchor_letter(index, anchor)))
    typed_buffer = text_value
    _assign_entry(text_value)
    # Garante que as casas vizinhas comecem a emergir imediatamente, mesmo
    # que a direcao padrao nao tenha nenhuma palavra candidata (nesse caso
    # _show_preview_choice nao e chamado e nao criaria essas casas sozinho).
    _reveal_branch_corner_tiles(wave_origin)
    _load_preview_choices()

func _move_anchor(step: int) -> void:
    if preview_parent < 0 or preview_parent >= words.size():
        return
    var count: int = _cells(words[preview_parent]).size()
    var next_anchor: int = clampi(preview_anchor + step, 0, count - 1)
    if next_anchor != preview_anchor:
        _select_anchor(preview_parent, next_anchor)

func _set_preview_direction(side: int) -> void:
    if preview_parent < 0 or preview_parent >= words.size() or game_over:
        return
    var original: Vector2i = words[preview_parent]["dir"]
    _apply_direction(Vector2i(0, side) if original.x != 0 else Vector2i(side, 0))

func _load_preview_choices(allow_auto_skip: bool = false) -> void:
    preview.clear()
    preview_choices = _possible_children(preview_parent, preview_anchor, preview_dir)
    # Uma resposta estavel por letra e direcao, sem trocar a cada visita.
    var branch_key: String = "%d:%d:%d:%d" % [preview_parent, preview_anchor, preview_dir.x, preview_dir.y]
    var pinned: String = String(fixed_branch_answers.get(branch_key, ""))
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
    # Se a lista mudar ao inverter o sentido, a resposta digitada NÃO muda.
    if preview_choices.is_empty():
        # Sem nenhuma palavra candidata nessa letra+direcao: so pula direto
        # para a proxima palavra ja resolvida nessa mesma linha quando
        # "allow_auto_skip" for true — ou seja, quando o jogador acabou de
        # tocar DELIBERADAMENTE nessa direcao (vindo de _apply_direction).
        # Ao simplesmente navegar de letra em letra (_select_anchor, setas
        # andando na palavra atual, clique direto numa letra), a direcao e
        # escolhida automaticamente (lembrada ou padrao) e NAO deve saltar
        # pra outra palavra sozinha — isso parecia um bug ("a palavra salta
        # pra outra do nada"). Nesses casos so escondemos os blocos de
        # direcao e mostramos a mensagem de "sem candidata", sem pular.
        if allow_auto_skip:
            var next_cell: Vector2i = _find_next_solved_cell_in_line(preview_parent, preview_anchor, preview_dir)
            if next_cell != Vector2i(-9999, -9999):
                last_navigation_arrow = preview_dir
                _click_tile(next_cell, preview_dir)
                return
        var anchor_cells: Array[Vector2i] = _cells(words[preview_parent])
        if preview_anchor >= 0 and preview_anchor < anchor_cells.size():
            var selected_cell: Vector2i = anchor_cells[preview_anchor]
            camera_target = Vector3(float(selected_cell.x) * GAP, 25.0, float(selected_cell.y) * ROW_GAP + CAMERA_BACK_OFFSET)
        _refresh_board()
        _message("Nenhuma candidata conhecida nesse sentido. O rascunho continua editável.")
        return
    _show_preview_choice()

func _find_next_solved_cell_in_line(parent_index: int, anchor_index: int, direction: Vector2i) -> Vector2i:
    # Varre toda a linha reta a partir da casa ancora, na direcao dada,
    # procurando a casa mais proxima que pertence a uma palavra ja
    # resolvida — mesmo que existam casas vazias no meio (sem exigir estar
    # encostada). So considera casas exatamente alinhadas (sem desvio
    # lateral), para nao pular para uma palavra fora dessa linha exata.
    # Retorna Vector2i(-9999, -9999) quando nao ha nada adiante.
    var none_found: Vector2i = Vector2i(-9999, -9999)
    if parent_index < 0 or parent_index >= words.size() or direction == Vector2i.ZERO:
        return none_found
    var anchor_cells: Array[Vector2i] = _cells(words[parent_index])
    if anchor_index < 0 or anchor_index >= anchor_cells.size():
        return none_found
    var origin: Vector2i = anchor_cells[anchor_index]
    var next_cell: Vector2i = none_found
    var next_forward: int = -1
    for word in words:
        if word.get("state", "") != "solved":
            continue
        for cell in _cells(word):
            if cell == origin or not _inside_level(cell):
                continue
            var offset: Vector2i = cell - origin
            var forward: int = offset.x * direction.x + offset.y * direction.y
            if forward <= 0:
                continue
            var lateral: int = absi(offset.x * direction.y - offset.y * direction.x)
            if lateral != 0:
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
    var typed: String = String(stored.get("text", _anchor_letter(preview_parent, preview_anchor)))
    typed_buffer = typed
    _assign_entry(_fill_locked_letters(typed))
    typed_buffer = entry.text
    drafts[key] = {"text": entry.text, "dir": preview_dir}
    _focus_current_typing_cell()
    # A selecao da ancora ja conhece todo o caminho da previa. Cria as casas
    # externas aqui, sem depender do movimento posterior da camera para
    # descobrir que elas precisam existir.
    var created_outer_cells: Array[Vector2i] = []
    for cell in _cells(preview):
        if not _inside_level(cell) and not board.has(cell):
            _create_board_tile(cell)
            created_outer_cells.append(cell)
    # A peça de direção (lado não escolhido) também pode ficar fora da
    # borda jogável; cria-a como tile externo para que emerja do abismo.
    var anchor_cell: Vector2i = _cells(words[preview_parent])[preview_anchor]
    var parent_axis: Vector2i = Vector2i(words[preview_parent]["dir"])
    var opposite: Vector2i = -preview_dir
    if opposite == Vector2i.ZERO:
        opposite = Vector2i(0, 1) if parent_axis.x != 0 else Vector2i(1, 0)
    var direction_cell: Vector2i = anchor_cell + opposite
    if not _inside_level(direction_cell) and not board.has(direction_cell):
        _create_board_tile(direction_cell)
        created_outer_cells.append(direction_cell)
    if not created_outer_cells.is_empty():
        _refresh_board(created_outer_cells)
        _queue_stage_open_tiles(created_outer_cells, true)
    _refresh_board()
    _message("Use as setas para percorrer letras resolvidas ou arraste sobre o tabuleiro. As setas junto a letra mudam o lado.")

func _next_preview_clue() -> void:
    if preview_choices.size() <= 1 or game_over:
        return
    if hints_remaining <= 0:
        _message("Suas 3 trocas de pista acabaram nesta fase.")
        return
    hints_remaining -= 1
    _analytics_event("hint_used", {"level": level_number, "hints_remaining": hints_remaining})
    _save_preview_draft()
    preview_choice_index = (preview_choice_index + 1) % preview_choices.size()
    _show_preview_choice()

func _update_letter_slots() -> void:
    if not is_instance_valid(letter_slots):
        return
    for child in letter_slots.get_children():
        child.queue_free()
    var count: int = 0
    var typed: String = entry.text.to_upper()
    if not preview.is_empty():
        count = String(preview["answer"]).length()
    elif chosen >= 0 and chosen < words.size() and words[chosen]["state"] == "active":
        count = String(words[chosen]["answer"]).length()
    elif preview_parent >= 0:
        count = maxi(typed.length(), 1)
    count = mini(count, entry.max_length)
    for i in range(count):
        var panel := PanelContainer.new()
        panel.custom_minimum_size = Vector2(31, 43)
        var color: Color = Color("#b19bc7") if i < typed.length() else Color("#353c53")
        panel.add_theme_stylebox_override("panel", _panel_style(color, Color("#af9bcc")))
        panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var letter := _make_label(typed.substr(i, 1) if i < typed.length() else "", 23)
        letter.add_theme_color_override("font_color", Color("#181c2c") if i < typed.length() else Color("#e9eafa"))
        letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
        panel.add_child(letter)
        letter_slots.add_child(panel)


func _choose(index: int) -> void:
    if index < 0 or index >= words.size():
        return
    if words[index]["state"] != "active":
        return
    _clear_preview()
    chosen = index
    _assign_entry(typed_buffer)
    _focus_word(words[index])
    _update_hud()
    _refresh_board()

func _click_tile(p: Vector2i, entry_direction: Vector2i = Vector2i.ZERO) -> void:
    if game_over:
        return
    # Qualquer letra de qualquer palavra resolvida pode se tornar uma ancora.
    var matches: Array[int] = _solved_words_at_cell(p)
    if not matches.is_empty():
        # Por padrao, prioriza a palavra resolvida mais recente (como antes).
        # Numa casa de canto (pertence a mais de uma palavra), a direcao de
        # chegada do arrasto desempata: continua a palavra cujo eixo
        # corresponde ao movimento que acabou de atravessar a casa, em vez
        # de sempre travar na mesma palavra so porque foi a ultima resolvida.
        matches.reverse()
        var chosen_index: int = matches[0]
        if matches.size() > 1 and entry_direction != Vector2i.ZERO:
            for i in matches:
                var axis: Vector2i = Vector2i(words[i]["dir"])
                if axis.x * entry_direction.x + axis.y * entry_direction.y != 0:
                    chosen_index = i
                    break
        elif matches.size() > 1 and matches.has(last_solved_word):
            # Clique direto (sem direcao de arrasto) numa casa que pertence
            # tanto a palavra ja ativa quanto a outra palavra que a cruza
            # numa letra diferente: continua na palavra atual (so muda a
            # ancora). Sem isso, clicar em qualquer letra da palavra atual
            # que cruzasse outra ja resolvida pulava direto pra essa outra
            # palavra, independente de qual letra foi clicada.
            chosen_index = last_solved_word
        var anchor: int = _cells(words[chosen_index]).find(p)
        if anchor >= 0:
            last_navigation_arrow = Vector2i.ZERO
            _select_anchor(chosen_index, anchor)
            return
    # Antes da primeira palavra resolvida, permite selecionar a palavra inicial.
    for i in range(words.size() - 1, -1, -1):
        if words[i]["state"] == "active" and _cells(words[i]).has(p):
            _choose(i)
            _message("Palavra selecionada. Digite a resposta e confirme.")
            return
    _message("Toque em qualquer letra resolvida para abrir um novo caminho.")

func _submit() -> void:
    if game_over:
        return
    var word: Dictionary = {}
    var committed_from_preview := not preview.is_empty()
    if committed_from_preview:
        word = preview.duplicate(true)
    elif chosen >= 0 and chosen < words.size():
        word = words[chosen].duplicate(true)
    else:
        _message("Selecione uma palavra ou uma letra e direção válidas.")
        return
    if energy <= 0:
        _message("Sem raios! Aguarde recarga ou colete energia.")
        return
    var typed: String = entry.text.strip_edges().to_upper()
    var previous_word_index: int = preview_parent if committed_from_preview else -1
    if committed_from_preview and not typed.begins_with(_anchor_letter(preview_parent, preview_anchor)):
        _message("A resposta deve começar com a letra de origem selecionada.")
        return
    if typed != String(word["answer"]):
        _flash_word(_cells(word), Color("#e66a82"))
        combo = 0
        _message("Resposta incorreta. Você pode continuar editando sem perder o caminho.")
        _update_hud()
        return
    if committed_from_preview:
        # Revalida contra o tabuleiro no momento da confirmação.
        var options := _possible_children(preview_parent, preview_anchor, preview_dir)
        var still_valid := false
        for option in options:
            if option["answer"] == word["answer"]:
                still_valid = true
                break
        if not still_valid or (not level_mode and path_time <= 0.0):
            _message("Caminho indisponível. Escolha outra letra ou direção.")
            return
        var parent: Dictionary = words[preview_parent]
        parent["spawned"] = true
        words[preview_parent] = parent
        word["state"] = "solved"
        words.append(word)
        last_solved_word = words.size() - 1
        last_navigation_arrow = Vector2i.ZERO
        used[String(word["answer"])] = true
    else:
        if word["state"] != "active":
            return
        word["state"] = "solved"
        words[chosen] = word
        last_solved_word = chosen
        last_navigation_arrow = Vector2i.ZERO
    var confirmed_cells: Array[Vector2i] = _cells(word)
    # Uma nova confirmação substitui qualquer fade ainda em andamento.
    word_fade_cells.clear()
    # A palavra que contem a saida usa somente a animacao final de propagacao.
    # Evita disparar antes um flash verde simultaneo que antecipa a onda.
    var reaches_exit: bool = level_mode and confirmed_cells.has(exit_cell)
    if not reaches_exit:
        _flash_word(confirmed_cells, Color("#67cf76"), true)
    # A palavra anterior permanece dourada durante o flash e depois volta
    # ao lilás letra por letra, começando pela sua primeira letra.
    if previous_word_index >= 0 and previous_word_index < words.size():
        var previous_cells: Array[Vector2i] = _cells(words[previous_word_index])
        var confirmed_set: Dictionary = {}
        for cell in confirmed_cells:
            confirmed_set[cell] = true
        for letter_index in range(previous_cells.size()):
            var old_cell: Vector2i = previous_cells[letter_index]
            if confirmed_set.has(old_cell):
                continue
            # Trechos externos ficam bloqueados em azul-escuro e nao participam do fade.
            if level_mode and not _inside_level(old_cell):
                continue
            # Trechos fora da area jogavel usam um amarelo mais escuro
            # para indicar que a palavra ja nao pode receber novas letras.
            var fade_start_color: Color = CURRENT_WORD if _inside_level(old_cell) else Color("#b59b45")
            var fade_start_skirt: Color = CURRENT_WORD_SIDE if _inside_level(old_cell) else Color("#76632d")
            word_fade_cells[old_cell] = {
                "start_at": elapsed + WORD_FLASH_DURATION + float(letter_index) * 0.075,
                "duration": 0.24,
                "start_color": fade_start_color,
                "start_skirt_color": fade_start_skirt
            }
    if map_vision_moves > 0:
        map_vision_moves -= 1
        if map_vision_moves == 0:
            _layout_hud()
    energy -= 1
    # Conta palavras resolvidas distintas que cruzam esta palavra, nao letras ou acertos seguidos.
    var crossed_words: int = 0
    var new_cells: Array[Vector2i] = _cells(word)
    for i in range(words.size()):
        if i == last_solved_word or words[i]["state"] != "solved":
            continue
        var overlaps: bool = false
        for cell in _cells(words[i]):
            if new_cells.has(cell):
                overlaps = true
                break
        if overlaps:
            crossed_words += 1
    combo += crossed_words
    _analytics_event("word_solved", {"level": level_number, "crossings": crossed_words, "word_length": String(word["answer"]).length()})
    points += 100 + crossed_words * 75 + mini(combo, 20) * 10
    _clear_preview(false)
    _focus_word(words[last_solved_word])
    drafts.clear()  # Só CONFIRMAR descarta alternativas.
    typed_buffer = ""
    if level_mode:
        var solved_cells: Array[Vector2i] = _cells(word)
        var last_cell: Vector2i = solved_cells.back()
        var dist: int = absi(last_cell.x - exit_cell.x) + absi(last_cell.y - exit_cell.y)
        if dist > LEVEL_SAFE_RADIUS:
            var penalty: int = (dist - LEVEL_SAFE_RADIUS) * 15
            points = maxi(0, points - penalty)
            elapsed += 3.0
        if solved_cells.has(exit_cell):
            _collect_pickups()
            # A camera comeca a se deslocar antes da onda verde alcancar a palavra.
            camera_pan_offset = Vector2.ZERO
            camera_target = Vector3(float(exit_cell.x) * GAP, 25.0, float(exit_cell.y) * ROW_GAP + CAMERA_BACK_OFFSET)
            # O pequeno atraso permite perceber o salto inicial da saida antes
            # de a cor verde se propagar, letra por letra.
            _flash_word(solved_cells, Color("#67cf76"), true, exit_cell, 0.38)
            _finish_at_portal()
            return
    _collect_pickups()
    # Apenas o alvo atual provoca derrota; os demais custam pontos.
    if not level_mode or _progression_level() >= 7:
        _enemy_turn()
    if game_over:
        _refresh_board()
        return
    if not level_mode and points >= 400 and enemy_cell.x == -100:
        _spawn_enemy()
    chosen = -1
    _assign_entry("")
    for i in range(words.size()):
        if words[i]["state"] == "active":
            chosen = i
            break
    _refresh_board()
    if not game_over:
        _message("Confirmada! Toque em qualquer letra resolvida para abrir um novo caminho.")
    _check_end()

func _collect_pickups() -> void:
    var solved_cells: Dictionary = {}
    for word in words:
        if word["state"] == "solved":
            for p in _cells(word):
                solved_cells[p] = true
    for p in pickups.keys():
        if not solved_cells.has(p):
            continue
        match pickups[p]:
            "coin":
                coins += 1
                points += 50
            "crown":
                if level_mode:
                    crowns += 1
                points += 500
            "energy":
                energy = mini(_energy_capacity(), energy + 3)
            "time":
                if level_mode:
                    elapsed = maxf(0.0, elapsed - 12.0)
                else:
                    path_time += 12.0
            "hint":
                hints_remaining = mini(HINTS_PER_LEVEL, hints_remaining + 1)
                _message("Dica extra coletada! %d/%d disponíveis." % [hints_remaining, HINTS_PER_LEVEL])
            "vision":
                map_vision_moves = MAP_VISION_MOVES + 1
                _message("Visão ampliada por %d palavras!" % MAP_VISION_MOVES)
                _layout_hud()
        pickups.erase(p)
    if rng.randf() < 0.35:
        var last: Dictionary = words.back()
        var around: Array[Vector2i] = _cells(last)
        var center: Vector2i = around[around.size() / 2]
        for attempt in range(20):
            var p := center + Vector2i(rng.randi_range(-6, 6), rng.randi_range(-6, 6))
            if (not level_mode or _inside_level(p)) and p != exit_cell and not solved_cells.has(p) and not pickups.has(p):
                var kinds: Array[String] = ["coin"]
                if not level_mode or _progression_level() >= 3:
                    kinds.append("energy")
                if not level_mode or _progression_level() >= 5:
                    kinds.append("time")
                if not level_mode or _progression_level() >= 6:
                    kinds.append("vision")
                if not level_mode:
                    kinds.append("crown")
                    kinds.append("hint")
                _spawn_pickup(p, kinds[rng.randi_range(0, kinds.size() - 1)])
                break

func _spawn_pickup(p: Vector2i, kind: String) -> void:
    if level_mode and not _inside_level(p):
        return
    if level_mode and p == exit_cell:
        return
    pickups[p] = kind

func _spawn_enemy() -> void:
    var targets: Array[Vector2i] = []
    for word in words:
        if word["state"] == "solved":
            targets.append_array(_cells(word))
    if targets.is_empty():
        return
    var target: Vector2i = targets[rng.randi_range(0, targets.size() - 1)]
    enemy_cell = target + Vector2i(4, 4)
    if level_mode:
        var radius: int = _level_half_size()
        var candidates: Array[Vector2i] = [level_origin + Vector2i(-radius, -radius), level_origin + Vector2i(radius, -radius), level_origin + Vector2i(-radius, radius), level_origin + Vector2i(radius, radius)]
        candidates.shuffle()
        for candidate in candidates:
            if candidate != exit_cell and not pickups.has(candidate) and not targets.has(candidate):
                enemy_cell = candidate
                break
    if level_mode:
        enemy_cell.x = clampi(enemy_cell.x, level_origin.x - _level_half_size(), level_origin.x + _level_half_size())
        enemy_cell.y = clampi(enemy_cell.y, level_origin.y - _level_half_size(), level_origin.y + _level_half_size())
    enemy_node = MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.72, 0.40, 0.72)
    enemy_node.mesh = mesh
    enemy_node.material_override = _material_cached("enemy", RED, true)
    add_child(enemy_node)
    _update_enemy_visual()

func _enemy_turn() -> void:
    if enemy_cell.x == -100:
        return
    var targets: Array[Vector2i] = []
    for word in words:
        if word["state"] == "solved":
            targets.append_array(_cells(word))
    if targets.is_empty():
        return
    var closest: Vector2i = targets[0]
    var best: int = 99999
    for p in targets:
        var dist: int = absi(p.x - enemy_cell.x) + absi(p.y - enemy_cell.y)
        if dist < best:
            best = dist
            closest = p
    var dx: int = signi(closest.x - enemy_cell.x)
    var dy: int = signi(closest.y - enemy_cell.y)
    var step: Vector2i = Vector2i(dx, 0) if absi(closest.x - enemy_cell.x) >= absi(closest.y - enemy_cell.y) else Vector2i(0, dy)
    enemy_cell += step
    _update_enemy_visual()
    # A palavra atual é a última confirmada. Colisão com ela encerra a partida.
    # O inimigo continua perigoso mesmo se a palavra estiver em um cruzamento.
    if last_solved_word >= 0 and last_solved_word < words.size():
        var current_word: Dictionary = words[last_solved_word]
        if current_word["state"] == "solved" and _cells(current_word).has(enemy_cell):
            _show_result(false, "O inimigo alcançou sua palavra atual!")
            return
    for i in range(words.size()):
        if words[i]["state"] == "solved" and _cells(words[i]).has(enemy_cell):
            var word: Dictionary = words[i]
            word["state"] = "destroyed"
            words[i] = word
            points = maxi(0, points - 75)
            enemy_cell = Vector2i(-100, -100)
            if is_instance_valid(enemy_node):
                enemy_node.queue_free()
            enemy_node = null
            _message("Inimigo destruiu outra palavra! -75 pontos")
            break

func _update_enemy_visual() -> void:
    if is_instance_valid(enemy_node):
        enemy_node.position = Vector3(enemy_cell.x * GAP, 0.72, enemy_cell.y * ROW_GAP)

func _draw_text(p: Vector2i, caption: String, color: Color, height: float, font_size: int = 78) -> void:
    if not board.has(p):
        return
    var tile: MeshInstance3D = board[p]
    var label: Label3D = tile.get_node_or_null("TileLabel") as Label3D
    if label == null:
        label = Label3D.new()
        label.name = "TileLabel"
        tile.add_child(label)
        visual_nodes.append(label)
    # Reutiliza o mesmo Label3D; atualizar a letra nao cria/destrói nos.
    label.text = caption
    label.font = game_font
    label.font_size = font_size
    label.pixel_size = 0.006
    label.modulate = color
    label.outline_size = 0
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.no_depth_test = true
    label.position = Vector3(0.0, 0.16, 0.0)

func _remove_tile_visual(p: Vector2i, node_name: String) -> void:
    if not board.has(p):
        return
    var tile: MeshInstance3D = board[p]
    var node: Node = tile.get_node_or_null(node_name)
    if node == null:
        return
    visual_nodes.erase(node)
    tile.remove_child(node)
    node.queue_free()

func _set_pickup_icon_color(cell: Vector2i, icon_color: Color) -> void:
    if not board.has(cell):
        return
    var tile: MeshInstance3D = board[cell]
    var icon := tile.get_node_or_null("PickupIcon") as Sprite3D
    if is_instance_valid(icon):
        icon.modulate = icon_color

# Os SVGs usam branco neutro; modulate aplica a cor atual da lateral do bloco.
func _draw_pickup_icon(p: Vector2i, kind: String, icon_color: Color) -> void:
    var icon_paths := {
        "coin": "res://assets/icons/coin.svg",
        "energy": "res://assets/icons/energy.svg",
        "time": "res://assets/icons/time.svg",
        "crown": "res://assets/icons/crown.svg",
        "vision": "res://assets/icons/vision.svg",
        "hint": "res://assets/icons/hint.svg"
    }
    if not icon_paths.has(kind) or not board.has(p):
        return
    var sprite: Sprite3D = board[p].get_node_or_null("PickupIcon") as Sprite3D
    if sprite == null:
        sprite = Sprite3D.new()
        sprite.name = "PickupIcon"
        sprite.pixel_size = 0.0035
        sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        sprite.no_depth_test = true
        sprite.shaded = false
        board[p].add_child(sprite)
        sprite.position = Vector3(0.0, 0.16, 0.0)
        visual_nodes.append(sprite)
    var texture_path: String = String(icon_paths[kind])
    var texture: Texture2D = load(texture_path) as Texture2D
    if texture == null:
        _remove_tile_visual(p, "PickupIcon")
        return
    sprite.texture = texture
    sprite.modulate = icon_color

# O flash mistura a cor de acerto/erro com a cor original e desaparece suavemente.
const WORD_FLASH_DURATION := 0.40

func _flash_strength(data: Dictionary) -> float:
    var started_at: float = float(data.get("started_at", elapsed))
    var progress: float = clampf((elapsed - started_at) / WORD_FLASH_DURATION, 0.0, 1.0)
    if bool(data.get("persistent", false)):
        # A cor cresce quando a onda chega e permanece totalmente aplicada.
        var arrival_duration: float = maxf(0.01, float(data.get("arrival_duration", 0.28)))
        var arrival: float = clampf((elapsed - started_at) / arrival_duration, 0.0, 1.0)
        return arrival * arrival * (3.0 - 2.0 * arrival)
    return 0.94 * pow(1.0 - progress, 1.75)

func _flash_display_color(data: Dictionary) -> Color:
    var base_color: Color = data.get("base", BASE)
    var flash_color: Color = data.get("color", base_color)
    return base_color.lerp(flash_color, _flash_strength(data))

func _flash_display_skirt_color(data: Dictionary) -> Color:
    var base_color: Color = data.get("base_skirt", SIDE_EMPTY)
    var flash_color: Color = data.get("color", base_color).darkened(0.32)
    return base_color.lerp(flash_color, _flash_strength(data))

func _flash_word(cells: Array[Vector2i], flash_color: Color, success_base: bool = false, spread_from: Vector2i = Vector2i(-999999, -999999), spread_delay: float = 0.0) -> void:
    var started_at: float = elapsed
    var spread_origin_index: int = cells.find(spread_from)
    # Na onda final de vitoria, preserva exatamente a iluminacao que ja
    # esta na tela. Nao limpa nem redesenha o tabuleiro antes do verde:
    # a nova onda sera aplicada por cima da cor atual, sem passar pelo dourado.
    var preserve_lit_base: bool = success_base and spread_origin_index >= 0
    var preserved_colors: Dictionary = {}
    if preserve_lit_base:
        for p in cells:
            if not board.has(p):
                continue
            var tile: MeshInstance3D = board[p]
            var top_material: Material = tile.get_surface_override_material(0)
            var skirt_node: MeshInstance3D = tile.get_node("Skirt") as MeshInstance3D
            var skirt_material: Material = skirt_node.material_override
            var top_color: Color = BASE
            var skirt_color: Color = SIDE_EMPTY
            if top_material is StandardMaterial3D:
                top_color = (top_material as StandardMaterial3D).albedo_color
            if skirt_material is StandardMaterial3D:
                skirt_color = (skirt_material as StandardMaterial3D).albedo_color
            preserved_colors[p] = {"top": top_color, "skirt": skirt_color}
    else:
        # Nas confirmacoes comuns, restaura primeiro o tabuleiro sem efeitos
        # para capturar uma cor-base uniforme em todas as casas.
        flash_cells.clear()
        _refresh_board()

    for cell_index in range(cells.size()):
        var p: Vector2i = cells[cell_index]
        var cell_started_at: float = started_at + spread_delay
        if spread_origin_index >= 0:
            # A onda verde parte da saida e avanca pelas letras vizinhas,
            # mantendo cada bloco verde depois que a onda passa.
            cell_started_at += float(absi(cell_index - spread_origin_index)) * 0.20
        var base_color: Color = BASE
        var base_skirt: Color = SIDE_EMPTY
        if preserve_lit_base and preserved_colors.has(p):
            var saved: Dictionary = preserved_colors[p]
            base_color = saved.get("top", BASE)
            base_skirt = saved.get("skirt", SIDE_EMPTY)
        elif board.has(p):
            var tile: MeshInstance3D = board[p]
            var material: Material = tile.get_surface_override_material(0)
            if material is StandardMaterial3D:
                base_color = (material as StandardMaterial3D).albedo_color
            var skirt_node: MeshInstance3D = tile.get_node("Skirt") as MeshInstance3D
            var skirt_material: Material = skirt_node.material_override
            if skirt_material is StandardMaterial3D:
                base_skirt = (skirt_material as StandardMaterial3D).albedo_color
        if success_base and spread_origin_index < 0:
            # Confirmacoes comuns mantem a cor dourada antes de retornar ao lilas.
            base_color = CURRENT_WORD if _inside_level(p) else OUTER_TILE
            base_skirt = CURRENT_WORD_SIDE if _inside_level(p) else Color("#242936")
        flash_cells[p] = {
            "color": flash_color,
            "base": base_color,
            "base_skirt": base_skirt,
            "started_at": cell_started_at,
            "until": cell_started_at + WORD_FLASH_DURATION,
            "arrival_duration": 0.23,
            "persistent": success_base and spread_origin_index >= 0
        }
    _refresh_board()

# A saida se comporta como um botao: afunda, libera uma onda e abre o resultado.
func _finish_at_portal() -> void:
    if game_over:
        return
    # Centraliza a camera na letra da saida antes da animacao de vitoria.
    camera_pan_offset = Vector2.ZERO
    camera_target = Vector3(float(exit_cell.x) * GAP, 25.0, float(exit_cell.y) * ROW_GAP + CAMERA_BACK_OFFSET)
    game_over = true
    _refresh_board()
    var current_epoch: int = round_epoch
    var animation := create_tween().set_parallel(true)
    for p in board.keys():
        var distance: int = absi(p.x - exit_cell.x) + absi(p.y - exit_cell.y)
        if distance > 6:
            continue
        var tile: MeshInstance3D = board[p]
        var start_y: float = tile.position.y
        var lag: float = float(distance) * 0.07
        var press: float = 0.12 if distance == 0 else 0.035
        var rise: float = 0.035 if distance == 0 else 0.05
        animation.tween_property(tile, "position:y", start_y - press, 0.13).set_delay(lag).set_trans(Tween.TRANS_SINE)
        animation.tween_property(tile, "position:y", start_y + rise, 0.20).set_delay(lag + 0.13).set_trans(Tween.TRANS_SINE)
        animation.tween_property(tile, "position:y", start_y, 0.22).set_delay(lag + 0.33).set_trans(Tween.TRANS_SINE)
        if distance == 0:
            animation.tween_property(tile, "scale", Vector3(1.08, 0.70, 1.08), 0.13).set_trans(Tween.TRANS_SINE)
            animation.tween_property(tile, "scale", Vector3.ONE, 0.30).set_delay(0.13).set_trans(Tween.TRANS_BACK)
    animation.tween_callback(func() -> void:
        if round_epoch != current_epoch:
            return
        if level_number < CAMPAIGN_LEVELS:
            _advance_diary_stage()
        else:
            _show_result(true, "Você concluiu a jornada do Diário!")
    ).set_delay(2.15)

func _advance_diary_stage() -> void:
    if not level_mode or level_number >= CAMPAIGN_LEVELS or last_solved_word < 0 or last_solved_word >= words.size():
        _show_result(true, "Você concluiu a jornada do Diário!")
        return
    var carried_word: Dictionary = words[last_solved_word].duplicate(true)
    carried_word["state"] = "solved"
    carried_word["spawned"] = false
    var carried_cells: Array[Vector2i] = _cells(carried_word)
    var carried_anchor: Vector2i = carried_cells[carried_cells.size() / 2]
    completed_levels.append({"level": level_number, "crowns": crowns, "points": points})
    var previous_capacity: int = _energy_capacity()

    # Captura a aparencia atual apenas como ponto de partida da onda; os dados
    # das palavras antigas nao sao carregados para o novo estagio.
    stage_wave_start_colors.clear()
    for existing_cell in board.keys():
        var existing_tile: MeshInstance3D = board[existing_cell]
        var existing_top: Color = BASE
        var existing_skirt: Color = SIDE_EMPTY
        var existing_top_material: Material = existing_tile.get_surface_override_material(0)
        var existing_skirt_material: Material = (existing_tile.get_node("Skirt") as MeshInstance3D).material_override
        if existing_top_material is StandardMaterial3D:
            existing_top = (existing_top_material as StandardMaterial3D).albedo_color
        if existing_skirt_material is StandardMaterial3D:
            existing_skirt = (existing_skirt_material as StandardMaterial3D).albedo_color
        stage_wave_start_colors[existing_cell] = {"top": existing_top, "skirt": existing_skirt, "height": existing_tile.position.y}
    # A palavra-ancora permanece nas mesmas coordenadas; o novo limite
    # cresce ao redor dela, sem conservar as outras palavras antigas.
    level_origin = carried_anchor
    # A ancora continua sendo a palavra atual ate a primeira nova confirmacao.
    stage_anchor_idle = false
    stage_open_tiles.clear()
    stage_fall_tiles.clear()
    if is_instance_valid(enemy_node):
        enemy_node.queue_free()
    enemy_node = null
    level_number += 1
    words.clear()
    words.append(carried_word)
    used.clear()
    used[String(carried_word["answer"])] = true
    pickups.clear()
    fixed_branch_answers.clear()
    drafts.clear()
    preview.clear()
    chosen = -1
    last_solved_word = 0
    preview_parent = -1
    preview_anchor = -1
    preview_dir = Vector2i.ZERO
    preview_choices.clear()
    preview_choice_index = 0
    preferred_branch_direction = Vector2i.ZERO
    last_navigation_arrow = Vector2i.ZERO
    current_category = String(carried_word.get("category", "GERAL"))
    crowns = 0
    hints_remaining = HINTS_PER_LEVEL
    energy = mini(_energy_capacity(), energy + maxi(1, _energy_capacity() - previous_capacity))
    combo = 0
    elapsed = 0.0
    path_time = STORY_MAP_TIME
    regen = 0.0
    map_vision_moves = 0
    typed_buffer = ""
    _assign_entry("")
    entry.release_focus()
    flash_cells.clear()
    word_fade_cells.clear()
    direction_fade_cells.clear()
    direction_transition_cells.clear()
    direction_transition_order.clear()
    tile_state.clear()
    tile_target_heights.clear()
    tile_pedestals.clear()
    round_epoch += 1
    game_over = false
    _plan_level()
    _place_campaign_objectives()
    _place_level_resources()
    if _progression_level() >= 7:
        _spawn_enemy()

    wave_origin = carried_anchor
    wave_started_at = elapsed
    wave_sequence += 1
    stage_wave_active = true
    stage_wave_remaining = 4.8
    camera_pan_offset = Vector2.ZERO
    _focus_word(carried_word)
    camera_zoom_factor = 1.0
    var screen: Vector2 = get_viewport().get_visible_rect().size
    var normal_size: float = _campaign_camera_base_size(screen.x > screen.y)
    camera.size = normal_size
    # A camera se afasta para mostrar somente a nova area jogavel.
    # O espaco externo permanece vazio, sem geometria de cenario.
    var expanded_size: float = _campaign_intro_camera_size(screen.x > screen.y)
    # Carrega a malha inteira enquanto a camera esta afastada; depois ela
    # volta ao zoom normal sem descartar os blocos que acabou de revelar.
    camera.size = expanded_size
    _sync_visible_board(true)
    camera.size = normal_size
    var camera_tween := create_tween()
    camera_tween.tween_property(camera, "size", expanded_size, 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    camera_tween.tween_interval(1.15)
    camera_tween.tween_property(camera, "size", normal_size, 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _layout_hud()
    # Recalcula todos os tiles com o estado do novo estagio, removendo
    # letras e cores herdadas; apenas a palavra carregada permanece logica.
    # O sync da camera atualiza apenas tiles novos, por isso nao basta sozinho.
    _refresh_board()
    var cells_to_reveal: Array[Vector2i] = []
    for cell in board.keys():
        cells_to_reveal.append(cell)
    _queue_stage_open_tiles(cells_to_reveal)
    stage_wave_start_colors.clear()
    _message("Etapa %d: a jornada continua a partir de %s!" % [level_number, String(carried_word["answer"])])


func _try_tap_branch_arrow(screen_pos: Vector2) -> bool:
    if preview_parent < 0 or preview_parent >= words.size() or preview_anchor < 0:
        return false
    var parent_cells: Array[Vector2i] = _cells(words[preview_parent])
    if preview_anchor >= parent_cells.size():
        return false
    var anchor: Vector2i = parent_cells[preview_anchor]
    # Em um canto (ancora que cruza duas palavras), isto cobre os lados de
    # ambas, nao so o eixo da palavra "pai" atual.
    for side in _branch_side_directions(anchor):
        if camera.unproject_position(Vector3((float(anchor.x) + float(side.x)) * GAP, 0.5, (float(anchor.y) + float(side.y)) * ROW_GAP)).distance_to(screen_pos) < 38.0:
            _apply_direction(side)
            return true
    return false

func _queue_stage_open_tiles(cells: Array[Vector2i], from_abyss: bool = false) -> void:
    # A onda usa o estado FINAL ja calculado pelo _refresh_board. Assim,
    # cada casa vai diretamente da aparencia anterior para seu destino real:
    # palavras, origem, portal, recursos e blocos azuis sao respeitados.
    # O indice evita procurar cada casa em toda a lista (custo quadratico).
    var queued_cells: Dictionary = {}
    for queued in stage_open_tiles:
        queued_cells[queued["cell"]] = true
    for cell in cells:
        if not board.has(cell):
            continue
        var tile: MeshInstance3D = board[cell]
        var target_top: Color = BASE
        var target_skirt: Color = SIDE_EMPTY
        var top_material: Material = tile.get_surface_override_material(0)
        var skirt_material: Material = (tile.get_node("Skirt") as MeshInstance3D).material_override
        if top_material is StandardMaterial3D:
            target_top = (top_material as StandardMaterial3D).albedo_color
        if skirt_material is StandardMaterial3D:
            target_skirt = (skirt_material as StandardMaterial3D).albedo_color
        var target_height: float = float(tile_target_heights.get(cell, 0.0))
        # Blocos novos nascem abaixo do plano; o abismo nao possui geometria
        # nem cor de cenario visivel.
        var from_top: Color = target_top
        var from_skirt: Color = target_skirt
        # Para a revelacao externa, inicia perto do plano visivel: a camera
        # inclinada escondia o bloco por tempo demais quando nascia a -2.6.
        var from_height: float = -0.65 if from_abyss else -2.6
        # Mais rapido que a onda entre etapas: a casa externa deve
        # acompanhar a selecao do jogador sem parecer atrasada.
        var opening_duration: float = 0.34 if from_abyss else 1.05
        if not from_abyss and stage_wave_start_colors.has(cell):
            var start_data: Dictionary = stage_wave_start_colors[cell]
            from_top = start_data.get("top", target_top)
            from_skirt = start_data.get("skirt", target_skirt)
            from_height = float(start_data.get("height", tile.position.y))
        if queued_cells.has(cell):
            continue
        # Cada bloco recebe materiais proprios UMA vez. Durante a onda,
        # somente albedo_color e alterado; nao criamos milhares de materiais
        # novos por segundo para cada cor intermediaria.
        var top_mat: StandardMaterial3D = (_material_cached("tile_open_start_" + from_top.to_html(), from_top).duplicate() as StandardMaterial3D)
        var edge_mat: StandardMaterial3D = (_material_cached("tile_open_start_edge_" + from_top.to_html(), from_top.darkened(0.22)).duplicate() as StandardMaterial3D)
        var skirt_mat: StandardMaterial3D = (_material_cached("skirt_open_start_" + from_skirt.to_html(), from_skirt).duplicate() as StandardMaterial3D)
        tile.set_surface_override_material(0, top_mat)
        tile.set_surface_override_material(1, edge_mat)
        (tile.get_node("Skirt") as MeshInstance3D).material_override = skirt_mat
        if pickups.has(cell):
            _set_pickup_icon_color(cell, from_skirt)
        tile.position.y = from_height
        var cell_distance: int = absi(cell.x - wave_origin.x) + absi(cell.y - wave_origin.y)
        # Blocos externos acompanham a selecao/digitacao imediatamente;
        # somente a onda entre etapas conserva o atraso espacial.
        var wave_delay: float = 0.0 if from_abyss else minf(1.8, float(cell_distance) * 0.045)
        stage_open_tiles.append({
            "node": tile, "cell": cell,
            "from_top": from_top, "from_skirt": from_skirt, "from_height": from_height,
            "target_top": target_top, "target_skirt": target_skirt, "target_height": target_height,
            "duration": opening_duration,
            "start_at": (wave_started_at if not from_abyss else elapsed) + wave_delay,
            "top_material": top_mat, "edge_material": edge_mat, "skirt_material": skirt_mat
        })
        queued_cells[cell] = true



func _create_board_tile(cell: Vector2i) -> MeshInstance3D:
    # Se a casa esta em processo de queda e volta a ser necessaria, recupera
    # o mesmo node em vez de criar uma duplicata ou deixa-lo cair em paralelo.
    for fall_index in range(stage_fall_tiles.size() - 1, -1, -1):
        var fall_data: Dictionary = stage_fall_tiles[fall_index]
        if fall_data.get("cell", Vector2i(-999, -999)) == cell:
            var falling_node: MeshInstance3D = fall_data["node"]
            stage_fall_tiles.remove_at(fall_index)
            board[cell] = falling_node
            tile_visual_signatures.erase(cell)
            tile_target_heights.erase(cell)
            return falling_node
    var tile := MeshInstance3D.new()
    tile.mesh = shared_tile_mesh
    tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    tile.set_surface_override_material(0, _material_cached("tile_base", BASE))
    tile.set_surface_override_material(1, _material_cached("tile_base_side", BASE.darkened(0.20)))
    tile.position = Vector3(cell.x * GAP, 0.0, cell.y * ROW_GAP)
    var skirt := MeshInstance3D.new()
    skirt.name = "Skirt"
    skirt.mesh = shared_skirt_mesh
    skirt.position.y = -0.16
    skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    skirt.material_override = _material_cached("side_empty", SIDE_EMPTY)
    tile.add_child(skirt)
    add_child(tile)
    board[cell] = tile
    return tile

func _remove_board_tile_for_static(cell: Vector2i) -> void:
    if not board.has(cell):
        return
    var tile: MeshInstance3D = board[cell]
    for child in tile.get_children():
        if visual_nodes.has(child):
            visual_nodes.erase(child)
    tile.queue_free()
    board.erase(cell)
    tile_target_heights.erase(cell)
    tile_visual_signatures.erase(cell)

func _refresh_board(cells_to_update: Array[Vector2i] = []) -> void:
    # O estado logico e recalculado, mas a geometria/labels existentes sao
    # preservados. Em movimento de camera, somente os tiles recem-criados
    # precisam receber sua representacao visual.
    var previous_tile_state: Dictionary = tile_state.duplicate()
    tile_state.clear()
    var letters: Dictionary = {}
    var solved_cells: Dictionary = {}
    for word in words:
        if word["state"] == "destroyed" or word["state"] == "expired":
            continue
        var cells: Array[Vector2i] = _cells(word)
        var answer: String = word["answer"]
        for i in range(cells.size()):
            var p: Vector2i = cells[i]
            if word["state"] == "solved":
                # Letras confirmadas fora da area jogavel ficam bloqueadas
                # permanentemente, mantendo a letra sobre o bloco azul-escuro.
                tile_state[p] = "blocked_outer" if level_mode and not _inside_level(p) else "solved"
                solved_cells[p] = true
                letters[p] = answer[i]
            elif not tile_state.has(p):
                tile_state[p] = "active"
    # Uma única orientação visual por âncora. Ao inverter, a prévia antiga desaparece.
    # Outros rascunhos (em outras letras) permanecem até uma confirmação.
    for key in drafts.keys():
        var parts: PackedStringArray = String(key).split(":")
        if parts.size() != 2:
            continue
        var pidx: int = int(parts[0])
        var anchor: int = int(parts[1])
        if pidx < 0 or pidx >= words.size() or anchor < 0 or anchor >= _cells(words[pidx]).size():
            continue
        # Rascunhos antigos ficam salvos para restauracao, mas apenas a
        # ancora atualmente selecionada pode aparecer no tabuleiro.
        if pidx != preview_parent or anchor != preview_anchor:
            continue
        var d: Vector2i = drafts[key].get("dir", Vector2i.ZERO)
        if d == Vector2i.ZERO:
            continue
        var start: Vector2i = _cells(words[pidx])[anchor]
        var typed: String = String(drafts[key].get("text", "")).to_upper()
        # So considera rascunho visual quando o jogador realmente digitou
        # alem da letra de cruzamento. A palavra inteira fica mais discreta.
        if typed.length() <= 1:
            continue
        # O rascunho visual acompanha somente as letras realmente digitadas.
        # A resposta sugerida completa pertence a pre-visualizacao, nao deve
        # criar blocos extras depois do limite da palavra.
        for j in range(typed.length()):
            var cell: Vector2i = start + d * j
            if tile_state.get(cell, "") != "solved":
                tile_state[cell] = "draft"
                letters[cell] = typed[j]
    if chosen >= 0 and chosen < words.size() and words[chosen]["state"] == "active":
        var initial_cells: Array[Vector2i] = _cells(words[chosen])
        var entered: String = entry.text.strip_edges().to_upper()
        for i in range(initial_cells.size()):
            var p: Vector2i = initial_cells[i]
            if tile_state.get(p, "") != "solved":
                tile_state[p] = "selected"
                if i < entered.length():
                    letters[p] = entered[i]
    if not preview.is_empty():
        var cells: Array[Vector2i] = _cells(preview)
        var typed: String = entry.text.strip_edges().to_upper()
        for i in range(cells.size()):
            var p: Vector2i = cells[i]
            # A trilha em montagem tem prioridade visual sobre palavras antigas
            # que cruzem suas casas. Sem isso, essas casas permanecem lilas.
            if tile_state.get(p, "") != "blocked_outer":
                tile_state[p] = "selected" if i < typed.length() else "preview"
                if i < typed.length():
                    letters[p] = typed[i]
    # Realce da proxima letra a digitar, diretamente no tabuleiro.
    var focus_cell: Vector2i = Vector2i(999999, 999999)
    var focus_cells: Array[Vector2i] = []
    if not preview.is_empty():
        focus_cells = _cells(preview)
    elif chosen >= 0 and chosen < words.size() and words[chosen]["state"] == "active":
        focus_cells = _cells(words[chosen])
    if not focus_cells.is_empty():
        var next_index: int = mini(entry.text.length(), focus_cells.size() - 1)
        focus_cell = focus_cells[next_index]
    elif preview_parent >= 0 and preview_anchor >= 0:
        focus_cell = _cells(words[preview_parent])[preview_anchor]
    # Marca TODAS as letras da palavra que pode gerar o proximo ramo.
    # Palavras anteriores permanecem no tabuleiro, mas sem este destaque.
    var highlighted_parent: int = preview_parent if preview_parent >= 0 else last_solved_word
    if highlighted_parent >= 0 and highlighted_parent < words.size():
        var source_word: Dictionary = words[highlighted_parent]
        if source_word["state"] == "solved":
            for source_cell in _cells(source_word):
                if board.has(source_cell) and tile_state.get(source_cell, "") == "solved":
                    tile_state[source_cell] = "current_word"
    # Durante a digitacao, ilumina somente as casas da palavra proposta
    # que tambem pertencem a palavras ja resolvidas. A primeira letra nao
    # recebe destaque especial so por ser a origem da palavra.
    if not preview.is_empty():
        var preview_cells: Array[Vector2i] = _cells(preview)
        for preview_cell in preview_cells:
            # solved_cells ja mapeia exatamente as casas de palavras com
            # state == "solved" (montado no loop acima), entao uma consulta
            # O(1) substitui a varredura O(palavras) que havia aqui antes.
            if solved_cells.has(preview_cell) and board.has(preview_cell):
                tile_state[preview_cell] = "anchor_focus"
    if board.has(focus_cell):
        tile_state[focus_cell] = "focus"
    # Cada lado vazio que ainda nao e a previa atual mostra um bloco oliva.
    # Numa casa comum isso da no mesmo UNICO bloco de antes; num canto (a
    # ancora cruza duas palavras), os dois cantos sem letra ficam marcados,
    # em vez de depender de um unico lado "oposto" fixo que podia cair
    # exatamente sobre uma letra ja existente da outra palavra.
    if preview_parent >= 0 and preview_parent < words.size() and preview_anchor >= 0:
        var anchor_cells: Array[Vector2i] = _cells(words[preview_parent])
        if preview_anchor < anchor_cells.size():
            var anchor_cell: Vector2i = anchor_cells[preview_anchor]
            for side_dir in _branch_side_directions(anchor_cell):
                if side_dir == preview_dir:
                    continue
                var side_cell: Vector2i = anchor_cell + side_dir
                if not board.has(side_cell) or (level_mode and side_cell == exit_cell):
                    continue
                if solved_cells.has(side_cell):
                    continue
                if tile_state.get(side_cell, "base") in ["base", "active", "preview"]:
                    tile_state[side_cell] = "side_option"

    var cells_to_render: Array[Vector2i] = []
    if cells_to_update.is_empty():
        for raw_cell in board.keys():
            var board_cell: Vector2i = raw_cell
            cells_to_render.append(board_cell)
    else:
        cells_to_render = cells_to_update
    for p in cells_to_render:
        if not board.has(p):
            continue
        var tile: MeshInstance3D = board[p]
        var kind: String = tile_state.get(p, "base")
        var top_color: Color = BASE
        var skirt_color: Color = SIDE_EMPTY
        var target_height: float = 0.0
        match kind:
            "solved":
                top_color = SOLVED
                skirt_color = SIDE_SOLVED
                target_height = 0.015
            "blocked_outer":
                top_color = OUTER_TILE
                skirt_color = Color("#242936")
                target_height = -0.01
            "current_word":
                top_color = CURRENT_WORD
                skirt_color = CURRENT_WORD_SIDE
                target_height = 0.03
            "stage_origin":
                top_color = Color("#f2e7a6")
                skirt_color = Color("#b7a96e")
                target_height = 0.03
            "active":
                top_color = ACTIVE
                skirt_color = SIDE_PREVIEW
                target_height = 0.0
            "preview":
                top_color = Color("#e8e4cf")
                skirt_color = SIDE_ACTIVE
                target_height = 0.025
            "draft":
                top_color = Color("#aaa58f")
                skirt_color = Color("#686451")
                target_height = 0.0
            "selected":
                top_color = SELECTED
                skirt_color = SIDE_ACTIVE
                target_height = 0.045
            "focus", "anchor_focus":
                top_color = CURRENT_LETTER
                skirt_color = SIDE_ACTIVE
                target_height = 0.065
            "side_option":
                top_color = Color("#999988")
                skirt_color = SIDE_PREVIEW
                target_height = 0.055
        if pickups.has(p) and kind == "base":
            # Recursos sobre blocos base conservam sua identidade visual.
            top_color = GOLD if pickups[p] in ["coin", "crown"] else Color("#79bac8")
            skirt_color = Color("#a58b50") if pickups[p] in ["coin", "crown"] else Color("#436d7c")
            target_height = 0.025
        # Uma casa que pertence a palavra concluida sempre termina na cor
        # resolvida, mesmo se tambem for foco ou ancora do proximo ramo.
        # O destaque temporario verde continua sendo aplicado pelo flash abaixo.
        if solved_cells.has(p) and kind not in ["current_word", "focus", "anchor_focus", "selected", "preview", "blocked_outer", "stage_origin"]:
            top_color = SOLVED
            skirt_color = SIDE_SOLVED
            target_height = 0.015
        if level_mode and not _inside_level(p):
            # O dourado escuro fica reservado aos trechos ainda em digitacao.
            if solved_cells.has(p) and kind not in ["current_word", "focus", "anchor_focus", "selected", "preview", "blocked_outer"]:
                top_color = SOLVED
                skirt_color = SIDE_SOLVED
                target_height = 0.015
            else:
                # A palavra recém-confirmada continua sendo a palavra atual.
                # Seus trechos externos devem ficar em dourado escuro, não em OUTER_TILE.
                var outer_highlight: bool = kind in ["selected", "preview", "focus", "anchor_focus", "draft", "current_word", "stage_origin"]
                if kind == "stage_origin":
                    top_color = Color("#f2e7a6")
                    skirt_color = Color("#b7a96e")
                else:
                    top_color = Color("#b59b45") if kind == "current_word" else (Color("#aaa58f") if outer_highlight else OUTER_TILE)
                    skirt_color = Color("#76632d") if kind == "current_word" else (Color("#686451") if outer_highlight else Color("#242936"))
                target_height = 0.0 if outer_highlight else -0.01
        # O portal conserva o verde tanto vazio quanto cruzado por uma palavra.
        if level_mode and p == exit_cell:
            top_color = Color("#56aa35")
            skirt_color = SIDE_EXIT
            target_height = 0.015 if letters.has(p) else -0.16
        if flash_cells.has(p):
            var flash_data: Dictionary = flash_cells[p]
            if not flash_data.has("base"):
                flash_data["base"] = top_color
                flash_cells[p] = flash_data
            top_color = _flash_display_color(flash_data)
            skirt_color = _flash_display_skirt_color(flash_data)
        # Prioridade final: trechos da palavra anterior aguardando o fade
        # nunca podem herdar OUTER_TILE (preto/azul), mesmo fora da area jogavel.
        # As casas compartilhadas ja foram excluidas ao montar word_fade_cells.
        if word_fade_cells.has(p) and not flash_cells.has(p):
            var pending_fade: Dictionary = word_fade_cells[p]
            top_color = pending_fade.get("start_color", CURRENT_WORD)
            skirt_color = pending_fade.get("start_skirt_color", CURRENT_WORD_SIDE)
            target_height = 0.015
        var previous_kind: String = String(previous_tile_state.get(p, ""))
        var needs_transition: bool = (direction_transition_order.has(p) and kind == "base") or (kind == "side_option" and previous_kind != "side_option") or (previous_kind == "side_option" and kind == "base")
        if needs_transition:
            # Le apenas a aparencia anterior dos poucos blocos que realmente
            # precisam de transicao; o restante nao consulta materiais/filhos.
            var previous_top: Color = BASE
            var previous_skirt: Color = SIDE_EMPTY
            var previous_material: Material = tile.get_surface_override_material(0)
            if previous_material is StandardMaterial3D:
                previous_top = (previous_material as StandardMaterial3D).albedo_color
            var previous_skirt_material: Material = (tile.get_node("Skirt") as MeshInstance3D).material_override
            if previous_skirt_material is StandardMaterial3D:
                previous_skirt = (previous_skirt_material as StandardMaterial3D).albedo_color
            if direction_transition_order.has(p) and kind == "base":
                var transition_delay: float = float(direction_transition_order[p]) * 0.035
                direction_transition_cells[p] = {
                    "start_at": elapsed + transition_delay, "duration": 0.20,
                    "from_color": previous_top, "to_color": top_color,
                    "from_skirt": previous_skirt, "to_skirt": skirt_color,
                    "from_height": tile.position.y, "to_height": 0.0
                }
            elif kind == "side_option" and previous_kind != "side_option":
                # A nova opcao lateral acende simultaneamente, partindo da cor
                # anterior real da casa e subindo em um unico movimento.
                direction_transition_cells[p] = {
                    "start_at": elapsed, "duration": 0.20,
                    "from_color": previous_top, "to_color": Color("#999988"),
                    "from_skirt": previous_skirt, "to_skirt": SIDE_PREVIEW,
                    "from_height": tile.position.y, "to_height": 0.055
                }
            elif previous_kind == "side_option" and kind == "base":
                direction_transition_cells[p] = {
                    "start_at": elapsed, "duration": 0.20,
                    "from_color": previous_top, "to_color": top_color,
                    "from_skirt": previous_skirt, "to_skirt": skirt_color,
                    "from_height": tile.position.y, "to_height": 0.0
                }
        if direction_transition_cells.has(p):
            var transition: Dictionary = direction_transition_cells[p]
            var transition_progress: float = clampf((elapsed - float(transition["start_at"])) / float(transition["duration"]), 0.0, 1.0)
            if elapsed < float(transition["start_at"]):
                transition_progress = 0.0
            var transition_eased: float = transition_progress * transition_progress * (3.0 - 2.0 * transition_progress)
            top_color = transition["from_color"].lerp(transition["to_color"], transition_eased)
            skirt_color = transition["from_skirt"].lerp(transition["to_skirt"], transition_eased)
            target_height = float(transition["to_height"])
        # A onda de selecao e renderizada no fluxo normal de cores; assim
        # digitacao/refresh nao substituem os materiais da animacao.
        if word_selection_wave.has(p):
            var selection_data: Dictionary = word_selection_wave[p]
            var wave_progress: float = clampf((elapsed - float(selection_data["start_at"])) / float(selection_data["duration"]), 0.0, 1.0)
            var wave_eased: float = wave_progress * wave_progress * (3.0 - 2.0 * wave_progress)
            top_color = selection_data["from_top"].lerp(selection_data["to_top"], wave_eased)
            skirt_color = selection_data["from_skirt"].lerp(selection_data["to_skirt"], wave_eased)
            target_height = 0.03
        var letter_text: String = String(letters[p]) if letters.has(p) else ""
        var pickup_text: String = String(pickups[p]) if pickups.has(p) and not (level_mode and p == exit_cell) else ""
        var signature: Dictionary = {
            "kind": kind, "top": top_color, "skirt": skirt_color,
            "height": target_height, "letter": letter_text, "pickup": pickup_text
        }
        tile_target_heights[p] = target_height
        if tile_visual_signatures.get(p, {}) == signature:
            continue
        tile_visual_signatures[p] = signature
        var mat_name: String = top_color.to_html()
        tile.set_surface_override_material(0, _material_cached("tile_top_" + mat_name, top_color))
        tile.set_surface_override_material(1, _material_cached("tile_edge_" + mat_name, top_color.darkened(0.22)))
        var skirt: MeshInstance3D = tile.get_node("Skirt") as MeshInstance3D
        skirt.material_override = _material_cached("skirt_" + skirt_color.to_html(), skirt_color)
        if not letter_text.is_empty():
            var letter_color: Color = Color("#34313a") if kind == "draft" else TILE_LETTER
            _draw_text(p, letter_text, letter_color, 0.64)
        else:
            _remove_tile_visual(p, "TileLabel")
        if not pickup_text.is_empty():
            _draw_pickup_icon(p, pickup_text, skirt_color)
        else:
            _remove_tile_visual(p, "PickupIcon")
    # A ordem serve apenas para esta atualizacao do tabuleiro.
    direction_transition_order.clear()
    if cells_to_update.is_empty():
        _update_hud()

func _update_hud() -> void:
    var seconds: int = maxi(0, int(ceil(path_time)))
    if not preview.is_empty():
        clue_label.text = "[%s] %s  (%d letras)" % [String(preview.get("category", "GERAL")).capitalize(), preview["clue"], String(preview["answer"]).length()]
        selected_info.text = "RASCUNHO · %d/%d PISTAS" % [preview_choice_index + 1, preview_choices.size()]
    elif chosen >= 0 and chosen < words.size() and words[chosen]["state"] == "active":
        var word: Dictionary = words[chosen]
        clue_label.text = "[%s] %s  (%d letras)" % [String(word.get("category", "GERAL")).capitalize(), word["clue"], String(word["answer"]).length()]
        selected_info.text = "PALAVRA SELECIONADA"
    elif preview_parent >= 0:
        clue_label.text = "Nenhuma palavra do dicionário neste sentido; experimente outra direção."
        selected_info.text = "LETRA SELECIONADA · TEMPO CORRENDO"
    else:
        clue_label.text = "Selecione uma letra resolvida e escolha uma direção."
        selected_info.text = "ESCOLHA UMA LETRA PARA RAMIFICAR"
    direction_left.visible = false
    direction_right.visible = false
    next_clue_button.visible = true
    next_clue_button.disabled = preview_choices.size() <= 1 or hints_remaining <= 0 or game_over
    hint_count_label.text = "%d" % hints_remaining
    var shown_seconds: int = maxi(0, int(elapsed)) if level_mode else seconds
    time_label.text = "TEMPO %d:%02d" % [shown_seconds / 60, shown_seconds % 60]
    crown_label.text = "ETAPA %d/5  ·  COROAS %d" % [level_number, crowns] if level_mode else "INFINITO"
    energy_label.text = "ENERGIA %d/%d" % [energy, _energy_capacity()]
    score_label.text = "PONTOS %d  |  %d MOEDAS  |  COMBO %d%s" % [points, coins, combo, "  |  VISAO %d" % map_vision_moves if map_vision_moves > 0 else ""]

func _message(value: String) -> void:
    message_label.text = value

func _has_possible_path() -> bool:
    for i in range(words.size()):
        if words[i]["state"] != "solved":
            continue
        var directions: Array[Vector2i] = []
        var original: Vector2i = words[i]["dir"]
        if original.x != 0:
            directions = [Vector2i(0, -1), Vector2i(0, 1)]
        else:
            directions = [Vector2i(-1, 0), Vector2i(1, 0)]
        for j in range(_cells(words[i]).size()):
            for direction in directions:
                if not _possible_children(i, j, direction).is_empty():
                    return true
    return false

func _check_end() -> void:
    if game_over:
        return
    if level_mode:
        # Não existem paredes. A penalidade por sair da área será aplicada em _submit.
        pass
    # Modo infinito: o fim depende de tempo/recursos, nunca do tamanho da grade.

func _solved_count() -> int:
    var result: int = 0
    for word in words:
        if word["state"] == "solved":
            result += 1
    return result

func _process(delta: float) -> void:
    if is_instance_valid(pause_overlay) and pause_overlay.visible:
        return
    if is_instance_valid(menu_overlay) and menu_overlay.visible:
        return
    elapsed += delta
    if hud_gesture_fade:
        hud_restore_delay = 0.45
    elif hud_restore_delay > 0.0:
        hud_restore_delay = maxf(0.0, hud_restore_delay - delta)
    var hud_target_alpha: float = HUD_GESTURE_ALPHA if hud_gesture_fade or hud_restore_delay > 0.0 else HUD_IDLE_ALPHA
    if is_instance_valid(hud_top):
        hud_top.modulate.a = move_toward(hud_top.modulate.a, hud_target_alpha, delta * 3.6)
    if is_instance_valid(hud_bottom):
        hud_bottom.modulate.a = move_toward(hud_bottom.modulate.a, hud_target_alpha, delta * 3.6)
    if stage_wave_active:
        stage_wave_remaining = maxf(0.0, stage_wave_remaining - delta)
        if stage_wave_remaining <= 0.0:
            stage_wave_active = false
            # Ao terminar a onda, o fundo que não mudou volta ao lote estático.
            _refresh_board()
    if level_intro_remaining > 0.0:
        level_intro_remaining = maxf(0.0, level_intro_remaining - delta)
        var zoom_duration: float = LEVEL_INTRO_SECONDS - LEVEL_INTRO_HOLD_SECONDS
        var progress: float = 0.0
        if level_intro_remaining <= zoom_duration:
            progress = 1.0 - level_intro_remaining / zoom_duration
        var eased: float = progress * progress * (3.0 - 2.0 * progress)
        var wide_intro: bool = get_viewport().get_visible_rect().size.x > get_viewport().get_visible_rect().size.y
        camera.size = lerpf(level_intro_start_size, _campaign_camera_base_size(wide_intro) * camera_zoom_factor, eased)
        if level_intro_remaining <= 0.0:
            _sync_visible_board(true)
    if not game_over and level_intro_remaining <= 0.0:
        # Energia e um recurso de sobrevivencia, sem regeneracao passiva.
        if energy <= 0:
            _show_result(false, "Sua energia acabou!")
        if not level_mode:
            path_time = maxf(0.0, path_time - delta)
            if path_time <= 0.0:
                _show_result(false, "O tempo acabou!")
        # O relogio da HUD so exibe segundos inteiros; evitar reatribuir
        # todos os textos e disparar layout em todos os frames.
        var hud_second: int = int(elapsed) if level_mode else maxi(0, int(ceil(path_time)))
        if hud_second != last_hud_second:
            last_hud_second = hud_second
            _update_hud()
    # A câmera segue suavemente o centro da palavra selecionada.
    var desired_camera: Vector3 = camera_target + Vector3(camera_pan_offset.x, 0.0, camera_pan_offset.y)
    var camera_follow_speed: float = 2.0 if game_over else 4.0
    camera.position = camera.position.lerp(desired_camera, minf(1.0, delta * camera_follow_speed))
    _sync_visible_board()
    # Altura de cada bloco e persistente: nenhuma animacao e sobrescrita por outra.
    var start_cell_lookup: Dictionary = {}
    if not words.is_empty() and words[0]["state"] == "solved":
        for start_cell in _cells(words[0]):
            start_cell_lookup[start_cell] = true
    for p in board:
        var tile: MeshInstance3D = board[p]
        var kind: String = tile_state.get(p, "base")
        var goal: float = float(tile_target_heights.get(p, 0.0))
        var is_highlighted: bool = kind in ["selected", "draft", "preview", "side_option", "branch_source", "anchor_focus", "focus"]
        if is_highlighted:
            var cell_distance: int = absi(p.x - wave_origin.x) + absi(p.y - wave_origin.y)
            var wave_age: float = elapsed - wave_started_at - minf(0.55, float(cell_distance) * 0.055)
            # Efeito sequencial: a onda parte da letra escolhida e alcanca os demais blocos.
            if wave_age >= 0.0 and wave_age < 0.36:
                goal += sin(wave_age / 0.36 * PI) * 0.035
        var is_pulsing: bool = start_cell_lookup.has(p) or (level_mode and p == exit_cell)
        if is_pulsing:
            goal += sin(elapsed * 2.0 + float(p.x) * 0.22 + float(p.y) * 0.19) * 0.008
        # Blocos estaticos nao precisam receber uma escrita de transformacao
        # em todos os frames.
        if is_pulsing or absf(tile.position.y - goal) > 0.0005:
            tile.position.y = move_toward(tile.position.y, goal, delta * 3.6)
    # Blocos antigos que nao pertencem ao novo tabuleiro descem para o abismo.
    # Letras e elementos acompanham os blocos, sem deixar rastros visuais.
    for i in range(stage_fall_tiles.size() - 1, -1, -1):
        var falling_data: Dictionary = stage_fall_tiles[i]
        var falling_node: MeshInstance3D = falling_data["node"]
        if not is_instance_valid(falling_node):
            stage_fall_tiles.remove_at(i)
            continue
        var fall_progress: float = clampf((elapsed - float(falling_data["start_at"])) / float(falling_data.get("duration", 1.05)), 0.0, 1.0)
        var fall_eased: float = fall_progress * fall_progress * (3.0 - 2.0 * fall_progress)
        falling_node.position.y = lerpf(float(falling_data["from_height"]), -3.2, fall_eased)
        if fall_progress >= 1.0:
            for child in falling_node.get_children():
                if visual_nodes.has(child):
                    visual_nodes.erase(child)
            falling_node.queue_free()
            stage_fall_tiles.remove_at(i)
    # A onda transita diretamente da cor exibida para o destino final.
    for i in range(stage_open_tiles.size() - 1, -1, -1):
        var opening_data: Dictionary = stage_open_tiles[i]
        var opening_tile: MeshInstance3D = opening_data["node"]
        if not is_instance_valid(opening_tile):
            stage_open_tiles.remove_at(i)
            continue
        var opening_cell: Vector2i = opening_data["cell"]
        var opening_progress: float = clampf((elapsed - float(opening_data["start_at"])) / float(opening_data.get("duration", 1.05)), 0.0, 1.0)
        var opening_eased: float = opening_progress * opening_progress * (3.0 - 2.0 * opening_progress)
        var opening_top: Color = opening_data["from_top"].lerp(opening_data["target_top"], opening_eased)
        var opening_skirt: Color = opening_data["from_skirt"].lerp(opening_data["target_skirt"], opening_eased)
        (opening_data["top_material"] as StandardMaterial3D).albedo_color = opening_top
        (opening_data["edge_material"] as StandardMaterial3D).albedo_color = opening_top.darkened(0.22)
        (opening_data["skirt_material"] as StandardMaterial3D).albedo_color = opening_skirt
        if pickups.has(opening_cell):
            _set_pickup_icon_color(opening_cell, opening_skirt)
        var wave_bump: float = sin(opening_eased * PI) * 0.12
        opening_tile.position.y = lerpf(float(opening_data["from_height"]), float(opening_data["target_height"]), opening_eased) + wave_bump
        if opening_progress >= 1.0:
            # Ao terminar, volta aos materiais compartilhados do estado final
            # e libera as copias temporarias usadas para a interpolacao.
            var final_top: Color = opening_data["target_top"]
            var final_skirt: Color = opening_data["target_skirt"]
            opening_tile.set_surface_override_material(0, _material_cached("tile_top_" + final_top.to_html(), final_top))
            opening_tile.set_surface_override_material(1, _material_cached("tile_edge_" + final_top.to_html(), final_top.darkened(0.22)))
            (opening_tile.get_node("Skirt") as MeshInstance3D).material_override = _material_cached("skirt_" + final_skirt.to_html(), final_skirt)
            stage_open_tiles.remove_at(i)
    # Transicoes independentes dos blocos de direcao: a altura e as duas
    # camadas de cor avancam juntas, sem deixar um bloco antigo no tabuleiro.
    if not direction_transition_cells.is_empty():
        var finished_direction_transitions: Array[Vector2i] = []
        for cell in direction_transition_cells.keys():
            var transition: Dictionary = direction_transition_cells[cell]
            var progress: float = clampf((elapsed - float(transition["start_at"])) / float(transition["duration"]), 0.0, 1.0)
            var eased: float = progress * progress * (3.0 - 2.0 * progress)
            if board.has(cell):
                var shown_top: Color = transition["from_color"].lerp(transition["to_color"], eased)
                var shown_skirt: Color = transition["from_skirt"].lerp(transition["to_skirt"], eased)
                var transition_tile: MeshInstance3D = board[cell]
                if not transition.has("materials"):
                    transition["materials"] = _make_tile_animation_materials(transition_tile, shown_top, shown_skirt)
                    direction_transition_cells[cell] = transition
                _apply_tile_animation_materials(transition["materials"], shown_top, shown_skirt)
                if pickups.has(cell):
                    _set_pickup_icon_color(cell, shown_skirt)
                var from_height: float = float(transition["from_height"])
                var to_height: float = float(transition["to_height"])
                transition_tile.position.y = lerpf(from_height, to_height, eased)
            if progress >= 1.0:
                if board.has(cell):
                    var final_transition_tile: MeshInstance3D = board[cell]
                    var final_transition_top: Color = transition["to_color"]
                    var final_transition_skirt: Color = transition["to_skirt"]
                    final_transition_tile.set_surface_override_material(0, _material_cached("tile_top_" + final_transition_top.to_html(), final_transition_top))
                    final_transition_tile.set_surface_override_material(1, _material_cached("tile_edge_" + final_transition_top.to_html(), final_transition_top.darkened(0.22)))
                    (final_transition_tile.get_node("Skirt") as MeshInstance3D).material_override = _material_cached("skirt_" + final_transition_skirt.to_html(), final_transition_skirt)
                finished_direction_transitions.append(cell)
        for cell in finished_direction_transitions:
            direction_transition_cells.erase(cell)
    if is_instance_valid(enemy_node):
        enemy_node.position.y = 0.7 + sin(elapsed * 3.0) * 0.10
    if not flash_cells.is_empty():
        var done: Array[Vector2i] = []
        for cell in flash_cells.keys():
            var flash_data: Dictionary = flash_cells[cell]
            if not bool(flash_data.get("persistent", false)) and elapsed >= float(flash_data["until"]):
                done.append(cell)
                continue
            if not board.has(cell) or not flash_data.has("base"):
                continue
            # Atualiza somente os materiais das teclas em flash; nao recria
            # o tabuleiro nem os textos a cada frame.
            # As duas camadas precisam ser atualizadas no mesmo frame e
            # com a mesma intensidade; caso contrario a saia fica presa na
            # cor inicial do flash ate a animacao terminar.
            var shown_color: Color = _flash_display_color(flash_data)
            var shown_skirt_color: Color = _flash_display_skirt_color(flash_data)
            var tile: MeshInstance3D = board[cell]
            if not flash_data.has("materials"):
                flash_data["materials"] = _make_tile_animation_materials(tile, shown_color, shown_skirt_color)
                flash_cells[cell] = flash_data
            _apply_tile_animation_materials(flash_data["materials"], shown_color, shown_skirt_color)
            if pickups.has(cell):
                _set_pickup_icon_color(cell, shown_skirt_color)
        if not done.is_empty():
            for cell in done:
                flash_cells.erase(cell)
            _refresh_board()
    # Atualiza a onda de selecao atraves do renderer do tabuleiro.
    # Nao aplica materiais diretamente: _refresh_board mantem cores e animacao sincronizadas.
    if not word_selection_wave.is_empty():
        var wave_cells: Array[Vector2i] = []
        var completed_wave: Array[Vector2i] = []
        for cell in word_selection_wave.keys():
            wave_cells.append(cell)
            var wave_data: Dictionary = word_selection_wave[cell]
            if elapsed >= float(wave_data["start_at"]) + float(wave_data["duration"]):
                completed_wave.append(cell)
        if not wave_cells.is_empty():
            _refresh_board(wave_cells)
        for cell in completed_wave:
            word_selection_wave.erase(cell)
        if not completed_wave.is_empty():
            _refresh_board(completed_wave)
    if not word_fade_cells.is_empty():
        var faded: Array[Vector2i] = []
        for cell in word_fade_cells.keys():
            var fade_data: Dictionary = word_fade_cells[cell]
            var start_at: float = float(fade_data["start_at"])
            var duration: float = float(fade_data["duration"])
            var progress: float = clampf((elapsed - start_at) / duration, 0.0, 1.0)
            var eased: float = progress * progress * (3.0 - 2.0 * progress)
            var fade_start_color: Color = fade_data.get("start_color", CURRENT_WORD)
            var fade_start_skirt: Color = fade_data.get("start_skirt_color", CURRENT_WORD_SIDE)
            var fade_color: Color = fade_start_color.lerp(SOLVED, eased)
            var fade_skirt_color: Color = fade_start_skirt.lerp(SIDE_SOLVED, eased)
            if board.has(cell):
                var fade_tile: MeshInstance3D = board[cell]
                if not fade_data.has("materials"):
                    fade_data["materials"] = _make_tile_animation_materials(fade_tile, fade_color, fade_skirt_color)
                    word_fade_cells[cell] = fade_data
                _apply_tile_animation_materials(fade_data["materials"], fade_color, fade_skirt_color)
                if pickups.has(cell):
                    _set_pickup_icon_color(cell, fade_skirt_color)
            if progress >= 1.0:
                if board.has(cell):
                    var final_fade_tile: MeshInstance3D = board[cell]
                    final_fade_tile.set_surface_override_material(0, _material_cached("tile_top_" + SOLVED.to_html(), SOLVED))
                    final_fade_tile.set_surface_override_material(1, _material_cached("tile_edge_" + SOLVED.to_html(), SOLVED.darkened(0.22)))
                    (final_fade_tile.get_node("Skirt") as MeshInstance3D).material_override = _material_cached("skirt_" + SIDE_SOLVED.to_html(), SIDE_SOLVED)
                faded.append(cell)
        if not faded.is_empty():
            for cell in faded:
                word_fade_cells.erase(cell)

func _screen_to_cell(screen_pos: Vector2) -> Vector2i:
    var origin := camera.project_ray_origin(screen_pos)
    var direction := camera.project_ray_normal(screen_pos)
    var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
    if hit == null:
        return Vector2i(-1000, -1000)
    var point: Vector3 = hit
    return Vector2i(roundi(point.x / GAP), roundi(point.z / ROW_GAP))

# Retorna o indice de TODAS as palavras resolvidas que passam por esta casa.
# Uma casa de canto (onde duas palavras se cruzam) retorna as duas; isso
# permite que arrastar o dedo/mouse continue reconhecendo a casa mesmo
# quando ela pertence a uma palavra diferente da que estava ativa.
func _solved_words_at_cell(cell: Vector2i) -> Array[int]:
    var result: Array[int] = []
    for i in range(words.size()):
        if words[i].get("state", "") == "solved" and _cells(words[i]).has(cell):
            result.append(i)
    return result

# Direcoes perpendiculares validas para ramificar a partir de uma casa-ancora.
# Numa casa comum (uma unica palavra resolvida) sao os dois lados do eixo
# dessa palavra. Num canto (a casa cruza duas palavras com eixos diferentes),
# reune os lados de AMBAS — assim os dois cantos vazios ficam disponiveis,
# em vez de travar no eixo de uma unica palavra "pai".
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

# Cria e anima imediatamente (emergindo do abismo) as casas vizinhas de uma
# ancora que ainda nao existem no tabuleiro, nos dois lados possiveis de
# ramificacao. Chamado assim que a ancora e selecionada, independente de
# haver ou nao uma palavra candidata na direcao padrao — antes, quando a
# direcao padrao nao tinha candidata, nenhuma casa nova era criada ate o
# jogador trocar de lado manualmente, o que parecia um atraso no bloco novo.
func _reveal_branch_corner_tiles(anchor_cell: Vector2i) -> void:
    var created: Array[Vector2i] = []
    for side in _branch_side_directions(anchor_cell):
        var side_cell: Vector2i = anchor_cell + side
        if not _inside_level(side_cell) and not board.has(side_cell):
            _create_board_tile(side_cell)
            created.append(side_cell)
    if not created.is_empty():
        _refresh_board(created)
        _queue_stage_open_tiles(created, true)

# Navegação espacial determinística. Não usa a lista de palavras candidatas.
# O eixo e os índices são calculados pela posição real da casa, sem usar o
# sentido em que a palavra foi escrita. Nunca altera a direção perpendicular.
func _is_solved_cell(cell: Vector2i) -> bool:
    return not _solved_words_at_cell(cell).is_empty()

func _navigate_to_solved_cell(direction: Vector2i) -> bool:
    if direction == Vector2i.ZERO or preview_parent < 0 or preview_parent >= words.size():
        return false
    if words[preview_parent]["state"] != "solved":
        return false
    var current_cells: Array[Vector2i] = _cells(words[preview_parent])
    if preview_anchor < 0 or preview_anchor >= current_cells.size():
        return false
    var origin: Vector2i = current_cells[preview_anchor]
    var target: Vector2i = origin + direction
    if not _inside_level(target):
        return false
    # So anda para a casa IMEDIATAMENTE adjacente nessa direcao (um passo),
    # e somente se ela pertencer a uma palavra ja resolvida — do mesmo jeito
    # que tocar numa letra vizinha ja resolvida. Antes a busca varria
    # QUALQUER palavra resolvida do tabuleiro nessa direcao e saltava para a
    # de "melhor pontuacao", mesmo que estivesse longe e sem relacao com a
    # letra atual — bastava existir alguma palavra na mesma orientacao em
    # qualquer lugar do tabuleiro para a seta teleportar pra ela.
    for word in words:
        if word.get("state", "") != "solved":
            continue
        if _cells(word).has(target):
            last_navigation_arrow = direction
            _click_tile(target, direction)
            return true
    return false

func _input(event: InputEvent) -> void:
    if game_over or (is_instance_valid(menu_overlay) and menu_overlay.visible) or (is_instance_valid(pause_overlay) and pause_overlay.visible):
        return
    var key_event := event as InputEventKey
    if key_event == null:
        return
    if not key_event.pressed or key_event.echo or key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed:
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
    if entry.has_focus():
        # Teclado nativo no celular: o próprio LineEdit atualiza os quadrados.
        return
    if key_event.keycode == KEY_BACKSPACE:
        _erase_character()
        get_viewport().set_input_as_handled()
        return
    if key_event.unicode > 0:
        var letter: String = String.chr(key_event.unicode).to_upper()
        if letter.length() == 1 and "ABCDEFGHIJKLMNOPQRSTUVWXYZÁÉÍÓÚÂÊÔÃÕÇ".contains(letter):
            _type_character(letter)
            get_viewport().set_input_as_handled()

func _navigate_arrow(direction: Vector2i) -> void:
    if _navigate_to_solved_cell(direction):
        return
    # Sem outra letra naquela direcao, a seta perpendicular ainda pode
    # alternar o lado da palavra atual.
    _apply_direction(direction)

func _clamp_camera_pan() -> void:
    var min_x: float = INF
    var max_x: float = -INF
    var min_y: float = INF
    var max_y: float = -INF
    for word in words:
        if word["state"] != "solved":
            continue
        for cell in _cells(word):
            min_x = minf(min_x, float(cell.x) * GAP)
            max_x = maxf(max_x, float(cell.x) * GAP)
            min_y = minf(min_y, float(cell.y) * ROW_GAP)
            max_y = maxf(max_y, float(cell.y) * ROW_GAP)
    if min_x == INF:
        return
    var margin: float = ROW_GAP * 1.5
    camera_pan_offset.x = clampf(camera_pan_offset.x, min_x - margin - camera_target.x, max_x + margin - camera_target.x)
    camera_pan_offset.y = clampf(camera_pan_offset.y, min_y - margin - (camera_target.z - CAMERA_BACK_OFFSET), max_y + margin - (camera_target.z - CAMERA_BACK_OFFSET))

func _pan_camera(screen_delta: Vector2) -> void:
    var viewport_height: float = maxf(1.0, get_viewport().get_visible_rect().size.y)
    var scale_factor: float = camera.size / viewport_height
    camera_pan_offset -= screen_delta * scale_factor
    _clamp_camera_pan()

func _apply_camera_zoom() -> void:
    var screen: Vector2 = get_viewport().get_visible_rect().size
    var wide: bool = screen.x > screen.y
    var normal_size: float = _campaign_camera_base_size(wide)
    var vision_size: float = 23.0 if wide else 27.0
    camera.size = (vision_size if map_vision_moves > 0 else normal_size) * camera_zoom_factor

func _zoom_camera(zoom_in: bool) -> void:
    _set_camera_zoom(camera_zoom_factor * (0.94 if zoom_in else 1.06))

func _set_camera_zoom(factor: float) -> void:
    camera_zoom_factor = clampf(factor, 0.85, 1.15)
    _apply_camera_zoom()
    # O zoom por gesto pode emitir muitos eventos por segundo. A sincronização
    # decide pelo centro e pelos raios efetivamente necessários, sem forçar
    # uma reconstrução completa a cada amostra do pinch.
    _sync_visible_board()

func _pinch_distance() -> float:
    var ids: Array = active_touches.keys()
    if ids.size() < 2:
        return 0.0
    return Vector2(active_touches[ids[0]]).distance_to(Vector2(active_touches[ids[1]]))

func _unhandled_input(event: InputEvent) -> void:
    if game_over or (is_instance_valid(menu_overlay) and menu_overlay.visible) or (is_instance_valid(pause_overlay) and pause_overlay.visible):
        return
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _zoom_camera(true)
            return
        if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _zoom_camera(false)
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
            if pinch_last_distance > 1.0 and new_distance > 1.0:
                _set_camera_zoom(camera_zoom_factor * pinch_last_distance / new_distance)
            pinch_last_distance = new_distance
        elif not suppress_touch_until_release and (pointer_down or panning_board):
            _move_pointer(event.position)

func _start_pointer(screen_pos: Vector2) -> void:
    pointer_start = screen_pos
    gesture_cursor = screen_pos
    pointer_cell = _screen_to_cell(screen_pos)
    # Gestos so comecam sobre uma letra resolvida e selecionavel.
    # Arrastar sobre espaco vazio nao deve alterar a palavra.
    pointer_down = false
    pointer_dragged = false
    panning_board = true
    pan_last_screen = screen_pos
    # Antes, so comecava um gesto de selecao em cima da palavra JA ativa
    # (last_solved_word); tocar direto numa letra de qualquer outra palavra
    # resolvida virava apenas um gesto de pan da camera e nao fazia nada.
    # Agora qualquer letra resolvida pode iniciar o gesto, como ja acontece
    # ao clicar/arrastar (_click_tile / _is_solved_cell).
    if _is_solved_cell(pointer_cell):
        pointer_down = true
        panning_board = false
    # As setas desenhadas continuam clicaveis fora das letras.
    if not pointer_down and _try_tap_branch_arrow(screen_pos):
        return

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

    # Amostra o caminho do dedo e seleciona cada letra resolvida atravessada,
    # mesmo quando ela pertence a outra palavra ou esta em outra linha/coluna.
    var movement: Vector2 = screen_pos - gesture_cursor
    var sample_count: int = maxi(1, ceili(movement.length() / 12.0))
    for sample_index in range(1, sample_count + 1):
        var sample_pos: Vector2 = gesture_cursor.lerp(screen_pos, float(sample_index) / float(sample_count))
        var hovered_cell: Vector2i = _screen_to_cell(sample_pos)
        if hovered_cell == pointer_cell:
            continue
        var previous_cell: Vector2i = pointer_cell
        pointer_cell = hovered_cell
        # Ao atravessar uma das casas laterais da ancora, troca a direcao
        # durante o proprio arrasto, sem exigir um toque separado. Num canto,
        # isto cobre os lados de ambas as palavras que cruzam a ancora.
        if preview_parent >= 0 and preview_parent < words.size() and preview_anchor >= 0:
            var parent_cells: Array[Vector2i] = _cells(words[preview_parent])
            if preview_anchor < parent_cells.size():
                var anchor_cell: Vector2i = parent_cells[preview_anchor]
                var side_offset: Vector2i = hovered_cell - anchor_cell
                if side_offset in _branch_side_directions(anchor_cell):
                    _apply_direction(side_offset)
                    continue
        if _is_solved_cell(hovered_cell):
            # Numa casa de canto (pertence a duas palavras), a direcao em que
            # o dedo acabou de se mover decide qual das duas continua
            # selecionada: a letra permanece destacada, mas a palavra ativa
            # muda para a que segue o eixo do arrasto.
            _click_tile(hovered_cell, hovered_cell - previous_cell)
    gesture_cursor = screen_pos


func _navigate_arrow_from_anywhere(direction: Vector2i) -> void:
    if game_over:
        return
    if preview_parent < 0 or preview_parent >= words.size():
        if last_solved_word < 0 or last_solved_word >= words.size():
            return
        var start_cells: Array[Vector2i] = _cells(words[last_solved_word])
        if start_cells.is_empty():
            return
        _select_anchor(last_solved_word, 0)
    _navigate_arrow(direction)

# Numa casa de canto, a direcao clicada pode nao ser perpendicular a
# palavra "pai" ATUALMENTE ativa, mas ser perpendicular a OUTRA palavra
# resolvida que tambem passa pela mesma ancora. Troca o preview_parent/
# preview_anchor para essa outra palavra antes de aplicar a direcao, em
# vez de simplesmente rejeitar o clique (que e o que acontecia antes:
# o jogo so considerava o eixo da palavra ja selecionada, mesmo quando
# ela nao tinha nenhuma opcao viavel naquela direcao).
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

func _apply_direction(direction: Vector2i) -> void:
    if preview_parent < 0 or preview_parent >= words.size() or direction == Vector2i.ZERO:
        return
    var parent_dir: Vector2i = words[preview_parent]["dir"]
    if parent_dir.x * direction.x + parent_dir.y * direction.y != 0:
        if not _switch_parent_for_direction(direction):
            return
        _apply_direction(direction)
        return
    if direction == preview_dir:
        # Essa direcao ja estava selecionada: um segundo toque no mesmo
        # lado avanca para a proxima palavra ja resolvida nessa linha, mesmo
        # que nao esteja encostada (pode haver casas vazias no meio) — so
        # nao pula para uma palavra fora dessa linha exata. Sem nenhuma
        # palavra adiante, nao ha o que fazer (as candidatas ja estao
        # mostradas).
        var next_cell: Vector2i = _find_next_solved_cell_in_line(preview_parent, preview_anchor, direction)
        if next_cell != Vector2i(-9999, -9999):
            last_navigation_arrow = direction
            _click_tile(next_cell, direction)
        return
    # Descarta animacoes antigas antes de iniciar outra mudanca. O
    # _refresh_board vai capturar as cores que estao realmente na tela
    # e criar somente as transicoes correspondentes a nova direcao.
    direction_transition_cells.clear()
    # Guarda a trilha que esta saindo: ela apaga do ultimo bloco para o
    # primeiro, enquanto a nova opcao lateral aparece de uma vez.
    direction_transition_order.clear()
    if not preview.is_empty():
        var outgoing_cells: Array[Vector2i] = _cells(preview)
        for i in range(outgoing_cells.size()):
            direction_transition_order[outgoing_cells[i]] = outgoing_cells.size() - 1 - i
    # Manter a mesma palavra e a mesma ordem no LineEdit.
    # O array de casas muda de sentido, logo no tabuleiro ABELHA vira AHLEBA.
    _save_preview_draft()
    preview_dir = direction
    wave_sequence += 1
    wave_started_at = elapsed
    preferred_branch_direction = direction
    var key: String = _draft_key(preview_parent, preview_anchor)
    drafts[key] = {"text": entry.text.to_upper(), "dir": direction}
    # Toque explicito numa direcao ainda nao selecionada: se nao houver
    # candidata, pode pular direto para a proxima palavra nessa linha.
    _load_preview_choices(true)

func _focus_cell(cell: Vector2i) -> void:
    camera_pan_offset = Vector2.ZERO
    camera_target = Vector3(float(cell.x) * GAP, 25.0, float(cell.y) * ROW_GAP + CAMERA_BACK_OFFSET)

func _focus_word(word: Dictionary) -> void:
    var cells: Array[Vector2i] = _cells(word)
    if cells.is_empty():
        return
    var midpoint: Vector2i = cells[cells.size() / 2]
    _focus_cell(midpoint)

func _sync_visible_board(force: bool = false) -> void:
    # A area necessaria depende do centro, do zoom e da proporcao da tela.
    # Eventos de zoom podem ser muito frequentes; primeiro verificamos se
    # mudaram os limites inteiros da regiao, evitando reconstrucoes redundantes.
    var view_size: Vector2 = get_viewport().get_visible_rect().size
    var zoom_changed: bool = absf(camera.size - visible_camera_size) >= 0.15
    var viewport_changed: bool = view_size != visible_viewport_size
    var camera_moved: bool = camera.position.distance_squared_to(visible_camera_position) >= 0.1225
    if not force and not camera_moved and not zoom_changed and not viewport_changed:
        return
    var center: Vector2i = _screen_to_cell(view_size * 0.5)
    var aspect: float = view_size.x / maxf(1.0, view_size.y)
    var pitch_factor: float = maxf(0.85, sin(deg_to_rad(absf(camera.rotation_degrees.x))))
    var radius_x: int = maxi(VISIBLE_RADIUS_X, ceili(camera.size * aspect / (2.0 * GAP)) + 4)
    var radius_y: int = maxi(VISIBLE_RADIUS_Y, ceili(camera.size / (2.0 * ROW_GAP * pitch_factor)) + 5)
    var radius_changed: bool = radius_x != visible_radius_x or radius_y != visible_radius_y
    # O zoom pode mudar sem alterar a quantidade de blocos necessária.
    # Nesse caso basta atualizar o cache; não há motivo para tocar nos nós
    # nem reconstruir as instâncias do fundo.
    if not force and center == visible_origin and not radius_changed and not viewport_changed:
        visible_camera_position = camera.position
        visible_camera_size = camera.size
        return
    visible_origin = center
    visible_camera_position = camera.position
    visible_camera_size = camera.size
    visible_viewport_size = view_size
    visible_radius_x = radius_x
    visible_radius_y = radius_y
    var needed: Dictionary = {}
    var created_cells: Array[Vector2i] = []
    var created_outer_word_cells: Array[Vector2i] = []
    # Tiles existem dentro da area jogavel e nas casas ocupadas por palavras.
    # A previa ativa tambem reserva suas casas externas para a revelacao dourada.
    var word_cells: Dictionary = {}
    for word in words:
        if word.get("state", "") in ["destroyed", "expired"]:
            continue
        for word_cell in _cells(word):
            word_cells[word_cell] = true
    if not preview.is_empty():
        for preview_cell in _cells(preview):
            word_cells[preview_cell] = true
    # Reserva tambem o tile lateral de direcao, mesmo se estiver fora da
    # area jogavel e do retangulo visivel calculado para a camera.
    if preview_parent >= 0 and preview_parent < words.size() and preview_anchor >= 0:
        var parent_cells: Array[Vector2i] = _cells(words[preview_parent])
        if preview_anchor < parent_cells.size():
            var parent_axis: Vector2i = Vector2i(words[preview_parent]["dir"])
            var opposite: Vector2i = -preview_dir
            if opposite == Vector2i.ZERO:
                opposite = Vector2i(0, 1) if parent_axis.x != 0 else Vector2i(1, 0)
            word_cells[parent_cells[preview_anchor] + opposite] = true
    for y in range(center.y - radius_y, center.y + radius_y + 1):
        for x in range(center.x - radius_x, center.x + radius_x + 1):
            var cell: Vector2i = Vector2i(x, y)
            if _inside_level(cell) or word_cells.has(cell):
                needed[cell] = true
    for p in board.keys():
        if not needed.has(p):
            var falling_tile: MeshInstance3D = board[p]
            var is_outer_tile: bool = level_mode and not _inside_level(p)
            var fall_distance: int = absi(p.x - wave_origin.x) + absi(p.y - wave_origin.y)
            # Tiles externos que deixam a previa caem imediatamente, mantendo
            # a aparencia atual. A onda de etapa conserva seu escalonamento.
            if is_outer_tile or stage_wave_active:
                for opening_index in range(stage_open_tiles.size() - 1, -1, -1):
                    if stage_open_tiles[opening_index].get("cell", Vector2i(-999, -999)) == p:
                        stage_open_tiles.remove_at(opening_index)
                stage_fall_tiles.append({
                    "node": falling_tile,
                    "from_height": falling_tile.position.y,
                    "start_at": elapsed + (minf(1.8, float(fall_distance) * 0.045) if stage_wave_active and not is_outer_tile else 0.0),
                    "duration": 0.72 if is_outer_tile else 1.05,
                    "cell": p
                })
                board.erase(p)
                tile_target_heights.erase(p)
                tile_visual_signatures.erase(p)
                tile_state.erase(p)
            else:
                _remove_board_tile_for_static(p)
    for p in needed.keys():
        if board.has(p):
            continue
        _create_board_tile(p)
        created_cells.append(p)
        if not _inside_level(p):
            created_outer_word_cells.append(p)
    if not created_cells.is_empty():
        _refresh_board(created_cells)
        if stage_wave_active:
            _queue_stage_open_tiles(created_cells)
        elif not created_outer_word_cells.is_empty():
            _queue_stage_open_tiles(created_outer_word_cells, true)
