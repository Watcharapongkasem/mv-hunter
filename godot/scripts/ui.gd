extends Control
## HUD, joystick, bottom sheets and dialogs. Replaces index.html + style.css + the HTML parts of the menus.

const BLUE := Color('#1766c4')
const INK := Color('#17335c')
const SUB := Color('#556677')

var th: Theme
var lbl_lv: Label; var lbl_gold: Label; var lbl_stone: Label; var lbl_tk: Label
var hp_bar: ProgressBar; var hp_txt: Label; var mp_bar: ProgressBar; var mp_txt: Label; var mpot_btn: Button; var mpot_count: Label; var dodge_btn: Button
var pending_bf = null # [item id, buff] rolled and not yet accepted or refused
var xp_bar: ProgressBar; var xp_txt: Label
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
var press_at = Vector2.ZERO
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
var party_box: VBoxContainer
var party_cards: Array = [] # one per hero: {btn, name, hp, todo}
const HERO_TABS := ['bag', 'item', 'stat', 'skill', 'shop', 'forge', 'forgeitem', 'buff', 'buffitem'] # menus that are about one hero
const NPC_TABS := ['shop', 'forge', 'forgeitem', 'gacha', 'buff', 'buffitem'] # only open at the market
var npc_bar: HBoxContainer # the three merchants, shown at the market in place of the skills
var market_lbls: Array = [] # footer button: icon, name

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_build_theme()
	theme = th
	_build_stage()
	_build_header()
	_build_footer()
	_build_pad()
	_build_party()
	_build_npc_bar()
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
		Sfx.cue('ui_click', 700, .04, 'sine', 900, .02)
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
	for pair in [['#e8375f', 'hp'], ['#2f8fe8', 'mp'], ['#9a5cf0', 'xp']]:
		var holder = Control.new()
		holder.custom_minimum_size = Vector2(0, 16 if pair[1] == 'hp' else 11)
		var b = bar(Color(pair[0]))
		b.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		holder.add_child(b)
		b.custom_minimum_size = Vector2.ZERO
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
		elif pair[1] == 'mp':
			mp_bar = b; mp_txt = t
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
	qp.position = Vector2(8, 100)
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
	for k in [['bag', '🎒', 'กระเป๋า', open_bag], ['stat', '🧑', 'ตัวละคร', open_stat], ['skill', '✨', 'สกิล', open_skills], ['map', '🗺️', 'แผนที่', open_map], ['market', '🏪', 'ตลาด', market_button]]:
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
			if k[0] == 'market':
				market_lbls.append(l)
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
	pad.add_theme_constant_override('separation', 6)
	pad.alignment = BoxContainer.ALIGNMENT_END
	add_child(pad)
	skill_box = HBoxContainer.new()
	skill_box.add_theme_constant_override('separation', 6)
	pad.add_child(skill_box)
	pot_btn = _round_btn('🧪', W.drink)
	pad.add_child(pot_btn)
	mpot_btn = _round_btn('💧', W.drink_mp)
	pad.add_child(mpot_btn)
	dodge_btn = _round_btn('กลิ้ง', func(): W.dodge())
	dodge_btn.add_theme_font_size_override('font_size', 15)
	style_btn(dodge_btn, Color('#1f4a66'), 30, Color('#8fe8ff'), 3)
	pad.add_child(dodge_btn)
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
	for i in G.C.slots:
		var b: Button
		if i == null:
			b = _round_btn('+', open_skills)
		else:
			var idx: int = i
			b = _round_btn(G.sk(idx).ic, func(): W.skill(idx))
		skill_box.add_child(b)
		skill_btns.append([i, b])

# ---------- market ----------
func market_button() -> void:
	close_sheet()
	if W.in_market():
		W.leave_market()
	else:
		W.to_market()
	hud()

func _build_npc_bar() -> void:
	npc_bar = HBoxContainer.new()
	npc_bar.add_theme_constant_override('separation', 6)
	npc_bar.visible = false
	add_child(npc_bar)
	for k in Data.NPCS:
		var key: String = k
		var b = btn('%s %s' % [Data.NPCS[k].ic, Data.NPCS[k].n], func(): open_npc(key))
		b.add_theme_font_size_override('font_size', 13)
		style_btn(b, Color('#2a1f66'), 14, Color('#ffd23f'), 2)
		npc_bar.add_child(b)

func open_npc(k: String) -> void:
	match k:
		'shop': open_shop()
		'forge': open_forge()
		'gacha': open_gacha()
		'buff': open_buff()

## a tap (not a drag) on a merchant opens its menu
func _tap_npc(at: Vector2) -> void:
	if not W.in_market():
		return
	var q: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * at
	for k in Data.NPCS:
		if q.distance_to(Vector2(Data.NPCS[k].x, Data.NPCS[k].y - 12)) < 16:
			Sfx.cue('ui_click', 700, .04, 'sine', 900, .02)
			open_npc(k)
			return

# ---------- shop ----------
func open_shop() -> void:
	var S: Dictionary = G.S
	sheet_open('shop')
	h3('🛒 ร้านค้าสวัสดิการ')
	para('ของจากร้านสุ่มบัพให้ตอนซื้อ เปลี่ยนได้ที่ผู้ปลุกบัพ', 12, SUB)
	para('มีเงิน 🪙%d · ของตามเลเวลของ%s (Lv %d)\nของล้ำค่า ตำนาน ชิ้นชุด เข็มขัด สร้อย แหวน ไม่มีขาย ต้องดรอปเท่านั้น' % [S.gold, G.title(), G.shop_lv()], 13, INK)
	para('เสบียง', 14, INK)
	for pack in Data.STONE_PACKS:
		var n: int = pack[0]; var cost: int = pack[1]
		item_row('💠 หินตีบวก x%d' % n, 'มีอยู่ %d' % S.stone, [btn('🪙%d' % cost, func(): G.buy_supply('stone', n, cost), S.gold < cost)])
	item_row('🧪 ยาฟื้นพลัง x5', 'มีอยู่ %d' % S.pot, [btn('🪙100', func(): G.buy_supply('pot', 5, 100), S.gold < 100)])
	var mn: int = Data.MPOT_PACK[0]; var mc: int = Data.MPOT_PACK[1]
	item_row('💧 ยามานา x%d' % mn, 'ฟื้นมานา %d%% · มีอยู่ %d' % [Data.MPOT * 100, S.mpot], [btn('🪙%d' % mc, func(): G.buy_supply('mpot', mn, mc), S.gold < mc)])
	_automp_row()
	for s in Data.SHOP_SLOTS:
		para('%s %s' % [Data.SLOT[s].ic, Data.SLOT[s].n], 14, INK)
		for r in 2:
			_shop_row(s, r)

func _shop_row(s: String, r: int) -> void:
	var it: Dictionary = G.shop_item(s, r)
	var cost: int = G.price(it)
	var small = '%s · %s' % [Data.RAR[r].n, G.stat1(it)]
	for a in it.af:
		small += ' · %s +%d' % [Data.AFF[a[0]], a[1]]
	small += '\n✨ สุ่มบัพตอนซื้อ'
	var slot: String = s
	var rar: int = r
	item_row(G.iname(it) + ('  ▲ดีกว่า' if G.is_better(it) else ''), small, [btn('🪙%d' % cost, func(): G.buy_item(slot, rar), G.S.gold < cost, '#12a150')])
	var row: HBoxContainer = sheet_body.get_child(sheet_body.get_child_count() - 1)
	var ic = gear_icon(it, 40)
	row.add_child(ic)
	row.move_child(ic, 0)

## the switch for drinking mana potions without being asked
func _automp_row() -> void:
	var on: bool = G.S.automp
	item_row('ใช้ยามานาอัตโนมัติ', 'ทั้งปาร์ตี้ดื่มเองเมื่อมานาต่ำกว่า 20% (เปลืองยา)', [btn('เปิดอยู่' if on else 'ปิดอยู่', func():
		G.S.automp = not G.S.automp
		G.save()
		G.changed.emit()
		if sheet_tab == 'shop':
			open_shop(), false, '#12a150' if on else '#8793a8')])

# ---------- buff keeper ----------
func open_buff() -> void:
	sheet_open('buff')
	h3('✨ ผู้ปลุกบัพ')
	para('มี 🪙%d · จ่ายทองเพื่อสุ่มบัพใหม่ให้อาวุธและชุด แล้วเลือกว่าจะใช้หรือไม่\nแตะของ (บรรทัดบน = ที่%sใส่)' % [G.S.gold, G.title()], 13, INK)
	for k in Data.BUFF_SLOTS:
		var it = G.C.eq[k]
		if it != null:
			_buff_row(it)
	var list: Array = G.S.bag.filter(func(i): return i.s in Data.BUFF_SLOTS)
	list.sort_custom(func(a, b): return G.power(a) > G.power(b))
	para('ในกระเป๋า', 13, INK)
	if list.is_empty():
		para('ยังไม่มีอาวุธหรือชุด')
	for it in list:
		_buff_row(it)

func _buff_row(it: Dictionary) -> void:
	var id: int = it.id
	item_row(G.iname(it), '✨ ' + G.buff_text(it.get('bf')), [btn('เลือก', func(): show_buff(id))])
	var row: HBoxContainer = sheet_body.get_child(sheet_body.get_child_count() - 1)
	var ic = gear_icon(it, 40)
	row.add_child(ic)
	row.move_child(ic, 0)

func show_buff(id: int) -> void:
	var it = G.find_item(id)
	if it == null or not it.s in Data.BUFF_SLOTS:
		open_buff()
		return
	sel_item = id
	sheet_open('buffitem')
	_item_info(it)
	var cost: int = G.reroll_cost(it)
	var offered = pending_bf[1] if pending_bf != null and pending_bf[0] == id else null
	var bf = it.get('bf')
	stat_box('บัพตอนนี้: [b]%s[/b]%s' % [G.buff_text(bf), '' if bf == null else ' (สูงสุด %d)' % G.buff_top(bf[0], it.r)])
	if offered != null:
		stat_box('[color=#0f7a3a]บัพใหม่: [b]%s[/b] (สูงสุด %d)[/color]' % [G.buff_text(offered), G.buff_top(offered[0], it.r)])
		btns([btn('✅ ใช้บัพใหม่', func():
			var take = pending_bf
			pending_bf = null
			G.apply_buff(take[0], take[1])
			show_buff(id), false, '#12a150'),
			btn('เก็บบัพเดิม', func():
				pending_bf = null
				show_buff(id), false, '#8793a8')])
	sheet_body.add_child(btn('🎲 สุ่มบัพใหม่ · 🪙%d' % cost, func():
		var got = G.reroll_buff(id)
		if got != null:
			pending_bf = [id, got]
			Sfx.play(600, .5, 'triangle', 1500, .1)
		show_buff(id), G.S.gold < cost, '#8a3fd0'))
	para('มี 🪙%d%s' % [G.S.gold, ' · สุ่มอีกครั้งจะทิ้งบัพใหม่ที่ยังไม่ได้เลือก' if offered != null else ''], 13, INK)
	btns([btn('กลับ', open_buff)])

# ---------- forge ----------
func open_forge() -> void:
	var S: Dictionary = G.S
	sheet_open('forge')
	h3('⚒️ ช่างตีบวก')
	para('มี 🪙%d 💠%d · หินซื้อได้ที่ร้านค้า\nแตะของที่จะตีบวก (บรรทัดบน = ที่%sใส่)' % [S.gold, S.stone, G.title()], 13, INK)
	var worn = []
	for k in Data.SLOT_ORDER:
		var it = G.C.eq[k]
		if it != null:
			var id: int = it.id
			worn.append(cell(it, func(): show_forge(id)))
	grid(worn)
	var list: Array = S.bag.duplicate()
	list.sort_custom(func(a, b): return G.power(a) > G.power(b))
	var cells = []
	for it in list:
		var id: int = it.id
		cells.append(cell(it, func(): show_forge(id)))
	para('ในกระเป๋า', 13, INK)
	if cells.is_empty():
		para('ยังไม่มีของ')
	else:
		grid(cells)

func show_forge(id: int, msg := '') -> void:
	var it = G.find_item(id)
	if it == null:
		open_forge()
		return
	sel_item = id
	sheet_open('forgeitem')
	_item_info(it)
	var res = para(msg, 18, INK)
	res.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var c = G.up_cost(it)
	var maxed: bool = it.plus >= 10
	var ft = 'ตีบวกสูงสุดแล้ว' if maxed else '⚒️ ตีบวก +%d · สำเร็จ %d%%\n🪙%d 💠%d%s' % [it.plus + 1, Data.RATE[it.plus], c.gold, c.stone, ' · พลาดแล้วลด 1' if it.plus >= 6 else '']
	sheet_body.add_child(btn(ft, func(): _forge(id), maxed or G.S.gold < c.gold or G.S.stone < c.stone, '#f08a00'))
	para('มี 🪙%d 💠%d' % [G.S.gold, G.S.stone], 13, INK)
	var back = [btn('กลับ', open_forge)]
	if not maxed and G.S.stone < c.stone:
		back.append(btn('🛒 ไปซื้อหิน', open_shop, false, '#12a150'))
	btns(back)

# ---------- party ----------
## what is waiting for hero h: promotion, unspent points, or better gear in the bag
func todo(h: Dictionary) -> String:
	return G.as_hero(h, func():
		var t = '🎖️' if G.can_advance() else ''
		if h.pts > 0:
			t += '✚'
		if G.S.bag.any(func(it): return G.is_better(it)):
			t += '▲'
		return t)

## the four heroes down the left side; tap one to steer and upgrade it
func _build_party() -> void:
	party_box = VBoxContainer.new()
	party_box.add_theme_constant_override('separation', 5)
	party_box.visible = false
	add_child(party_box)
	for i in Data.JOB_ORDER.size():
		var b = btn('', func(): W.select(i); hud())
		b.custom_minimum_size = Vector2(88, 48)
		var v = VBoxContainer.new()
		v.add_theme_constant_override('separation', 1)
		v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		v.offset_left = 6; v.offset_right = -6; v.offset_top = 3; v.offset_bottom = -5
		v.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(v)
		var l = label('', 12, Color.WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(l)
		var hp = bar(Color('#e8375f'))
		hp.custom_minimum_size = Vector2(0, 7)
		hp.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(hp)
		var mp = bar(Color('#2f8fe8'))
		mp.custom_minimum_size = Vector2(0, 4)
		mp.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(mp)
		party_box.add_child(b)
		party_cards.append({btn = b, name = l, hp = hp, mp = mp, todo = _badge(b, Color('#12a150')), on = -1})

func _party_hud() -> void:
	for i in party_cards.size():
		var c: Dictionary = party_cards[i]
		var h: Dictionary = W.party[i]
		var st: Dictionary = G.as_hero(h.c, func():
			var me = W.H
			W.H = h # running buffs change the maximum
			var v = G.stats()
			W.H = me
			return v)
		c.hp.max_value = st.hp
		c.hp.value = max(0, h.hp)
		c.mp.max_value = st.mp
		c.mp.value = h.mp
		var down: bool = h.down > 0
		c.name.text = '%s %s' % [Data.JOBS[h.c.job].ic, ('ฟื้น %d' % ceili(h.down)) if down else 'Lv%d' % h.c.lv]
		c.btn.modulate = Color(.6, .6, .6) if down else Color.WHITE
		var on = int(i == W.lead)
		if c.on != on:
			c.on = on
			style_btn(c.btn, Color('#4a3aa8') if on else Color('#1b1650d0'), 10, Color('#ffe45c') if on else Color('#5a50b0'), 2)
		_set_badge(c.todo, todo(h.c))

## the row of heroes on top of a hero menu
func hero_tabs(tab: String) -> void:
	var row = HBoxContainer.new()
	row.add_theme_constant_override('separation', 5)
	for i in Data.JOB_ORDER.size():
		var h: Dictionary = G.S.heroes[Data.JOB_ORDER[i]]
		var b = btn('%s %d %s' % [Data.JOBS[h.job].ic, h.lv, todo(h)], func():
			W.select(i)
			if tab == 'item':
				show_item(sel_item)
			elif tab == 'forgeitem':
				open_forge()
			elif tab == 'buffitem':
				open_buff())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_font_size_override('font_size', 12)
		style_btn(b, BLUE if i == W.lead else Color('#8793a8'), 10)
		row.add_child(b)
	sheet_body.add_child(row)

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
			press_at = e.position
			joy_origin = e.position
			joy_vec = Vector2.ZERO
			W.joy = {x = 0.0, y = 0.0, mag = 0.0}
		else:
			joy_origin = null
			W.joy = null
			if e.position.distance_to(press_at) < 12:
				_tap_npc(stage.get_global_transform() * e.position)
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
	party_box.visible = W.running
	party_box.position = Vector2(left, quest_box.position.y + quest_box.size.y + 6)
	if fps_lbl != null:
		fps_lbl.get_parent().position = Vector2(left + party_box.size.x + 6, quest_box.position.y + quest_box.size.y + 6)
	pad.position = Vector2(col.y - pad.size.x - 8, size.y - pad.size.y - foot_panel.size.y - 10)
	auto_btn.position = Vector2(col.y - auto_btn.size.x - 8, pad.position.y - auto_btn.size.y - 8)
	# at the market nobody fights: the skills make way for the merchants
	var market: bool = W.running and W.in_market()
	pad.visible = not market
	auto_btn.visible = not market
	npc_bar.visible = market and not sheet.visible
	npc_bar.position = Vector2((col.x + col.y - npc_bar.size.x) / 2, size.y - npc_bar.size.y - foot_panel.size.y - 10)
	if not W.in_market() and sheet.visible and sheet_tab in NPC_TABS:
		close_sheet()
	market_lbls[0].text = '↩️' if market else '🏪'
	market_lbls[1].text = 'กลับ' if market else 'ตลาด'

func hud() -> void:
	var S: Dictionary = G.S
	var C: Dictionary = G.C
	var s = G.stats()
	_party_hud()
	lbl_lv.text = str(C.lv)
	lbl_gold.text = '🪙 %d' % S.gold
	lbl_stone.text = '💠 %d' % S.stone
	lbl_tk.text = '🎟️ %d' % S.tk
	hp_bar.max_value = s.hp; hp_bar.value = max(0, W.H.hp)
	hp_txt.text = '%d/%d' % [ceili(W.H.hp), s.hp]
	mp_bar.max_value = s.mp; mp_bar.value = W.H.mp
	mp_txt.text = 'MP %d/%d' % [floori(W.H.mp), s.mp]
	var need = G.need(C.lv)
	xp_bar.max_value = need; xp_bar.value = C.xp
	xp_txt.text = 'EXP %d%%' % floori(C.xp * 100.0 / need)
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
		var dry: bool = not lock and W.H.mp < G.sk_mp(i)
		b.modulate = Color(.55, .65, 1.0, .75) if dry else Color(1, 1, 1, .6 if lock else 1.0)
		var veil: CooldownVeil = b.get_node('veil')
		var left_cd: float = W.H.cd[i]
		veil.total = max(veil.total, left_cd) if left_cd > 0 else 0.0
		veil.set_frac(1.0 if lock else left_cd / veil.total if left_cd > 0 else 0.0)
		cd.visible = lock or left_cd > 0
		cd.text = ('🎖️' if C.lv >= Data.SKILLS[i].lv else 'Lv%d' % Data.SKILLS[i].lv) if lock else str(ceili(left_cd))
	var dv: CooldownVeil = dodge_btn.get_node('veil')
	var dcd: float = W.H.roll_cd
	dv.total = maxf(dv.total, dcd) if dcd > 0 else 0.0
	dv.set_frac(dcd / dv.total if dcd > 0 else 0.0)
	if pot_count == null:
		pot_count = _badge(pot_btn, Color('#e8375f'))
	_set_badge(pot_count, str(S.pot))
	if mpot_count == null:
		mpot_count = _badge(mpot_btn, Color('#2f8fe8'))
	_set_badge(mpot_count, str(S.mpot))
	auto_btn.text = 'ออโต้ ✓' if S.auto else 'ออโต้'
	style_btn(auto_btn, Color('#12a150') if S.auto else Color('#5b6b8c'), 22)
	var can_learn: bool = C.slots.any(func(i): return i != null and G.can_up(i))
	_set_badge(foot.skill, '▲' if can_learn else '', '#b0218a')
	_set_badge(foot.stat, ('🎖️' if G.can_advance() else '') + (str(C.pts) if C.pts else ''))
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
	if tab in HERO_TABS:
		hero_tabs(tab)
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
		'shop': open_shop()
		'forge': open_forge()
		'buff': open_buff()
		'pick': draw_pick()

var _last_slots = []
func skill_bar_if_changed() -> void:
	var key = G.C.slots.duplicate()
	key.append(G.C.job) # the icons change with the class
	if _last_slots != key:
		_last_slots = key
		skill_bar()

# ---------- bag ----------
class GearIcon extends Control:
	var it: Dictionary
	var animate = false
	var p = Painter.new()
	var zoom = 1.0
	func _init() -> void:
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	func _init() -> void:
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
		var job: String = G.C.job
		var full: String = Art._full_key(G.C.eq.a)
		var gripping: bool = full != '' and Art._can_grip(G.C.eq.w, job)
		Art.body(p, G.C.eq.a, t, false, false, G.C.eq.h, G.C.eq.g, G.C.eq.f, job, gripping)
		var held: Vector2 = Art._full_hand(full) if full != '' else Vector2(7, -15)
		p.save()
		p.translate(held.x, held.y)
		if job == 'bow':
			if full == '':
				p.translate(5, 1)
			p.rotate(-.2)
		else:
			p.rotate(-1.25 if job == 'mage' else (Art.FULL[full].rest if gripping else -.75))
		Art._held_weapon(p, G.C.eq.w, t, job, G.C.eq.g, full, gripping)
		p.restore()
		Art._full_fist(p, full, gripping, G.C.eq.g)
		p.end()

## one equipment slot: the worn item, or a faded picture of what goes there
func slot_cell(k: String) -> Control:
	var box = VBoxContainer.new()
	box.add_theme_constant_override('separation', 0)
	var it = G.C.eq[k]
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
	var who = label('%s %s · Lv %d' % [G.job().ic, G.title(), G.C.lv], 13, Color(Data.TIER_COL[G.tier()]))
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
	para('กระเป๋ากลางของปาร์ตี้ (▲ = ดีกว่าที่%sใส่)' % G.title())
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

func show_item(id: int) -> void:
	var it = G.find_item(id)
	if it == null:
		open_bag()
		return
	sel_item = id
	sheet_open('item')
	_item_info(it)
	var hint = para('⚒️ ตีบวกได้ที่ช่างตีบวกในตลาด', 13, SUB)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row = []
	if not G.is_eq(it):
		row.append(btn('สวมใส่', func(): G.equip(id); open_bag()))
		row.append(btn('ขาย/ย่อย ' + G.salv_text(G.salv_val(it)), func(): G.salv_one(id); open_bag(), false, '#d6204a'))
	row.append(btn('กลับ', open_bag))
	btns(row)

## name, numbers and a big animated picture of one item
func _item_info(it: Dictionary) -> void:
	var cur = G.C.eq[it.s]
	h3(Data.SLOT[it.s].ic + ' ' + G.iname(it), INK if it.r == 0 else Color(Data.RAR[it.r].c).darkened(.3))
	para('%s · เลเวลของ %d' % [Data.RAR[it.r].n, it.lv])
	var t = '[b]%s[/b]' % G.stat1(it)
	for a in it.af:
		t += '\n◆ %s +%d' % [Data.AFF[a[0]], a[1]]
	if it.has('bf'):
		t += '\n[color=#7a2fb0]✨ บัพ: %s[/color]' % G.buff_text(it.bf)
	if it.has('set'):
		var d: Dictionary = Data.SETS[it.set]
		var n = G.set_n(it.set)
		t += '\n[color=%s][b]◈ ชุด%s[/b] · ใส่อยู่ %d/3[/color]\n%s 2 ชิ้น: %s\n%s 3 ชิ้น: %s' % [Color(d.c).darkened(.35).to_html(false), d.n, mini(n, 3), '✅' if n >= 2 else '▫️', d.t2, '✅' if n >= 3 else '▫️', d.t3]
	if not G.is_eq(it) and cur != null:
		t += '\n[color=#667788][font_size=12]ที่ใส่อยู่: %s · %s%s[/font_size][/color]' % [G.iname(cur), G.stat1(cur), ' · ✨ ' + G.buff_text(cur.bf) if cur.has('bf') else '']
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

func _forge(id: int) -> void:
	var r = G.forge(id)
	if r == null or forge_view == null:
		return
	var view = forge_view
	view.start(r.from, r.ok)
	for ms in [.3, .65, 1.0]:
		get_tree().create_timer(ms).timeout.connect(func(): if view == forge_view: Sfx.play(1400, .09, 'square', 500, .08))
	await get_tree().create_timer(1.2).timeout
	if view != forge_view or sheet_tab != 'forgeitem' or sel_item != id:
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
	if view == forge_view and sheet_tab == 'forgeitem' and sel_item == id:
		show_forge(id, ('✨ สำเร็จ! +%d' % it.plus) if r.ok else '💥 พลาด!')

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
	var gain = {gold = 0, stone = 0}
	var risk = 0
	for i in chosen:
		var v = G.salv_val(i)
		gain.gold += v.gold
		gain.stone += v.stone
		if i.r >= 2 or G.keep(i):
			risk += 1
	h3('เลือกขาย/ย่อย %d/%d' % [list.size(), Data.BAG])
	para('แตะของเพื่อเลือก หรือเลือกยกกลุ่ม (ข้ามของตีบวก และของที่ฮีโร่ในปาร์ตี้ยังต้องใช้)')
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
	btns([btn('%s %d ชิ้น · %s' % ['ยืนยัน' if armed else 'ขาย/ย่อย', chosen.size(), G.salv_text(gain)], func(): _salv_picked(risk), chosen.is_empty(), '#d6204a'), btn('กลับ', open_bag)])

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
	var C: Dictionary = G.C
	var s = G.stats()
	sheet_open('stat')
	h3('%s %s Lv %d' % [G.job().ic, G.title(), C.lv])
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
	stat_box('มานา [b]%d[/b] · ฟื้น [b]%.1f[/b] ต่อวินาที' % [s.mp, s.mregen])
	para('แต้มคงเหลือ %d' % C.pts, 14, INK)
	for k in [['str', '💪 พลัง', 'โจมตี +3'], ['vit', '❤️ กายา', 'ชีวิต +24 ป้องกัน +0.6'], ['agi', '🌪️ ว่องไว', 'คริ +0.8% ความเร็ว +2%']]:
		var key: String = k[0]
		item_row('%s %d' % [k[1], C[key]], k[2], [btn('+1', func(): G.add_pt(key, 1), C.pts < 1), btn('+5', func(): G.add_pt(key, 5), C.pts < 5)])
	btns([btn('แจกแต้มอัตโนมัติ', G.auto_pts, C.pts < 1)])
	_automp_row()
	pet_rows()
	btns([btn('🏠 กลับหน้าแรก', _to_menu), btn('เริ่มปาร์ตี้ใหม่', _reset, false, '#d6204a')])

## save, stop the world and go back to the start screen
func _to_menu() -> void:
	G.save()
	W.running = false
	close_sheet()
	menu()

func _reset() -> void:
	var now = Time.get_ticks_msec() / 1000.0
	if now - sure > 3:
		sure = now
		W.toast('แตะอีกครั้งเพื่อลบทั้งปาร์ตี้แล้วเริ่มใหม่', '#ff9a9a')
		return
	W.reset_all()
	skill_bar_if_changed()
	close_sheet()

## the pets owned (shared by the party), with the one that is following
func pet_rows() -> void:
	var S: Dictionary = G.S
	para('สัตว์เลี้ยง (ได้ซ้ำ = เลเวลขึ้น สูงสุด 10)', 14, INK)
	for k in Data.PETS:
		if not S.pets.has(k):
			continue
		var d: Dictionary = Data.PETS[k]
		var key: String = k
		item_row('%s %s Lv%d' % [d.ic, d.n, G.pet_lv(k)], d.t + ' เพิ่มขึ้นตามเลเวล · ช่วยโจมตี', [btn('ใช้อยู่' if S.pet == k else 'พาไป', func(): G.S.pet = key; G.save(); G.changed.emit(), S.pet == k)])
	if S.pets.is_empty():
		para('ยังไม่มี ลองสุ่มกาชาที่ตลาด')

# ---------- skills ----------
var skill_page = 'act' # 'act' = skills used in a fight, 'pas' = passives
var sel_skill = 0
var sel_pas = 'might'

func _dark(pad := 8, border := Color.TRANSPARENT, bw := 0) -> VBoxContainer:
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override('panel', sb(Color('#0e1433'), 14, pad, border, bw))
	var v = VBoxContainer.new()
	v.add_theme_constant_override('separation', 6)
	pc.add_child(v)
	sheet_body.add_child(pc)
	return v

func _centred(t: String, size: int, color: Color) -> Label:
	var l = label(t, size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

## a square button with a big icon and a small line under it
func _tile(ic: String, under: String, color: Color, on: bool, cb: Callable, dim := false, corner := '') -> Button:
	var b = btn('', cb)
	b.custom_minimum_size = Vector2(56, 62)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	style_btn(b, Color('#2f2a78') if on else Color('#1b2552'), 14, Color('#ffe45c') if on else color, 3 if on else 2)
	var v = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override('separation', -3)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.modulate.a = .4 if dim else 1.0
	for part in [[ic, 25], [under, 10]]:
		var l = _centred(part[0], part[1], Color.WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(l)
	b.add_child(v)
	if corner != '':
		var c = label(corner, 11, Color('#4dff8a'))
		c.autowrap_mode = TextServer.AUTOWRAP_OFF
		c.position = Vector2(5, 1)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(c)
	return b

## level shown as a row of small blocks
func _pips(l: int, top: int, color: Color) -> Control:
	var row = HBoxContainer.new()
	row.add_theme_constant_override('separation', 3)
	for i in top:
		var r = ColorRect.new()
		r.color = color if i < l else Color(1, 1, 1, .15)
		r.custom_minimum_size = Vector2(0, 7)
		r.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(r)
	return row

func _pick_skill(i: int) -> void:
	sel_skill = i
	open_skills()

func _pick_pas(k: String) -> void:
	sel_pas = k
	open_skills()

func open_skills() -> void:
	var col_ = Color(Data.JCOL[G.C.job])
	sheet_open('skill')
	h3('%s สกิล%s' % [G.job().ic, G.title()])
	var bar_ = HBoxContainer.new()
	bar_.add_theme_constant_override('separation', 6)
	sheet_body.add_child(bar_)
	for p in [['act', '⚔️ สกิลใช้งาน'], ['pas', '🔰 ติดตัว']]:
		var key: String = p[0]
		var b = btn(p[1], func():
			skill_page = key
			open_skills())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		style_btn(b, BLUE if skill_page == key else Color('#8793a8'), 12)
		bar_.add_child(b)
	var own: int = G.books_of(-1) if skill_page == 'pas' else G.books_of(sel_skill)
	var books = btn('📖 %d' % own, func(): W.toast('แต่ละท่ามีสมุดของตัวเอง ติดตัวใช้ตำราอาชีพ · ท่าที่ใส่อยู่ดรอปบ่อยกว่า', '#ffd8ff'), false, '#6b2f8f')
	books.custom_minimum_size = Vector2(54, 0)
	bar_.add_child(books)
	if skill_page == 'act':
		_active_page(col_)
	else:
		_passive_page(col_)
	var spent: int = G.books_spent()
	var reset = btn('ล้างบิลด์ · คืน 📖%d · 🪙%d' % [spent, G.reset_cost()], G.reset_build, spent == 0 or G.S.gold < G.reset_cost(), '#8a2a4a')
	if skill_page == 'act':
		var can: bool = G.C.slots.any(func(i): return i != null and G.can_up(i))
		btns([btn('⚡ อัปท่าที่ใส่อัตโนมัติ', G.auto_skill_up, not can, '#12a150'), reset])
	else:
		btns([reset])

func _active_page(col_: Color) -> void:
	var C: Dictionary = G.C
	# the four skills in use
	var top = _dark(8)
	top.add_child(_centred('ท่าที่ใส่ (ออโต้ใช้ตามลำดับ)', 11, Color('#aebbe8')))
	var row = HBoxContainer.new()
	row.add_theme_constant_override('separation', 6)
	top.add_child(row)
	for n in 4:
		var i = C.slots[n]
		if i == null:
			row.add_child(_tile('+', 'ว่าง', Color('#45528c'), false, func(): pass, true))
		else:
			var idx: int = i
			var r: String = G.rune(idx)
			row.add_child(_tile(G.sk(idx).ic, 'Lv%d %s' % [G.skl(idx), Data.RUNES[r].ic if r != '' else ''], col_, sel_skill == idx, func(): _pick_skill(idx)))
	# every skill
	var g = GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override('h_separation', 5)
	g.add_theme_constant_override('v_separation', 5)
	for i in Data.SKILLS.size():
		var idx: int = i
		var open: bool = G.sk_open(i)
		var mark = ('▲' if G.can_up(i) else '') + (' ✓' if C.slots.has(i) else '')
		g.add_child(_tile(G.sk(i).ic, ('Lv%d 📖%d' % [G.skl(i), G.books_of(i)]) if open else '🔒', col_ if open else Color('#45528c'), sel_skill == i, func(): _pick_skill(idx), not open, mark))
	_dark(8).add_child(g)
	_skill_detail(col_)

func _skill_detail(col_: Color) -> void:
	var i: int = sel_skill
	var k: Dictionary = G.sk(i)
	var open: bool = G.sk_open(i)
	var l: int = G.skl(i)
	var box = _dark(10, col_, 2)
	var head_ = _centred('%s %s  Lv %d/%d' % [k.ic, k.n, l, Data.SKMAX], 17, col_)
	box.add_child(head_)
	box.add_child(_pips(l, Data.SKMAX, col_))
	box.add_child(label(G.skill_desc(i, l), 13, Color.WHITE))
	if open and l < Data.SKMAX:
		box.add_child(label('เลเวลถัดไป: ' + G.skill_desc(i, l + 1), 11, Color('#8fe8a8')))
	box.add_child(label('คูลดาวน์ %.1f วิ · ใช้มานา %d' % [G.sk_cooldown(i), G.sk_mp(i)], 11, Color('#8fd0ff')))
	if not open:
		box.add_child(_centred('🔒 ปลดเมื่อ ' + G.sk_need(i), 13, Color('#ffcf8a')))
		return
	if l < Data.SKMAX:
		_book_line(box, i, G.sk_cost(i))
	var acts = HBoxContainer.new()
	acts.add_theme_constant_override('separation', 6)
	box.add_child(acts)
	var up = btn('สูงสุดแล้ว' if l >= Data.SKMAX else '▲ อัป · 📖%d' % G.sk_cost(i), func(): G.up_skill(i), not G.can_up(i), '#e08a00')
	var on: bool = G.C.slots.has(i)
	var eq = btn('ถอดออก' if on else 'ใส่ใช้งาน', func(): G.toggle_slot(i), false, '#8793a8' if on else '#12a150')
	for b in [up, eq]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		acts.add_child(b)
	# paths
	var ready: bool = l >= Data.RUNE_LV
	box.add_child(label('สายของสกิล (เลือกได้ 1 · เปลี่ยนฟรี)' if ready else '🔒 เลือกสายได้เมื่อสกิลถึง Lv %d' % Data.RUNE_LV, 12, Color('#ffe9a3')))
	for key in G.rune_list(i):
		var r: Dictionary = Data.RUNES[key]
		var rk: String = key
		var chosen: bool = ready and G.rune(i) == key
		var b = btn('%s %s%s\n%s' % [r.ic, r.n, '  ✓' if chosen else '', r.t], func(): G.set_rune(i, rk), not ready)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override('font_size', 12)
		style_btn(b, Color('#1f6a4a') if chosen else Color('#232c60'), 10, Color('#4dff8a') if chosen else Color('#45528c'), 2)
		box.add_child(b)

## "which book, how many I have" with the button that trades others for it
func _book_line(box: VBoxContainer, i: int, need: int) -> void:
	var have: int = G.books_of(i)
	var row = HBoxContainer.new()
	row.add_theme_constant_override('separation', 6)
	box.add_child(row)
	var t = label('📖 %s\nมี %d / ต้องใช้ %d' % [G.book_name(G.bkey(i)), have, need], 12, Color('#8fe8a8') if have >= need else Color('#ffb4b4'))
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(t)
	var spare: int = G.spare_books(i)
	var b = btn('🔄 แลก %d→1\nมีเล่มอื่น %d' % [Data.TRADE, spare], func(): G.trade_book(i), spare < Data.TRADE, '#6b2f8f')
	b.add_theme_font_size_override('font_size', 11)
	row.add_child(b)

func _passive_page(col_: Color) -> void:
	var C: Dictionary = G.C
	var top = _dark(8)
	top.add_child(_centred('ติดตัวที่ใส่ (ได้ผลเฉพาะที่ใส่)', 11, Color('#aebbe8')))
	var row = HBoxContainer.new()
	row.add_theme_constant_override('separation', 6)
	top.add_child(row)
	for n in 3:
		var k = C.ps[n]
		if not G.pslot_open(n):
			row.add_child(_tile('🔒', 'Lv%d' % Data.PSLOT_LV[n], Color('#45528c'), false, func(): pass, true))
		elif k == null:
			row.add_child(_tile('+', 'ว่าง', Color('#45528c'), false, func(): pass, true))
		else:
			var key: String = k
			row.add_child(_tile(Data.PASSIVES[k].ic, '%s %d' % [Data.PASSIVES[k].n, G.pas_lv(k)], col_, sel_pas == k, func(): _pick_pas(key)))
	var g = GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override('h_separation', 5)
	g.add_theme_constant_override('v_separation', 5)
	for k in Data.PASSIVES:
		var key: String = k
		var l: int = G.pas_lv(k)
		var mark = ('▲' if G.can_up_pas(k) else '') + (' ✓' if C.ps.has(k) else '')
		g.add_child(_tile(Data.PASSIVES[k].ic, '%s %d' % [Data.PASSIVES[k].n, l], col_ if l else Color('#45528c'), sel_pas == k, func(): _pick_pas(key), l == 0, mark))
	_dark(8).add_child(g)
	var k: String = sel_pas
	var d: Dictionary = Data.PASSIVES[k]
	var l: int = G.pas_lv(k)
	var box = _dark(10, col_, 2)
	box.add_child(_centred('%s %s  Lv %d/%d' % [d.ic, d.n, l, Data.PMAX], 17, col_))
	box.add_child(_pips(l, Data.PMAX, col_))
	box.add_child(label(G.pas_text(k, l) if l else 'ยังไม่ได้เรียน', 13, Color.WHITE))
	if l < Data.PMAX:
		box.add_child(label('เลเวลถัดไป: ' + G.pas_text(k, l + 1), 11, Color('#8fe8a8')))
		_book_line(box, -1, G.pas_cost(k))
	var acts = HBoxContainer.new()
	acts.add_theme_constant_override('separation', 6)
	box.add_child(acts)
	var up = btn('สูงสุดแล้ว' if l >= Data.PMAX else '▲ %s · 📖%d' % ['อัป' if l else 'เรียน', G.pas_cost(k)], func(): G.up_pas(k), not G.can_up_pas(k), '#e08a00')
	var on: bool = C.ps.has(k)
	var eq = btn('ถอดออก' if on else 'ใส่', func(): G.toggle_pas(k), l == 0, '#8793a8' if on else '#12a150')
	for b in [up, eq]:
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		acts.add_child(b)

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
	para('🏫 ลุยในอาคาร' + ('' if S.boss > 0 or G.plv() >= 10 else ' · เปิดเมื่อชนะบอสหรือ Lv 10'), 14, INK)
	for i in Data.DUN.size():
		var d: Dictionary = Data.DUN[i]
		var b = int(S.dun.get(str(i), 0))
		var o = G.unlocked_dun(i)
		var done: bool = b >= d.floors
		var prog = ('สถิติชั้น %d' % b) if d.floors == 999 else ('ผ่าน %d/%d ชั้น' % [b, d.floors])
		item_row(('✅ ' if done else '') + d.n, 'Lv %d+ · %s · ◈ ดรอปชุด%s' % [d.lv, prog, Data.SETS[d.theme].n],[btn('🔒' if not o else 'ฟาร์มซ้ำ' if done else 'เข้า', func(): W.enter(i); close_sheet(), not o)])
	para('🌳 กลางแจ้ง', 14, INK)
	for i in [0, 1, 2, Data.ABYSS]:
		var z: Dictionary = Data.ZONES[i]
		var lock: bool = G.plv() < z.need
		var here: bool = i == W.zone and W.dun == null
		item_row(z.n, z.lv + (' · ต้อง Lv %d' % z.need if lock else '') + (' · ◈ ดรอปชุดพญาวานร' if i == 2 else '') + (' · 👑 มีจอมบอสเดินในโซน' if Data.ZBOSS.has(i) else ''),[btn('อยู่ที่นี่' if here else '🔒' if lock else 'ไป', func(): W.travel(i); close_sheet(), lock or here)])
	para('🚪 ออกนอกโรงเรียน', 14, INK)
	for i in [Data.TANGKUAN, Data.MERMAID]:
		var z: Dictionary = Data.ZONES[i]
		var lock: bool = G.plv() < z.need
		var here: bool = i == W.zone and W.dun == null
		item_row(z.n, z.lv + (' · ต้อง Lv %d' % z.need if lock else '') + ' · 👑 มีจอมบอสเดินในโซน', [btn('อยู่ที่นี่' if here else '🔒' if lock else 'ไป', func(): W.travel(i); close_sheet(), lock or here)])
	item_row('🛒 ตลาดสวัสดิการ', 'ปลอดภัย · ร้านค้า ช่างตีบวก กาชา', [btn('อยู่ที่นี่' if W.in_market() else 'ไป', func(): W.to_market(); close_sheet(), W.in_market())])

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
		var lock: bool = G.plv() < z.need
		var here: bool = i == W.zone and W.dun == null
		info.text = '%s · %s%s' % [z.n, z.lv, ' · ◈ ดรอปชุดพญาวานร' if i == 2 else '']
		go.text = 'อยู่ที่นี่' if here else '🔒 ต้อง Lv %d' % z.need if lock else 'ไป ' + z.n
		go.disabled = here or lock
		map_action = func():
			if i == Data.MARKET:
				W.to_market()
			else:
				W.travel(i)
			close_sheet()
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
	pet_rows()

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
	for s in ['เศษแก้ววิเศษปลุกอสูรในโรงเรียนเนตรแก้ววิทยา\nเก็บเวล ฟาร์มของ ตีบวกที่ตลาด แล้วโค่นพญาวานรแก้ว', '⚔️ ออโต้ฟาร์มเปิดอยู่\n🕹️ ลากนิ้วบนจอ = เดินเอง (คีย์บอร์ด WASD, 1-4 สกิล, Q ยา, E ยามานา)\n🔴 บอสปล่อยวงแดง ลากออกมาให้ทัน']:
		var l = label(s, 14)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(l)
	var saved: bool = G.has_save()
	var party: Dictionary = G.load_party() if saved else G.fresh()
	var h = label('ปาร์ตี้ 4 อาชีพ สู้พร้อมกัน · แตะรูปด้านซ้ายเพื่อสลับตัว', 14, INK)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(h)
	for k in Data.JOB_ORDER:
		card.add_child(_job_card(party.heroes[k]))
	if saved:
		card.add_child(btn('เล่นต่อ', func(): _start(false), false, '#12a150'))
		# the first tap only asks: toasts would be hidden under this dialog
		var again = btn('เริ่มปาร์ตี้ใหม่', func(): pass, false, '#8793a8')
		again.pressed.connect(func():
			if again.has_meta('sure'):
				_start(true)
				return
			again.set_meta('sure', true)
			again.text = 'แตะอีกครั้งเพื่อลบเซฟเดิมแล้วเริ่มใหม่')
		card.add_child(again)
	else:
		card.add_child(btn('เริ่มเล่น', func(): _start(true), false, '#12a150'))
	var n = label('เกมสมมติ โรงเรียนและสถานที่ทั้งหมดแต่งขึ้น', 11, Color('#778899'))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(n)
	modal.visible = true

## one hero on the start screen
func _job_card(h: Dictionary) -> Control:
	var j: Dictionary = Data.JOBS[h.job]
	var pc = PanelContainer.new()
	pc.add_theme_stylebox_override('panel', sb(Color('#eef4ff'), 12, 5, Color('#c9d8f0'), 1))
	var v = VBoxContainer.new()
	v.add_theme_constant_override('separation', 0)
	v.add_child(label('%s %s · Lv %d' % [j.ic, Data.JTITLE[h.job][clampi(h.tier, 0, 2)], h.lv], 15))
	v.add_child(label(j.t, 11, Color('#667788')))
	pc.add_child(v)
	return pc

func _start(is_new: bool) -> void:
	modal.visible = false
	W.begin(is_new)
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
