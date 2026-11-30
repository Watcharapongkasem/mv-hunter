extends Node2D
## One hero, monster or pet. Godot's Y-sort puts it in front of / behind the others.

var kind = 'mon' # hero | mon | pet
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
	_sync()

func _src() -> Dictionary:
	if kind == 'hero':
		return W.H
	if kind == 'pet':
		return W.H.pet if W.H.pet != null else {}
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
		queue_free()
		return
	if kind == 'pet':
		visible = W.S.pet != null and W.H.pet != null
		if not visible:
			return
	_sync()
	_tint()
	if kind == 'hero':
		queue_redraw()
	elif _on_screen() and _anim_due():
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
			Art.hero(p, W.H, W.S, W.T, W.dead_t > 0, _is_behind(W.H.x, W.H.y))
		'pet':
			Art.pet(p, W.S.pet, W.H.pet.face, W.T)
		_:
			if fly:
				p.translate(0, -16)
			Art.monster(p, m, W.S, W.T, not fly and _is_behind(m.x, m.y))
	p.end()
	W.perf_add('draw_' + kind, Time.get_ticks_usec() - t0)

## hit flash = brighter, behind a building or knocked out = see-through
func _tint() -> void:
	var a = 1.0
	var flash = false
	if kind == 'hero':
		a = .7 if W.dead_t > 0 else .6 if _is_behind(W.H.x, W.H.y) else 1.0
		flash = W.H.flash > 0
	elif kind == 'mon':
		a = .55 if not fly and _is_behind(m.x, m.y) else 1.0
		flash = m.flash > 0
	var k = 2.4 if flash else 1.0
	modulate = Color(k, k, k, a)
