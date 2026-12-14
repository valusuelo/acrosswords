extends Control
## Cards ilustrados do tutorial: pequenas cenas animadas desenhadas em 2D com
## a mesma paleta e o mesmo formato de bloco (topo + saia) do tabuleiro 3D.
## Cada cena roda em loop e mostra uma situacao real do jogo.

const BG := Color("#111522")
const DECK := Color("#252b3d")
const BASE := Color("#4f5772")
const SIDE_EMPTY := Color("#30374d")
const SOLVED := Color("#af9bcc")
const SIDE_SOLVED := Color("#75658f")
const GOLD_WORD := Color("#eadb91")
const GOLD_SIDE := Color("#9a8749")
const CREAM := Color("#ffffe3")
const PREVIEW := Color("#e8e4cf")
const SIDE_ACTIVE := Color("#aaa48d")
const OLIVE := Color("#999988")
const SIDE_PREVIEW := Color("#656557")
const EXIT := Color("#56aa35")
const SIDE_EXIT := Color("#2d6b24")
const GREEN := Color("#67cf76")
const RED := Color("#e97d9c")
const DANGER := Color("#d9415f")
const GOLD := Color("#f4d787")
const LETTER := Color("#424242")
const TEXT := Color("#e9eafa")

var font: Font
var scene_name: String = "board"
var t: float = 0.0
var cols: int = 9
var rows: int = 7
var cell: float = 30.0
var origin := Vector2.ZERO
var icons: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for kind in ["crown", "coin", "energy", "time", "vision", "hint", "scroll"]:
		icons[kind] = load("res://assets/icons/%s.svg" % kind)

func set_scene(value: String) -> void:
	scene_name = value
	t = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	queue_redraw()

# --- Utilitarios de desenho ---------------------------------------------------
func _layout(c: int, r: int) -> void:
	cols = c
	rows = r
	cell = minf((size.x - 24.0) / float(c), (size.y - 24.0) / float(r))
	origin = (size - Vector2(cell * c, cell * r)) * 0.5

func _pos(x: float, y: float) -> Vector2:
	return origin + Vector2(x * cell, y * cell)

static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

static func _phase(time: float, start: float, duration: float) -> float:
	return clampf((time - start) / duration, 0.0, 1.0)

func _tile(x: float, y: float, top: Color, skirt: Color, letter: String = "", lift: float = 0.0, alpha: float = 1.0) -> void:
	var pad: float = cell * 0.06
	var s: float = cell - pad * 2.0
	var p: Vector2 = _pos(x, y) + Vector2(pad, pad - lift * cell)
	var radius: int = int(cell * 0.16)
	var skirt_box := StyleBoxFlat.new()
	skirt_box.bg_color = Color(skirt, alpha)
	skirt_box.set_corner_radius_all(radius)
	draw_style_box(skirt_box, Rect2(p + Vector2(cell * 0.03, cell * 0.12), Vector2(s - cell * 0.06, s)))
	var top_box := StyleBoxFlat.new()
	top_box.bg_color = Color(top, alpha)
	top_box.set_corner_radius_all(radius)
	top_box.border_color = Color(top.darkened(0.22), alpha)
	top_box.border_width_bottom = int(maxf(2.0, cell * 0.07))
	draw_style_box(top_box, Rect2(p, Vector2(s, s)))
	if not letter.is_empty() and font != null:
		var fs: int = int(cell * 0.52)
		var w: float = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, p + Vector2((s - w) * 0.5, s * 0.5 + fs * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(LETTER, alpha))

func _icon(x: float, y: float, kind: String, color: Color, lift: float = 0.0) -> void:
	var tex: Texture2D = icons.get(kind)
	if tex == null:
		return
	var s: float = cell * 0.5
	var p: Vector2 = _pos(x, y) + Vector2((cell - s) * 0.5, (cell - s) * 0.5 - lift * cell)
	draw_texture_rect(tex, Rect2(p, Vector2(s, s)), false, color)

func _enemy(x: float, y: float, hover: float, color: Color, squash: float = 1.0, letter: String = "", scale_factor: float = 1.0) -> void:
	var s: float = cell * 0.62 * scale_factor
	var shadow_center: Vector2 = _pos(x, y) + Vector2(cell * 0.5, cell * 0.55)
	draw_circle(shadow_center, s * 0.42, Color(0.03, 0.02, 0.05, 0.45))
	var w: float = s * (2.0 - squash)
	var h: float = s * squash
	var center: Vector2 = shadow_center - Vector2(0, hover * cell + h * 0.5)
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(cell * 0.12))
	box.border_color = color.darkened(0.3)
	box.border_width_bottom = int(maxf(2.0, cell * 0.08))
	draw_style_box(box, Rect2(center - Vector2(w, h) * 0.5, Vector2(w, h)))
	if not letter.is_empty() and font != null:
		var fs: int = int(cell * 0.42)
		var tw: float = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, center + Vector2(-tw * 0.5, fs * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#fff1f4"))

func _finger(x: float, y: float, press: float) -> void:
	var c: Vector2 = _pos(x, y) + Vector2(cell * 0.62, cell * 0.7)
	if press > 0.0 and press < 1.0:
		draw_arc(c, cell * (0.3 + press * 0.5), 0, TAU, 28, Color(1, 1, 1, 1.0 - press), 3.0)
	draw_circle(c + Vector2(3, 4), cell * 0.24, Color(0, 0, 0, 0.3))
	draw_circle(c, cell * 0.24, Color("#fff8e6"))
	draw_circle(c, cell * 0.24, Color("#c9b98a"), false, 2.0)

func _text(p: Vector2, value: String, fs: int, color: Color, centered: bool = true) -> void:
	if font == null:
		return
	var w: float = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, p - Vector2(w * 0.5 if centered else 0.0, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

func _base_grid(skip: Dictionary = {}) -> void:
	for y in range(rows):
		for x in range(cols):
			if not skip.has(Vector2i(x, y)):
				_tile(x, y, BASE, SIDE_EMPTY)

func _word(x: int, y: int, text: String, horizontal: bool, top: Color, skirt: Color, lift: float = 0.0) -> void:
	for i in range(text.length()):
		var cx: int = x + (i if horizontal else 0)
		var cy: int = y + (0 if horizontal else i)
		_tile(cx, cy, top, skirt, text[i], lift)

func _cells_of(x: int, y: int, length: int, horizontal: bool) -> Dictionary:
	var d: Dictionary = {}
	for i in range(length):
		d[Vector2i(x + (i if horizontal else 0), y + (0 if horizontal else i))] = true
	return d

func _lang_word(pt: String, en: String) -> String:
	return pt if String(get_meta("lang", "pt")) == "pt" else en

# --- Cenas ----------------------------------------------------------------------
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	match scene_name:
		"board": _scene_board()
		"select": _scene_select()
		"direction": _scene_direction()
		"type": _scene_type()
		"cross": _scene_cross()
		"daily_exit": _scene_exit()
		"trail": _scene_trail()
		"pickups": _scene_pickups()
		"enemy_jump": _scene_enemy_jump()
		"enemy_types": _scene_enemy_types()
		"scroll": _scene_scroll()
		"time": _scene_time()
		"share": _scene_share()

func _scene_board() -> void:
	_layout(9, 7)
	var lt: float = fmod(t, 4.0)
	var word: String = _lang_word("JOGO", "GAME")
	for y in range(rows):
		for x in range(cols):
			var d: float = float(absi(x - 4) + absi(y - 3))
			var rise: float = _ease(_phase(lt, d * 0.07, 0.5))
			if rise <= 0.0:
				continue
			var in_word: bool = y == 3 and x >= 2 and x < 2 + word.length()
			var top: Color = BASE
			var skirt: Color = SIDE_EMPTY
			var letter: String = ""
			if in_word:
				var gold: float = _ease(_phase(lt, 1.2 + float(x - 2) * 0.12, 0.3))
				top = SOLVED.lerp(GOLD_WORD, gold)
				skirt = SIDE_SOLVED.lerp(GOLD_SIDE, gold)
				letter = word[x - 2]
			_tile(x, y, top, skirt, letter, (1.0 - rise) * -0.6 + sin(rise * PI) * 0.12, rise)

func _scene_select() -> void:
	_layout(9, 7)
	var lt: float = fmod(t, 4.0)
	var word: String = _lang_word("JOGO", "GAME")
	var anchor: int = 1
	var tap: float = _phase(lt, 0.8, 0.5)
	var skip := _cells_of(2, 3, word.length(), true)
	skip[Vector2i(2 + anchor, 2)] = true
	skip[Vector2i(2 + anchor, 4)] = true
	_base_grid(skip)
	for i in range(word.length()):
		var gold: float = _ease(_phase(lt, 0.9 + absf(i - anchor) * 0.06, 0.28))
		var top: Color = SOLVED.lerp(GOLD_WORD, gold)
		var skirt: Color = SIDE_SOLVED.lerp(GOLD_SIDE, gold)
		if i == anchor and lt > 0.95:
			top = CREAM
			skirt = SIDE_ACTIVE
		_tile(2 + i, 3, top, skirt, word[i], 0.06 if i == anchor and lt > 0.95 else 0.0)
	var side: float = _ease(_phase(lt, 1.1, 0.25))
	_tile(2 + anchor, 2, BASE.lerp(OLIVE, side), SIDE_EMPTY.lerp(SIDE_PREVIEW, side), "", side * 0.06)
	_tile(2 + anchor, 4, BASE.lerp(PREVIEW, side), SIDE_EMPTY.lerp(SIDE_ACTIVE, side), "", side * 0.04)
	if lt < 1.6:
		_finger(2 + anchor, 3, tap)

func _scene_direction() -> void:
	_layout(9, 9)
	var lt: float = fmod(t, 5.0)
	var word: String = _lang_word("JOGO", "GAME")
	var flip: float = _ease(_phase(lt, 2.0, 0.4))
	var skip := _cells_of(2, 4, word.length(), true)
	for k in range(1, 5):
		skip[Vector2i(3, 4 + k)] = true
		skip[Vector2i(3, 4 - k)] = true
	_base_grid(skip)
	_word(2, 4, word, true, GOLD_WORD, GOLD_SIDE)
	_tile(3, 4, CREAM, SIDE_ACTIVE, word[1], 0.06)
	for k in range(1, 5):
		var down_alpha: float = 1.0 - _ease(_phase(lt, 2.0 + float(4 - k) * 0.04, 0.2))
		var up_alpha: float = _ease(_phase(lt, 2.0 + float(k) * 0.05, 0.25))
		var down_top: Color = BASE.lerp(PREVIEW, down_alpha)
		var down_skirt: Color = SIDE_EMPTY.lerp(SIDE_ACTIVE, down_alpha)
		var up_top: Color = BASE.lerp(PREVIEW, up_alpha)
		var up_skirt: Color = SIDE_EMPTY.lerp(SIDE_ACTIVE, up_alpha)
		if k == 1:
			# O primeiro bloco do lado nao escolhido vira o bloco oliva de troca.
			down_top = OLIVE.lerp(PREVIEW, down_alpha) if lt > 2.0 else PREVIEW
			up_top = OLIVE.lerp(PREVIEW, up_alpha) if lt > 2.0 else OLIVE
			up_skirt = SIDE_PREVIEW.lerp(SIDE_ACTIVE, up_alpha) if lt > 2.0 else SIDE_PREVIEW
		_tile(3, 4 + k, down_top, down_skirt)
		_tile(3, 4 - k, up_top, up_skirt)
	if lt > 1.0 and lt < 2.5:
		_finger(3, 3, _phase(lt, 1.6, 0.5))

func _scene_type() -> void:
	_layout(9, 9)
	var lt: float = fmod(t, 5.0)
	var word: String = _lang_word("JOGO", "GAME")
	var answer: String = _lang_word("OLHAR", "AGENT")
	var skip := _cells_of(2, 2, word.length(), true)
	for k in range(answer.length()):
		skip[Vector2i(3, 2 + k)] = true
	_base_grid(skip)
	_word(2, 2, word, true, GOLD_WORD, GOLD_SIDE)
	var typed: int = clampi(int((lt - 0.4) / 0.38) + 1, 1, answer.length())
	var done: bool = lt > 0.4 + 0.38 * float(answer.length())
	for k in range(answer.length()):
		var top: Color = CREAM if k < typed else PREVIEW
		var skirt: Color = SIDE_ACTIVE
		var letter: String = answer[k] if k < typed else ""
		if done:
			var g: float = 1.0 - _phase(lt, 0.4 + 0.38 * float(answer.length()) + float(k) * 0.03, 0.6)
			top = GOLD_WORD.lerp(GREEN, g * 0.94)
			skirt = GOLD_SIDE.lerp(GREEN.darkened(0.32), g)
			letter = answer[k]
		_tile(3, 2 + k, top, skirt, letter, 0.05 if k == typed and not done else 0.0)
	if done:
		_text(Vector2(size.x * 0.5, origin.y + cell * 8.6), "+100", int(cell * 0.6), GREEN)

func _scene_cross() -> void:
	_layout(9, 8)
	var lt: float = fmod(t, 5.0)
	var a: String = _lang_word("PRATO", "PLATE")
	var b: String = _lang_word("SAPO", "BEAR")
	var c: String = _lang_word("ROSA", "TREE")
	# Palavra A horizontal (linha 1), B vertical a partir da coluna 6, C cruza as duas.
	_base_grid({})
	_word(1, 1, a, true, SOLVED, SIDE_SOLVED)
	_word(3, 1, a.substr(2, 1) + b.substr(1), false, SOLVED, SIDE_SOLVED)
	var vertical: String = a.substr(2, 1) + b.substr(1)
	var row: int = 1 + 2
	var crossing_letter: String = vertical[2] if vertical.length() > 2 else "A"
	var cword: String = crossing_letter + c.substr(1)
	var reveal: int = clampi(int((lt - 0.5) / 0.3) + 1, 0, cword.length())
	var flash: float = 1.0 - _phase(lt, 0.5 + 0.3 * cword.length(), 0.8)
	for k in range(cword.length()):
		var x: int = 3 + k
		var shown: bool = k < reveal
		var top: Color = PREVIEW
		if shown:
			top = CREAM if lt < 0.5 + 0.3 * cword.length() else GOLD_WORD.lerp(GREEN, flash * 0.94)
		_tile(x, row, top, SIDE_ACTIVE, cword[k] if shown or k == 0 else "")
	if lt > 0.5 + 0.3 * cword.length():
		var rise: float = _phase(lt, 0.5 + 0.3 * cword.length(), 1.2)
		_text(_pos(5.5, 5.5 - rise), "+75 COMBO", int(cell * 0.5), Color(GOLD, 1.0 - rise * 0.6))

func _scene_exit() -> void:
	_layout(11, 9)
	var lt: float = fmod(t, 6.0)
	var center := Vector2(5, 4)
	var radius1: float = 2.6
	var radius2: float = 4.4
	var press: float = _phase(lt, 1.4, 0.3)
	var opened: float = _phase(lt, 2.0, 1.6)
	for y in range(rows):
		for x in range(cols):
			var d: float = Vector2(x, y).distance_to(center)
			var in1: bool = Vector2(x, y).distance_to(Vector2(3, 4)) <= radius1
			var in2: bool = d <= radius2
			if not in1 and not in2:
				continue
			var alpha: float = 1.0
			var lift: float = 0.0
			if not in1:
				var e: float = _phase(opened, d * 0.08, 0.4)
				if e <= 0.0:
					continue
				alpha = e
				lift = (1.0 - e) * -0.5 + sin(e * PI) * 0.12
			_tile(x, y, BASE, SIDE_EMPTY, "", lift, alpha)
	var word: String = _lang_word("PORTA", "DOORS")
	var exit_x: int = 5
	for i in range(word.length()):
		var x: int = 1 + i
		var g: float = _ease(_phase(lt, 1.0 + absf(x - exit_x) * 0.15, 0.3))
		var top: Color = GOLD_WORD.lerp(GREEN, g)
		_tile(x, 4, top, GOLD_SIDE.lerp(SIDE_EXIT, g), word[i], -press * 0.1 if x == exit_x else 0.0)
	if lt < 1.0:
		_tile(exit_x, 4, EXIT, SIDE_EXIT, "", -0.12)

func _scene_trail() -> void:
	_layout(15, 11)
	var lt: float = fmod(t, 6.0)
	var circles: Array = [[Vector2(3, 7), 2.2, 0.0], [Vector2(6, 5), 3.0, 1.2], [Vector2(10, 4), 3.8, 2.4]]
	var drawn: Dictionary = {}
	for ci in range(circles.size()):
		var spec: Array = circles[ci]
		var appear: float = _phase(lt, float(spec[2]), 1.0)
		if appear <= 0.0:
			continue
		for y in range(rows):
			for x in range(cols):
				var key := Vector2i(x, y)
				if drawn.has(key):
					continue
				var d: float = Vector2(x, y).distance_to(spec[0])
				if d > float(spec[1]):
					continue
				var e: float = _phase(appear, d * 0.12, 0.45)
				if e <= 0.0:
					continue
				drawn[key] = true
				_tile(x, y, BASE, SIDE_EMPTY, "", (1.0 - e) * -0.4, e)
	var path: Array = [Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 7), Vector2i(5, 7), Vector2i(5, 6), Vector2i(5, 5), Vector2i(6, 5), Vector2i(7, 5), Vector2i(8, 5), Vector2i(8, 4), Vector2i(9, 4), Vector2i(10, 4), Vector2i(11, 4), Vector2i(12, 4)]
	var shown: int = int(lt / 4.0 * path.size())
	for i in range(mini(shown, path.size())):
		var p: Vector2i = path[i]
		if drawn.has(p):
			_tile(p.x, p.y, SOLVED if i < path.size() - 4 else GOLD_WORD, SIDE_SOLVED if i < path.size() - 4 else GOLD_SIDE)

func _scene_pickups() -> void:
	_layout(9, 5)
	var lt: float = fmod(t, 5.0)
	var kinds: Array = ["crown", "coin", "energy", "time", "vision", "hint", "scroll"]
	var tops: Array = [GOLD, GOLD, Color("#79bac8"), Color("#79bac8"), Color("#79bac8"), Color("#79bac8"), Color("#e3b27a")]
	var skirts: Array = [Color("#a58b50"), Color("#a58b50"), Color("#436d7c"), Color("#436d7c"), Color("#436d7c"), Color("#436d7c"), Color("#94653a")]
	_base_grid(_cells_of(1, 2, 7, true))
	var sweep: float = (lt - 0.6) / 0.35
	for i in range(kinds.size()):
		var collected: bool = sweep > float(i)
		var bob: float = sin(t * 3.0 + i) * 0.03
		if collected:
			var f: float = 1.0 - _phase(sweep, float(i), 1.5)
			_tile(1 + i, 2, GOLD_WORD.lerp(GREEN, f * 0.9), GOLD_SIDE, "", 0.0)
			if f > 0.0:
				_icon(1 + i, 2, kinds[i], Color(1, 1, 1, f), 0.2 + (1.0 - f) * 0.6)
		else:
			_tile(1 + i, 2, tops[i], skirts[i], "", bob)
			_icon(1 + i, 2, kinds[i], skirts[i], bob)

func _scene_enemy_jump() -> void:
	_layout(9, 7)
	var lt: float = fmod(t, 5.5)
	var word: String = _lang_word("NUVEM", "CLOUD")
	_base_grid(_cells_of(2, 4, word.length(), true))
	var slam: float = 2.4
	var red: float = _ease(_phase(lt, slam, 0.25))
	var fade: float = _ease(_phase(lt, slam + 0.7, 0.6))
	for i in range(word.length()):
		var shake: float = sin(lt * 60.0) * 0.03 if lt > slam and lt < slam + 0.5 else 0.0
		var top: Color = SOLVED.lerp(DANGER, red).lerp(BASE, fade)
		var skirt: Color = SIDE_SOLVED.lerp(DANGER.darkened(0.3), red).lerp(SIDE_EMPTY, fade)
		var dip: float = -sin(_phase(lt, slam + absf(i - 2) * 0.05, 0.5) * PI) * 0.12
		_tile(2 + i + shake, 4, top, skirt, word[i] if fade < 0.95 else "", dip, 1.0)
	# Inimigo: dois passos curtos e depois o pulo sobre a palavra.
	var ex: float = 4.0
	var ey: float = 1.0
	var hover: float = 0.4 + sin(t * 3.0) * 0.06
	var squash: float = 1.0
	if lt < 0.6:
		ey = 1.0
	elif lt < 1.0:
		ey = lerpf(1.0, 2.0, _ease(_phase(lt, 0.6, 0.4)))
		hover += sin(_phase(lt, 0.6, 0.4) * PI) * 0.3
	elif lt < 1.6:
		ey = 2.0
		squash = 1.0 - 0.4 * sin(_phase(lt, 1.2, 0.4) * PI)
	elif lt < slam:
		var k: float = _phase(lt, 1.6, slam - 1.6)
		ey = lerpf(2.0, 4.0, k)
		hover = 0.4 + sin(k * PI) * 2.0 - k * 0.25
	else:
		ey = 4.0
		hover = 0.15
		squash = lerpf(0.5, 1.0, _phase(lt, slam, 0.25))
		if lt > slam + 1.0:
			var gone: float = _phase(lt, slam + 1.0, 0.4)
			if gone >= 1.0:
				return
			_enemy(ex, ey, hover, RED, squash, "", 1.0 - gone)
			return
	_enemy(ex, ey, hover, RED, squash)

func _scene_enemy_types() -> void:
	_layout(8, 8)
	_base_grid()
	var lt: float = fmod(t, 4.0)
	# Cacador: um passo por vez.
	_enemy(0.5 + floorf(lt) * 0.5, 0.6, 0.35 + sin(t * 3.0) * 0.06, Color("#e97d9c"))
	_text(_pos(4, 1.85), _lang_word("CAÇADOR", "SEEKER"), int(cell * 0.32), TEXT)
	# Cacador de letra.
	var target_x: float = lerpf(0.5, 5.5, _ease(fmod(lt, 2.0) / 2.0))
	_tile(6, 2.4, SOLVED, SIDE_SOLVED, "A")
	_enemy(target_x * 0.9, 2.4, 0.35 + sin(t * 3.0 + 1.0) * 0.06, Color("#c94f6f"), 1.0, "A")
	_text(_pos(4, 3.65), _lang_word("CAÇADOR DE LETRA", "LETTER HUNTER"), int(cell * 0.32), TEXT)
	# Ziguezague: passos alternados.
	var zz: float = fmod(t * 2.0, 6.0)
	var zx: float = 0.5 + zz
	var zy: float = 4.2 + (0.5 if int(zz) % 2 == 0 else 0.0)
	_enemy(minf(zx, 6.5), zy, 0.3 + sin(t * 6.0) * 0.08, Color("#ff9db3"), 1.0, "", 0.8)
	_text(_pos(4, 5.65), _lang_word("ZIGUEZAGUE", "ZIGZAGGER"), int(cell * 0.32), TEXT)
	# Saltador: carrega e salta 3 casas.
	var jt: float = fmod(t, 3.0)
	var jx: float = 0.5
	var jh: float = 0.35
	var sq: float = 1.0
	if jt < 1.2:
		sq = 1.0 - 0.35 * _ease(jt / 1.2)
	elif jt < 2.0:
		var k: float = (jt - 1.2) / 0.8
		jx = lerpf(0.5, 3.5, k)
		jh = 0.35 + sin(k * PI) * 1.6
	else:
		jx = 3.5
	_enemy(jx, 6.3, jh, Color("#b84a8a"), sq, "", 0.9)
	_text(_pos(4, 7.75), _lang_word("SALTADOR", "JUMPER"), int(cell * 0.32), TEXT)

func _scene_scroll() -> void:
	_layout(9, 8)
	var lt: float = fmod(t, 6.0)
	_base_grid(_cells_of(1, 5, 7, true))
	var word: String = _lang_word("FAROL", "TOWER")
	var collected: int = clampi(int((lt - 0.8) / 1.2) + 1, 0, 3)
	for i in range(7):
		var x: int = 1 + i
		var is_scroll: bool = x == 2 or x == 4 or x == 6
		var scroll_index: int = [2, 4, 6].find(x)
		if is_scroll and scroll_index >= collected:
			_tile(x, 5, Color("#e3b27a"), Color("#94653a"), "", sin(t * 3.0 + x) * 0.03)
			_icon(x, 5, "scroll", Color("#94653a"))
		else:
			_tile(x, 5, SOLVED, SIDE_SOLVED)
	# Slot da HUD.
	var slot := Rect2(_pos(0.3, 0.6), Vector2(cell * 8.4, cell * 2.6))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.42, 0.30, 0.17, 0.85)
	box.border_color = Color("#e3b27a")
	box.set_border_width_all(2)
	box.set_corner_radius_all(int(cell * 0.3))
	draw_style_box(box, slot)
	var tex: Texture2D = icons.get("scroll")
	if tex != null:
		draw_texture_rect(tex, Rect2(slot.position + Vector2(cell * 0.3, cell * 0.8), Vector2(cell, cell)), false, Color("#ffe2bd"))
	var clue: String = _lang_word("Torre com luz para navios", "Tall building with a view")
	var pattern: String = ""
	for i in range(word.length()):
		var show: bool = (i == 0 and collected >= 2) or (i == word.length() - 1 and collected >= 3)
		pattern += (word[i] if show else "_") + " "
	var fs: int = int(cell * 0.36)
	if collected >= 1:
		_text(slot.position + Vector2(cell * 1.6, cell * 1.0), clue, fs, Color("#ffe9cf"), false)
		_text(slot.position + Vector2(cell * 1.6, cell * 1.9), pattern, int(cell * 0.5), GOLD, false)
	else:
		_text(slot.position + Vector2(cell * 1.6, cell * 1.4), _lang_word("Colete pergaminhos...", "Collect scrolls..."), fs, Color("#ffe9cf"), false)
	for k in range(3):
		var pip := Rect2(slot.position + Vector2(slot.size.x - cell * (1.1 - k * 0.32), cell * 0.4), Vector2(cell * 0.22, cell * 0.4))
		draw_rect(pip, Color("#e3b27a") if k < collected else Color(1, 1, 1, 0.18))

func _scene_time() -> void:
	_layout(10, 7)
	var lt: float = fmod(t, 6.0)
	var half: float = size.x * 0.5
	var up: int = int(lt * 10.0)
	var down: int = maxi(0, 60 - int(lt * 10.0))
	var fs: int = int(cell * 0.55)
	_text(Vector2(half * 0.5, origin.y + cell * 1.0), _lang_word("DIÁRIO", "DAILY"), int(cell * 0.45), GOLD)
	_text(Vector2(half * 1.5, origin.y + cell * 1.0), _lang_word("INFINITO", "ENDLESS"), int(cell * 0.45), GOLD)
	_text(Vector2(half * 0.5, origin.y + cell * 2.4), "%d:%02d" % [up / 60, up % 60], int(cell * 0.9), TEXT)
	_text(Vector2(half * 1.5, origin.y + cell * 2.4), "%d:%02d" % [down / 60, down % 60], int(cell * 0.9), RED if down < 20 else TEXT)
	_text(Vector2(half * 0.5, origin.y + cell * 3.4), "%d pts" % (3000 - up * 4), fs, SOLVED)
	_text(Vector2(half * 1.5, origin.y + cell * 3.4), "+12s", fs, Color("#79bac8"))
	var energy_left: int = 10 - int(lt / 0.6)
	for i in range(10):
		var on: bool = i < energy_left
		_tile(i, 5, Color("#79bac8") if on else BASE, Color("#436d7c") if on else SIDE_EMPTY)
		_icon(i, 5, "energy", Color("#436d7c") if on else Color(1, 1, 1, 0.15))

func _scene_share() -> void:
	_layout(9, 8)
	var lt: float = fmod(t, 5.0)
	var card := Rect2(_pos(0.4, 0.2), Vector2(cell * 8.2, cell * 7.4))
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#252b40")
	box.border_color = Color("#7886ad")
	box.set_border_width_all(2)
	box.set_corner_radius_all(int(cell * 0.35))
	draw_style_box(box, card)
	_text(Vector2(size.x * 0.5, card.position.y + cell * 0.9), "Across Words #42", int(cell * 0.5), GOLD)
	for i in range(5):
		var x: float = 1.0 + i * 1.45
		var appear: float = _phase(lt, 0.3 + i * 0.25, 0.3)
		var color: Color = GREEN if i < 3 else (RED if i == 3 else Color("#2e3342"))
		if appear > 0.0:
			_tile(x, 2.0, color, color.darkened(0.4), str(i + 1), (1.0 - appear) * 0.3, appear)
	var stats_text: Array = [["4/5", _lang_word("etapa", "stage")], ["2 310", _lang_word("pontos", "points")], ["14", _lang_word("palavras", "words")]]
	for i in range(3):
		var p := Vector2(card.position.x + cell * (1.4 + i * 2.7), card.position.y + cell * 4.3)
		_text(p, String(stats_text[i][0]), int(cell * 0.6), TEXT)
		_text(p + Vector2(0, cell * 0.55), String(stats_text[i][1]), int(cell * 0.32), Color("#bfc8e8"))
	var pulse: float = 1.0 + sin(t * 5.0) * 0.03
	var btn := Rect2(Vector2(size.x * 0.5 - cell * 2.6 * pulse, card.position.y + cell * 5.6), Vector2(cell * 5.2 * pulse, cell * 1.1))
	var bbox := StyleBoxFlat.new()
	bbox.bg_color = GREEN
	bbox.set_corner_radius_all(int(cell * 0.25))
	bbox.border_color = Color("#2d6b24")
	bbox.border_width_bottom = 4
	draw_style_box(bbox, btn)
	_text(btn.get_center() + Vector2(0, cell * 0.18), _lang_word("COMPARTILHAR", "SHARE"), int(cell * 0.42), Color("#15301a"))
