extends Node2D
## One hero, monster or pet. Godot's Y-sort puts it in front of / behind the others.

var kind = 'mon' # hero | mon | pet
var m: Dictionary = {}
var p = Painter.new()
var fly = false

func setup(k: String, data := {}) -> void:
	kind = k
	m = data
	if kind == 'mon':
		fly = Data.MT[m.type].fly == 1
	_sync()

func _sync() -> void:
	var o: Dictionary
	if kind == 'hero':
		o = W.H
	elif kind == 'pet':
		o = W.H.pet if W.H.pet != null else {}
	else:
		o = m
	if o.is_empty():
		visible = false
		return
	visible = true
	# flyers sort a bit lower so they are drawn over walkers
	position = Vector2(o.x, o.y + (16 if fly else 0))

func _process(_dt: float) -> void:
	if kind == 'mon' and m.dead:
		queue_free()
		return
	if kind == 'pet':
		visible = W.S.pet != null and W.H.pet != null
		if not visible:
			return
	_sync()
	queue_redraw()

func _draw() -> void:
	p.begin(self)
	match kind:
		'hero':
			Art.hero(p, W.H, W.S, W.T, W.dead_t > 0, W.dun == null and W.nav.behind(W.H.x, W.H.y))
		'pet':
			Art.pet(p, W.S.pet, W.H.pet.face, W.T)
		_:
			if fly:
				p.translate(0, -16)
			Art.monster(p, m, W.S, W.T, not fly and W.dun == null and W.nav.behind(m.x, m.y))
