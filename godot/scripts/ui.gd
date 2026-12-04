extends Control
## HUD, joystick, bottom sheets and dialogs. Replaces index.html + style.css + the HTML parts of the menus.

const BLUE := Color('#1766c4')
const INK := Color('#17335c')
const SUB := Color('#556677')

var th: Theme
var lbl_lv: Label; var lbl_gold: Label; var lbl_stone: Label; var lbl_tk: Label
var hp_bar: ProgressBar; var hp_txt: Label; var xp_bar: ProgressBar; var xp_txt: Label
var quest_lbl: Label; var toast_box: PanelContainer; var toast_lbl: Label; var toast_tw: Tween
var pad: HBoxContainer; var auto_btn: Button; var pot_btn: Button; var skill_box: HBoxContainer; var skill_btns: Array = []
var foot: Dictionary = {} # footer name -> its badge label
var pot_count: Label
var snd_btn: Button
var sheet: PanelContainer; var sheet_scroll: ScrollContainer; var sheet_body: VBoxContainer
var sheet_tab = ''
var sel_item = -1
var bag_filter = '' # slot shown in the bag list, '' = all
var picked = {}
var armed = false
var modal: Control; var card: VBoxContainer
var stage: Control # touch area for the joystick
var joy_origin = null
var joy_vec = Vector2.ZERO
var death: Label
var hud_t = 0.0
var sure = 0.0
var forge_view = null
## On wide screens (desktop) the HUD and menus stay in a phone-width column in the middle,
## instead of stretching across the whole screen. The game world still fills the screen.
const COLUMN_MAX = 560.0
var head: PanelContainer
var head_style: StyleBoxFlat
const HUD_CARD_W = 360.0
var foot_panel: PanelContainer
var quest_box: PanelContainer
var vignette: TextureRect

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_build_theme()
	theme = th
	_build_stage()
	_build_header()
	_build_footer()
	_build_pad()
	_build_sheet()
	_build_modal()
	W.toasted.connect(show_toast)
	G.changed.connect(_refresh_sheet)

# ---------- theme ----------
func sb(bg: Color, r := 12, pad := 9, border := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(r)
	s.content_margin_left = pad + 3; s.content_margin_right = pad + 3
	s.content_margin_top = pad; s.content_margin_bottom = pad
	if bw:
		s.set_border_width_all(bw)
		s.border_color = border
	s.anti_aliasing = true
	return s

func _build_theme() -> void:
	th = Theme.new()
	th.default_font = G.font
	th.default_font_size = 15
	var n = sb(BLUE)
	n.shadow_color = Color(0, 0, 0, .2); n.shadow_offset = Vector2(0, 3); n.shadow_size = 1
	th.set_stylebox('normal', 'Button', n)
	th.set_stylebox('hover', 'Button', sb(BLUE.lightened(.12)))
	th.set_stylebox('pressed', 'Button', sb(BLUE.darkened(.2)))
	th.set_stylebox('disabled', 'Button', sb(Color(BLUE, .4)))
	th.set_stylebox('focus', 'Button', StyleBoxEmpty.new())
	th.set_color('font_color', 'Button', Color.WHITE)
	th.set_color('font_hover_color', 'Button', Color.WHITE)
	th.set_color('font_pressed_color', 'Button', Color.WHITE)
	th.set_color('font_disabled_color', 'Button', Color(1, 1, 1, .6))
	th.set_color('font_color', 'Label', INK)

func style_btn(b: Button, bg: Color, r := 12, border := Color.TRANSPARENT, bw := 0) -> void:
	b.add_theme_stylebox_override('normal', sb(bg, r, 9, border, bw))
	b.add_theme_stylebox_override('hover', sb(bg.lightened(.1), r, 9, border, bw))
	b.add_theme_stylebox_override('pressed', sb(bg.darkened(.2), r, 9, border, bw))
	b.add_theme_stylebox_override('disabled', sb(Color(bg, .45), r, 9, border, bw))

func label(t: String, size := 15, color := INK) -> Label:
	var l = Label.new()
	l.text = t
	l.add_theme_font_size_override('font_size', size)
	l.add_theme_color_override('font_color', color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func btn(t: String, cb: Callable, disabled := false, bg = null) -> Button:
	var b = Button.new()
	b.text = t
	b.disabled = disabled
	b.focus_mode = FOCUS_NONE
	if bg != null:
		style_btn(b, Color(bg))
	b.pressed.connect(func():
		Sfx.play(700, .04, 'sine', 900, .02)
		cb.call())
	return b

func bar(color: Color) -> ProgressBar:
	var b = ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 14)
	b.add_theme_stylebox_override('background', sb(Color(0, 0, 0, .4), 9, 0))
	var f = sb(color, 9, 0)
	b.add_theme_stylebox_override('fill', f)
	return b

# ---------- layout ----------
func _build_stage() -> void:
	stage = Control.new()
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stage.mouse_filter = MOUSE_FILTER_STOP
	stage.gui_input.connect(_stage_input)
	stage.draw.connect(_draw_stage)
	add_child(stage)
	# vignette: darker screen edges make the scene feel deeper
	var g = Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0)); g.set_color(1, Color(0.02, 0.03, 0.12, .55))
	g.add_point(.6, Color(0, 0, 0, 0))
	var t = GradientTexture2D.new()
	t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1.05, 1.05)
	var v = TextureRect.new()
	vignette = v
	v.texture = t
	v.stretch_mode = TextureRect.STRETCH_SCALE
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(v)
	death = label('', 28, Color.WHITE)
	death.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	death.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(death)

func _build_header() -> void:
	head = PanelContainer.new()
	var s = StyleBoxFlat.new()
	s.bg_color = Color('#161142e8')
	s.content_margin_left = 9; s.content_margin_right = 9; s.content_margin_top = 7; s.content_margin_bottom = 8
	s.border_width_bottom = 2; s.border_color = Color('#8fe8ff66')
	s.shadow_color = Color(0, 0, 0, .3); s.shadow_size = 5
	head.add_theme_stylebox_override('panel', s)
	head_style = s
	head.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	add_child(head)
	var outer = HBoxContainer.new()
	outer.add_theme_constant_override('separation', 9)
	head.add_child(outer)
	# level medal
	var medal = PanelContainer.new()
	var ms = sb(Color('#2a1f66'), 30, 0, Color('#ffd23f'), 3)
	ms.content_margin_left = 0; ms.content_margin_right = 0
	medal.add_theme_stylebox_override('panel', ms)
	medal.custom_minimum_size = Vector2(58, 58)
	medal.size_flags_vertical = SIZE_SHRINK_CENTER
	var mv = VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override('separation', -6)
	medal.add_child(mv)
	for part in [['LV', 10, '#8fe8ff'], ['', 22, '#ffffff']]:
		var l = label(part[0], part[1], Color(part[2]))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mv.add_child(l)
		lbl_lv = l
	outer.add_child(medal)
	var v = VBoxContainer.new()
	v.add_theme_constant_override('separation', 4)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	outer.add_child(v)
	var row = HBoxContainer.new()
	row.add_theme_constant_override('separation', 5)
	v.add_child(row)
	var mk = func() -> Label:
		var chip = PanelContainer.new()
		chip.add_theme_stylebox_override('panel', sb(Color(0, 0, 0, .35), 11, 1))
		chip.size_flags_horizontal = SIZE_EXPAND_FILL
		var l = label('', 13, Color('#ffd866'))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip.add_child(l)
		row.add_child(chip)
		return l
	lbl_gold = mk.call(); lbl_stone = mk.call(); lbl_tk = mk.call()
	snd_btn = btn('🔊', func():
		Sfx.mute = not Sfx.mute
		snd_btn.text = '🔇' if Sfx.mute else '🔊')
	style_btn(snd_btn, Color(1, 1, 1, .15), 10)
	snd_btn.add_theme_font_size_override('font_size', 13)
	row.add_child(snd_btn)
	for pair in [['#e8375f', 'hp'], ['#9a5cf0', 'xp']]:
		var holder = Control.new()
		holder.custom_minimum_size = Vector2(0, 17 if pair[1] == 'hp' else 12)
		var b = bar(Color(pair[0]))
		b.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		holder.add_child(b)
		var t = label('', 12 if pair[1] == 'hp' else 9, Color.WHITE)
		t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.add_theme_constant_override('outline_size', 4)
		t.add_theme_color_override('font_outline_color', Color('#10173a'))
		holder.add_child(t)
		v.add_child(holder)
		if pair[1] == 'hp':
			hp_bar = b; hp_txt = t
		else:
			xp_bar = b; xp_txt = t
	quest_lbl = label('', 13, Color('#ffe9a3'))
	quest_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	var qp = PanelContainer.new()
	quest_box = qp
	var qs = sb(Color('#161142d0'), 10, 4)
	qs.border_width_left = 4; qs.border_color = Color('#ffd23f')
	qp.add_theme_stylebox_override('panel', qs)
	qp.add_child(quest_lbl)
	qp.position = Vector2(8, 88)
	qp.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(qp)
	toast_box = PanelContainer.new()
	toast_box.add_theme_stylebox_override('panel', sb(Color('#102a52e8'), 20, 6))
	toast_lbl = label('', 14, Color.WHITE)
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_box.add_child(toast_lbl)
	toast_box.modulate.a = 0
	toast_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(toast_box)

func _build_footer() -> void:
	foot_panel = PanelContainer.new()
	var s = StyleBoxFlat.new()
	s.bg_color = Color('#161142f2')
	s.corner_radius_top_left = 16; s.corner_radius_top_right = 16
	s.border_width_top = 2; s.border_color = Color('#8fe8ff66')
	s.content_margin_left = 6; s.content_margin_right = 6; s.content_margin_top = 7; s.content_margin_bottom = 6
	foot_panel.add_theme_stylebox_override('panel', s)
	foot_panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	foot_panel.grow_vertical = GROW_DIRECTION_BEGIN
	add_child(foot_panel)
	var row = HBoxContainer.new()
	row.add_theme_constant_override('separation', 5)
	foot_panel.add_child(row)
	for k in [['bag', '🎒', 'กระเป๋า', open_bag], ['stat', '🧑', 'ตัวละคร', open_stat], ['skill', '✨', 'สกิล', open_skills], ['map', '🗺️', 'แผนที่', open_map], ['gacha', '🎰', 'กาชา', open_gacha]]:
		var b = btn('', k[3])
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 54)
		style_btn(b, Color('#2c2470'), 12, Color('#5a50b0'), 1)
		var col_ = VBoxContainer.new()
		col_.alignment = BoxContainer.ALIGNMENT_CENTER
		col_.add_theme_constant_override('separation', -3)
		col_.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		col_.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(col_)
		for part in [[k[1], 21], [k[2], 12]]:
			var l = label(part[0], part[1], Color.WHITE)
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col_.add_child(l)
		row.add_child(b)
		foot[k[0]] = _badge(b, Color('#e8375f'))

## a small pill on the top-right corner of a button; empty text hides it
func _badge(host: Control, color: Color) -> Label:
	var l = label('', 11, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s = sb(color, 9, 0, Color.WHITE, 1)
	s.content_margin_left = 5; s.content_margin_right = 5
	l.add_theme_stylebox_override('normal', s)
	l.set_anchors_preset(PRESET_TOP_RIGHT)
	l.grow_horizontal = GROW_DIRECTION_BEGIN
	l.offset_left = 3; l.offset_right = 3; l.offset_top = -5
	l.visible = false
	host.add_child(l)
	return l

func _set_badge(l: Label, t: String, color = null) -> void:
	l.visible = t != ''
	if l.text == t:
		return
	l.text = t
	l.reset_size()
	l.offset_right = 3; l.offset_left = 3 - l.get_minimum_size().x
	if color != null:
		var s: StyleBoxFlat = l.get_theme_stylebox('normal')
		s.bg_color = Color(color)

## darkens a skill button by the share of its cooldown that is left, like a clock
class CooldownVeil extends Control:
	var frac = 0.0
	var total = 0.0
	func set_frac(f: float) -> void:
		if absf(f - frac) > .001:
			frac = f
			queue_redraw()
	func _draw() -> void:
		if frac <= 0:
			return
		var c = size / 2
		var r = size.x / 2 - 3
		var dark = Color(0, 0, 0, .45)
		if frac >= .999:
			draw_circle(c, r, dark, true, -1.0, true)
			return
		var pts = PackedVector2Array([c])
		var a0 = -PI / 2 + TAU * (1 - frac)
		var n = max(2, int(32 * frac))
		for i in n + 1:
			var a = lerpf(a0, TAU - PI / 2, i / float(n))
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, dark)

func _build_pad() -> void:
	pad = HBoxContainer.new()
	pad.add_theme_constant_override('separation', 7)
	pad.alignment = BoxContainer.ALIGNMENT_END
	add_child(pad)
	skill_box = HBoxContainer.new()
	skill_box.add_theme_constant_override('separation', 7)
	pad.add_child(skill_box)
	pot_btn = _round_btn('🧪', W.drink)
	pad.add_child(pot_btn)
	auto_btn = btn('ออโต้', func():
		G.S.auto = not G.S.auto
		G.save()
		hud())
	add_child(auto_btn)
	skill_bar()

func _round_btn(t: String, cb: Callable) -> Button:
	var b = btn(t, cb)
	b.custom_minimum_size = Vector2(60, 60)
	b.add_theme_font_size_override('font_size', 26)
	style_btn(b, Color('#2a1f66'), 30, Color('#8fe8ff'), 3)
	var veil = CooldownVeil.new()
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	veil.name = 'veil'
	b.add_child(veil)
	# the number sits low so the skill icon stays readable above it
	var cd = label('', 15, Color.WHITE)
	cd.autowrap_mode = TextServer.AUTOWRAP_OFF
	cd.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cd.offset_bottom = 3
	cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	cd.add_theme_constant_override('outline_size', 6)
	cd.add_theme_color_override('font_outline_color', Color('#10173a'))
	cd.visible = false
	cd.name = 'cd'
	b.add_child(cd)
	return b

func skill_bar() -> void:
	for c in skill_box.get_children():
		c.queue_free()
	skill_btns.clear()
	for i in G.S.slots:
		var b: Button
		if i == null:
			b = _round_btn('＋', open_skills)
		else:
			var idx: int = i
			b = _round_btn(G.sk(idx).ic, func(): W.skill(idx))
		skill_box.add_child(b)
		skill_btns.append([i, b])

func _build_sheet() -> void:
	sheet = PanelContainer.new()
	var s = StyleBoxFlat.new()
	s.bg_color = Color.WHITE
	s.corner_radius_top_left = 20; s.corner_radius_top_right = 20
	s.content_margin_left = 14; s.content_margin_right = 14; s.content_margin_top = 14; s.content_margin_bottom = 10
	s.shadow_color = Color(0, 0, 0, .4); s.shadow_size = 18
	sheet.add_theme_stylebox_override('panel', s)
	sheet.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	sheet.anchor_top = .2
	sheet.offset_top = 0
	sheet.visible = false
	add_child(sheet)
	sheet_scroll = ScrollContainer.new()
	sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet.add_child(sheet_scroll)
	sheet_body = VBoxContainer.new()
	sheet_body.size_flags_horizontal = SIZE_EXPAND_FILL
	sheet_body.add_theme_constant_override('separation', 6)
	sheet_scroll.add_child(sheet_body)

func _build_modal() -> void:
	modal = ColorRect.new()
	modal.color = Color('#061a38b8')
	modal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	modal.visible = false
	add_child(modal)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	modal.add_child(center)
	var pc = PanelContainer.new()
	var s = sb(Color.WHITE, 22, 20)
	pc.add_theme_stylebox_override('panel', s)
	pc.custom_minimum_size = Vector2(340, 0)
	center.add_child(pc)
	card = VBoxContainer.new()
	card.add_theme_constant_override('separation', 8)
	pc.add_child(card)

func modal_open() -> bool:
	return modal.visible

# ---------- joystick ----------
func _stage_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			close_sheet()
			joy_origin = e.position
			joy_vec = Vector2.ZERO
			W.joy = {x = 0.0, y = 0.0, mag = 0.0}
		else:
			joy_origin = null
			W.joy = null
		stage.queue_redraw()
	elif e is InputEventMouseMotion and joy_origin != null:
		var d: Vector2 = e.position - joy_origin
		var n: float = max(d.length(), 1)
		joy_vec = d / n * min(1, n / 45)
		W.joy = {x = d.x / n, y = d.y / n, mag = min(1, n / 45)}
		stage.queue_redraw()

func _draw_stage() -> void:
	if joy_origin == null:
		return
	stage.draw_arc(joy_origin, 45, 0, TAU, 40, Color(1, 1, 1, .55), 3, true)
	stage.draw_circle(joy_origin + joy_vec * 45, 18, Color(1, 1, 1, .65))

# ---------- HUD ----------
func _process(dt: float) -> void:
	_fps_tick(dt)
	hud_t += dt
	if hud_t > .1 and W.running:
		hud_t = 0
		hud()
	death.visible = W.dead_t > 0
	if death.visible:
		death.text = 'ฟื้นใน %d' % ceili(W.dead_t)
	toast_box.position = Vector2((size.x - toast_box.size.x) / 2, 120)
	# keep the action buttons in the bottom-right corner whatever the screen shape
	var col = column()
	for c in [foot_panel, sheet]:
		c.anchor_left = 0; c.anchor_right = 0
		c.offset_left = col.x; c.offset_right = col.y
	# wide screen: level / HP / EXP as a small card in the top-left corner; phone: full-width bar
	var wide = size.x > COLUMN_MAX + 2 * HUD_CARD_W * .5
	head.anchor_left = 0; head.anchor_right = 0
	if wide:
		head.offset_left = 12; head.offset_right = 12 + HUD_CARD_W; head.offset_top = 12
		head_style.set_corner_radius_all(14)
		head_style.set_border_width_all(2)
	else:
		head.offset_left = col.x; head.offset_right = col.y; head.offset_top = 0
		head_style.set_corner_radius_all(0)
		head_style.set_border_width_all(0); head_style.border_width_bottom = 2
	var left = head.offset_left + (0 if wide else 8)
	quest_box.position = Vector2(left, head.offset_top + head.size.y + 6)
	if fps_lbl != null:
		fps_lbl.get_parent().position = Vector2(left, quest_box.position.y + quest_box.size.y + 6)
	pad.position = Vector2(col.y - pad.size.x - 8, size.y - pad.size.y - foot_panel.size.y - 10)
	auto_btn.position = Vector2(col.y - auto_btn.size.x - 8, pad.position.y - auto_btn.size.y - 8)

func hud() -> void:
	var S: Dictionary = G.S
	var s = G.stats()
	lbl_lv.text = str(S.lv)
	lbl_gold.text = '🪙 %d' % S.gold
	lbl_stone.text = '💠 %d' % S.stone
	lbl_tk.text = '🎟️ %d' % S.tk
	hp_bar.max_value = s.hp; hp_bar.value = max(0, W.H.hp)
	hp_txt.text = '%d/%d' % [ceili(W.H.hp), s.hp]
	var need = G.need(S.lv)
	xp_bar.max_value = need; xp_bar.value = S.xp
	xp_txt.text = 'EXP %d%%' % floori(S.xp * 100.0 / need)
	if W.dun != null:
		var d: Dictionary = Data.DUN[W.dun.i]
		quest_lbl.text = '🏫 %s ชั้น %d%s · %s' % [d.n, W.dun.f, ('/%d' % d.floors) if d.floors < 999 else '', 'ขึ้นบันได' if W.dun.clear else 'เหลือ %d ตัว' % W.M.size()]
	elif S.q < Data.QUEST.size():
		var q = Data.QUEST[S.q]
		quest_lbl.text = '📜 ' + q[2] + (' (%d/%d)' % [S.kills, q[1]] if q[0] == 'kill' else '')
	else:
		quest_lbl.text = '📜 ภารกิจครบแล้ว'
	for pair in skill_btns:
		if pair[0] == null:
			continue
		var i: int = pair[0]
		var b: Button = pair[1]
		var cd: Label = b.get_node('cd')
		var lock: bool = not G.sk_open(i)
		b.modulate.a = .6 if lock else 1.0
		var veil: CooldownVeil = b.get_node('veil')
		var left_cd: float = W.H.cd[i]
		veil.total = max(veil.total, left_cd) if left_cd > 0 else 0.0
		veil.set_frac(1.0 if lock else left_cd / veil.total if left_cd > 0 else 0.0)
		cd.visible = lock or left_cd > 0
		cd.text = ('🎖️' if S.lv >= Data.SKILLS[i].lv else 'Lv%d' % Data.SKILLS[i].lv) if lock else str(ceili(left_cd))
	if pot_count == null:
		pot_count = _badge(pot_btn, Color('#e8375f'))
	_set_badge(pot_count, str(S.pot))
	auto_btn.text = 'ออโต้ ✓' if S.auto else 'ออโต้'
	style_btn(auto_btn, Color('#12a150') if S.auto else Color('#5b6b8c'), 22)
	var p = G.sk_pts()
	_set_badge(foot.skill, str(p) if p > 0 else '')
	_set_badge(foot.stat, ('🎖️' if G.can_advance() else '') + (str(S.pts) if S.pts else ''))
	_set_badge(foot.bag, '▲' if S.bag.any(func(it): return G.is_better(it)) else '', '#12a150')

func show_toast(t: String, c: Color) -> void:
	toast_lbl.text = t
	toast_lbl.add_theme_color_override('font_color', c)
	toast_box.reset_size()
	if toast_tw:
		toast_tw.kill()
	toast_box.modulate.a = 1
	toast_box.scale = Vector2(1.08, 1.08)
	toast_box.pivot_offset = toast_box.size / 2
	toast_tw = create_tween()
	toast_tw.tween_property(toast_box, 'scale', Vector2.ONE, .15)
	toast_tw.tween_interval(2.2)
	toast_tw.tween_property(toast_box, 'modulate:a', 0.0, .3)

# ---------- sheet helpers ----------
func sheet_open(tab: String) -> void:
	var keep_scroll = sheet.visible and sheet_tab == tab
	var y = sheet_scroll.scroll_vertical
	sheet_tab = tab
	for c in sheet_body.get_children():
		sheet_body.remove_child(c)
		c.queue_free()
	var top = HBoxContainer.new()
	sheet_body.add_child(top)
	sheet.visible = true
	if keep_scroll:
		await get_tree().process_frame
		sheet_scroll.scroll_vertical = y
	else:
		sheet_scroll.scroll_vertical = 0

func h3(t: String, color := INK) -> void:
	var row = HBoxContainer.new()
	var l = label(t, 18, color)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(l)
	var x = btn('✕', close_sheet, false, '#e8eef7')
	x.add_theme_color_override('font_color', INK)
	x.add_theme_color_override('font_hover_color', INK)
	row.add_child(x)
	sheet_body.add_child(row)

func para(t: String, size := 13, color := SUB) -> Label:
	var l = label(t, size, color)
	sheet_body.add_child(l)
	return l

func stat_box(t: String) -> void:
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override('panel', sb(Color('#eef3fb'), 10, 10))
	var r = RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.text = t
	r.add_theme_color_override('default_color', INK)
	r.add_theme_font_size_override('normal_font_size', 14)
	r.add_theme_font_size_override('bold_font_size', 14)
	r.add_theme_font_override('bold_font', G.font)
	pc.add_child(r)
	sheet_body.add_child(pc)

func item_row(title: String, small: String, right: Array, dim := false) -> void:
	sheet_body.add_child(HSeparator.new())
	var row = HBoxContainer.new()
	row.modulate.a = .5 if dim else 1.0
	var v = VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override('separation', 0)
	v.add_child(label(title, 15))
	if small != '':
		v.add_child(label(small, 12, Color('#667788')))
	row.add_child(v)
	for n in right:
		if n is Button:
			n.add_theme_font_size_override('font_size', 13)
		row.add_child(n)
	sheet_body.add_child(row)

func btns(list: Array) -> void:
	var row = HBoxContainer.new()
	row.add_theme_constant_override('separation', 6)
	for b in list:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_font_size_override('font_size', 13)
		row.add_child(b)
	sheet_body.add_child(row)

func close_sheet() -> void:
	sheet.visible = false
	sheet_tab = ''
	forge_view = null

func _refresh_sheet() -> void:
	skill_bar_if_changed()
	if not sheet.visible:
		return
	match sheet_tab:
		'bag': open_bag()
		'stat': open_stat()
		'skill': open_skills()
		'map': open_map()
		'gacha': open_gacha()
		'pick': draw_pick()

var _last_slots = []
func skill_bar_if_changed() -> void:
	var key = G.S.slots.duplicate()
	key.append(G.S.job) # the icons change with the class
	if _last_slots != key:
		_last_slots = key
		skill_bar()

# ---------- bag ----------
class GearIcon extends Control:
	var it: Dictionary
	var animate = false
	var p = Painter.new()
	var zoom = 1.0
	func _process(_dt: float) -> void:
		if animate:
			queue_redraw()
	func _draw() -> void:
		p.begin(self)
		p.translate(size.x / 2, size.y / 2 + (4 if it.s == 'a' else 0))
		var z = zoom * (0.95 if it.s == 'a' else 1.25 if it.s in ['w', 'r'] else 1.15)
		p.scale(z, z)
		Art.gear(p, it, W.T if animate else .35)
		p.end()

func gear_icon(it: Dictionary, sz := 40.0, animate := false) -> GearIcon:
	var g = GearIcon.new()
	g.it = it
	g.zoom = sz / 40.0
	g.custom_minimum_size = Vector2(sz, sz)
	g.animate = animate
	g.mouse_filter = MOUSE_FILTER_IGNORE
	return g

func cell(it: Dictionary, cb: Callable, selected := false) -> Button:
	var b = Button.new()
	b.custom_minimum_size = Vector2(60, 64)
	b.focus_mode = FOCUS_NONE
	style_btn(b, Color('#7a1f45') if selected else Color('#1b2552'), 10, Color(Data.RAR[it.r].c), 3)
	b.pressed.connect(cb)
	var g = gear_icon(it, 40)
	g.position = Vector2(10, 2)
	b.add_child(g)
	var l = label('Lv%d%s' % [it.lv, (' +%d' % it.plus) if it.plus else ''], 10, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	l.offset_top = -18
	l.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(l)
	if it.has('set'):
		var sm = label('◈', 13, Color(Data.SETS[it.set].c))
		sm.position = Vector2(4, 0)
		sm.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(sm)
	var mark = '✓' if selected else ('▲' if G.is_better(it) else '')
	if mark != '':
		var u = label(mark, 13, Color('#4dff8a') if mark == '▲' else Color.WHITE)
		u.position = Vector2(44, 0)
		u.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(u)
	return b

func grid(list: Array) -> GridContainer:
	var g = GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override('h_separation', 6)
	g.add_theme_constant_override('v_separation', 6)
	for b in list:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		g.add_child(b)
	sheet_body.add_child(g)
	return g

## the hero as dressed now, in the middle of the equipment panel
class HeroPreview extends Control:
	var p = Painter.new()
	func _process(_dt: float) -> void:
		if is_visible_in_tree():
			queue_redraw()
	func _draw() -> void:
		var t: float = W.T
		var z: float = min(size.x / 62.0, size.y / 66.0)
		p.begin(self)
		p.translate(size.x / 2 - 5 * z, size.y - 8 * z)
		p.scale(z, z)
		p.oval(0, 0, 15, 5, '#0007')
		p.ellipse_line(0, 0, 17, 6, Data.TIER_COL[G.tier()], 1.2)
		Art.body(p, G.S.eq.a, t, false, false, G.S.eq.h, G.S.eq.g, G.S.eq.f)
		var job: String = G.S.get('job', 'sword')
		p.translate(7, -15)
		if job == 'bow':
			p.translate(5, 1); p.rotate(-.2)
		else:
			p.rotate(-1.25 if job == 'mage' else -.75)
		Art.weapon(p, G.S.eq.w, t, job)
		Art.hand(p, G.S.eq.g)
		p.end()

## one equipment slot: the worn item, or a faded picture of what goes there
func slot_cell(k: String) -> Control:
	var box = VBoxContainer.new()
	box.add_theme_constant_override('separation', 0)
	var it = G.S.eq[k]
	var b: Button
	if it != null:
		var id: int = it.id
		b = cell(it, func(): show_item(id))
	else:
		b = btn('', func(): _set_filter(k))
		b.custom_minimum_size = Vector2(60, 64)
		style_btn(b, Color('#141c44'), 10, Color('#45528c'), 2)
		var ghost = gear_icon({id = 0, s = k, r = 0, lv = 1, plus = 0, af = []}, 40)
		ghost.position = Vector2(10, 10)
		ghost.modulate = Color(.6, .7, 1, .3)
		b.add_child(ghost)
	box.add_child(b)
	var l = label(Data.SLOT[k].n, 10, Color('#aebbe8'))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return box

## worn equipment on both sides of the hero, with the totals underneath
func equip_panel() -> void:
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override('panel', sb(Color('#0e1433'), 14, 6))
	var row = HBoxContainer.new()
	row.add_theme_constant_override('separation', 6)
	pc.add_child(row)
	var cols = []
	for side in [['h', 'a', 'b', 'f'], ['w', 'g', 'n', 'r']]:
		var v = VBoxContainer.new()
		v.add_theme_constant_override('separation', 4)
		for k in side:
			v.add_child(slot_cell(k))
		cols.append(v)
	var mid = VBoxContainer.new()
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	var who = label('%s %s · Lv %d' % [G.job().ic, G.title(), G.S.lv], 13, Color(Data.TIER_COL[G.tier()]))
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(who)
	var hero = HeroPreview.new()
	hero.size_flags_vertical = SIZE_EXPAND_FILL
	hero.custom_minimum_size = Vector2(0, 140)
	hero.clip_contents = true
	mid.add_child(hero)
	for key in Data.SETS:
		var n = G.set_n(key)
		if n > 0:
			var d: Dictionary = Data.SETS[key]
			var sl = label('◈ ชุด%s %d/3' % [d.n, mini(n, 3)], 11, Color(d.c))
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mid.add_child(sl)
	var s = G.stats()
	var g = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override('h_separation', 4)
	g.add_theme_constant_override('v_separation', 3)
	for pair in [['โจมตี', str(s.atk)], ['ชีวิต', str(s.hp)], ['ป้องกัน', str(s.def)], ['คริ', '%d%%' % s.crit], ['ตีเร็ว', '%+d%%' % s.spd], ['เดินเร็ว', '+%d%%' % s.mv]]:
		var l = label('%s %s' % pair, 11, Color.WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		l.add_theme_stylebox_override('normal', sb(Color(1, 1, 1, .09), 7, 1))
		g.add_child(l)
	mid.add_child(g)
	row.add_child(cols[0])
	row.add_child(mid)
	row.add_child(cols[1])
	sheet_body.add_child(pc)

func _set_filter(k: String) -> void:
	bag_filter = k
	open_bag()

## buttons that show one kind of equipment in the list
func filter_tabs() -> void:
	var g = GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override('h_separation', 5)
	g.add_theme_constant_override('v_separation', 5)
	for k in [''] + Data.SLOT_ORDER:
		var key: String = k
		var list: Array = G.S.bag.filter(func(i): return key == '' or i.s == key)
		var on: bool = bag_filter == key
		var up: bool = key != '' and list.any(func(i): return G.is_better(i))
		var b = btn('%s %d%s' % ['ทั้งหมด' if key == '' else Data.SLOT[key].n, list.size(), '▲' if up else ''], func(): _set_filter(key))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		style_btn(b, BLUE if on else Color('#1b2552'), 10, Color('#4dff8a') if up else Color('#45528c'), 2)
		for sn in ['normal', 'hover', 'pressed']:
			var box: StyleBoxFlat = b.get_theme_stylebox(sn)
			box.content_margin_left = 2; box.content_margin_right = 2
		b.add_theme_font_size_override('font_size', 11)
		g.add_child(b)
	sheet_body.add_child(g)

func open_bag() -> void:
	var S: Dictionary = G.S
	sheet_open('bag')
	h3('กระเป๋า %d/%d' % [S.bag.size(), Data.BAG])
	equip_panel()
	btns([btn('⚡ ใส่ของดีที่สุด', G.equip_best, not S.bag.any(func(i): return G.is_better(i)), '#12a150'),
		btn('☑️ เลือกย่อยหลายชิ้น', open_pick, false, '#d6204a')])
	filter_tabs()
	para('ในกระเป๋า (▲ = ดีกว่าที่ใส่)')
	var list: Array = S.bag.filter(func(i): return bag_filter == '' or i.s == bag_filter)
	list.sort_custom(func(a, b): return G.power(a) > G.power(b))
	var cells = []
	for it in list:
		var id: int = it.id
		cells.append(cell(it, func(): show_item(id)))
	if cells.is_empty():
		para('ยังไม่มีของ' if bag_filter == '' else 'ยังไม่มี%sในกระเป๋า' % Data.SLOT[bag_filter].n)
	else:
		grid(cells)
	btns([btn('ย่อยของขาวและฟ้า', G.salv_all),
		btn('ย่อยอัตโนมัติ: ' + ['ปิด', 'ของขาว', 'ขาว+ฟ้า'][S.salv], func():
			G.S.salv = (G.S.salv + 1) % 3
			G.save(); open_bag())])

func show_item(id: int, msg := '') -> void:
	var it = G.find_item(id)
	if it == null:
		open_bag()
		return
	sel_item = id
	sheet_open('item')
	var cur = G.S.eq[it.s]
	h3(Data.SLOT[it.s].ic + ' ' + G.iname(it), INK if it.r == 0 else Color(Data.RAR[it.r].c).darkened(.3))
	para('%s · เลเวลของ %d' % [Data.RAR[it.r].n, it.lv])
	var t = '[b]%s[/b]' % G.stat1(it)
	for a in it.af:
		t += '\n◆ %s +%d' % [Data.AFF[a[0]], a[1]]
	if it.has('set'):
		var d: Dictionary = Data.SETS[it.set]
		var n = G.set_n(it.set)
		t += '\n[color=%s][b]◈ ชุด%s[/b] · ใส่อยู่ %d/3[/color]\n%s 2 ชิ้น: %s\n%s 3 ชิ้น: %s' % [Color(d.c).darkened(.35).to_html(false), d.n, mini(n, 3), '✅' if n >= 2 else '▫️', d.t2, '✅' if n >= 3 else '▫️', d.t3]
	if not G.is_eq(it) and cur != null:
		t += '\n[color=#667788][font_size=12]ที่ใส่อยู่: %s · %s[/font_size][/color]' % [G.iname(cur), G.stat1(cur)]
	stat_box(t)
	forge_view = ForgeView.new()
	forge_view.it = it
	forge_view.custom_minimum_size = Vector2(320, 150)
	forge_view.clip_contents = true
	forge_view.size_flags_horizontal = SIZE_SHRINK_CENTER
	sheet_body.add_child(forge_view)
	var p = Data.tier(it.plus)
	var names = ['ไม่มีออร่า', 'ประกายแสง', 'ออร่าคราม', 'ออร่าม่วงเพลิง', 'ออร่าทองอสนี']
	var nx = [1, 4, 7, 9]
	var at = '✦ ' + names[p] + (' · ถึง +%d ได้ “%s”' % [nx[p], names[p + 1]] if p < 4 else ' · ระดับสูงสุด')
	var al = para(at, 13, INK)
	al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var res = para(msg, 18, INK)
	res.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var c = G.up_cost(it)
	var maxed: bool = it.plus >= 10
	var ft = 'ตีบวกสูงสุดแล้ว' if maxed else '⚒️ ตีบวก +%d · สำเร็จ %d%%\n🪙%d 💠%d%s' % [it.plus + 1, Data.RATE[it.plus], c.gold, c.stone, ' · พลาดแล้วลด 1' if it.plus >= 6 else '']
	var fb = btn(ft, func(): _forge(id), maxed or G.S.gold < c.gold or G.S.stone < c.stone, '#f08a00')
	sheet_body.add_child(fb)
	var row = []
	if not G.is_eq(it):
		row.append(btn('สวมใส่', func(): G.equip(id); open_bag()))
		row.append(btn('ย่อย 💠%d' % G.salv_val(it), func(): G.salv_one(id); open_bag(), false, '#d6204a'))
	row.append(btn('กลับ', open_bag))
	btns(row)

func _forge(id: int) -> void:
	var r = G.forge(id)
	if r == null or forge_view == null:
		return
	var view = forge_view
	view.start(r.from, r.ok)
	for ms in [.3, .65, 1.0]:
		get_tree().create_timer(ms).timeout.connect(func(): if view == forge_view: Sfx.play(1400, .09, 'square', 500, .08))
	await get_tree().create_timer(1.2).timeout
	if view != forge_view or sheet_tab != 'item' or sel_item != id:
		return
	var it = G.find_item(id)
	if r.ok:
		Sfx.play(500, .6, 'triangle', 1600, .14)
		W.burst(W.H.x, W.H.y - 20 * Data.K, Data.AURA[Data.tier(it.plus)] if Data.tier(it.plus) else '#ffffff', 40, 150)
		if Data.tier(it.plus) > Data.tier(r.from):
			W.toast('✦ ออร่าระดับใหม่! ' + G.iname(it), Data.AURA[Data.tier(it.plus)])
	else:
		Sfx.play(180, .6, 'sawtooth', 50, .14)
	await get_tree().create_timer(1.4).timeout
	if view == forge_view and sheet_tab == 'item' and sel_item == id:
		show_item(id, ('✨ สำเร็จ! +%d' % it.plus) if r.ok else '💥 พลาด!')

class ForgeView extends Control:
	var it: Dictionary
	var p = Painter.new()
	var t0 = -99.0
	var from = 0
	var ok = true
	func start(f: int, o: bool) -> void:
		from = f; ok = o
		t0 = Time.get_ticks_msec() / 1000.0
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		_paint()
		p.end()
	func _paint() -> void:
		var t = Time.get_ticks_msec() / 1000.0
		var f = t - t0
		var w = size.x; var h = size.y
		var cx = w / 2; var cy = h / 2
		p.begin(self)
		# background: radial blue
		p.round_rect(0, 0, w, h, 14, '#0e1433')
		p.glow(cx, cy, w * .6, '#33468f', .9)
		var shown = it.duplicate()
		if f < 1.2:
			shown.plus = from
		var pt = Data.tier(shown.plus)
		if pt:
			p.save(); p.translate(cx, cy); p.rotate(t * .35)
			var n = pt * 3 + 3
			for i in n:
				p.rotate(TAU / n)
				p.tri([[0, 0], [170, -9], [170, 9]], Data.AURA[pt] + '22')
			p.restore()
		var shk = 0.0
		if f < 1.2 and [.3, .65, 1.0].any(func(k): return f > k and f < k + .12):
			shk = randf_range(-3.5, 3.5)
		elif f >= 1.2 and f < 1.7 and not ok:
			shk = randf_range(-6, 6) * (1.7 - f)
		p.save()
		p.translate(cx + shk, cy + (6 if it.s == 'a' else 0))
		var z = 2.8 if it.s == 'w' else 2.0 if it.s == 'a' else 2.7
		p.scale(z, z)
		Art.gear(p, shown, t)
		p.restore()
		if f < 1.2:
			for k in [.3, .65, 1.0]:
				var d: float = f - k
				if d > -.22 and d < 0:
					p.save(); p.translate(cx + 45, cy - 30)
					p.rotate(-.2 + (max(0, (d + .08) / .08) * -.9) + ((-.08 - d) * 3 if d < -.08 else 0.0))
					p.line([[0, 0], [34, -14]], '#8a5a2b', 6)
					p.rect(-9, -12, 16, 26, '#cbd5e1')
					p.restore()
				if d >= 0 and d < .28:
					p.alpha = 1 - d / .28
					for i in 22:
						var an = Data.hsh(i + k * 50) * TAU
						var R = d * (120 + Data.hsh(i) * 260)
						p.line([[cx + 20 + cos(an) * R, cy - 7 + sin(an) * R * .7 + d * d * 200], [cx + 20 + cos(an) * (R + 9), cy - 7 + sin(an) * (R + 9) * .7 + d * d * 200]], '#ffd23f' if i % 2 else '#fff', 2)
					p.alpha = 1
		elif f < 2.8:
			var d = f - 1.2
			var al: float = max(0, 1 - d / 1.6)
			if ok:
				var c: String = Data.AURA[Data.tier(it.plus)] if Data.tier(it.plus) else '#ffe45c'
				p.glow(cx, cy, 40 + d * 190, c, al * .9)
				p.alpha = al
				for i in 3:
					var R = (d - i * .14) * 220
					if R > 0:
						p.arc(cx, cy, R, 0, TAU, '#fff' if i == 0 else c, 4 - i)
				for i in 34:
					var an = Data.hsh(i) * TAU
					var R = d * (60 + Data.hsh(i + 4) * 170)
					p.star(cx + cos(an) * R, cy + sin(an) * R * .65, 2 + Data.hsh(i + 8) * 5, c if i % 3 else '#fff')
				p.alpha = 1
				if d < .18:
					p.rect(0, 0, w, h, Color(1, 1, 1, 1 - d / .18))
			else:
				p.rect(0, 0, w, h, Color(.75, .04, .16, al * .45))
				p.alpha = al
				p.line([[cx - 40, 20], [cx - 12, 55], [cx - 24, 70], [cx + 10, 96], [cx - 2, 132]], '#fff', 2)
				p.line([[cx - 12, 55], [cx + 30, 48], [cx + 52, 66]], '#fff', 1.5)
				for i in 16:
					var x = cx - 50 + Data.hsh(i) * 100
					var y = 60 + d * d * (70 + Data.hsh(i + 2) * 80) + Data.hsh(i + 6) * 30
					p.tri([[x, y], [x + 7, y + 3], [x + 2, y + 9]], '#94a3b8')
				p.alpha = 1
			p.alpha = min(1, (2.8 - f) * 2)
			p.text('สำเร็จ! +%d' % it.plus if ok else 'พลาด!', cx, h - 14, 24, '#ffe45c' if ok else '#ff6a88', '#10173a', 5)
			p.alpha = 1

# ---------- salvage many at once ----------
func open_pick() -> void:
	picked.clear()
	armed = false
	draw_pick()

func draw_pick() -> void:
	var S: Dictionary = G.S
	sheet_open('pick')
	var list: Array = S.bag.duplicate()
	list.sort_custom(func(a, b): return a.r > b.r if a.r != b.r else G.power(a) > G.power(b))
	for id in picked.keys():
		if not list.any(func(i): return i.id == id):
			picked.erase(id)
	var chosen = list.filter(func(i): return picked.has(i.id))
	var gain = 0
	var risk = 0
	for i in chosen:
		gain += G.salv_val(i)
		if i.r >= 2 or G.keep(i):
			risk += 1
	h3('เลือกย่อย %d/%d' % [list.size(), Data.BAG])
	para('แตะของเพื่อเลือก หรือเลือกยกกลุ่ม (ข้ามของตีบวกและของที่ดีกว่าที่ใส่)')
	var chips = HFlowContainer.new()
	for r in 4:
		var n = list.filter(func(x): return x.r == r and not G.keep(x)).size()
		var b = btn('%s (%d)' % [Data.RAR[r].n, n], func(): _pick_group(r))
		style_btn(b, Color('#1b2552'), 12, Color(Data.RAR[r].c), 3)
		b.add_theme_font_size_override('font_size', 12)
		chips.add_child(b)
	var all_b = btn('ทั้งหมด', func(): _pick_group(-1), false, '#1b2552')
	all_b.add_theme_font_size_override('font_size', 12)
	chips.add_child(all_b)
	var clr = btn('ล้าง', func(): picked.clear(); armed = false; draw_pick(), false, '#1b2552')
	clr.add_theme_font_size_override('font_size', 12)
	chips.add_child(clr)
	sheet_body.add_child(chips)
	var cells = []
	for it in list:
		var id: int = it.id
		var toggle = func():
			if picked.has(id):
				picked.erase(id)
			else:
				picked[id] = true
			armed = false
			draw_pick()
		cells.append(cell(it, toggle, picked.has(id)))
	if cells.is_empty():
		para('ยังไม่มีของ')
	else:
		grid(cells)
	if armed:
		para('มีของล้ำค่า ตำนาน ตีบวก หรือดีกว่าที่ใส่ %d ชิ้น กดอีกครั้งเพื่อยืนยัน' % risk, 13, Color('#d6204a'))
	btns([btn('%s %d ชิ้น · 💠%d' % ['ยืนยันย่อย' if armed else 'ย่อย', chosen.size(), gain], func(): _salv_picked(risk), chosen.is_empty(), '#d6204a'), btn('กลับ', open_bag)])

func _pick_group(r: int) -> void:
	var g: Array = G.S.bag.filter(func(i): return (r < 0 or i.r == r) and not G.keep(i))
	var all = g.all(func(i): return picked.has(i.id))
	for i in g:
		if all: picked.erase(i.id)
		else: picked[i.id] = true
	armed = false
	draw_pick()

func _salv_picked(risk: int) -> void:
	if picked.is_empty():
		return
	if not armed and risk > 0:
		armed = true
		draw_pick()
		return
	var ids = picked.keys()
	picked.clear()
	armed = false
	G.salv_ids(ids)

# ---------- stats ----------
func open_stat() -> void:
	var S: Dictionary = G.S
	var s = G.stats()
	sheet_open('stat')
	h3('%s %s Lv %d' % [G.job().ic, G.title(), S.lv])
	# class advancement
	var tr: int = G.tier()
	if tr < 2:
		var nl: int = Data.TIER_LV[tr + 1]
		var si: int = 8 + tr
		var bd: Dictionary = G.buff_def(si)
		var txt = '🎖️ ขั้นถัดไป: [b]%s[/b] (Lv %d)\nโจมตีและพลังชีวิต ×%.2f · ปลดสกิลบัพ %s %s\n[font_size=12]%s[/font_size]' % [G.title(null, tr + 1), nl, Data.TIER_MUL[tr + 1] / Data.TIER_MUL[tr], bd.ic, bd.n, G.skill_desc(si, 1)]
		stat_box(txt)
		btns([btn('🎖️ เลื่อนขั้นอาชีพ' if G.can_advance() else '🔒 ต้อง Lv %d' % nl, func(): G.advance(); open_stat(), not G.can_advance(), '#b0218a')])
	else:
		stat_box('🎖️ ขั้นสูงสุดแล้ว: [b]%s[/b]' % G.title())
	# item sets being worn
	var sets = []
	for k in Data.SETS:
		var n = G.set_n(k)
		if n > 0:
			var d: Dictionary = Data.SETS[k]
			sets.append('[color=%s]◈ ชุด%s %d/3[/color]\n%s 2 ชิ้น: %s\n%s 3 ชิ้น: %s' % [Color(d.c).darkened(.35).to_html(false), d.n, mini(n, 3), '✅' if n >= 2 else '▫️', d.t2, '✅' if n >= 3 else '▫️', d.t3])
	if not sets.is_empty():
		stat_box('\n'.join(sets))
	stat_box('พลังโจมตี [b]%d[/b] · พลังชีวิต [b]%d[/b]\nคริติคอล [b]%d%%[/b] · ความเร็วตี [b]%+d%%[/b]\nป้องกัน [b]%d[/b] (ลดดาเมจ %d%%) · ดูดเลือด [b]%s%%[/b]' % [s.atk, s.hp, s.crit, s.spd, s.def, round(G.reduction(s.def) * 100), str(snappedf(s.leech, .1))])
	para('แต้มคงเหลือ %d' % S.pts, 14, INK)
	for k in [['str', '💪 พลัง', 'โจมตี +3'], ['vit', '❤️ กายา', 'ชีวิต +24 ป้องกัน +0.6'], ['agi', '🌪️ ว่องไว', 'คริ +0.8% ความเร็ว +2%']]:
		var key: String = k[0]
		item_row('%s %d' % [k[1], S[key]], k[2], [btn('+1', func(): G.add_pt(key, 1), S.pts < 1), btn('+5', func(): G.add_pt(key, 5), S.pts < 5)])
	btns([btn('แจกแต้มอัตโนมัติ', G.auto_pts, S.pts < 1)])
	btns([btn('🔁 เปลี่ยนตัวละคร', _to_select), btn('ลบตัวละครนี้', _reset, false, '#d6204a')])

## save, stop the world and go back to the character select screen
func _to_select() -> void:
	G.save()
	W.running = false
	close_sheet()
	menu()

func _reset() -> void:
	var now = Time.get_ticks_msec() / 1000.0
	if now - sure > 3:
		sure = now
		W.toast('แตะอีกครั้งเพื่อลบตัวละคร', '#ff9a9a')
		return
	G.delete_save(G.S.job)
	W.reset_all()
	G.save()
	skill_bar()
	close_sheet()

# ---------- skills ----------
func open_skills() -> void:
	var S: Dictionary = G.S
	var p = G.sk_pts()
	sheet_open('skill')
	h3('สกิล' + G.title())
	para('แต้มสกิล %d (ได้ 1 แต้มต่อเลเวล) · ใส่ได้ 4 ท่า ออโต้ใช้ตามช่อง' % p)
	for i in Data.SKILLS.size():
		var k: Dictionary = G.sk(i)
		var open: bool = G.sk_open(i)
		var l = G.skl(i)
		var on: bool = S.slots.has(i)
		var right = []
		if open:
			right.append(btn('อัป' if l < Data.SKMAX else 'MAX', func(): G.up_skill(i), not (p > 0 and l < Data.SKMAX)))
			right.append(btn('ใส่แล้ว' if on else 'ใส่', func(): G.toggle_slot(i), false, '#12a150' if on else '#8793a8'))
		else:
			right.append(label('🔒', 18))
		item_row('%s %s %s' % [k.ic, k.n, ('Lv%d' % l) if open else ''], G.skill_desc(i, l) if open else 'ปลดเมื่อ%s · %s' % [G.sk_need(i), G.skill_desc(i, 1)], right, not open)
	btns([btn('อัปอัตโนมัติ (ท่าที่ใส่)', G.auto_skill_pts, p < 1), btn('คืนแต้ม (ฟรี)', func(): G.S.sk = {}; G.save(); G.changed.emit(), false, '#d6204a')])

# ---------- map ----------
func open_map() -> void:
	var S: Dictionary = G.S
	sheet_open('map')
	h3('แผนที่โรงเรียน')
	# where the hero is, on a picture of the school
	var where = ('📍 อยู่ใน %s ชั้น %d' % [Data.DUN[W.dun.i].n, W.dun.f]) if W.dun != null else ('📍 อยู่ที่ ' + Data.ZONES[W.zone].n)
	para(where, 15, BLUE)
	var mm = MiniMap.new()
	mm.custom_minimum_size = Vector2(0, 160)
	mm.size_flags_horizontal = SIZE_EXPAND_FILL
	sheet_body.add_child(mm)
	var info = para('แตะโซนหรืออาคารบนแผนที่เพื่อเลือกที่จะไป', 13, SUB)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var go = btn('เลือกที่หมายบนแผนที่', func(): map_action.call(), true, '#12a150')
	btns([go])
	mm.picked.connect(func(kind: String, i: int): _map_pick(kind, i, info, go))
	if W.dun != null:
		para('ผังชั้นนี้ · 🪜 บันได (เขียว = ขึ้นได้) · จุดแดง = มอน', 13, INK)
		var fm = MiniMap.new(true)
		fm.custom_minimum_size = Vector2(0, 120)
		fm.size_flags_horizontal = SIZE_EXPAND_FILL
		sheet_body.add_child(fm)
	para('🏫 ลุยในอาคาร' + ('' if S.boss > 0 or S.lv >= 10 else ' · เปิดเมื่อชนะบอสหรือ Lv 10'), 14, INK)
	for i in Data.DUN.size():
		var d: Dictionary = Data.DUN[i]
		var b = int(S.dun.get(str(i), 0))
		var o = G.unlocked_dun(i)
		var done: bool = b >= d.floors
		var prog = ('สถิติชั้น %d' % b) if d.floors == 999 else ('ผ่าน %d/%d ชั้น' % [b, d.floors])
		item_row(('✅ ' if done else '') + d.n, 'Lv %d+ · %s · ◈ ดรอปชุด%s' % [d.lv, prog, Data.SETS[d.theme].n],[btn('🔒' if not o else 'ฟาร์มซ้ำ' if done else 'เข้า', func(): W.enter(i); close_sheet(), not o)])
	para('🌳 กลางแจ้ง', 14, INK)
	for i in 3:
		var z: Dictionary = Data.ZONES[i]
		var lock: bool = S.lv < z.need
		var here: bool = i == W.zone and W.dun == null
		item_row(z.n, z.lv + (' · ต้อง Lv %d' % z.need if lock else '') + (' · ◈ ดรอปชุดพญาวานร' if i == 2 else ''),[btn('อยู่ที่นี่' if here else '🔒' if lock else 'ไป', func(): W.travel(i); close_sheet(), lock or here)])
	para('ร้านสวัสดิการ', 14, INK)
	item_row('🧪 ยาฟื้นพลัง x5', 'มีอยู่ %d' % S.pot, [btn('🪙100', func(): G.S.gold -= 100; G.S.pot += 5; G.save(); G.changed.emit(), S.gold < 100)])
	item_row('💠 หินตีบวก x5', 'มีอยู่ %d' % S.stone, [btn('🪙250', func(): G.S.gold -= 250; G.S.stone += 5; G.save(); G.changed.emit(), S.gold < 250)])

var map_action: Callable = func(): pass

## a zone or building was tapped on the picture map: describe it and set up the go button
func _map_pick(kind: String, i: int, info: Label, go: Button) -> void:
	var S: Dictionary = G.S
	if kind == 'dun':
		var d: Dictionary = Data.DUN[i]
		var b = int(S.dun.get(str(i), 0))
		var o: bool = G.unlocked_dun(i)
		var done: bool = b >= d.floors
		var prog = ('สถิติชั้น %d' % b) if d.floors == 999 else ('ผ่าน %d/%d ชั้น' % [b, d.floors])
		info.text = '🏫 %s · Lv %d+ · %s · บอส %s · ◈ ดรอปชุด%s' % [d.n, d.lv, prog, d.bn, Data.SETS[d.theme].n]
		var here: bool = W.dun != null and W.dun.i == i
		go.text = 'อยู่ที่นี่' if here else '🔒 ยังล็อก (ผ่านอาคารก่อนหน้าก่อน)' if not o else ('ฟาร์มซ้ำ ' if done else 'เข้า ') + d.n
		go.disabled = here or not o
		map_action = func(): W.enter(i); close_sheet()
	else:
		var z: Dictionary = Data.ZONES[i]
		var lock: bool = S.lv < z.need
		var here: bool = i == W.zone and W.dun == null
		info.text = '%s · %s%s' % [z.n, z.lv, ' · ◈ ดรอปชุดพญาวานร' if i == 2 else '']
		go.text = 'อยู่ที่นี่' if here else '🔒 ต้อง Lv %d' % z.need if lock else 'ไป ' + z.n
		go.disabled = here or lock
		map_action = func(): W.travel(i); close_sheet()
	Sfx.play(800, .06, 'sine', 1000, .03)

# ---------- gacha ----------
func open_gacha() -> void:
	var S: Dictionary = G.S
	sheet_open('gacha')
	h3('🎰 ตู้กาชาสวัสดิการ')
	para('มีคูปอง 🎟️ %d · ได้จากผ่านชั้นในอาคาร บอส และภารกิจ' % S.tk, 14, INK)
	btns([btn('สุ่ม 1 · 🎟️1', func(): _pull(1), S.tk < 1, '#f08a00'), btn('สุ่ม 10 · 🎟️9\nการันตีล้ำค่าขึ้นไป', func(): _pull(10), S.tk < 9, '#f08a00')])
	btns([btn('แลกคูปอง 1 ใบ · 🪙500', func(): G.S.gold -= 500; G.S.tk += 1; G.save(); G.changed.emit(), S.gold < 500)])
	var b = G.gacha_base()
	stat_box('อัตรา: สัตว์เลี้ยง 3%% · ตำนาน 6%% · ล้ำค่า 18%% · หายาก 38%% · วัตถุดิบ 35%%\nการันตีตำนานหรือสัตว์เลี้ยงภายใน %d ครั้ง\nของที่ได้ตอนนี้: หายาก Lv%d · ล้ำค่า Lv%d · ตำนาน Lv%d' % [30 - S.pity, b + 1, b + 3, b + 5])
	para('สัตว์เลี้ยง (ได้ซ้ำ = เลเวลขึ้น สูงสุด 10)', 14, INK)
	var any = false
	for k in Data.PETS:
		if not S.pets.has(k):
			continue
		any = true
		var d: Dictionary = Data.PETS[k]
		var key: String = k
		item_row('%s %s Lv%d' % [d.ic, d.n, G.pet_lv(k)], d.t + ' เพิ่มขึ้นตามเลเวล · ช่วยโจมตี', [btn('ใช้อยู่' if S.pet == k else 'พาไป', func(): G.S.pet = key; G.save(); G.changed.emit(), S.pet == k)])
	if not any:
		para('ยังไม่มี ลองสุ่มดู')

func _pull(n: int) -> void:
	var res = G.pull(n)
	if res.is_empty():
		return
	var top = 0
	for a in res:
		top = max(top, a.r)
	_clear_card()
	var t = label('🌟 สัตว์เลี้ยง!' if top >= 4 else '🔥 ตำนาน!' if top == 3 else 'ผลการสุ่ม', 24, Color('#0d4a9c'))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(t)
	var g = GridContainer.new()
	g.columns = 1 if n == 1 else 2
	g.add_theme_constant_override('h_separation', 6)
	g.add_theme_constant_override('v_separation', 6)
	card.add_child(g)
	for i in res.size():
		var a: Dictionary = res[i]
		var pc = PanelContainer.new()
		var s = sb(Color('#171f4d'), 12, 6, Color(a.c), 3)
		if a.r >= 3:
			s.shadow_color = Color(a.c); s.shadow_size = 10
		pc.add_theme_stylebox_override('panel', s)
		pc.size_flags_horizontal = SIZE_EXPAND_FILL
		var v = VBoxContainer.new()
		v.add_theme_constant_override('separation', 0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		pc.add_child(v)
		if a.has('item'):
			var ic = gear_icon(a.item, 38)
			ic.size_flags_horizontal = SIZE_SHRINK_CENTER
			v.add_child(ic)
		else:
			var ic = label(a.ic, 24, Color.WHITE)
			ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(ic)
		var nm = label(a.n, 12, Color(a.c))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		var sm = label(a.s, 10, Color(1, 1, 1, .8))
		sm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sm)
		g.add_child(pc)
		pc.modulate.a = 0
		var tw = create_tween()
		tw.tween_interval(i * .13)
		tw.tween_callback(func(): Sfx.play(400 + a.r * 200, .18 + a.r * .1, 'triangle', 700 + a.r * 350, .08))
		tw.tween_property(pc, 'modulate:a', 1.0, .3)
	card.add_child(btn('ตกลง', func(): modal.visible = false; open_gacha()))
	modal.visible = true

# ---------- start menu ----------
func _clear_card() -> void:
	for c in card.get_children():
		card.remove_child(c)
		c.queue_free()

func menu() -> void:
	_clear_card()
	var t = label('นักล่าแก้ว', 28, Color('#0d4a9c'))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(t)
	for s in ['เศษแก้ววิเศษปลุกอสูรในโรงเรียนเนตรแก้ววิทยา\nเก็บเวล ฟาร์มของ ตีบวก แล้วโค่นพญาวานรแก้ว', '⚔️ ออโต้ฟาร์มเปิดอยู่\n🕹️ ลากนิ้วบนจอ = เดินเอง (คีย์บอร์ด WASD, 1-4 สกิล, Q ยา)\n🔴 บอสปล่อยวงแดง ลากออกมาให้ทัน']:
		var l = label(s, 14)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(l)
	var h = label('เลือกตัวละคร · แต่ละอาชีพแยกเลเวล ของ สกิลกันคนละตัว', 14, INK)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(h)
	for k in Data.JOB_ORDER:
		card.add_child(_job_card(k))
	var n = label('เกมสมมติ โรงเรียนและสถานที่ทั้งหมดแต่งขึ้น', 11, Color('#778899'))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(n)
	modal.visible = true

## one class on the select screen: its own character (level, gold) or "create"
func _job_card(k: String) -> Control:
	var j: Dictionary = Data.JOBS[k]
	var raw = G.load_raw(k)
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override('panel', sb(Color('#eef4ff') if raw != null else Color('#f6f7fa'), 12, 8, Color('#c9d8f0'), 1))
	var row = HBoxContainer.new()
	row.add_theme_constant_override('separation', 8)
	var v = VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override('separation', 0)
	var tname: String = Data.JTITLE[k][clampi(int(raw.get('tier', 0)), 0, 2)] if raw != null else j.n
	v.add_child(label('%s %s' % [j.ic, tname] + (' · Lv %d' % int(raw.get('lv', 1)) if raw != null else ''), 15))
	var bits = ['โจมตี %d%%' % roundi(j.atk * 100), 'ชีวิต %d%%' % roundi(j.hp * 100)]
	if j.spd: bits.append('ความเร็ว %+d%%' % j.spd)
	if j.crit: bits.append('คริ +%d%%' % j.crit)
	if j.def: bits.append('ป้องกัน +%d' % j.def)
	v.add_child(label(j.t + '\n' + ' · '.join(bits), 11, Color('#667788')))
	row.add_child(v)
	var b = btn('เล่นต่อ' if raw != null else 'สร้าง', func(): _start(raw == null, k), false, '#12a150' if raw != null else null)
	b.add_theme_font_size_override('font_size', 13)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(b)
	pc.add_child(row)
	return pc

func _start(is_new: bool, job := 'sword') -> void:
	modal.visible = false
	W.begin(job, is_new)
	_last_slots = []
	skill_bar_if_changed()
	hud()

# ---------- fps box (index.html?perf) ----------
var fps_lbl: Label
var _ft: Array = []
var _fps_t = 0.0
var _hitches = 0

func show_fps() -> void:
	fps_lbl = label('', 12, Color('#7dff9a'))
	fps_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override('panel', sb(Color(0, 0, 0, .7), 8, 4))
	pc.add_child(fps_lbl)
	pc.position = Vector2(8, 120)
	pc.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pc)

func _fps_tick(dt: float) -> void:
	if fps_lbl == null:
		return
	_ft.append(dt)
	if dt > .025:
		_hitches += 1
	_fps_t += dt
	if _fps_t < .5:
		return
	var total = 0.0
	var worst = 0.0
	for x in _ft:
		total += x
		worst = max(worst, x)
	var gpu = RenderingServer.get_video_adapter_name()
	fps_lbl.text = '%d fps · avg %.1f ms · worst %.0f ms\nslow frames (>25ms): %d in 0.5s\nGPU: %s\nscreen: %dx%d' % [
		round(_ft.size() / total), total / _ft.size() * 1000, worst * 1000, _hitches, gpu,
		get_viewport().get_visible_rect().size.x * get_viewport().get_final_transform().x.x,
		get_viewport().get_visible_rect().size.y * get_viewport().get_final_transform().y.y]
	_ft.clear()
	_fps_t = 0
	_hitches = 0

## left and right edge of the UI column
func column() -> Vector2:
	var w = min(size.x, COLUMN_MAX)
	var x0 = (size.x - w) / 2
	return Vector2(x0, x0 + w)
