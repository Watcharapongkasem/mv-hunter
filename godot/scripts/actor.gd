extends Node2D
## One hero (m = {i = place in the party}), monster, pet or market NPC (m = {k}). Godot's Y-sort puts it in front of / behind the others.

var kind = 'mon' # hero | mon | pet | npc
var m: Dictionary = {}
var p = Painter.new()
var fly = false
var _behind = false
var _behind_cell = -1

func setup(k: String, data := {}) -> void:
	kind = k
	m = data
	if kind == 'mon':
		fly = Data.MT[m.type].fly == 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sync()

func _src() -> Dictionary:
	if kind == 'hero':
		if W.SOLO and m.i != W.lead:
			return {}
		return W.party[m.i] if m.i < W.party.size() else {}
	if kind == 'pet':
		return W.pet if W.pet != null else {}
	if kind == 'npc':
		return Data.NPCS[m.k] if W.in_market() else {}
	return m

func _sync() -> void:
	var o = _src()
	if o.is_empty():
		visible = false
		return
	visible = true
	# flyers sort a bit lower so they are drawn over walkers
	position = Vector2(o.x, o.y + (16 if fly else 0))

## only redraw what the camera can see
func _on_screen() -> bool:
	var cam = get_viewport().get_camera_2d()
	if cam == null:
		return true
	var half = get_viewport_rect().size / cam.zoom / 2 + Vector2(60, 80)
	var d = (position - cam.get_screen_center_position()).abs()
	return d.x < half.x and d.y < half.y

func _process(_dt: float) -> void:
	if kind == 'mon' and m.dead:
		_die(_dt)
		return
	if kind == 'pet':
		visible = W.S.pet != null and W.pet != null
		if not visible:
			return
	_sync()
	if not visible:
		return
	_tint()
	if kind == 'hero':
		if m.i == W.lead or (_on_screen() and _follower_due()):
			queue_redraw()
	elif _on_screen() and (m.get('lunge', 0.0) > 0 or _anim_due()): # attacks are short: every frame
		queue_redraw()

## A killed monster is already gone from the game; its node stays a moment to play the death.
## Monsters removed without being killed (leaving a map) still have HP and vanish at once.
func _die(dt: float) -> void:
	if m.hp > 0 or not _on_screen():
		queue_free()
		return
	var q: float = maxf(m.get('die', 0.0), 0.0) + dt / (Art.BOSS_DIE_T if m.type == 'boss' else Art.DIE_T)
	if q >= 1:
		queue_free()
		return
	m.die = q
	var k = 2.4 if q < .1 else 1.0
	modulate = Color(k, k, k, 1 - smoothstep(.6, 1.0, q))
	queue_redraw()

## Monsters and the pet still MOVE every frame (the node's position), but their body
## animation is redrawn at ANIM_HZ. That cuts most of the drawing work on phones.
## A hit (flash / HP change) redraws at once so feedback is never late.
const ANIM_HZ = 20.0
var _next_anim = randf() / ANIM_HZ # stagger so they do not all redraw on the same frame
var _seen_hp = -1.0
var _seen_flash = false
func _anim_due() -> bool:
	var now = W.T
	var hp = m.get('hp', 0.0)
	var flash = m.get('flash', 0.0) > 0
	if hp != _seen_hp or flash != _seen_flash or now >= _next_anim or now < _next_anim - 1:
		_seen_hp = hp
		_seen_flash = flash
		_next_anim = now + 1.0 / ANIM_HZ
		return true
	return false

## the selected hero is redrawn every frame; the other three at half rate, to spare phones
const FOLLOWER_HZ = 30.0
func _follower_due() -> bool:
	var now = W.T
	if now >= _next_anim or now < _next_anim - 1:
		_next_anim = now + 1.0 / FOLLOWER_HZ
		return true
	return false

## "is it standing behind a building?" only changes when it moves to another 8px cell
func _is_behind(x: float, y: float) -> bool:
	if W.dun != null:
		return false
	var cell = W.nav.cell_of(x, y)
	if cell != _behind_cell:
		_behind_cell = cell
		_behind = W.nav.behind(x, y)
	return _behind

func _draw() -> void:
	var t0 = Time.get_ticks_usec()
	p.begin(self)
	match kind:
		'hero':
			var h = _src()
			Art.hero(p, h, h.c, W.T, h.down > 0 or W.dead_t > 0, _is_behind(h.x, h.y), m.i == W.lead) # only the selected hero is labelled, so names do not pile up
			if m.i == W.lead: # a marker over the selected hero
				var y = -40.0 + sin(W.T * 5) * 1.5
				p.tri([[-4, y], [4, y], [0, y + 5]], '#ffe45c')
		'pet':
			Art.pet(p, W.S.pet, W.pet.face, W.T)
		'npc':
			Art.npc(p, m.k, W.T)
		_:
			if fly:
				p.translate(0, -16)
			Art.monster(p, m, {lv = G.plv()}, W.T, not fly and _is_behind(m.x, m.y))
	p.end()
	W.perf_add('draw_' + kind, Time.get_ticks_usec() - t0)

## hit flash = brighter, knocked out = see-through.
## Standing behind a building is handled by the see-through walls in main.gd.
func _tint() -> void:
	var a = 1.0
	var flash = false
	if kind == 'hero':
		var h = _src()
		a = .6 if h.down > 0 or W.dead_t > 0 else 1.0
		flash = h.flash > 0
	elif kind == 'mon':
		flash = m.flash > 0
	var k = 2.4 if flash else 1.0
	modulate = Color(k, k, k, a)
