class_name Nav
extends RefCounted
## Walkability grid + A* (port of js/03-pathfinding.js, using Godot's AStarGrid2D)

const CS := 8
const U := Vector2(1, -.16)
const V := Vector2(.24, .72)

var GW = int(ceil(Data.WW / float(CS)))
var GH = int(ceil(Data.WH / float(CS)))
var solid = PackedByteArray()
var out_grid = PackedByteArray()
var seen = PackedByteArray()
var main_cells = PackedInt32Array()
var near_memo = {}
var astar = AStarGrid2D.new()
var bld: Array = []

func _init() -> void:
	solid.resize(GW * GH)
	seen.resize(GW * GH)
	for o in Data.places():
		if o.h > 0:
			bld.append(o)
	for j in GH:
		for i in GW:
			var x = i * CS + CS / 2.0; var y = j * CS + CS / 2.0
			for o in bld:
				if in_foot(o, x, y, 2):
					solid[j * GW + i] = 1
					break
	out_grid = solid.duplicate()
	astar.region = Rect2i(0, 0, GW, GH)
	astar.cell_size = Vector2(CS, CS)
	astar.offset = Vector2(CS / 2.0, CS / 2.0)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	_apply()
	flood(Data.CORE.x, Data.CORE.y)

static func in_foot(o, x: float, y: float, m := 0.0) -> bool:
	var dx: float = x - o.x; var dy: float = y - o.y
	var det = U.x * V.y - U.y * V.x
	var a = (dx * V.y - dy * V.x) / det
	var b = (U.x * dy - U.y * dx) / det
	return abs(a) < o.w / 2 + m and abs(b) < o.d / 2 + m

func cell_of(x: float, y: float) -> int:
	return clampi(int(y / CS), 0, GH - 1) * GW + clampi(int(x / CS), 0, GW - 1)

func solid_at(x: float, y: float) -> bool:
	return solid[cell_of(x, y)] == 1

func centre(c: int) -> Vector2:
	return Vector2(c % GW * CS + CS / 2.0, int(c / GW) * CS + CS / 2.0)

func _apply() -> void:
	for j in GH:
		for i in GW:
			astar.set_point_solid(Vector2i(i, j), solid[j * GW + i] == 1)
	near_memo.clear()

func set_grid(g: PackedByteArray) -> void:
	solid = g.duplicate()
	_apply()

func outdoors() -> void:
	scene_on = false
	set_grid(out_grid)
	flood(Data.CORE.x, Data.CORE.y)

## true while a painted scene is the ground (no drawn buildings to hide behind)
var scene_on = false
var _scene_grids = {}

## the walkable grid of a painted scene: the picture's area, minus its blocked rects
func scene_grid(sc: Dictionary) -> PackedByteArray:
	if _scene_grids.has(sc.img):
		return _scene_grids[sc.img]
	var g = PackedByteArray()
	g.resize(GW * GH)
	g.fill(1)
	var k: float = sc.scale
	var area = Rect2(Vector2.ZERO, sc.px * k)
	var floors: Array = []
	for shape in sc.get('floor', []): # an indoor picture: only inside these shapes can you walk
		var pts = PackedVector2Array()
		for q in shape:
			pts.append(Vector2(q[0], q[1]) * k)
		floors.append(pts)
	for j in GH:
		for i in GW:
			var c = Vector2(i * CS + CS / 2.0, j * CS + CS / 2.0)
			var ok: bool = area.has_point(c)
			if ok and not floors.is_empty():
				ok = floors.any(func(pts): return Geometry2D.is_point_in_polygon(c, pts))
			if ok:
				g[j * GW + i] = 0
	for b in sc.get('block', []):
		var r = Rect2(b[0] * k, b[1] * k, b[2] * k, b[3] * k)
		for j in range(int(r.position.y / CS), int(ceil(r.end.y / CS))):
			for i in range(int(r.position.x / CS), int(ceil(r.end.x / CS))):
				if i >= 0 and j >= 0 and i < GW and j < GH:
					g[j * GW + i] = 1
	for shape in sc.get('poly', []):
		var pts = PackedVector2Array()
		for q in shape:
			pts.append(Vector2(q[0], q[1]) * k)
		for j in GH:
			for i in GW:
				if Geometry2D.is_point_in_polygon(Vector2(i * CS + CS / 2.0, j * CS + CS / 2.0), pts):
					g[j * GW + i] = 1
	_scene_grids[sc.img] = g
	return g

func use_scene(sc: Dictionary, at: Vector2) -> void:
	scene_on = true
	set_grid(scene_grid(sc))
	if solid_at(at.x, at.y):
		push_error('scene start %s is inside a blocked rect' % at)
	flood(at.x, at.y)
func flood(x: float, y: float) -> void:
	seen.fill(0)
	main_cells.clear()
	var c = cell_of(x, y)
	seen[c] = 1
	main_cells.append(c)
	var k = 0
	while k < main_cells.size():
		var cc = main_cells[k]
		k += 1
		var i = cc % GW; var j = int(cc / GW)
		for b in [-1, 0, 1]:
			for a in [-1, 0, 1]:
				if a == 0 and b == 0:
					continue
				var nx: int = i + a; var ny: int = j + b
				if nx < 0 or ny < 0 or nx >= GW or ny >= GH:
					continue
				var n: int = ny * GW + nx
				if solid[n] or seen[n]:
					continue
				if a != 0 and b != 0 and (solid[j * GW + nx] or solid[ny * GW + i]):
					continue
				seen[n] = 1
				main_cells.append(n)
	near_memo.clear()

## nearest reachable point
func free_near(x: float, y: float) -> Vector2:
	var c = cell_of(x, y)
	if seen[c]:
		return Vector2(x, y)
	var best = near_memo.get(c)
	if best == null:
		var o = centre(c)
		var bd = 1e18
		for n in main_cells:
			var q = centre(n)
			var d = o.distance_squared_to(q)
			if d < bd:
				bd = d
				best = q
		near_memo[c] = best
	return best

func clear_line(a: Vector2, b: Vector2) -> bool:
	var n = int(ceil(a.distance_to(b) / 3))
	for k in range(1, n + 1):
		var q = a.lerp(b, k / float(n))
		if solid_at(q.x, q.y):
			return false
	return true

## move straight; returns true when arrived
static func walk(o: Dictionary, tx: float, ty: float, v: float, dt: float) -> bool:
	var dx: float = tx - o.x; var dy: float = ty - o.y
	var n = sqrt(dx * dx + dy * dy)
	if n < 3:
		return true
	var s: float = min(n, v * dt)
	o.x += dx / n * s
	o.y += dy / n * s
	if abs(dx) > 1:
		o.face = -1 if dx < 0 else 1
	return false

## ground units walk around buildings; returns true when arrived
func nav(o: Dictionary, tx: float, ty: float, v: float, dt: float) -> bool:
	var g = free_near(tx, ty)
	var here = Vector2(o.x, o.y)
	if here.distance_to(g) < 3:
		return true
	if not seen[cell_of(o.x, o.y)]:
		var f = free_near(o.x, o.y)
		o.x = f.x; o.y = f.y
		here = f
	if clear_line(here, g):
		o.erase('path')
		return walk(o, g.x, g.y, v, dt)
	# keep the same route until the target has really moved
	if not o.has('path') or o.goal.distance_to(g) > 14 or o.path.is_empty():
		var from = Vector2i(int(o.x / CS), int(o.y / CS))
		var to = Vector2i(int(g.x / CS), int(g.y / CS))
		o.goal = g
		o.path = Array(astar.get_point_path(from, to, true))
		if not o.path.is_empty():
			o.path.pop_front()
		o.path.append(g)
	var left = v * dt
	var guard = 0
	while left > .01 and not o.path.is_empty() and guard < 8:
		guard += 1
		var q: Vector2 = o.path[0]
		var d = Vector2(o.x, o.y).distance_to(q)
		if d < .5:
			o.path.pop_front()
			continue
		var step: float = min(left, d)
		if abs(q.x - o.x) > 1:
			o.face = -1 if q.x < o.x else 1
		o.x += (q.x - o.x) / d * step
		o.y += (q.y - o.y) / d * step
		left -= step
	return false

## for drawing: is a unit standing behind a building?
func behind(x: float, y: float) -> bool:
	if scene_on:
		return false
	for o in bld:
		if in_foot(o, x, y):
			continue
		var z = 4.0
		while z <= o.h + 4:
			if in_foot(o, x, y - 8 + z):
				return true
			z += 5
	return false
