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
	if kind == 'hero' or _on_screen():
		queue_redraw()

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
	W.perf_add('draw_actors', Time.get_ticks_usec() - t0)
