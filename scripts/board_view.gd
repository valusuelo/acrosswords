extends Node3D
## Renderizador do tabuleiro.
##
## Todos os blocos visiveis sao desenhados por UM unico MultiMeshInstance3D
## (uma chamada de desenho). Cada bloco guarda a cor do topo, a cor da saia,
## a altura e tres canais de animacao independentes:
##   * transicao: cor/altura atual -> cor/altura alvo, com atraso (ondas);
##   * flash: sobreposicao temporaria (acerto verde, erro vermelho...);
##   * ripple: oscilacao vertical que se propaga (portal, ataque, menu).
## Somente blocos em animacao sao reescritos a cada quadro.

const GAP := 1.02
const ROW_GAP := 1.12
const FLOATS := 20 # 12 (transform) + 4 (cor do topo) + 4 (cor da saia)
const LETTER_Y := 0.16

class Tile:
	var cell: Vector2i
	var slot: int = -1
	var top: Color
	var skirt: Color
	var h: float = 0.0
	var scale: float = 1.0
	var to_top: Color
	var to_skirt: Color
	var to_h: float = 0.0
	var from_top: Color
	var from_skirt: Color
	var from_h: float = 0.0
	var t0: float = 0.0
	var dur: float = 0.0
	var bump: float = 0.0
	var animating: bool = false
	var emerging: bool = false
	var flash_color: Color
	var flash_t0: float = 0.0
	var flash_dur: float = 0.0
	var flash_hold: bool = false
	var flashing: bool = false
	var ripple_t0: float = 0.0
	var ripple_amp: float = 0.0
	var rippling: bool = false
	var pulse: bool = false
	var ghost: bool = false
	var ghost_t0: float = 0.0
	var ghost_dur: float = 1.0
	var ghost_from: float = 0.0
	var letter: String = ""
	var label: Label3D
	var icon: String = ""
	var sprite: Sprite3D
	var shown_top: Color
	var shown_skirt: Color
	var shown_h: float = 0.0

var time: float = 0.0
var tiles: Dictionary = {} # Vector2i -> Tile
var slots: Array = [] # Tile por slot (inclui blocos caindo)
var active: Dictionary = {} # Tile -> true (precisam de atualizacao por quadro)
var mm: MultiMesh
var mmi: MultiMeshInstance3D
var buf: PackedFloat32Array = PackedFloat32Array()
var buf_dirty: bool = false
var font: Font
var label_pool: Array[Label3D] = []
var sprite_pool: Array[Sprite3D] = []
var icon_textures: Dictionary = {}
var default_top: Color = Color("#4f5772")
var default_skirt: Color = Color("#30374d")

const ICON_PATHS := {
	"coin": "res://assets/icons/coin.svg",
	"energy": "res://assets/icons/energy.svg",
	"time": "res://assets/icons/time.svg",
	"crown": "res://assets/icons/crown.svg",
	"vision": "res://assets/icons/vision.svg",
	"hint": "res://assets/icons/hint.svg",
	"scroll": "res://assets/icons/scroll.svg",
}

const TILE_SHADER := """
shader_type spatial;
render_mode cull_disabled;
varying vec4 v_top;
varying vec4 v_skirt;
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + vec3(0.055)) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
void vertex() {
	v_top = COLOR;
	v_skirt = INSTANCE_CUSTOM;
}
void fragment() {
	vec3 top = v_top.rgb * (1.0 - 0.22 * UV.x);
	ALBEDO = mix(top, v_skirt.rgb, UV.y);
	ROUGHNESS = 0.75;
}
"""

func setup(game_font: Font) -> void:
	font = game_font
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _build_tile_mesh()
	mm.instance_count = 0
	mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = TILE_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	mmi.material_override = material
	# O conteudo muda o tempo todo; evita recortes por AABB desatualizada.
	mmi.custom_aabb = AABB(Vector3(-100000, -50, -100000), Vector3(200000, 100, 200000))
	add_child(mmi)
	_ensure_capacity(1024)
	for kind in ICON_PATHS.keys():
		var tex: Texture2D = load(String(ICON_PATHS[kind])) as Texture2D
		if tex != null:
			icon_textures[kind] = tex

# ---------------------------------------------------------------------------
# Malha: bloco arredondado + saia mais estreita, num unico ArrayMesh.
# UV.x = 1 nas laterais do bloco (topo escurecido 22%), UV.y = 1 na saia.
# ---------------------------------------------------------------------------
func _outline(half_w: float, half_d: float, radius: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var corners: Array[Vector2] = [
		Vector2(half_w - radius, -half_d + radius), Vector2(half_w - radius, half_d - radius),
		Vector2(-half_w + radius, half_d - radius), Vector2(-half_w + radius, -half_d + radius)
	]
	for corner in range(4):
		for segment in range(6):
			var angle: float = -PI * 0.5 + float(corner) * PI * 0.5 + float(segment) * PI / 10.0
			result.append(corners[corner] + Vector2(cos(angle), sin(angle)) * radius)
	return result

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, uv: Vector2) -> void:
	for v in [a, b, c]:
		st.set_normal(n)
		st.set_uv(uv)
		st.add_vertex(v)

func _add_block(st: SurfaceTool, width: float, depth: float, height: float, radius: float, y_offset: float, top_uv: Vector2, side_uv: Vector2) -> void:
	var outer: Array[Vector2] = _outline(width * 0.5, depth * 0.5, radius)
	var inset: float = 0.025
	var inner: Array[Vector2] = _outline(width * 0.5 - inset, depth * 0.5 - inset, radius - inset)
	var top_y: float = height * 0.5 + y_offset
	var edge_y: float = top_y - 0.03
	var bottom_y: float = -height * 0.5 + y_offset
	for i in range(outer.size()):
		var j: int = (i + 1) % outer.size()
		var a: Vector2 = outer[i]
		var b: Vector2 = outer[j]
		var ia: Vector2 = inner[i]
		var ib: Vector2 = inner[j]
		_tri(st, Vector3(0.0, top_y, 0.0), Vector3(ib.x, top_y, ib.y), Vector3(ia.x, top_y, ia.y), Vector3.UP, top_uv)
		var tangent: Vector2 = b - a
		var side_normal := Vector3(tangent.y, 0.0, -tangent.x).normalized()
		var bevel_normal := (Vector3.UP + side_normal * 0.5).normalized()
		_tri(st, Vector3(ia.x, top_y, ia.y), Vector3(ib.x, top_y, ib.y), Vector3(a.x, edge_y, a.y), bevel_normal, top_uv)
		_tri(st, Vector3(a.x, edge_y, a.y), Vector3(ib.x, top_y, ib.y), Vector3(b.x, edge_y, b.y), bevel_normal, top_uv)
		_tri(st, Vector3(a.x, edge_y, a.y), Vector3(b.x, edge_y, b.y), Vector3(a.x, bottom_y, a.y), side_normal, side_uv)
		_tri(st, Vector3(a.x, bottom_y, a.y), Vector3(b.x, edge_y, b.y), Vector3(b.x, bottom_y, b.y), side_normal, side_uv)

func _build_tile_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_block(st, 0.94, 1.00, 0.20, 0.105, 0.0, Vector2(0, 0), Vector2(1, 0))
	_add_block(st, 0.88, 0.94, 0.32, 0.085, -0.16, Vector2(0, 1), Vector2(0, 1))
	return st.commit()

# ---------------------------------------------------------------------------
# Slots do MultiMesh
# ---------------------------------------------------------------------------
func _ensure_capacity(count: int) -> void:
	if mm.instance_count >= count:
		return
	var new_count: int = maxi(count, mm.instance_count * 2)
	var old_visible: int = slots.size()
	mm.instance_count = new_count
	buf.resize(new_count * FLOATS)
	for i in range(new_count * FLOATS):
		if i >= old_visible * FLOATS:
			buf[i] = 0.0
	for tile in slots:
		_write(tile)
	mm.visible_instance_count = slots.size()
	buf_dirty = true

func _write(tile: Tile) -> void:
	var o: int = tile.slot * FLOATS
	var s: float = tile.scale
	var x: float = float(tile.cell.x) * GAP
	var z: float = float(tile.cell.y) * ROW_GAP
	buf[o] = s; buf[o + 1] = 0.0; buf[o + 2] = 0.0; buf[o + 3] = x
	buf[o + 4] = 0.0; buf[o + 5] = s; buf[o + 6] = 0.0; buf[o + 7] = tile.shown_h
	buf[o + 8] = 0.0; buf[o + 9] = 0.0; buf[o + 10] = s; buf[o + 11] = z
	var c: Color = tile.shown_top
	buf[o + 12] = c.r; buf[o + 13] = c.g; buf[o + 14] = c.b; buf[o + 15] = 1.0
	var k: Color = tile.shown_skirt
	buf[o + 16] = k.r; buf[o + 17] = k.g; buf[o + 18] = k.b; buf[o + 19] = 1.0
	buf_dirty = true

func _add_slot(tile: Tile) -> void:
	_ensure_capacity(slots.size() + 1)
	tile.slot = slots.size()
	slots.append(tile)
	mm.visible_instance_count = slots.size()
	_write(tile)

func _remove_slot(tile: Tile) -> void:
	var index: int = tile.slot
	if index < 0:
		return
	var last: Tile = slots.back()
	slots.pop_back()
	if last != tile:
		slots[index] = last
		last.slot = index
		_write(last)
	tile.slot = -1
	mm.visible_instance_count = slots.size()
	buf_dirty = true

# ---------------------------------------------------------------------------
# API publica
# ---------------------------------------------------------------------------
func has(cell: Vector2i) -> bool:
	return tiles.has(cell)

func get_tile(cell: Vector2i) -> Tile:
	return tiles.get(cell, null)

func cells() -> Array:
	return tiles.keys()

## Cria um bloco. Com emerge_delay >= 0 ele nasce no abismo e sobe em onda.
func create(cell: Vector2i, top: Color, skirt: Color, height: float = 0.0, emerge_delay: float = -1.0, emerge_from: float = -2.6, emerge_dur: float = 1.05) -> Tile:
	if tiles.has(cell):
		return tiles[cell]
	var tile := Tile.new()
	tile.cell = cell
	tile.top = top
	tile.skirt = skirt
	tile.to_top = top
	tile.to_skirt = skirt
	tile.h = height
	tile.to_h = height
	tile.shown_top = top
	tile.shown_skirt = skirt
	tile.shown_h = height
	tiles[cell] = tile
	if emerge_delay >= 0.0:
		tile.h = emerge_from
		tile.shown_h = emerge_from
		tile.from_top = top
		tile.from_skirt = skirt
		tile.from_h = emerge_from
		tile.t0 = time + emerge_delay
		tile.dur = emerge_dur
		tile.bump = 0.12
		tile.animating = true
		tile.emerging = true
		active[tile] = true
	_add_slot(tile)
	return tile

## Remove um bloco. Com fall=true ele afunda no abismo antes de sumir.
func remove(cell: Vector2i, fall: bool = false, delay: float = 0.0, duration: float = 0.9) -> void:
	var tile: Tile = tiles.get(cell, null)
	if tile == null:
		return
	tiles.erase(cell)
	if not fall:
		_free_tile(tile)
		return
	tile.ghost = true
	tile.ghost_t0 = time + delay
	tile.ghost_dur = duration
	tile.ghost_from = tile.shown_h
	tile.animating = false
	tile.rippling = false
	tile.pulse = false
	active[tile] = true

func _free_tile(tile: Tile) -> void:
	_release_label(tile)
	_release_sprite(tile)
	active.erase(tile)
	_remove_slot(tile)

func clear_all(fall: bool = false, origin: Vector2i = Vector2i.ZERO, step: float = 0.03) -> void:
	for cell in tiles.keys():
		var d: float = float(absi(cell.x - origin.x) + absi(cell.y - origin.y))
		remove(cell, fall, minf(1.2, d * step), 0.7)

## Define a aparencia alvo. A troca acontece com transicao suave.
func set_target(cell: Vector2i, top: Color, skirt: Color, height: float, delay: float = 0.0, duration: float = 0.18, bump: float = 0.0, force: bool = false) -> void:
	var tile: Tile = tiles.get(cell, null)
	if tile == null:
		return
	if not force and tile.to_top == top and tile.to_skirt == skirt and is_equal_approx(tile.to_h, height):
		return
	if tile.emerging and tile.animating:
		# Bloco ainda subindo do abismo: so troca o destino, sem reiniciar a onda.
		tile.to_top = top
		tile.to_skirt = skirt
		tile.to_h = height
		if time < tile.t0:
			tile.from_top = top
			tile.from_skirt = skirt
			tile.top = top
			tile.skirt = skirt
		return
	var instant: bool = duration <= 0.0 and delay <= 0.0
	tile.from_top = tile.top
	tile.from_skirt = tile.skirt
	tile.from_h = tile.h
	tile.to_top = top
	tile.to_skirt = skirt
	tile.to_h = height
	if instant:
		tile.top = top
		tile.skirt = skirt
		tile.h = height
		tile.animating = false
		_refresh_shown(tile)
		return
	tile.t0 = time + delay
	tile.dur = maxf(0.01, duration)
	tile.bump = bump
	tile.animating = true
	active[tile] = true

## Sobrepoe uma cor temporaria. hold=true mantem a cor ate novo flash/clear.
func flash(cell: Vector2i, color: Color, delay: float = 0.0, duration: float = 0.40, hold: bool = false) -> void:
	var tile: Tile = tiles.get(cell, null)
	if tile == null:
		return
	tile.flash_color = color
	tile.flash_t0 = time + delay
	tile.flash_dur = duration
	tile.flash_hold = hold
	tile.flashing = true
	active[tile] = true

func clear_flash(cell: Vector2i) -> void:
	var tile: Tile = tiles.get(cell, null)
	if tile == null:
		return
	tile.flashing = false
	tile.flash_hold = false
	active[tile] = true

## Oscilacao vertical; amp negativa afunda primeiro (botao pressionado).
func ripple(cell: Vector2i, delay: float, amp: float) -> void:
	var tile: Tile = tiles.get(cell, null)
	if tile == null:
		return
	tile.ripple_t0 = time + delay
	tile.ripple_amp = amp
	tile.rippling = true
	active[tile] = true

func ripple_area(center: Vector2i, radius: int, amp: float, step: float = 0.07) -> void:
	for cell in tiles.keys():
		var d: int = absi(cell.x - center.x) + absi(cell.y - center.y)
		if d <= radius:
			ripple(cell, float(d) * step, amp * (1.0 - float(d) / float(radius + 2)))

func set_pulse(cell: Vector2i, enabled: bool) -> void:
	var tile: Tile = tiles.get(cell, null)
	if tile == null or tile.pulse == enabled:
		return
	tile.pulse = enabled
	if enabled:
		active[tile] = true

func set_letter(cell: Vector2i, text: String, color: Color, fade_out: bool = false) -> void:
	var tile: Tile = tiles.get(cell, null)
	if tile == null:
		return
	if text.is_empty():
		if tile.label != null:
			if fade_out:
				var label: Label3D = tile.label
				tile.label = null
				tile.letter = ""
				var tw := label.create_tween()
				tw.tween_property(label, "modulate:a", 0.0, 0.45)
				tw.parallel().tween_property(label, "position:y", label.position.y + 0.35, 0.45)
				tw.tween_callback(func() -> void: _return_label(label))
			else:
				_release_label(tile)
		return
	if tile.label == null:
		tile.label = _take_label()
	tile.letter = text
	tile.label.text = text
	tile.label.modulate = color
	_place_label(tile)

func set_icon(cell: Vector2i, kind: String) -> void:
	var tile: Tile = tiles.get(cell, null)
	if tile == null:
		return
	if kind.is_empty() or not icon_textures.has(kind):
		_release_sprite(tile)
		tile.icon = ""
		return
	if tile.sprite == null:
		tile.sprite = _take_sprite()
	tile.icon = kind
	tile.sprite.texture = icon_textures[kind]
	tile.sprite.modulate = tile.shown_skirt
	_place_label(tile)

func displayed_top(cell: Vector2i) -> Color:
	var tile: Tile = tiles.get(cell, null)
	return tile.shown_top if tile != null else default_top

func world_position(cell: Vector2i) -> Vector3:
	var tile: Tile = tiles.get(cell, null)
	var h: float = tile.shown_h if tile != null else 0.0
	return Vector3(float(cell.x) * GAP, h, float(cell.y) * ROW_GAP)

# ---------------------------------------------------------------------------
# Pools de letras e icones (nenhum no e criado/destruido a cada troca)
# ---------------------------------------------------------------------------
func _take_label() -> Label3D:
	var label: Label3D
	if label_pool.is_empty():
		label = Label3D.new()
		label.font = font
		label.font_size = 78
		label.pixel_size = 0.006
		label.outline_size = 0
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		add_child(label)
	else:
		label = label_pool.pop_back()
	label.visible = true
	label.modulate.a = 1.0
	return label

func _return_label(label: Label3D) -> void:
	if not is_instance_valid(label):
		return
	label.visible = false
	label_pool.append(label)

func _release_label(tile: Tile) -> void:
	if tile.label != null:
		_return_label(tile.label)
		tile.label = null
	tile.letter = ""

func _take_sprite() -> Sprite3D:
	var sprite: Sprite3D
	if sprite_pool.is_empty():
		sprite = Sprite3D.new()
		sprite.pixel_size = 0.0035
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.no_depth_test = true
		sprite.shaded = false
		add_child(sprite)
	else:
		sprite = sprite_pool.pop_back()
	sprite.visible = true
	return sprite

func _release_sprite(tile: Tile) -> void:
	if tile.sprite != null:
		tile.sprite.visible = false
		sprite_pool.append(tile.sprite)
		tile.sprite = null

func _place_label(tile: Tile) -> void:
	var pos := Vector3(float(tile.cell.x) * GAP, tile.shown_h + LETTER_Y * tile.scale, float(tile.cell.y) * ROW_GAP)
	# Letras e icones desenham por cima de tudo (sem teste de profundidade),
	# entao somem sozinhos quando o bloco esta abaixo da mesa (afundando ou
	# ainda subindo do abismo).
	var hidden: float = 1.0 - clampf((tile.shown_h + 0.55) / 0.45, 0.0, 1.0)
	if tile.label != null:
		tile.label.position = pos
		tile.label.transparency = hidden
	if tile.sprite != null:
		tile.sprite.position = pos
		tile.sprite.modulate = tile.shown_skirt
		tile.sprite.transparency = hidden

# ---------------------------------------------------------------------------
# Atualizacao por quadro (somente blocos ativos)
# ---------------------------------------------------------------------------
static func _smooth(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)

func _refresh_shown(tile: Tile) -> void:
	var top: Color = tile.top
	var skirt: Color = tile.skirt
	var h: float = tile.h
	if tile.flashing:
		var strength: float = 0.0
		var local: float = time - tile.flash_t0
		if local >= 0.0:
			if tile.flash_hold:
				strength = _smooth(clampf(local / 0.23, 0.0, 1.0))
			else:
				var p: float = clampf(local / tile.flash_dur, 0.0, 1.0)
				strength = 0.94 * pow(1.0 - p, 1.75)
				if p >= 1.0:
					tile.flashing = false
		top = top.lerp(tile.flash_color, strength)
		skirt = skirt.lerp(tile.flash_color.darkened(0.32), strength)
	if tile.rippling:
		var rt: float = time - tile.ripple_t0
		if rt >= 0.0:
			if rt > 1.3:
				tile.rippling = false
			else:
				h += tile.ripple_amp * sin(rt * PI / 0.33) * exp(-rt * 3.2)
	if tile.pulse:
		h += sin(time * 2.0 + float(tile.cell.x) * 0.22 + float(tile.cell.y) * 0.19) * 0.008
	tile.shown_top = top
	tile.shown_skirt = skirt
	tile.shown_h = h
	if tile.slot >= 0:
		_write(tile)
	if tile.label != null or tile.sprite != null:
		_place_label(tile)

func process_frame(delta: float) -> void:
	time += delta
	if active.is_empty():
		if buf_dirty:
			mm.buffer = buf
			buf_dirty = false
		return
	var finished: Array = []
	var to_free: Array = []
	for tile in active.keys():
		var t: Tile = tile
		if t.ghost:
			var gp: float = clampf((time - t.ghost_t0) / t.ghost_dur, 0.0, 1.0)
			var ge: float = gp * gp
			t.shown_h = lerpf(t.ghost_from, -3.2, ge)
			t.scale = lerpf(1.0, 0.82, ge)
			if t.slot >= 0:
				_write(t)
			if t.label != null or t.sprite != null:
				_place_label(t)
				if t.label != null:
					t.label.modulate.a = 1.0 - gp
			if gp >= 1.0:
				to_free.append(t)
			continue
		if t.animating:
			if time >= t.t0:
				var p: float = clampf((time - t.t0) / t.dur, 0.0, 1.0)
				var e: float = _smooth(p)
				t.top = t.from_top.lerp(t.to_top, e)
				t.skirt = t.from_skirt.lerp(t.to_skirt, e)
				t.h = lerpf(t.from_h, t.to_h, e) + sin(e * PI) * t.bump
				if p >= 1.0:
					t.animating = false
					t.emerging = false
					t.top = t.to_top
					t.skirt = t.to_skirt
					t.h = t.to_h
		_refresh_shown(t)
		if not t.animating and not t.flashing and not t.rippling and not t.pulse:
			finished.append(t)
	for t in finished:
		active.erase(t)
	for t in to_free:
		_free_tile(t)
	if buf_dirty:
		mm.buffer = buf
		buf_dirty = false
