class_name Hud
extends CanvasLayer
## Interfaccia di gioco. Principio: in ogni momento deve essere chiaro chi sei, dove sei e cosa fare ora.

const POWER_GLYPHS := ["parmigiano", "vino", "terremoto", "scudo", "mucche"]
const CARD_W := 140.0
const CARD_H := 54.0
const SALE_COLOR := Color(0.62, 1.0, 0.55)  # prezzi in saldo
const HINT_LIFE := 7.0

var game: Game
var root: Control
var shield: UiStyle.Shield
var house_lbl: Label
var gold_lbl: Label
var income_lbl: Label
var faith_lbl: Label
var faith_bar: ProgressBar
var castles_lbl: Label
var troops_lbl: Label
var home_btn: Button
var rank_rows: Array = []
var castle_panel: PanelContainer
var castle_shield: UiStyle.Shield
var castle_title: Label
var castle_info: Label
var integ_row: Control
var integ_bar: ProgressBar
var integ_lbl: Label
var cap_row: Control
var cap_bar: ProgressBar
var cap_lbl: Label
var queue_row: HBoxContainer
var queue_bar: ProgressBar
const QUEUE_SLOTS := 8  # quanti soldati può avere in coda un castello
const QUEUE_SIZE := 40.0
var queue_pics: Array[TextureRect] = []
var recruit_pics: Array[TextureRect] = []
var enemy_hint: Label
var buy_btn: Button  # Este: «Compra il castello»
var recruit_btns: Array[Button] = []
var recruit_cost: Array[Label] = []
var def_btns: Dictionary = {}
var def_lbls: Dictionary = {}
var def_subs: Dictionary = {}
var recruit_box: Control
var def_box: Control
var build_box: Control
var build_btns: Array[Button] = []
var build_menu: PanelContainer
var shops_lbl: Label
var build_hint: Label
## Bandiera di raduno: riga sotto le schede, con il pulsante per toglierla.
var rally_row: Control
var rally_lbl: Label
var rally_btn: Button
var rally_join_btn: Button
var tab_bar: Control
var tab_btns: Array[Button] = []
var castle_tab := 0
var build_counts: Array[Label] = []
var build_costs: Array[Label] = []
var build_glyphs: Array[Glyph] = []
var power_locks: Array[Glyph] = []
var special_btn: Button
## Storia: pezzi d'interfaccia che si vedono solo quando la missione li ha sbloccati.
var power_board: Control
var faith_pair: Control
var taunt_row: Control
var special_glyph: Glyph
var special_name: Label
var special_cd: Label
var power_names: Array[Label] = []
## Fila "le tue botteghe" sopra i poteri: icona e quante ne hai di ciascuna.
var shop_cells: Array[Control] = []
var shop_counts: Array[Label] = []
var shop_glyphs: Array[Glyph] = []
var faith_rate_lbl: Label
## Insegne sopra gli edifici nel mondo: [anello col colore del padrone, icona].
var _badges: Array = []
var _badge_tex: Dictionary = {}
var _ring_tex: Texture2D
var army_panel: PanelContainer
var army_lbl: Label
var army_counts: Array[Label] = []
var army_cells: Array[Control] = []
var army_grid: Control
var army_btn: Button
var power_btns: Array[Button] = []
var power_glyphs: Array[Glyph] = []
var power_cost: Array[Label] = []
var power_cd: Array[Label] = []
var hint_lbl: Label
var alert_btn: Button
## Icone degli eventi in corso: restano dopo il titolo grande e portano sul posto.
const EVENT_BOX_TOP := 64.0
const EVENT_MAX := 5
const EVENT_BLINK := 4.0
var event_box: VBoxContainer
var event_icons: Array = []  # {btn, p, t}
var alert_castle := -1
## Castelli miei che erano sotto attacco al giro prima, e quando ho suonato l'ultimo allarme per ognuno.
var _attacked_prev := {}
var _alarm_flash := 0.0
var _owner_prev := {}
var _alarm_at := {}
const ALARM_GAP_MS := 20000
var truce_lbl: Label
var mode_lbl: Label  # tempo rimasto (A tempo) o Drappo e punti (Palio)
var taunt_btns: Array[Button] = []
var taunt_lbl: Label
var notify_box: VBoxContainer
var minimap: Minimap
var drag_rect: Control
var tip: PanelContainer
var tip_lbl: Label
var _tip_t := 0.0
var help: PanelContainer
var victory: Label
var intro: PanelContainer
var labels: Array[Label3D] = []
var _banner_castle := -1
var rings: Array[MeshInstance3D] = []
var ring_mats: Array[StandardMaterial3D] = []
var beam: MeshInstance3D
var _beam_t := 0.0
var _portrait_vps: Array[SubViewport] = []
var _portrait_frames := 4
var hud_hidden := false
var _hint_t := 0.0
var rank_box: HBoxContainer


func setup(g: Node) -> void:
	game = g
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_top_bar()
	_rank_panel()
	_castle_panel()
	_army_panel()
	_bottom_center()
	_minimap_panel()
	_alert()
	notify_box = VBoxContainer.new()
	# centrato in alto sotto il pulsante d'allarme (con "position" finiva a sinistra, sotto il pannello del tutorial)
	notify_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notify_box.offset_left = -340
	notify_box.offset_right = 340
	notify_box.offset_top = 92
	notify_box.custom_minimum_size = Vector2(680, 0)
	notify_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notify_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(notify_box)
	drag_rect = DragRect.new()
	drag_rect.ctrl = game.ctrl
	drag_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	drag_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(drag_rect)
	_cursor_tip()
	_help()
	victory = UiStyle.label("", 56, UiStyle.INK, true)
	victory.set_anchors_preset(Control.PRESET_CENTER)
	victory.grow_horizontal = Control.GROW_DIRECTION_BOTH
	victory.grow_vertical = Control.GROW_DIRECTION_BOTH
	victory.add_theme_constant_override("outline_size", 12)
	victory.add_theme_color_override("font_outline_color", Color.BLACK)
	victory.visible = false
	root.add_child(victory)
	_world_marks()
	_make_badge_textures()
	on_state()
	if not "--demo" in game.test_args and not "--missione" in game.test_args:
		_show_intro()  # nella storia ci pensa la missione: il Conte non è una casata


# ---------------------------------------------------------------- chi sei
func _top_bar() -> void:
	var p := UiStyle.panel(6)
	p.position = Vector2(8, 8)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var who := Button.new()
	who.flat = true
	who.focus_mode = Control.FOCUS_NONE
	who.tooltip_text = "Vai al tuo castello (Spazio). Tab: passa al prossimo"
	who.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	who.pressed.connect(func(): game.ctrl.focus_home())
	who.custom_minimum_size = Vector2(118, 28)
	shield = UiStyle.Shield.new()
	shield.position = Vector2(2, 2)
	shield.size = Vector2(19, 25)
	shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_child(shield)
	house_lbl = UiStyle.label("", 22, UiStyle.INK, true)
	house_lbl.position = Vector2(28, 1)
	who.add_child(house_lbl)
	home_btn = who
	h.add_child(who)
	gold_lbl = UiStyle.label("", 22, UiStyle.GOLD, true)
	gold_lbl.tooltip_text = "Fiorini: servono per i soldati e le riparazioni"
	gold_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	income_lbl = UiStyle.label("", 15, UiStyle.MUTED)
	income_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(_pair(gold_lbl, income_lbl, "moneta"))
	faith_lbl = UiStyle.label("", 22, UiStyle.INK, true)
	faith_lbl.tooltip_text = "Fede: serve per i poteri (tasti Z X C V B)"
	faith_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	faith_rate_lbl = UiStyle.label("", 15, UiStyle.MUTED)
	faith_rate_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	faith_pair = _pair(faith_lbl, faith_rate_lbl, "fede")
	h.add_child(faith_pair)
	castles_lbl = UiStyle.label("", 22, UiStyle.INK, true)
	castles_lbl.tooltip_text = "Castelli tuoi su quelli della penisola"
	castles_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(_pair(castles_lbl, null, "castello"))
	troops_lbl = UiStyle.label("", 22, UiStyle.INK, true)
	troops_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	if troops_lbl.tooltip_text == "":
		troops_lbl.tooltip_text = "Truppe: quante ne hai e il massimo che puoi avere"
	h.add_child(_pair(troops_lbl, null, "elmo"))
	truce_lbl = UiStyle.label("", 18, UiStyle.GOLD, true)
	truce_lbl.tooltip_text = "Tregua: le casate non si combattono fra loro, né soldati né torri né poteri. Le IA stanno ferme, tu puoi già prendere i castelli liberi"
	truce_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(truce_lbl)
	mode_lbl = UiStyle.label("", 18, UiStyle.GOLD, true)
	mode_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	mode_lbl.visible = false
	h.add_child(mode_lbl)
	faith_bar = _bar(UiStyle.GOLD, 150.0, 3.0)
	root.add_child(p)


## Valore grande con la sua etichetta piccola accanto, sulla stessa riga.
## Il guadagno mostrato tiene conto del carattere della casata.
func _my_income(mine: int) -> int:
	var f: float = game.sim._stat(game.my_house, Defs.STAT_SOLDI) if game.sim != null else Defs.stat_mult(game.my_house, Defs.STAT_SOLDI)
	return int(Defs.income(mine) * f)


func _pair(value: Label, unit: Label, icon := "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	if icon != "":
		var g := Glyph.new(icon)
		g.custom_minimum_size = Vector2(26, 26)
		row.add_child(g)
	row.add_child(value)
	if unit != null:
		unit.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(unit)
	return row


func _stat(title: String, value: Label, extra: Label, w: float) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.custom_minimum_size = Vector2(w, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(UiStyle.label(title, 13, UiStyle.MUTED))
	if extra:
		row.add_child(extra)
	v.add_child(row)
	v.add_child(value)
	return v


func _bar(col: Color, max_v := 1.0, h := 10.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = max_v
	b.step = 0.01
	b.custom_minimum_size = Vector2(0, h)
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := StyleBoxFlat.new()
	f.bg_color = col
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.04, 0.03)
	b.add_theme_stylebox_override("fill", f)
	b.add_theme_stylebox_override("background", bg)
	return b


func _rank_panel() -> void:
	var r := UiStyle.panel(6)
	r.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	r.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	r.offset_right = -8
	r.offset_top = 8
	rank_box = HBoxContainer.new()
	rank_box.add_theme_constant_override("separation", 9)
	r.add_child(rank_box)
	for i in Defs.HOUSE_COUNT:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 3)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		var sw := UiStyle.Shield.new()
		sw.custom_minimum_size = Vector2(15, 20)
		sw.edge = Color(0, 0, 0, 0.5)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(sw)
		var cnt := UiStyle.label("", 16, UiStyle.INK, true)
		cell.add_child(cnt)
		rank_box.add_child(cell)
		rank_rows.append({"row": cell, "shield": sw, "count": cnt})
	root.add_child(r)


# ---------------------------------------------------------------- pannello castello
func _castle_panel() -> void:
	castle_panel = UiStyle.panel(8)
	castle_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	castle_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	castle_panel.offset_left = 8
	castle_panel.offset_bottom = -8
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	castle_panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	castle_shield = UiStyle.Shield.new()
	castle_shield.custom_minimum_size = Vector2(16, 21)
	castle_shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(castle_shield)
	castle_title = UiStyle.label("", 18, UiStyle.INK, true)
	head.add_child(castle_title)
	castle_info = UiStyle.label("", 12, UiStyle.MUTED)
	castle_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(castle_info)
	v.add_child(head)
	integ_bar = _bar(Color(0.45, 0.72, 0.35), 1.0, 5.0)
	integ_lbl = UiStyle.label("", 12, UiStyle.MUTED)
	integ_row = _labeled_bar("Mura", integ_bar, integ_lbl)
	v.add_child(integ_row)
	cap_bar = _bar(UiStyle.DANGER, 1.0, 5.0)
	cap_lbl = UiStyle.label("", 12, UiStyle.DANGER_TEXT)
	cap_row = _labeled_bar("Conquista", cap_bar, cap_lbl)
	v.add_child(cap_row)
	var q := HBoxContainer.new()
	q.add_theme_constant_override("separation", 6)
	var q_lbl := UiStyle.label("In arrivo", 16, UiStyle.MUTED)
	q_lbl.name = "q_lbl"
	q_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	q_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	q.add_child(q_lbl)
	queue_row = HBoxContainer.new()
	queue_row.add_theme_constant_override("separation", 4)
	q.add_child(queue_row)
	# una casella per soldato, in ordine: la prima ha la barra di avanzamento
	for k in QUEUE_SLOTS:
		var slot := PanelContainer.new()
		slot.add_theme_stylebox_override("panel", UiStyle.panel_box(UiStyle.WALNUT_LIGHT, UiStyle.GOLD_DIM, 1))
		slot.custom_minimum_size = Vector2(QUEUE_SIZE, QUEUE_SIZE)
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		var pic := TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(pic)
		queue_row.add_child(slot)
		queue_pics.append(pic)
		if k == 0:
			queue_bar = _bar(UiStyle.GOLD, 1.0, 5.0)
			queue_bar.size_flags_vertical = Control.SIZE_SHRINK_END
			slot.add_child(queue_bar)
	queue_row.set_meta("wrap", q)
	v.add_child(q)
	enemy_hint = UiStyle.label("", 13, UiStyle.INK)
	enemy_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	enemy_hint.custom_minimum_size = Vector2(300, 0)
	v.add_child(enemy_hint)
	buy_btn = UiStyle.button("", "Gli Este vendono il castello: si paga in contanti e si entra senza combattere", func(): game.send_cmd("buy", [game.ctrl.selected_castle]), 0.0, 40.0)
	UiStyle.style_button(buy_btn, Color(1.0, 0.76, 0.22), UiStyle.OUTLINE, Color(1.0, 0.86, 0.38))
	for kk: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		buy_btn.add_theme_color_override(kk, PAPER_INK)
	buy_btn.visible = false
	v.add_child(buy_btn)
	# schede: Truppe | Costruzioni (stesso posto, si passa dall'una all'altra)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 0)
	for k in 2:
		var tb := Button.new()
		tb.text = ["Truppe", "Costruzioni"][k]
		tb.tooltip_text = ["Recluta soldati in questo castello", "Chiese e botteghe fuori dalle mura: ogni potere ha la sua"][k]
		tb.toggle_mode = true
		tb.focus_mode = Control.FOCUS_NONE
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tb.custom_minimum_size = Vector2(CARD_W * 1.5 + 2.0, 32)
		tb.add_theme_font_override("font", UiStyle.title_font())
		tb.add_theme_font_size_override("font_size", 16)
		var off := StyleBoxFlat.new()
		off.bg_color = Color(0, 0, 0, 0.25)
		off.border_color = Color(0.58, 0.44, 0.20, 0.5)
		off.border_width_bottom = 1
		off.set_content_margin_all(4)
		var on := StyleBoxFlat.new()
		on.bg_color = Color(0.27, 0.19, 0.11)
		on.border_color = UiStyle.GOLD
		on.border_width_bottom = 3
		on.border_width_top = 1
		on.border_width_left = 1
		on.border_width_right = 1
		on.set_corner_radius_all(2)
		on.set_content_margin_all(4)
		tb.add_theme_stylebox_override("normal", off)
		tb.add_theme_stylebox_override("hover", on)
		tb.add_theme_stylebox_override("pressed", on)
		tb.add_theme_stylebox_override("hover_pressed", on)
		tb.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		tb.add_theme_color_override("font_color", UiStyle.MUTED)
		tb.add_theme_color_override("font_hover_color", UiStyle.INK)
		tb.add_theme_color_override("font_pressed_color", UiStyle.GOLD)
		tb.add_theme_color_override("font_hover_pressed_color", UiStyle.GOLD)
		tb.pressed.connect(_set_tab.bind(k))
		tabs.add_child(tb)
		tab_btns.append(tb)
	tab_bar = tabs
	v.add_child(tabs)
	var rg := GridContainer.new()
	rg.columns = 3
	rg.add_theme_constant_override("h_separation", 4)
	rg.add_theme_constant_override("v_separation", 4)
	recruit_box = rg
	for t in Defs.UNIT_TYPES:
		rg.add_child(_recruit_card(t))
	v.add_child(rg)
	# costruzioni: stessa griglia delle truppe, una scheda per edificio
	var bg := GridContainer.new()
	bg.columns = 3
	bg.add_theme_constant_override("h_separation", 4)
	bg.add_theme_constant_override("v_separation", 4)
	for k in Defs.BUILDING_COUNT:
		bg.add_child(_build_card(k))
	# stessa altezza della scheda Truppe (con la riga d'aiuto): passando da una all'altra il pannello non salta
	bg.custom_minimum_size.y = CARD_H * 3 + 8 - 22
	build_box = bg
	v.add_child(bg)
	shops_lbl = UiStyle.label("Scegli una bottega, poi clicca sul terreno fuori dalle mura", 12, UiStyle.MUTED)
	build_hint = shops_lbl
	v.add_child(shops_lbl)
	var rr := HBoxContainer.new()
	rr.add_theme_constant_override("separation", 6)
	rally_lbl = UiStyle.label("", 12, UiStyle.MUTED)
	rally_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rally_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rr.add_child(rally_lbl)
	rally_btn = UiStyle.button("Spegni il pentolone (%s)" % Controller.key_label(Controller.RALLY_CLEAR_KEY), "Il pranzo è finito: le reclute tornano ad aspettare davanti alla porta", func(): game.ctrl.clear_flag(), 0.0, 30.0)
	rr.add_child(rally_btn)
	rally_join_btn = UiStyle.button("", "Le reclute vanno al pentolone che c'è già: più siamo, meglio è!", func(): _join_rally(), 0.0, 30.0)
	rr.add_child(rally_join_btn)
	rally_row = rr
	v.add_child(rr)
	build_menu = PanelContainer.new()  # il vecchio riquadro a parte non c'è più: resta chiuso
	build_menu.visible = false
	root.add_child(build_menu)
	# difesa: una sezione a parte, cornice rossa, separata da ciò che serve ad attaccare
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UiStyle.panel_box(Color(0.20, 0.10, 0.06), UiStyle.DANGER, 6))
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 4)
	dp.add_child(dv)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 6)
	var dt := UiStyle.label("Difesa del castello", 15, UiStyle.DANGER_TEXT, true)
	dh.add_child(dt)
	var dn := UiStyle.label("torri, mangano e olio tirano anche da soli", 11, UiStyle.OFF)
	dn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dh.add_child(dn)
	dv.add_child(dh)
	var dg := GridContainer.new()
	dg.columns = 2
	dg.add_theme_constant_override("h_separation", 4)
	dg.add_theme_constant_override("v_separation", 4)
	dv.add_child(dg)
	def_box = dp
	_def_button(dg, "garrison", "mura", "Sulle mura", Controller.key_label(Settings.key_of("garrison")), "Balestrieri sui merli",
		"I balestrieri vicini al castello salgono sulle mura: da lassù tirano il 35% più lontano", func(): game.send_cmd("garrison", [game.ctrl.selected_castle]))
	_def_button(dg, "repair", "ripara", "Ripara tutto", Controller.key_label(Settings.key_of("repair")), "Mura intatte",
		"Ricostruisce tutto ciò che è crollato. Si paga subito, 0,5 fiorini a blocco, e i muratori ci mettono il tempo che serve (sotto attacco quattro volte tanto). Finché non hanno finito non si riclicca", func(): game.send_cmd("repair", [game.ctrl.selected_castle]))
	_def_button(dg, "mangano", "mangano", "Mangano", Controller.key_label(Settings.key_of("mangano")), "Pietra dove clicchi",
		"Il mangano sul mastio tira un masso dove clicchi. Da solo mira dove i nemici sono ammassati", func(): game.ctrl.start_action("mangano", game.ctrl.selected_castle))
	_def_button(dg, "oil", "olio", "Olio bollente", Controller.key_label(Settings.key_of("oil")), "25 fiorini a colata",
		"Versa olio bollente dalle mura sui nemici che si accalcano sotto: 25 fiorini. Ogni tanto cade anche da solo", func(): game.ctrl.start_action("oil", game.ctrl.selected_castle))
	v.add_child(dp)
	root.add_child(castle_panel)


func _labeled_bar(title: String, bar: ProgressBar, value: Label) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var t := UiStyle.label(title, 12, UiStyle.MUTED)
	t.custom_minimum_size = Vector2(54, 0)
	h.add_child(t)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	value.custom_minimum_size = Vector2(34, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(value)
	return h


func _recruit_card(t: int) -> Button:
	var d: Dictionary = Defs.UNITS[t]
	var b := UiStyle.button("", "%s: %d fiorini\n%s\nVita %d · Velocità %d" % [d.name, d.cost, d.desc, d.hp, int(d.speed)], _recruit.bind(t), CARD_W, CARD_H)
	var pic := _portrait(t, 44)
	pic.position = Vector2(3, 4)
	recruit_pics.append(pic)
	b.add_child(pic)
	var n := UiStyle.label(d.name, 11, UiStyle.INK)
	n.position = Vector2(50, 3)
	b.add_child(n)
	var c := UiStyle.label(str(d.cost), 18, UiStyle.GOLD, true)
	c.position = Vector2(50, 24)
	b.add_child(c)
	recruit_btns.append(b)
	recruit_cost.append(c)
	return b


func _portrait(t: int, px: int) -> TextureRect:
	var vp := SubViewport.new()
	vp.size = Vector2i(px * 2, px * 2)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.82, 0.8)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.light_energy = 1.2
	vp.add_child(sun)
	var mesh: ArrayMesh = game.renderer.unit_meshes[t]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var team: int = game.my_house if game.my_house >= 0 else Defs.NEUTRAL
	mm.set_instance_custom_data(0, Color(0, 0, 0, float(team)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = game.renderer.unit_material
	vp.add_child(mi)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var box := mesh.get_aabb()
	cam.size = maxf(box.size.y, maxf(box.size.x, box.size.z)) * 1.08
	var c := box.get_center()
	vp.add_child(cam)
	add_child(vp)
	cam.look_at_from_position(c + Vector3(0.75, 0.45, 1.0).normalized() * 12.0, c, Vector3.UP)
	_portrait_vps.append(vp)
	var tr := TextureRect.new()
	tr.texture = vp.get_texture()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(px, px)
	tr.size = Vector2(px, px)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


const DEF_W := (CARD_W * 3.0 + 8.0 - 12.0 - 4.0) * 0.5
const DEF_H := 44.0


## Un comando di difesa: icona, nome, tasto in alto a destra, e sotto cosa fa o fra quanto è pronto.
## Riga sotto il nome di un comando di difesa: lo stato se c'è, altrimenti cosa fa.
func _def_state(key: String, state: String, warn := false) -> void:
	var s: Label = def_subs[key]
	var t: String = state if state != "" else String(s.get_meta("idle"))
	if s.text != t:
		s.text = t
	s.add_theme_color_override("font_color", UiStyle.DANGER_TEXT if warn else (UiStyle.GOLD if state != "" else UiStyle.MUTED))


func _def_button(parent: Control, key: String, glyph: String, text: String, hotkey: String, sub_text: String, tip_text: String, cb: Callable) -> void:
	var b := UiStyle.button("", "%s [%s]\n%s" % [text, hotkey, tip_text], cb, DEF_W, DEF_H)
	var g := Glyph.new(glyph)
	g.position = Vector2(5, 6)
	g.size = Vector2(32, 32)
	b.add_child(g)
	var n := UiStyle.label(text, 14, UiStyle.INK, true)
	n.position = Vector2(42, 2)
	b.add_child(n)
	var s := UiStyle.label(sub_text, 11, UiStyle.MUTED)
	s.position = Vector2(42, 22)
	s.size = Vector2(DEF_W - 46.0, 18.0)
	s.clip_text = true
	s.set_meta("idle", sub_text)
	b.add_child(s)
	var k := UiStyle.label(hotkey, 15, UiStyle.GOLD, true)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	k.position = Vector2(DEF_W - 26.0, 2)
	k.size = Vector2(20, 20)
	b.add_child(k)
	def_btns[key] = b
	def_lbls[key] = k
	def_subs[key] = s
	parent.add_child(b)


# ---------------------------------------------------------------- pannello armata
func _army_panel() -> void:
	army_panel = UiStyle.panel(6)
	army_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	army_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	army_panel.offset_left = 8
	army_panel.offset_bottom = -8
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	army_panel.add_child(h)
	army_lbl = UiStyle.label("", 15, UiStyle.INK, true)
	army_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	army_lbl.custom_minimum_size = Vector2(34, 0)
	army_lbl.tooltip_text = "Soldati selezionati"
	h.add_child(army_lbl)
	army_grid = h
	for t in Defs.UNIT_TYPES:
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(46, 42)
		cell.tooltip_text = Defs.UNITS[t].name
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		var pic := _portrait(t, 40)
		pic.position = Vector2(4, 0)
		cell.add_child(pic)
		var n := UiStyle.label("", 15, UiStyle.GOLD, true)
		n.position = Vector2(1, 22)
		n.add_theme_constant_override("outline_size", 6)
		n.add_theme_color_override("font_outline_color", Color.BLACK)
		cell.add_child(n)
		h.add_child(cell)
		army_cells.append(cell)
		army_counts.append(n)
	army_btn = UiStyle.button(Controller.key_label(Settings.key_of("army")), "Seleziona tutta l'armata (%s o F2)" % Controller.key_label(Settings.key_of("army")), func(): game.ctrl.select_army(), 30.0, 30.0)
	army_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(army_btn)
	root.add_child(army_panel)


# ---------------------------------------------------------------- poteri e riga guida
func _bottom_center() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_bottom = -8
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_END
	hint_lbl = UiStyle.label("", 16, UiStyle.INK)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_constant_override("outline_size", 8)
	hint_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	box.add_child(hint_lbl)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 3)
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in Defs.BUILDING_COUNT:
		sh.add_child(_shop_cell(k))
	sh.visible = false  # i conteggi ora stanno nel tooltip di ogni potere: la barra è una sola
	box.add_child(sh)
	var board := UiStyle.panel(0)
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for k in Defs.POWER_COUNT:
		h.add_child(_power_card(k))
	h.add_child(_special_card())
	board.add_child(h)
	box.add_child(board)
	power_board = board
	root.add_child(box)


## Una casella della fila delle botteghe: icona, numero, e nel tooltip cosa fa.
func _shop_cell(k: int) -> Control:
	var d: Dictionary = Defs.BUILDINGS[k]
	var pw := ""
	for p in Defs.POWER_COUNT:
		if Defs.POWER_BUILDING[p] == k:
			pw = Defs.POWERS[p].name
	var cell := PanelContainer.new()
	cell.add_theme_stylebox_override("panel", UiStyle.panel_box(UiStyle.WALNUT, UiStyle.GOLD_DIM, 2))
	cell.custom_minimum_size = Vector2(50, 26)
	cell.tooltip_text = "%s → %s\n%s" % [d.name, pw, d.desc]
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 2)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Glyph.new(Defs.BUILDING_GLYPHS[k])
	g.custom_minimum_size = Vector2(20, 20)
	hb.add_child(g)
	var n := UiStyle.label("0", 13, UiStyle.INK, true)
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(n)
	cell.add_child(hb)
	shop_cells.append(cell)
	shop_counts.append(n)
	shop_glyphs.append(g)
	return cell


const POWER_W := 92.0
const POWER_H := 88.0


## Un potere: tasto in alto a sinistra, costo a destra, icona grande al centro, nome sotto.
func _power_card(k: int) -> Button:
	var d: Dictionary = Defs.POWERS[k]
	var b := UiStyle.button("", "[%s] %s: %d fede\n%s" % [Controller.key_label(Controller.POWER_KEYS[k]), d.name, d.cost, d.desc], func(): game.ctrl.start_action("power", k), POWER_W, POWER_H)
	var g := Glyph.new(POWER_GLYPHS[k])
	g.position = Vector2((POWER_W - 48.0) * 0.5, 6)
	g.size = Vector2(48, 48)
	b.add_child(g)
	var key := UiStyle.label(Controller.key_label(Controller.POWER_KEYS[k]), 20, UiStyle.GOLD, true)
	key.position = Vector2(9, 3)
	b.add_child(key)
	var cost := UiStyle.label(str(d.cost), 18, UiStyle.INK, true)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost.position = Vector2(POWER_W - 50.0, 4)
	cost.size = Vector2(42, 22)
	b.add_child(cost)
	var nm := UiStyle.label(d.short, 16, UiStyle.INK, true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.position = Vector2(2, 56)
	nm.size = Vector2(POWER_W - 4.0, 22)
	b.add_child(nm)
	var cd := UiStyle.label("", 30, UiStyle.INK, true)
	cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd.position = Vector2(0, 12)
	cd.size = Vector2(POWER_W, 36)
	cd.add_theme_constant_override("outline_size", 8)
	cd.add_theme_color_override("font_outline_color", Color.BLACK)
	b.add_child(cd)
	var lock := Glyph.new("lucchetto")
	lock.position = Vector2(POWER_W - 32.0, 4)
	lock.size = Vector2(24, 24)
	lock.visible = false
	b.add_child(lock)
	power_locks.append(lock)
	power_btns.append(b)
	power_glyphs.append(g)
	power_cost.append(cost)
	power_names.append(nm)
	power_cd.append(cd)
	return b


## Il potere della casata: stessa forma degli altri, ma dorato e col tasto F.
func _special_card() -> Button:
	special_btn = UiStyle.button("", "", func(): game.ctrl.start_special(), POWER_W, POWER_H)
	UiStyle.style_button(special_btn, Color(0.74, 0.5, 0.12), UiStyle.OUTLINE, Color(0.86, 0.6, 0.16))
	special_glyph = Glyph.new("")
	special_glyph.position = Vector2((POWER_W - 48.0) * 0.5, 6)
	special_glyph.size = Vector2(48, 48)
	special_btn.add_child(special_glyph)
	var key := UiStyle.label(Controller.key_label(Controller.SPECIAL_KEY), 20, UiStyle.INK, true)
	key.position = Vector2(9, 3)
	special_btn.add_child(key)
	special_name = UiStyle.label("", 16, UiStyle.INK, true)
	special_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	special_name.position = Vector2(2, 56)
	special_name.size = Vector2(POWER_W - 4.0, 22)
	special_btn.add_child(special_name)
	special_cd = UiStyle.label("", 30, UiStyle.INK, true)
	special_cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	special_cd.position = Vector2(0, 12)
	special_cd.size = Vector2(POWER_W, 36)
	special_cd.add_theme_constant_override("outline_size", 8)
	special_cd.add_theme_color_override("font_outline_color", Color.BLACK)
	special_btn.add_child(special_cd)
	special_btn.visible = false
	return special_btn


func _minimap_panel() -> void:
	minimap = Minimap.new()
	minimap.setup(game)
	var mp := UiStyle.panel(4)
	mp.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	mp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	mp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	mp.offset_right = -8
	mp.offset_bottom = -8
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	# sfottò per gli amici: i numeri servono ai gruppi, si mandano solo da qui. Li leggono tutti
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 3)
	var tl := UiStyle.label("Sfottò", 13, UiStyle.GOLD, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.add_child(tl)
	taunt_lbl = tl
	for k in Defs.TAUNTS.size():
		var key: String = ["I", "II", "III", "IV", "V"][k]
		var b := UiStyle.button(key, "Sfottò: «%s»\nLo leggono tutti. Uno ogni %d secondi" % [Defs.TAUNTS[k], int(Sim.TAUNT_CD)], func(): game.send_cmd("taunt", [k]), 24.0, 22.0)
		b.add_theme_font_size_override("font_size", UiStyle.MIN_TEXT)
		tr.add_child(b)
		taunt_btns.append(b)
	col.add_child(tr)
	taunt_row = tr
	col.add_child(minimap)
	mp.add_child(col)
	root.add_child(mp)


func _alert() -> void:
	alert_btn = UiStyle.button("", "Vai al castello", _on_alert, 300.0, 32.0)
	UiStyle.style_button(alert_btn, UiStyle.DANGER, Color(1, 0.6, 0.5), UiStyle.DANGER.lightened(0.12))
	alert_btn.add_theme_font_size_override("font_size", UiStyle.MIN_TEXT)
	alert_btn.set_anchors_preset(Control.PRESET_CENTER_TOP)
	alert_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	alert_btn.offset_top = 52
	alert_btn.visible = false
	root.add_child(alert_btn)
	event_box = VBoxContainer.new()
	event_box.add_theme_constant_override("separation", 6)
	event_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	event_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	event_box.offset_right = -8
	event_box.offset_top = EVENT_BOX_TOP
	event_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(event_box)


## Un mio castello è appena finito sotto attacco: messaggio, corno e pulsante che lampeggia.
## Al massimo un allarme ogni 20 s per castello, così una scaramuccia non suona di continuo.
func _raise_alarm(cid: int) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_alarm_at.get(cid, -ALARM_GAP_MS)) < ALARM_GAP_MS:
		return
	_alarm_at[cid] = now
	notify("All'armi! %s è sotto attacco" % game.castles[cid].name, UiStyle.DANGER_TEXT, 6.0)
	if game.fx and game.fx.sfx and game.ctrl and game.ctrl.cam:
		game.fx.sfx.play("horn", game.ctrl.cam.global_position, 2.0, 0.0)
	_alarm_flash = 3.0


## L'armata in campo presa di mira fuori dallo schermo: per i castelli c'è l'allarme, per i soldati
## in giro no, e ci si accorgeva solo a battaglia persa. Si guarda una volta al secondo chi ha perso vita.
var _army_hp: Dictionary = {}
var _army_t := 0.0
var _army_alarm_at := -999999
var army_alert_pos := Vector3.ZERO


func _army_watch(dt: float) -> void:
	_army_t -= dt
	if _army_t > 0.0 or game.ctrl == null or game.ctrl.cam == null:
		return
	_army_t = 1.0
	var cam: Camera3D = game.ctrl.cam
	var hurt := 0
	var where := Vector3.ZERO
	var seen := {}
	for id: int in game.vunits:
		var u = game.vunits[id]
		if u.team != game.my_house:
			continue
		seen[id] = true
		var before: float = float(_army_hp.get(id, u.hp))
		_army_hp[id] = u.hp
		if u.hp >= before - 0.001:
			continue
		var p: Vector3 = u.cur
		var on_screen := not cam.is_position_behind(p) and cam.get_viewport().get_visible_rect().has_point(cam.unproject_position(p))
		if on_screen:
			continue
		var near_home := false
		for c: Dictionary in game.castles:
			if int(c.owner) == game.my_house and (c.center as Vector3).distance_to(p) < 60.0:
				near_home = true  # lì ci pensa l'allarme del castello
				break
		if not near_home:
			hurt += 1
			where += p
	for id: int in _army_hp.keys():
		if not seen.has(id):
			_army_hp.erase(id)
	var now := Time.get_ticks_msec()
	if hurt < 3 or now - _army_alarm_at < 30000:
		return
	_army_alarm_at = now
	army_alert_pos = where / hurt
	notify("La tua armata è sotto attacco fuori vista: Spazio per andarci", UiStyle.DANGER_TEXT, 5.0)
	if game.fx and game.fx.sfx:
		game.fx.sfx.play("horn", cam.global_position, -6.0, 0.0)


## La mischia si sente: colpi sordi dove ci si picchia vicino alla telecamera, più fitti se la battaglia
## è grande. Prima si sentivano solo i crolli, e duecento soldati combattevano in silenzio.
const CLASH_TYPES := [Defs.FANTE, Defs.CAVALIERE, Defs.NONNA]
var _clash_t := 0.0


func _clash(dt: float) -> void:
	_clash_t -= dt
	if _clash_t > 0.0 or game.ctrl == null or game.ctrl.cam == null or game.fx == null or game.fx.sfx == null:
		return
	_clash_t = 0.18
	if game.sim != null and game.sim.paused:
		return
	var cam: Camera3D = game.ctrl.cam
	var reach: float = maxf(float(game.ctrl.dist) * 1.4, 60.0)
	var n := 0
	var pick: Vector3 = Vector3.ZERO
	for id: int in game.vunits:
		var u = game.vunits[id]
		if (int(u.flags) & 2) == 0 or not int(u.type) in CLASH_TYPES:
			continue
		if (u.cur as Vector3).distance_to(game.ctrl.focus) > reach:
			continue
		n += 1
		if randi() % n == 0:
			pick = u.cur  # uno a caso fra chi combatte, a pari probabilità
	if n < 2:
		return
	var vol := -16.0 + 8.0 * clampf(float(n) / 30.0, 0.0, 1.0)
	game.fx.sfx.play("hit", pick + Vector3(0, 1, 0), vol, 0.25)


func _on_alert() -> void:
	if alert_castle >= 0:
		game.ctrl.focus = game.castles[alert_castle].center
		game.ctrl.selected_castle = alert_castle
		game.ctrl.target_dist = 75.0


func _cursor_tip() -> void:
	tip = PanelContainer.new()
	tip.add_theme_stylebox_override("panel", UiStyle.panel_box(UiStyle.WALNUT, UiStyle.GOLD_DIM, 6))
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_lbl = UiStyle.label("", 14)
	tip.add_child(tip_lbl)
	tip.visible = false
	root.add_child(tip)


func _help() -> void:
	help = UiStyle.panel(22)
	help.set_anchors_preset(Control.PRESET_CENTER)
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.grow_vertical = Control.GROW_DIRECTION_BOTH
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 10)
	help.add_child(hv)
	hv.add_child(UiStyle.label("Come si gioca", 26, UiStyle.GOLD, true))
	hv.add_child(UiStyle.label("""Crea i soldati dal tuo castello, poi premi T per selezionarli.
Clic destro su un castello nemico: ci vanno e lo attaccano.
Per prendere un castello entra nel cortile e uccidi il re: è nel mastio, seduto sul gabinetto.
Vince chi prende tutti i castelli d'Italia.""", 16))
	hv.add_child(UiStyle.label("Comandi", 20, UiStyle.GOLD, true))
	hv.add_child(UiStyle.label("""W A S D o frecce: muovi la vista          Rotella: avvicina e allontana
Q / E o tasto centrale: ruota la vista (%s: nord in alto)    Spazio: torna al tuo castello
Clic sinistro: seleziona, anche trascinando un riquadro
Clic destro: manda i selezionati. Su un muro nemico, catapulte e bombarde lo colpiscono
Doppio clic o Ctrl+clic (Cmd+clic su Mac) su un soldato: tutti quelli del suo tipo sullo schermo          %s o F2: tutta l'armata
Ctrl+1-0: crea un gruppo (soldati o castello)     Maiusc+1-0: aggiungi     1-0: riprendilo, due volte per andarci
Tab o Backspace: il prossimo tuo castello (con Maiusc: il precedente)     %s: nascondi l'interfaccia     Esc: annulla, poi pausa
Poteri: %s Parmigiano  %s Vino  %s Terremoto  %s Scudo  %s Mucche     %s: potere della casata
Difesa, con un tuo castello selezionato: %s balestrieri sulle mura, %s ripara tutto, %s mangano, %s olio bollente
Con un tuo castello selezionato, clic destro sulla mappa: il pentolone della nonna, le reclute si radunano lì. %s (o clic destro sul castello): spegnilo""" % _key_names(), 15, UiStyle.INK))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiStyle.button("Esci al menu", "Abbandona la partita", func(): game.get_parent().call_deferred("back_to_menu"), 180.0))
	row.add_child(UiStyle.button("Torna a giocare  [F1]", "", func(): toggle_help(), 200.0))
	hv.add_child(row)
	help.visible = false
	root.add_child(help)


## Menu di pausa (Esc): contro l'IA ferma anche la partita.
# ---------------------------------------------------------------- chat
## In rete Invio apre la riga della chat in basso a sinistra; Invio manda, Esc chiude.
var chat_edit: LineEdit


func open_chat() -> void:
	if not game.net_multiplayer or game.my_house < 0:
		return
	if chat_edit == null or not is_instance_valid(chat_edit):
		chat_edit = LineEdit.new()
		chat_edit.placeholder_text = "Scrivi agli altri, Invio per mandare"
		chat_edit.max_length = 120
		chat_edit.custom_minimum_size = Vector2(420, 38)
		chat_edit.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		chat_edit.offset_left = 12
		chat_edit.offset_top = -330
		chat_edit.offset_bottom = -292  # una riga sola: senza, il campo scende fino in fondo e copre il pannello
		chat_edit.offset_right = 432
		chat_edit.add_theme_font_override("font", UiStyle.body_font())
		chat_edit.add_theme_font_size_override("font_size", 16)
		chat_edit.add_theme_stylebox_override("normal", UiStyle.panel_box(UiStyle.WALNUT, UiStyle.GOLD, 8))
		chat_edit.add_theme_color_override("font_color", UiStyle.INK)
		chat_edit.text_submitted.connect(func(t: String) -> void:
			game.send_chat(t)
			_close_chat())
		chat_edit.gui_input.connect(func(e: InputEvent) -> void:
			var k := e as InputEventKey
			if k != null and k.pressed and k.keycode == KEY_ESCAPE:
				_close_chat()
				chat_edit.accept_event())
		root.add_child(chat_edit)
	chat_edit.visible = true
	chat_edit.text = ""
	chat_edit.grab_focus()


func chat_open() -> bool:
	return chat_edit != null and is_instance_valid(chat_edit) and chat_edit.visible


func _close_chat() -> void:
	if chat_open():
		chat_edit.release_focus()
		chat_edit.visible = false


# ---------------------------------------------------------------- sala d'attesa
## Scheda in alto al centro: chi è collegato, chi è pronto, e il pulsante per partire.
## Non copre la mappa: intanto ci si guarda attorno.
var lobby_panel: PanelContainer
var _lobby_rows: VBoxContainer
var _lobby_btn: Button
var _lobby_hint: Label
var _lobby_houses: HBoxContainer


func show_lobby() -> void:
	if lobby_panel == null or not is_instance_valid(lobby_panel):
		_build_lobby()
	lobby_panel.visible = true
	for ch in _lobby_rows.get_children():
		ch.queue_free()
	var me_ready := false
	for row: Array in game.lobby_list:
		var h: int = row[1]
		var ready: bool = row[2]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		var dot := UiStyle.label("●", 18, Defs.HOUSES[h].color)
		line.add_child(dot)
		var who := UiStyle.label("%s%s" % [row[0], "  (ospita)" if row[3] else ""], 17, UiStyle.INK, true)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(who)
		line.add_child(UiStyle.label(String(Defs.HOUSES[h].name), 15, UiStyle.MUTED))
		var st := UiStyle.label("pronto" if ready else "non ancora", 15, UiStyle.GOLD if ready else UiStyle.DANGER_TEXT, true)
		st.custom_minimum_size.x = 90
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(st)
		_lobby_rows.add_child(line)
		if h == game.my_house:
			me_ready = ready
	# casate: la propria dorata, quelle libere si cliccano per cambiare
	for ch in _lobby_houses.get_children():
		ch.queue_free()
	var taken := {}
	for row: Array in game.lobby_list:
		taken[int(row[1])] = true
	for h in Defs.HOUSE_COUNT:
		var b := Button.new()
		b.text = String(Defs.HOUSES[h].name).substr(0, 1)
		b.custom_minimum_size = Vector2(34, 34)
		b.focus_mode = Control.FOCUS_NONE
		var mine_h: bool = h == game.my_house
		var free: bool = not taken.has(h) and not me_ready
		var sbb := StyleBoxFlat.new()
		sbb.bg_color = Defs.HOUSES[h].color if (free or mine_h) else Defs.HOUSES[h].color.darkened(0.65)
		sbb.set_corner_radius_all(6)
		sbb.set_border_width_all(3 if mine_h else 1)
		sbb.border_color = UiStyle.GOLD if mine_h else UiStyle.OUTLINE
		for st_name: String in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st_name, sbb)
		b.add_theme_color_override("font_color", Color(0.1, 0.07, 0.05) if Defs.HOUSES[h].color.get_luminance() > 0.55 else Color(1, 0.96, 0.88))
		b.disabled = not free
		b.tooltip_text = "%s · %s%s" % [Defs.HOUSES[h].name, Defs.HOUSES[h].city, ("\nLa tua casata" if mine_h else ("\nClic: gioca con questa" if free else ""))]
		b.pressed.connect(func() -> void: game.lobby_pick_house(h))
		_lobby_houses.add_child(b)
	var all_ready: bool = game.lobby_all_ready()
	if game.is_server:
		_lobby_btn.text = "Avvia la partita"
		_lobby_btn.disabled = not all_ready
		_lobby_hint.text = "Tutti pronti: si può partire" if all_ready else "Aspettiamo che siano tutti pronti"
		_lobby_hint.text += ("" if game.lobby_list.size() > 1 else ". Gli amici entrano con il tuo indirizzo")
	else:
		_lobby_btn.text = "Non sono pronto" if me_ready else "Sono pronto"
		_lobby_btn.disabled = false
		_lobby_hint.text = "Parte quando chi ospita avvia la partita" if me_ready else "Premi quando sei pronto"
	_lobby_btn.set_meta("ready", me_ready)


func hide_lobby() -> void:
	if lobby_panel != null and is_instance_valid(lobby_panel):
		lobby_panel.queue_free()
	lobby_panel = null


func _build_lobby() -> void:
	lobby_panel = PanelContainer.new()
	var sb := UiStyle.panel_box(UiStyle.WALNUT, UiStyle.GOLD_DIM, 0)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	sb.shadow_size = 18
	sb.shadow_color = Color(0, 0, 0, 0.55)
	lobby_panel.add_theme_stylebox_override("panel", sb)
	lobby_panel.custom_minimum_size = Vector2(520, 0)
	lobby_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lobby_panel.offset_top = 90
	lobby_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	lobby_panel.add_child(v)
	v.add_child(UiStyle.label("Sala d'attesa", 26, UiStyle.GOLD, true))
	_lobby_rows = VBoxContainer.new()
	_lobby_rows.add_theme_constant_override("separation", 4)
	v.add_child(_lobby_rows)
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 6)
	hr.add_child(UiStyle.label("Casata", 15, UiStyle.MUTED, true))
	_lobby_houses = HBoxContainer.new()
	_lobby_houses.add_theme_constant_override("separation", 4)
	hr.add_child(_lobby_houses)
	v.add_child(hr)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	_lobby_hint = UiStyle.label("", 14, UiStyle.MUTED)
	_lobby_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(_lobby_hint)
	_lobby_btn = UiStyle.button("", "", _lobby_pressed, 210.0, 44.0)
	UiStyle.style_button(_lobby_btn, Color(1.0, 0.76, 0.22), UiStyle.OUTLINE, Color(1.0, 0.86, 0.38))
	for kk: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_lobby_btn.add_theme_color_override(kk, PAPER_INK)
	_lobby_btn.add_theme_font_size_override("font_size", 20)
	foot.add_child(_lobby_btn)
	v.add_child(foot)
	root.add_child(lobby_panel)


func _lobby_pressed() -> void:
	if game.is_server:
		game.lobby_start()
	else:
		game.lobby_set_ready(not bool(_lobby_btn.get_meta("ready", false)))


var pause_panel: Control
var _settings_panel: Control


func toggle_pause() -> void:
	if pause_panel == null:
		_build_pause()
	pause_panel.visible = not pause_panel.visible
	if pause_panel.visible:
		pause_panel.modulate.a = 0.0
		create_tween().tween_property(pause_panel, "modulate:a", 1.0, 0.12)
	if game.sim and not game.net_multiplayer:
		game.sim.paused = pause_panel.visible
	if game.tutorial != null:
		game.tutorial.visible = not pause_panel.visible  # è su un livello sopra: il velo non lo coprirebbe
	if not pause_panel.visible and is_instance_valid(_settings_panel):
		_settings_panel.queue_free()


## Pausa: velo scuro su tutta la partita, scheda al centro con «Riprendi» in evidenza,
## le altre voci sotto e l'uscita separata in fondo.
func _build_pause() -> void:
	pause_panel = Control.new()
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.015, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(dim)
	var card := PanelContainer.new()
	var sb := UiStyle.panel_box(UiStyle.WALNUT, UiStyle.GOLD_DIM, 0)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 28
	sb.content_margin_bottom = 26
	sb.border_width_top = 3
	sb.shadow_size = 24
	sb.shadow_color = Color(0, 0, 0, 0.6)
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(400, 0)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	pause_panel.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var kick := UiStyle.label("PARTITA IN PAUSA" if not game.net_multiplayer else "MENU", 13, UiStyle.GOLD_DIM, true)
	var fv := FontVariation.new()
	fv.base_font = UiStyle.title_font()
	fv.spacing_glyph = 4
	kick.add_theme_font_override("font", fv)
	kick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(kick)
	var hn := UiStyle.label(_display_name(game.my_house) if game.my_house >= 0 and not game.state.is_empty() else "Pausa", 34, UiStyle.GOLD, true)
	hn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hn)
	if game.my_house >= 0:
		var mt := UiStyle.label(String(Defs.HOUSES[game.my_house].motto), 14, UiStyle.MUTED)
		mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(mt)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	v.add_child(gap)
	var resume := UiStyle.button("Riprendi", "Esc", func(): toggle_pause(), 0.0, 52.0)
	UiStyle.style_button(resume, Color(0.86, 0.64, 0.26), Color(1.0, 0.85, 0.5), Color(0.95, 0.73, 0.32))
	for k: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		resume.add_theme_color_override(k, Color(0.17, 0.09, 0.03))
	resume.add_theme_font_override("font", UiStyle.title_font())
	resume.add_theme_font_size_override("font_size", 21)
	v.add_child(resume)
	var save_b := _pause_btn("Salva partita", "Salva questa partita contro l'IA (sovrascrive quella salvata prima)", _save_game)
	save_b.disabled = game.net_multiplayer and not game.is_server
	if game.net_multiplayer:
		save_b.tooltip_text = "Salva la partita in rete: dal menu, «Riprendi in rete», e chi rientra con lo stesso nome ritrova la sua casata" if game.is_server else "Salva chi ospita"
	v.add_child(save_b)
	v.add_child(_pause_btn("Impostazioni", "Audio, schermo e difficoltà", _open_settings))
	v.add_child(_pause_btn("Guida e comandi", "F1", func():
		toggle_pause()
		toggle_help()))
	var rule := ColorRect.new()
	rule.color = Color(UiStyle.GOLD_DIM, 0.4)
	rule.custom_minimum_size = Vector2(0, 1)
	var rb := VBoxContainer.new()
	var g1 := Control.new()
	g1.custom_minimum_size = Vector2(0, 6)
	rb.add_child(g1)
	rb.add_child(rule)
	v.add_child(rb)
	var quit_b := Button.new()
	quit_b.text = "Esci al menu"
	quit_b.tooltip_text = "La partita non salvata si perde"
	quit_b.flat = true
	quit_b.focus_mode = Control.FOCUS_NONE
	quit_b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	quit_b.add_theme_font_override("font", UiStyle.body_font())
	quit_b.add_theme_font_size_override("font_size", UiStyle.MIN_TEXT)
	quit_b.add_theme_color_override("font_color", UiStyle.MUTED)
	quit_b.add_theme_color_override("font_hover_color", UiStyle.DANGER_TEXT)
	quit_b.add_theme_color_override("font_pressed_color", UiStyle.DANGER_TEXT)
	quit_b.pressed.connect(func(): game.get_parent().call_deferred("back_to_menu"))
	v.add_child(quit_b)
	root.add_child(pause_panel)
	pause_panel.visible = false


func _pause_btn(t: String, tip: String, cb: Callable) -> Button:
	var b := UiStyle.button(t, tip, cb, 0.0, 44.0)
	b.add_theme_font_override("font", UiStyle.title_font())
	b.add_theme_font_size_override("font_size", 18)
	return b


func _save_game() -> void:
	if SaveGame.save(game):
		notify("Partita salvata", UiStyle.GOLD)
	else:
		notify("Non è stato possibile salvare la partita", UiStyle.DANGER_TEXT)


func _open_settings() -> void:
	if is_instance_valid(_settings_panel):
		return
	var p := Settings.SettingsPanel.new()
	root.add_child(p)
	p.closed.connect(p.queue_free)
	_settings_panel = p


## Le lettere dei poteri e del potere della casata, come stanno sulla tastiera di chi gioca.
func _key_names() -> Array:
	var out: Array = []
	for a: String in ["north", "army", "hide_ui", "power0", "power1", "power2", "power3", "power4", "special", "garrison", "repair", "mangano", "oil", "rally_clear"]:
		out.append(Controller.key_label(Settings.key_of(a)))
	return out


func toggle_help() -> void:
	help.visible = not help.visible


## Pausa o giornale aperti: i tasti di gioco non devono passare sotto il velo.
func blocking() -> bool:
	return (pause_panel != null and pause_panel.visible) or (paper_layer != null and is_instance_valid(paper_layer))


var _ui_hidden: Array[Control] = []


## Tasto H: nasconde tutta l'interfaccia tranne gli avvisi importanti.
## Rimostrandola torna visibile solo ciò che lo era prima: pausa, chat e menu chiusi restano chiusi.
func toggle_ui() -> void:
	if blocking():
		return
	hud_hidden = not hud_hidden
	if hud_hidden:
		_ui_hidden.clear()
		for n: Node in root.get_children():
			if n is Control and (n as Control).visible and n != alert_btn and n != event_box and n != notify_box and n != help and n != victory and n != drag_rect and n != tip:
				(n as Control).visible = false
				_ui_hidden.append(n as Control)
	else:
		for c in _ui_hidden:
			if is_instance_valid(c):
				c.visible = true
		_ui_hidden.clear()
	notify("Interfaccia nascosta: premi H per mostrarla" if hud_hidden else "", UiStyle.GOLD, 2.0)


# ---------------------------------------------------------------- segni nel mondo
func _world_marks() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.965
	torus.outer_radius = 1.0
	torus.rings = 64
	torus.ring_segments = 4
	for c: Dictionary in game.castles:
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.fixed_size = true
		l.pixel_size = 0.0009
		l.font_size = 22
		l.outline_size = 16
		l.no_depth_test = true
		# sopra mare, rombi delle truppe ed effetti, che sono trasparenti e altrimenti la coprono
		l.render_priority = 20
		l.outline_render_priority = 19
		l.font = UiStyle.world_font()
		l.text = c.name
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
		l.global_position = (c.center as Vector3) + Vector3(0, WorldGen.KEEP_H + 14, 0)
		labels.append(l)
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = mat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		ring.global_position = (c.center as Vector3) + Vector3(0, 0.25, 0)
		ring.scale = Vector3(WorldGen.R + 8.0, 0.6, WorldGen.R + 8.0)
		ring.visible = false
		rings.append(ring)
		ring_mats.append(mat)
	beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.0
	cyl.bottom_radius = 2.0
	cyl.height = 150.0
	cyl.radial_segments = 16
	beam.mesh = cyl
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(1.0, 0.82, 0.3, 0.2)
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false
	add_child(beam)


## Colonna di luce sul tuo castello: all'avvio e quando chiedi di tornarci.
func flash_home(cid: int) -> void:
	if beam == null:
		return
	beam.global_position = (game.castles[cid].center as Vector3) + Vector3(0, 75, 0)
	beam.visible = true
	_beam_t = 5.0


func _show_intro() -> void:
	if game.my_house < 0:
		return
	game.ctrl.start_intro()
	var cid: int = game.ctrl.home_castle
	if cid < 0:
		return
	_beam_t = 9.0
	flash_home(cid)
	_beam_t = 9.0
	var h: Dictionary = Defs.HOUSES[game.my_house]
	intro = PanelContainer.new()
	intro.add_theme_stylebox_override("panel", UiStyle.panel_box(UiStyle.WALNUT, UiStyle.GOLD, 12))
	intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro.set_anchors_preset(Control.PRESET_CENTER)
	intro.grow_horizontal = Control.GROW_DIRECTION_BOTH
	intro.grow_vertical = Control.GROW_DIRECTION_BOTH
	intro.offset_top = -230
	intro.offset_bottom = -230
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var sh := UiStyle.Shield.new()
	sh.color = h.color
	sh.custom_minimum_size = Vector2(34, 44)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sh)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.add_child(UiStyle.label("Sei la casata %s" % h.name, 24, UiStyle.INK, true))
	v.add_child(UiStyle.label("Il tuo castello è %s: ha l'anello dorato" % game.castles[cid].name, 15, UiStyle.GOLD))
	row.add_child(v)
	intro.add_child(row)
	root.add_child(intro)
	var tw := create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(intro, "modulate:a", 0.0, 0.6)
	tw.tween_callback(intro.queue_free)


func _recruit(t: int) -> void:
	var why := String(recruit_btns[t].get_meta("why", "")) if t < recruit_btns.size() else ""
	if why != "":
		notify(why, UiStyle.DANGER_TEXT, 2.5)
		if game.fx and game.fx.sfx:
			game.fx.sfx.play_flat("no", -10.0)
		return
	game.send_cmd("recruit", [game.ctrl.selected_castle, t])


## Bande nere da cinema durante l'inquadratura del re.
var _bars: Array[ColorRect] = []
var _bar_lbl: Label
var _cine_hidden: Array = []


func letterbox(on: bool, caption := "") -> void:
	# durante la scena spariscono nomi dei castelli e interfaccia (resta solo la didascalia)
	for l in labels:
		l.visible = not on
	if on:
		_cine_hidden.clear()
		_cine_hidden.append(self)  # segna che la scena è in corso (vedi _refresh_panels)
		for ch in root.get_children():
			if ch is CanvasItem and (ch as CanvasItem).visible and not (ch is ColorRect and _bars.has(ch)) and ch != castle_panel and ch != army_panel:
				_cine_hidden.append(ch)
				(ch as CanvasItem).visible = false
	else:
		for ch in _cine_hidden:
			if is_instance_valid(ch) and ch != self:
				(ch as CanvasItem).visible = true
		_cine_hidden.clear()
	if _bars.is_empty():
		for k in 2:
			var r := ColorRect.new()
			r.color = Color.BLACK
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.set_anchors_preset(Control.PRESET_TOP_WIDE if k == 0 else Control.PRESET_BOTTOM_WIDE)
			r.custom_minimum_size = Vector2(0, 0)
			root.add_child(r)
			root.move_child(r, 0)  # sotto il resto dell'interfaccia: le notizie restano leggibili
			_bars.append(r)
		_bar_lbl = UiStyle.label("", 24, UiStyle.GOLD, true)
		_bar_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_bar_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_bar_lbl.offset_bottom = -10
		_bars[0].add_child(_bar_lbl)  # in alto: in basso ci sono poteri e armata
	_bar_lbl.text = caption
	var h := get_viewport().get_visible_rect().size.y * 0.13
	for k in 2:
		var r := _bars[k]
		r.visible = true
		if k == 0:
			r.offset_top = 0
		else:
			r.offset_bottom = 0
			r.grow_vertical = Control.GROW_DIRECTION_BEGIN
		var tw := create_tween()
		tw.tween_property(r, "custom_minimum_size:y", h if on else 0.0, 0.35)
		if not on:
			tw.tween_callback(func() -> void: r.visible = false)


## Evento a sorpresa: titolo grande che entra con un rimbalzo, sottotitolo, squillo di corno.
var _banner_box: Control
func banner(title: String, sub: String, p: Vector3) -> void:
	if _banner_box != null and is_instance_valid(_banner_box):
		_banner_box.queue_free()
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.05, 0.03, 0.72)
	sb.border_color = UiStyle.GOLD_DIM
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.content_margin_top = 6
	sb.content_margin_bottom = 10
	box.add_theme_stylebox_override("panel", sb)
	var inner := VBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(inner)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.offset_left = -400
	box.offset_right = 400
	box.offset_top = 214  # sotto le tre righe di notizie, che iniziano a 92
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	inner.add_theme_constant_override("separation", 0)
	var t := UiStyle.label(title, 46, UiStyle.GOLD, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", UiStyle.display_font())
	t.add_theme_constant_override("outline_size", 16)
	t.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02))
	inner.add_child(t)
	var st := UiStyle.label(sub, 19, UiStyle.INK)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_theme_constant_override("outline_size", 9)
	st.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	inner.add_child(st)
	root.add_child(box)
	_banner_box = box
	# il titolo finisce proprio davanti al nome del castello: finché c'è, il nome si fa da parte
	_banner_castle = -1
	for i in game.castles.size():
		if (game.castles[i].center as Vector3).distance_to(p) < 1.0:
			_banner_castle = i
	box.pivot_offset = Vector2(400, 45)
	box.scale = Vector2(0.3, 0.3)
	box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(box, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(box, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.6)
	tw.tween_property(box, "modulate:a", 0.0, 0.7)
	tw.tween_callback(box.queue_free)
	if game.fx and game.fx.sfx and game.ctrl and game.ctrl.cam:
		var solemn: bool = title.begins_with("Processione") or title.begins_with("Scomunica")
		game.fx.sfx.play("bell" if solemn else "horn", game.ctrl.cam.global_position, 2.0, 0.0)


# ---------------------------------------------------------------- debug
var debug_panel: PanelContainer


## Tasto -: fa partire gli eventi a comando, per provarli senza aspettarli.
func toggle_debug() -> void:
	if not OS.is_debug_build():  # nelle versioni finite il pannello non esiste
		return
	if game.sim == null:
		notify("Il debug è solo per chi ospita la partita", UiStyle.MUTED)
		return
	if debug_panel == null:
		debug_panel = UiStyle.panel(10)
		debug_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		debug_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		debug_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
		debug_panel.offset_right = -8
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		debug_panel.add_child(v)
		v.add_child(UiStyle.label("Debug: eventi  [-]", 20, UiStyle.GOLD, true))
		for e in Defs.EVENTS.size():
			var name_e := String(Defs.EVENTS[e][0])
			v.add_child(UiStyle.button(name_e, "Fa partire subito: %s" % name_e, _debug_event.bind(e), 280.0, 40.0))
		v.add_child(UiStyle.label("Poteri delle casate", 20, UiStyle.GOLD, true))
		var specials := GridContainer.new()
		specials.columns = 3
		specials.add_theme_constant_override("h_separation", 4)
		specials.add_theme_constant_override("v_separation", 4)
		v.add_child(specials)
		for k: int in Defs.HOUSE_COUNT:
			specials.add_child(UiStyle.button(String(Defs.HOUSE_POWERS[k].short), String(Defs.HOUSE_POWERS[k].name), func(): game.sim.debug_special(k, game.ctrl.focus), 94.0, 38.0))
		v.add_child(UiStyle.label("Il re sconfitto", 20, UiStyle.GOLD, true))
		var kings := GridContainer.new()
		kings.columns = 6
		kings.add_theme_constant_override("h_separation", 4)
		kings.add_theme_constant_override("v_separation", 4)
		v.add_child(kings)
		for k: int in Defs.KING_DEATHS.size():
			kings.add_child(UiStyle.button(str(k + 1), String(Defs.KING_DEATHS[k]) % ["Il Re", "…"], _debug_king.bind(k), 52.0, 40.0))
		debug_panel.visible = false
		root.add_child(debug_panel)
	debug_panel.visible = not debug_panel.visible


## Solo l'animazione: nessun castello cambia padrone.
func _debug_king(v: int) -> void:
	for c: Dictionary in game.castles:
		var o: int = game.castle_owner(c.id)
		if o != game.my_house:
			game.fx.event("king_dead", c.king, float(o + 16 * game.my_house + 256 * v))
			return


func _debug_event(e: int) -> void:
	if not game.sim.debug_event(e, game.my_house):
		notify("Questo evento ora non può partire", UiStyle.DANGER_TEXT)


# ---------------------------------------------------------------- il giornale
const MINIATURES := ["sagra", "sciopero", "mamma", "processione", "palio", "scomunica"]
const PAPER := Color(0.94, 0.87, 0.69)
const PAPER_INK := Color(0.16, 0.09, 0.05)
const PAPER_RED := Color(0.66, 0.11, 0.09)
var paper_layer: Control
var _paper_btn: Button
var _paper_who: Label
var _paper_tw: Tween


## Quando parte un evento il gioco si ferma per tutti e arriva la Gazzetta: l'evento in prima
## pagina con la miniatura, e qualche notizia di cui si legge solo il titolo.
## story: la prima pagina della storia. side = titoletti scritti a mano, buttons = [[testo, Callable], …]:
## niente conto alla rovescia, si chiude solo con un pulsante.
func newspaper(ev: int, title: String, sub: String, picks: PackedInt32Array, story: Dictionary = {}) -> void:
	_close_paper()
	var veil := ColorRect.new()
	veil.color = Color(0.03, 0.02, 0.01, 0.62)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	# un clic fuori dalla pagina volta pagina, come il pulsante
	veil.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			skip_paper())
	paper_layer = veil
	root.add_child(veil)
	var page := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.border_color = UiStyle.OUTLINE
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(4, 8)
	page.add_theme_stylebox_override("panel", sb)
	page.custom_minimum_size = Vector2(1100, 0)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	page.grow_vertical = Control.GROW_DIRECTION_BOTH
	veil.add_child(page)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	page.add_child(v)
	var head := _ink("La Gazzetta del Trecento", 62, PAPER_INK, UiStyle.display_font())
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var dateline := _ink("Anno Domini 1350  ·  Un soldo, o una gallina  ·  Esce quando capita", 19, PAPER_RED)
	dateline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(dateline)
	v.add_child(_paper_rule(3.0))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	v.add_child(cols)
	# prima pagina: miniatura e capolettera miniato
	var main_col := VBoxContainer.new()
	main_col.custom_minimum_size = Vector2(660, 0)
	main_col.add_theme_constant_override("separation", 8)
	cols.add_child(main_col)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 12)
	main_col.add_child(title_row)
	var bare := title.lstrip("¡")
	var cap := PanelContainer.new()
	var cap_sb := StyleBoxFlat.new()
	cap_sb.bg_color = PAPER_RED
	cap_sb.border_color = UiStyle.GOLD
	cap_sb.set_border_width_all(4)
	cap_sb.set_content_margin_all(8)
	cap.add_theme_stylebox_override("panel", cap_sb)
	cap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var cap_l := _ink(bare.substr(0, 1), 66, UiStyle.GOLD, UiStyle.display_font())
	cap_l.custom_minimum_size = Vector2(58, 0)
	cap_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(cap_l)
	title_row.add_child(cap)
	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title_col)
	var big := _ink(bare.substr(1), 46, PAPER_INK)
	big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_col.add_child(big)
	var sub_l := _ink(sub, 23, PAPER_RED)
	sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_col.add_child(sub_l)
	var mini: String = String(story.get("mini", "")) if not story.is_empty() else String(MINIATURES[clampi(ev, 0, MINIATURES.size() - 1)])
	var path := "res://assets/ui/mini/%s.svg" % mini
	if ResourceLoader.exists(path):
		var pic := TextureRect.new()
		pic.texture = load(path)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(660, 330)
		main_col.add_child(pic)
	# le altre notizie: titolo leggibile, il resto è inchiostro
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	cols.add_child(side)
	var heads: Array = story.get("side", []) if not story.is_empty() else Array(picks).map(func(k: int): return News.HEADLINES[k])
	for line: String in heads:
		var h := _ink(line, 23, PAPER_INK)
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.custom_minimum_size = Vector2(320, 0)
		side.add_child(h)
		side.add_child(Greeked.new())
		side.add_child(_paper_rule(1.5))
	var foot := HBoxContainer.new()
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = Sim.NEWS_TIME
	bar.value = Sim.NEWS_TIME
	bar.custom_minimum_size = Vector2(0, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = PAPER_RED
	var back := StyleBoxFlat.new()
	back.bg_color = Color(PAPER_INK, 0.25)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	foot.add_child(bar)
	_paper_who = _ink("", 19, PAPER_RED)
	foot.add_child(_paper_who)
	if not story.is_empty():
		bar.visible = false
		foot.alignment = BoxContainer.ALIGNMENT_END
		foot.add_theme_constant_override("separation", 12)
		var first := true
		for bt: Array in story.get("buttons", []):
			var sb2 := UiStyle.button(String(bt[0]), "", bt[1], 230.0, 46.0)
			if first:  # il primo è quello che si preme di solito: dorato come «Volta pagina»
				UiStyle.style_button(sb2, Color(1.0, 0.76, 0.22), UiStyle.OUTLINE, Color(1.0, 0.86, 0.38))
				for kk: String in ["font_color", "font_hover_color", "font_pressed_color"]:
					sb2.add_theme_color_override(kk, PAPER_INK)
			sb2.add_theme_font_size_override("font_size", 22)
			sb2.name = String(bt[0])
			foot.add_child(sb2)
			if first:
				_paper_first = sb2
			first = false
	elif game.my_house >= 0:  # chi ospita senza giocare non ha nulla da girare
		var cont := UiStyle.button("Volta pagina", "Riparte quando hanno girato pagina tutti", _resume_paper, 210.0, 46.0)
		UiStyle.style_button(cont, Color(1.0, 0.76, 0.22), UiStyle.OUTLINE, Color(1.0, 0.86, 0.38))
		for kk: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			cont.add_theme_color_override(kk, PAPER_INK)
		cont.add_theme_font_size_override("font_size", 22)
		foot.add_child(cont)
		_paper_btn = cont
	v.add_child(foot)
	# il giornale arriva girando, come nei film
	page.pivot_offset = Vector2(550, 340)
	page.scale = Vector2(0.05, 0.05)
	page.rotation = TAU * 2.0
	_paper_tw = create_tween()
	_paper_tw.tween_property(page, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_paper_tw.parallel().tween_property(page, "rotation", -0.012, 0.55).set_ease(Tween.EASE_OUT)
	if story.is_empty():
		_paper_tw.parallel().tween_property(bar, "value", 0.0, Sim.NEWS_TIME)
		_paper_tw.tween_callback(_close_paper).set_delay(Sim.NEWS_TIME - 0.55)
	if game.fx and game.fx.sfx and game.ctrl and game.ctrl.cam:
		game.fx.sfx.play("horn", game.ctrl.cam.global_position, 2.0, 0.0)


var _paper_first: Button  # storia: il pulsante che si preme di solito («Si comincia»)


## Giornale aperto: Esc, Spazio e Invio voltano pagina, come il pulsante.
## Senza giornale, in rete Invio apre la chat.
func _input(event: InputEvent) -> void:
	if paper_layer == null or not is_instance_valid(paper_layer):
		var ck := event as InputEventKey
		if ck != null and ck.pressed and not ck.echo and (ck.keycode == KEY_ENTER or ck.keycode == KEY_KP_ENTER) and not chat_open() and game.net_multiplayer:
			get_viewport().set_input_as_handled()
			open_chat.call_deferred()
		return
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		skip_paper()


## Volta pagina: nella storia preme il pulsante principale, in partita manda «Ho letto».
## Contro l'IA si legge da soli, quindi il giornale sparisce subito.
func skip_paper() -> void:
	if is_instance_valid(_paper_first):
		_paper_first.pressed.emit()
	elif is_instance_valid(_paper_btn) and not _paper_btn.disabled:
		_resume_paper()


## «Ho letto»: si riparte quando hanno girato pagina tutti, o allo scadere del tempo.
func _resume_paper() -> void:
	if is_instance_valid(_paper_btn):
		_paper_btn.disabled = true
		_paper_btn.text = "Aspetto gli altri"
	game.send_cmd("news_read", [])


func paper_status(done: int, total: int) -> void:
	if done >= total:
		_close_paper()
	elif is_instance_valid(_paper_who):
		_paper_who.text = "Hanno letto in %d su %d" % [done, total]


## Secondi di saldi rimasti alla mia casata (Prendi 2 paghi 1), 0 se non ci sono.
func _sale_left() -> int:
	if game.my_house < 0:
		return 0
	var row: Array = game.state[1][game.my_house]
	return int(row[Sim.HS_DISCOUNT]) if row.size() > Sim.HS_DISCOUNT else 0


func _update_special() -> void:
	var row: Array = game.state[1][game.my_house]
	var left: int = row[Sim.HS_SPECIAL]
	special_btn.visible = left >= 0 and game.allowed("special")
	if not special_btn.visible:
		return
	var pw: Dictionary = Defs.HOUSE_POWERS[game.my_house]
	if special_glyph.kind != String(pw.icon):
		special_glyph.kind = pw.icon
		special_name.text = pw.short
		special_btn.tooltip_text = "[" + Controller.key_label(Controller.SPECIAL_KEY) + "] %s\n%s\nUno ogni %d secondi%s" % [pw.name, pw.desc, int(Sim.SPECIAL_CD),
			"\nChi difende il suo re in pericolo non ci casca" if game.my_house in Defs.DUTY_POWERS else ""]
		special_glyph.queue_redraw()
	special_btn.disabled = left > 0
	special_cd.text = str(left) if left > 0 else ""
	var sale := _sale_left()
	special_name.text = ("Saldi %ds" % sale) if sale > 0 else String(pw.short)
	special_name.add_theme_color_override("font_color", SALE_COLOR if sale > 0 else UiStyle.INK)
	if special_glyph.dim != (left > 0):
		special_glyph.dim = left > 0
		special_glyph.queue_redraw()


func close_paper() -> void:
	_close_paper()


func _close_paper() -> void:
	if _paper_tw != null and _paper_tw.is_valid():
		_paper_tw.kill()
	if is_instance_valid(paper_layer):
		paper_layer.queue_free()
	paper_layer = null
	_paper_first = null


func _ink(text: String, fs: int, col: Color, f: Font = null) -> Label:
	var l := UiStyle.label(text, fs, col, true)
	l.add_theme_constant_override("outline_size", 0)
	if f != null:
		l.add_theme_font_override("font", f)
	return l


func _paper_rule(h: float) -> ColorRect:
	var r := ColorRect.new()
	r.color = PAPER_INK
	r.custom_minimum_size = Vector2(0, h)
	return r


## Righe di «testo» illeggibile sotto i titoli: inchiostro e basta.
class Greeked:
	extends Control
	func _init() -> void:
		custom_minimum_size = Vector2(0, 46)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := Color(0.16, 0.09, 0.05, 0.42)
		for row in 4:
			var y := 5.0 + row * 11.0
			var end := size.x * (0.62 if row == 3 else 1.0)
			var x := 0.0
			var seed_v := row * 7 + 3
			while x < end:
				var w := 10.0 + float((seed_v * 31 + int(x)) % 28)
				draw_line(Vector2(x, y), Vector2(minf(x + w, end), y), ink, 3.0)
				x += w + 6.0


func event_mark(title: String, p: Vector3, life: float) -> void:
	if life <= 0.0:  # l'evento è finito prima del previsto (il Palio ha un vincitore)
		for k in range(event_icons.size() - 1, -1, -1):
			if (event_icons[k].p as Vector3).distance_to(p) < 1.0:
				_event_remove(k)
		return
	if p == Vector3.ZERO or event_box == null:
		return
	var b := UiStyle.button("", "%s\nClicca per andarci" % title, _go_event.bind(p), 44.0, 44.0)
	var g := Glyph.new("evento")
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	b.add_child(g)
	event_box.add_child(b)
	event_icons.append({"btn": b, "p": p, "t": life})
	if event_icons.size() > EVENT_MAX:
		_event_remove(0)


func _event_remove(k: int) -> void:
	(event_icons[k].btn as Button).queue_free()
	event_icons.remove_at(k)


func _go_event(p: Vector3) -> void:
	game.ctrl.focus = p
	game.ctrl.target_dist = 75.0


func _tick_event_icons(dt: float) -> void:
	if game.sim != null and game.sim.paused:
		return
	for k in range(event_icons.size() - 1, -1, -1):
		var e: Dictionary = event_icons[k]
		e.t = float(e.t) - dt
		if float(e.t) <= 0.0:
			_event_remove(k)
		elif float(e.t) < EVENT_BLINK:  # sta per finire
			(e.btn as Button).modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 120.0)


func notify(text: String, col: Color, life := 4.0) -> void:
	if notify_box == null:
		return
	if text.is_empty():
		return
	for ch in notify_box.get_children():  # la stessa notizia ripetuta non occupa altre righe
		if ch.has_meta("text") and String(ch.get_meta("text")) == text and not ch.is_queued_for_deletion():
			return
	var l := UiStyle.label(text, 16, col.lerp(Color.WHITE, 0.6), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	# fondo scuro: senza, il testo si confondeva con le scritte 3D dei castelli
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiStyle.panel_box(Color(UiStyle.WALNUT, 0.88), col.darkened(0.2), 6)
	box.add_theme_stylebox_override("panel", sb)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(l)
	box.set_meta("text", text)
	notify_box.add_child(box)
	var tw := box.create_tween()  # legato alla riga: se viene tolta prima, si ferma con lei
	tw.tween_interval(life)
	tw.tween_property(box, "modulate:a", 0.0, 0.8)
	tw.tween_callback(box.queue_free)
	while notify_box.get_child_count() > 3:
		var o := notify_box.get_child(0)
		notify_box.remove_child(o)
		o.queue_free()


func _display_name(t: int) -> String:
	var hs: Array = game.state[1]
	return String(hs[t][Sim.HS_NAME]) if t < hs.size() and hs[t][Sim.HS_NAME] != "" else String(Defs.HOUSES[t].name)


# ---------------------------------------------------------------- aggiornamento stato
func on_state() -> void:
	if game.state.is_empty() or not top_ready():
		return
	var cs: Array = game.state[0]
	var hs: Array = game.state[1]
	var mine := 0
	var counts := {}
	alert_castle = -1
	var attacked := 0
	for i in cs.size():
		var o: int = cs[i][Sim.CS_OWNER]
		counts[o] = int(counts.get(o, 0)) + 1
		var hit: bool = o == game.my_house and cs[i][Sim.CS_ATTACKED]
		if o == game.my_house and _owner_prev.get(i, o) != o:
			_alarm_at[i] = Time.get_ticks_msec()
		_owner_prev[i] = o
		if o == game.my_house:
			mine += 1
			if hit:
				attacked += 1
				if alert_castle < 0:
					alert_castle = i
		if hit and not _attacked_prev.get(i, false):
			_raise_alarm(i)
		_attacked_prev[i] = hit
	alert_btn.visible = alert_castle >= 0 and _cine_hidden.is_empty()  # niente allarme sopra la didascalia del re
	if alert_castle >= 0:
		var cname: String = game.castles[alert_castle].name
		if attacked > 1:
			alert_btn.text = "%s e altri %d castelli sotto attacco: clicca per andarci" % [cname, attacked - 1]
		else:
			alert_btn.text = "%s è sotto attacco: clicca per andarci" % cname
	var units := 0
	for u: Game.VU in game.vunits.values():
		if u.team == game.my_house:
			units += 1
	if game.my_house >= 0:
		var h: Dictionary = Defs.HOUSES[game.my_house]
		shield.color = h.color
		shield.queue_redraw()
		house_lbl.text = String(h.name)
		gold_lbl.text = str(game.gold())
		var spend: float = game.repair_spend()
		if spend > 0.0:
			income_lbl.text = "+%d/s  −%d mura" % [_my_income(mine), ceili(spend)]
			income_lbl.add_theme_color_override("font_color", UiStyle.DANGER_TEXT)
			income_lbl.tooltip_text = "Le riparazioni in corso consumano i fiorini: premi R sul castello per fermarle"
		else:
			income_lbl.text = "+%d/s" % _my_income(mine)
			income_lbl.add_theme_color_override("font_color", UiStyle.MUTED)
			income_lbl.tooltip_text = ""
		faith_lbl.text = str(game.faith())
		var fr: float = game.faith_rate()
		faith_rate_lbl.text = ("+%.1f/s" % fr).replace(".", ",") if fr > 0.0 else "senza chiesa"
		faith_rate_lbl.add_theme_color_override("font_color", UiStyle.MUTED if fr > 0.0 else UiStyle.DANGER_TEXT)
		var me_row: Array = game.state[1][game.my_house]
		var excom: int = int(me_row[Sim.HS_EXCOM]) if me_row.size() > Sim.HS_EXCOM else 0
		if excom > 0:
			faith_rate_lbl.text = "scomunicati %ds" % excom
		faith_lbl.tooltip_text = ("Fede +%.1f/s da chiese e frati che pregano. Serve per i poteri (tasti Z X C V B)" % fr) if fr > 0.0 else "Niente Fede: costruisci una chiesa e recluta frati che le preghino accanto"
		castles_lbl.text = "%d/%d" % [mine, cs.size()]
		var cap := Defs.unit_cap(mine)
		troops_lbl.text = "%d/%d" % [units, cap]
		troops_lbl.add_theme_color_override("font_color", UiStyle.DANGER_TEXT if units >= cap else UiStyle.INK)
		troops_lbl.tooltip_text = "Truppe: al massimo %d (%d, più %d per ogni castello). Al limite non si recluta più" % [cap, Defs.UNIT_CAP_BASE, Defs.UNIT_CAP_PER_CASTLE]
	else:
		house_lbl.text = "Spettatore"
	var my_row: Array = game.state[1][game.my_house] if game.my_house >= 0 else []
	var tcd: int = int(my_row[Sim.HS_TAUNT]) if my_row.size() > Sim.HS_TAUNT else 0
	for b: Button in taunt_btns:
		b.disabled = tcd > 0
	taunt_lbl.text = ("Sfottò %ds" % tcd) if tcd > 0 else "Sfottò"
	taunt_lbl.add_theme_color_override("font_color", UiStyle.OFF if tcd > 0 else UiStyle.GOLD)
	var truce: int = game.state[3]
	truce_lbl.visible = truce > 0 and game.my_house >= 0
	if truce_lbl.visible:
		truce_lbl.text = "Tregua %d:%02d" % [truce / 60, truce % 60]
	_refresh_mode()
	_update_music(truce > 0)
	_update_rank(counts, hs)
	if game.state[2] >= 0 and not victory.visible:
		victory.visible = true
		var w: int = game.state[2]
		victory.text = "%s, signore d'Italia!" % _display_name(w)
		victory.add_theme_color_override("font_color", Defs.HOUSES[w].color.lerp(Color.WHITE, 0.3))
		if w == game.my_house and game.tutorial == null:
			game.play_finale()
	_update_labels(cs)
	_refresh_panels()


func top_ready() -> bool:
	return gold_lbl != null and rank_rows.size() == Defs.HOUSE_COUNT and castle_panel != null and army_panel != null and alert_btn != null and truce_lbl != null and not power_btns.is_empty()


func _update_rank(counts: Dictionary, hs: Array) -> void:
	var order: Array = range(Defs.HOUSE_COUNT)
	order.sort_custom(func(a: int, b: int): return int(counts.get(a, 0)) > int(counts.get(b, 0)) or (int(counts.get(a, 0)) == int(counts.get(b, 0)) and a < b))
	for i in Defs.HOUSE_COUNT:
		var t: int = order[i]
		var r: Dictionary = rank_rows[i]
		var n: int = counts.get(t, 0)
		(r.shield as UiStyle.Shield).color = Defs.HOUSES[t].color if n > 0 else Color(0.3, 0.28, 0.26)
		(r.shield as UiStyle.Shield).edge = UiStyle.GOLD if t == game.my_house else Color(0, 0, 0, 0.5)
		(r.shield as Control).queue_redraw()
		# storia: si vede solo chi è in gioco in questa missione (il Conte e i nemici col loro nome buffo)
		var story: bool = game.mission != null
		(r.row as Control).visible = not story or t == game.my_house or n > 0 or String(hs[t][Sim.HS_NAME]) != ""
		var nm: String = _display_name(t)
		if t == game.my_house:
			nm += " (tu)"
		elif not hs[t][Sim.HS_AI] and not story:
			nm += " (giocatore)"
		(r.row as Control).tooltip_text = "%s: %s" % [nm, ("%d castell%s" % [n, "o" if n == 1 else "i"]) if n > 0 else "caduta"]
		(r.count as Label).text = str(n) if n > 0 else "-"
		(r.count as Label).add_theme_color_override("font_color", UiStyle.GOLD if t == game.my_house else (UiStyle.INK if n > 0 else UiStyle.OFF))


func _update_labels(cs: Array) -> void:
	var sel: int = game.ctrl.selected_castle
	var owned := 0
	for row: Array in cs:
		if int(row[0]) == game.my_house:
			owned += 1
	for i in cs.size():
		var o: int = cs[i][Sim.CS_OWNER]
		var cap: float = cs[i][Sim.CS_CAPTURE]
		var is_mine: bool = o == game.my_house
		var l := labels[i]
		l.transparency = 1.0 if i == _banner_castle and is_instance_valid(_banner_box) else 0.0
		var extra := ""
		if cap > 0.0:
			extra = "\n%s ferito %d%%" % [Defs.castle_boss(game.castles[i], o).trim_prefix("il "), int(cap * 100.0)]
		if is_mine and cs[i][Sim.CS_ATTACKED]:
			l.text = "SOTTO ATTACCO!\n%s%s" % [game.castles[i].name, extra]
			l.modulate = UiStyle.DANGER_TEXT
			l.font_size = 30
		elif is_mine:
			# con più castelli la scritta grande resta solo su quello scelto, sennò da lontano si accavallano
			l.text = ("IL TUO CASTELLO\n%s%s" if owned == 1 or i == sel else "%s%s") % [game.castles[i].name, extra]
			l.modulate = Color(1.0, 0.85, 0.4)
			l.font_size = 30
		else:
			l.text = "%s%s" % [game.castles[i].name, extra]
			l.modulate = Defs.HOUSES[o].color.lerp(Color.WHITE, 0.3)
			l.font_size = 22
		l.outline_modulate = Color(0, 0, 0)
		var ring := rings[i]
		ring.visible = is_mine or i == sel
		ring_mats[i].albedo_color = UiStyle.GOLD if is_mine else Color.WHITE


## Le icone degli edifici diventano texture una volta sola (SubViewport), per le insegne nel mondo.
func _make_badge_textures() -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length()
			img.set_pixel(x, y, Color(1, 1, 1, clampf(31.5 - d, 0.0, 1.0)))
	_ring_tex = ImageTexture.create_from_image(img)
	var vps: Array = []
	for k in Defs.BUILDING_COUNT:
		var vp := SubViewport.new()
		vp.size = Vector2i(96, 96)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var bg := BadgeBack.new()
		bg.size = Vector2(96, 96)
		vp.add_child(bg)
		var g := Glyph.new(Defs.BUILDING_GLYPHS[k])
		g.position = Vector2(18, 16)
		g.size = Vector2(60, 60)
		vp.add_child(g)
		add_child(vp)
		vps.append(vp)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	for k in vps.size():
		_badge_tex[k] = ImageTexture.create_from_image((vps[k] as SubViewport).get_texture().get_image())
		(vps[k] as SubViewport).queue_free()


class BadgeBack:
	extends Control
	func _draw() -> void:
		draw_circle(size * 0.5, size.x * 0.46, Color(0.13, 0.09, 0.06, 0.95))
		draw_arc(size * 0.5, size.x * 0.44, 0.0, TAU, 40, UiStyle.GOLD, 3.0, true)


## Insegna sopra ogni edificio: icona della bottega, anello del colore di chi la possiede.
## Cantiere: semitrasparente. Crollata: anello rosso.
func _update_badges() -> void:
	if _badge_tex.size() < Defs.BUILDING_COUNT:
		return
	var list: Array = game.buildings()
	while _badges.size() < list.size():
		var ring := Sprite3D.new()
		ring.texture = _ring_tex
		var icon := Sprite3D.new()
		for sp: Sprite3D in [ring, icon]:
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.fixed_size = true
			sp.no_depth_test = true
			sp.shaded = false
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			add_child(sp)
		ring.pixel_size = 0.00062
		icon.pixel_size = 0.00038
		ring.render_priority = 14
		icon.render_priority = 15
		_badges.append([ring, icon])
	for i in _badges.size():
		var pair: Array = _badges[i]
		var ring: Sprite3D = pair[0]
		var icon: Sprite3D = pair[1]
		var on := i < list.size() and _cine_hidden.is_empty()
		ring.visible = on
		icon.visible = on
		if not on:
			continue
		var b: Array = list[i]
		var p := Vector3(float(b[3]) + 0.5, float(b[5]) + (Buildings.H + 2) * WorldGen.CS, float(b[4]) + 0.5)
		ring.global_position = p
		icon.global_position = p
		icon.texture = _badge_tex[int(b[1])]
		var building := float(b[8]) < 1.0
		var col: Color = Defs.HOUSES[int(b[2])].color
		if not bool(b[9]) and not building:
			col = UiStyle.DANGER
		ring.modulate = Color(col, 0.55 if building else 1.0)
		icon.modulate = Color(1, 1, 1, 0.55 if building else 1.0)


func _process(dt: float) -> void:
	_update_badges()
	_tick_event_icons(dt)
	if _portrait_frames > 0:
		_portrait_frames -= 1
		if _portrait_frames == 0:
			for vp in _portrait_vps:
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_hint_t -= dt
	_army_watch(dt)
	_clash(dt)
	_refresh_panels()
	_update_tip(dt)
	drag_rect.queue_redraw()
	minimap.queue_redraw()
	if _beam_t > 0.0:
		_beam_t -= dt
		beam.visible = _beam_t > 0.0
	if _alarm_flash > 0.0:
		_alarm_flash -= dt
		alert_btn.modulate = Color.WHITE.lerp(Color(1.6, 1.3, 1.3), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0))
	else:
		alert_btn.modulate = Color.WHITE
	# l'anello del proprio castello respira, così si trova a colpo d'occhio; rosso se è sotto attacco
	var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 400.0)
	var fast := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
	if not game.state.is_empty():
		var cs: Array = game.state[0]
		for i in cs.size():
			if int(cs[i][Sim.CS_OWNER]) == game.my_house and cs[i][Sim.CS_ATTACKED]:
				ring_mats[i].albedo_color = UiStyle.DANGER.lerp(Color(1.0, 0.85, 0.8), fast * 0.6)
				rings[i].visible = true
			elif int(cs[i][Sim.CS_OWNER]) == game.my_house:
				ring_mats[i].albedo_color = UiStyle.GOLD.lerp(Color(1.0, 0.95, 0.7), pulse * 0.5)
				rings[i].visible = true
			elif i == game.ctrl.selected_castle:
				ring_mats[i].albedo_color = Color.WHITE
				rings[i].visible = true
			elif int(cs[i][Sim.CS_OWNER]) != game.my_house:
				rings[i].visible = false


func _update_tip(dt: float) -> void:
	_tip_t -= dt
	if not _cine_hidden.is_empty():
		tip.visible = false
		return
	var ctrl: Controller = game.ctrl
	var mp := root.get_viewport().get_mouse_position()
	var pos_ok := root.get_viewport().gui_get_hovered_control() == null
	if not pending_text().is_empty() and pos_ok:
		tip_lbl.text = pending_text()
		tip.visible = true
	elif _tip_t <= 0.0:
		_tip_t = 0.1
		tip.visible = false
		if pos_ok and not ctrl.dragging:
			var hit := ctrl._ray()
			if hit.get("hit", false):
				var cid: int = game.castle_at(hit.point)
				var bb: Array = game.building_at(hit.point)
				if not bb.is_empty():
					tip_lbl.text = _building_tip(bb)
					tip.visible = true
				elif cid >= 0:
					tip_lbl.text = _castle_tip(cid)
					tip.visible = true
	if tip.visible:
		tip.reset_size()
		var vs := root.get_viewport_rect().size
		tip.position = Vector2(minf(mp.x + 18.0, vs.x - tip.size.x - 6.0), minf(mp.y + 20.0, vs.y - tip.size.y - 6.0))


func pending_text() -> String:
	var pend: Dictionary = game.ctrl.pending
	if pend.is_empty():
		return ""
	match String(pend.kind):
		"power":
			if not game.ctrl.aim.is_empty():
				return "Potenza %d%%  ·  Rilascia per lanciare" % int(game.ctrl.aim_power() * 100.0)
			if int(pend.id) == Defs.P_PARMIGIANO:
				return "Tieni premuto e trascina: direzione e potenza  ·  Clic: tiro automatico  ·  Destro: annulla"
			return "Clic sinistro: %s  ·  Clic destro: annulla" % Defs.POWERS[int(pend.id)].name
		"special": return "Clic sinistro: %s  ·  Clic destro: annulla" % Defs.HOUSE_POWERS[int(pend.id)].name
		"mangano": return "Clic sinistro: tira la pietra  ·  Clic destro: annulla"
		"oil": return "Clic sinistro: versa l'olio  ·  Clic destro: annulla"
		"build":
			var why: String = String(pend.get("why", ""))
			var nm: String = Defs.BUILDINGS[int(pend.id)].name
			return ("Clic sinistro: costruisci %s qui  ·  Clic destro: annulla" % nm) if why == "" else ("%s: %s  ·  Clic destro: annulla" % [nm, why])
	return ""


func _building_tip(b: Array) -> String:
	var d: Dictionary = Defs.BUILDINGS[int(b[1])]
	var o: int = b[2]
	var state_txt := ""
	if float(b[8]) < 1.0:
		state_txt = " (cantiere %d%%)" % int(float(b[8]) * 100.0)
	elif not bool(b[9]):
		state_txt = " (crollata)"
	if o == game.my_house:
		return "%s, tua%s\n%s" % [d.name, state_txt, d.desc]
	var has_sel: bool = not game.renderer.selected.is_empty()
	return "%s di %s%s\n%s" % [d.name, _display_name(o), state_txt, "Clic destro: i soldati la abbattono" if has_sel else "Premi T, poi clic destro per abbatterla"]


## La musica segue la partita: tregua tranquilla, poi festa, battaglia quando un tuo castello è
## attaccato o quando ne stai prendendo uno.
func _update_music(truce: bool) -> void:
	if Music.me == null or game.my_house < 0 or game.state[2] >= 0:
		return
	var battle := false
	for row: Array in game.state[0]:
		if int(row[0]) == game.my_house and bool(row[7]):
			battle = true
		elif float(row[1]) > 0.0 and int(row[2]) == game.my_house:
			battle = true
	Music.me.update(truce, battle)


## Modalità: in A tempo il conto alla rovescia, nel Palio dove sta il Drappo e chi è avanti.
func _refresh_mode() -> void:
	var md: Dictionary = game.state[5] if game.state.size() > 5 else {}
	var m := int(md.get("mode", Defs.MODE_CONQUISTA))
	mode_lbl.visible = m != Defs.MODE_CONQUISTA
	if m == Defs.MODE_TEMPO:
		var left := int(md.get("left", 0))
		mode_lbl.text = "Fine %d:%02d" % [left / 60, left % 60]
		mode_lbl.tooltip_text = "A tempo: allo scadere vince chi ha più castelli (a parità, l'esercito più grande)"
	elif m == Defs.MODE_PALIO:
		var cid := int(md.get("drappo", -1))
		var pts: Array = md.get("pts", [])
		if cid < 0 or pts.size() < Defs.HOUSE_COUNT:
			mode_lbl.visible = false
			return
		var lead := 0
		for t in Defs.HOUSE_COUNT:
			if int(pts[t]) > int(pts[lead]):
				lead = t
		var mine: int = int(pts[game.my_house]) if game.my_house >= 0 else 0
		var mv := int(md.get("move", 0))
		mode_lbl.text = "Drappo %s %d:%02d · %d/%d" % [game.castles[cid].name, mv / 60, mv % 60, mine, int(Defs.DRAPPO_GOAL)]
		var tip := "Palio: chi tiene il castello col Drappo fa un punto al secondo; vince il primo a %d.\nIl Drappo si sposta fra %d:%02d." % [int(Defs.DRAPPO_GOAL), mv / 60, mv % 60]
		tip += "\nIn testa: %s con %d" % [_display_name(lead), int(pts[lead])]
		mode_lbl.tooltip_text = tip


func drappo_castle() -> int:
	var md: Dictionary = game.state[5] if game.state.size() > 5 else {}
	return int(md.get("drappo", -1)) if int(md.get("mode", 0)) == Defs.MODE_PALIO else -1


## Il carattere di ogni signoria minore, come lo racconta il pannello del castello.
const LORD_TRAITS := {
	"compra": "Si vende: chi paga entra senza combattere",
	"voltagabbana": "Voltagabbana: si arrende senza combattere a chi arriva con almeno 30 soldati",
	"tributo": "Il Giudice paga 40 fiorini ogni 2 minuti a chi lascia in pace la Sardegna",
}


## «degli Este»: la signoria minore che tiene ancora il castello, o "" se è un Comune libero.
func _lord_of(cid: int) -> String:
	var c: Dictionary = game.castles[cid]
	return String(c.get("lord_of", "")) if String(c.get("lord", "")) != "" else ""


func _castle_tip(cid: int) -> String:
	var o: int = game.castle_owner(cid)
	var nm: String = game.castles[cid].name
	var has_sel: bool = not game.renderer.selected.is_empty()
	if o == game.my_house:
		return "%s, il tuo castello%s" % [nm, "\nClic destro: i soldati ci vanno" if has_sel else "\nClic sinistro: crea soldati"]
	var who: String = ("signoria " + _lord_of(cid) if _lord_of(cid) != "" else "senza padrone") if o == Defs.NEUTRAL else "di " + _display_name(o)
	return "%s, %s%s" % [nm, who, "\nClic destro: attacca" if has_sel else "\nPremi T, poi clic destro per attaccarlo"]


func _refresh_panels() -> void:
	var sel: Dictionary = game.renderer.selected
	var cid: int = game.ctrl.selected_castle
	var has_units := false
	for id: int in sel:
		if game.vunits.has(id):
			has_units = true
			break
	var shown := not hud_hidden and _cine_hidden.is_empty()  # durante la scena del re niente pannelli
	castle_panel.visible = shown and cid >= 0 and not has_units
	army_panel.visible = shown and has_units
	if castle_panel.visible and not game.state.is_empty():
		_refresh_castle(cid)
	elif army_panel.visible:
		_refresh_army(sel, has_units)
	_refresh_hint(cid, has_units)
	_refresh_powers()


func _refresh_castle(cid: int) -> void:
	var c: Array = game.state[0][cid]
	var o: int = c[Sim.CS_OWNER]
	var mine: bool = o == game.my_house
	castle_title.text = game.castles[cid].name
	castle_shield.color = game.castles[cid].lord_color if o == Defs.NEUTRAL and _lord_of(cid) != "" else Defs.HOUSES[o].color
	castle_shield.queue_redraw()
	if mine:
		castle_info.text = "Il tuo castello"
		castle_info.add_theme_color_override("font_color", UiStyle.GOLD)
	elif o == Defs.NEUTRAL and _lord_of(cid) != "":
		castle_info.text = "Signoria %s" % _lord_of(cid)
		castle_info.add_theme_color_override("font_color", UiStyle.MUTED)
	elif o == Defs.NEUTRAL:
		castle_info.text = "Senza padrone: è il bersaglio più facile"
		castle_info.add_theme_color_override("font_color", UiStyle.MUTED)
	else:
		castle_info.text = "Castello nemico: %s" % _display_name(o)
		castle_info.add_theme_color_override("font_color", UiStyle.DANGER_TEXT)
	integ_bar.value = c[Sim.CS_INTEG]
	integ_lbl.text = "%d%%" % int(float(c[Sim.CS_INTEG]) * 100.0)
	cap_row.visible = float(c[Sim.CS_CAPTURE]) > 0.0
	cap_bar.value = c[Sim.CS_CAPTURE]
	cap_lbl.text = "%d%%" % int(float(c[Sim.CS_CAPTURE]) * 100.0)
	var q: Array = c[Sim.CS_QUEUE]
	var qw: Control = queue_row.get_meta("wrap")
	# mura rovinate, reclute più lente: lo si dice accanto alla coda
	var ql := qw.find_child("q_lbl", true, false) as Label
	if ql != null:
		var sp := int(round(clampf(float(c[Sim.CS_INTEG]), Sim.RECRUIT_MIN, 1.0) * 100.0))
		ql.text = "In arrivo" if sp >= 99 else "In arrivo · %d%%" % sp
		ql.add_theme_color_override("font_color", UiStyle.MUTED if sp >= 99 else UiStyle.DANGER_TEXT)
		ql.tooltip_text = "" if sp >= 99 else "Le mura sono al %d%%: le reclute escono al %d%% della velocità. Ripara per tornare al massimo" % [int(float(c[Sim.CS_INTEG]) * 100.0), sp]
	qw.visible = mine and not q.is_empty()
	if qw.visible:
		queue_bar.value = c[Sim.CS_QPROG]
		for k in QUEUE_SLOTS:
			var slot := queue_pics[k].get_parent() as Control
			slot.visible = k < q.size()
			if slot.visible:
				queue_pics[k].texture = recruit_pics[int(q[k])].texture
				slot.tooltip_text = String(Defs.UNITS[int(q[k])].name)
	# storia: la scheda Costruzioni c'è solo se c'è qualcosa da costruire
	var any_build := false
	for k in build_btns.size():
		build_btns[k].visible = game.allowed("build", k)
		any_build = any_build or build_btns[k].visible
	if not any_build and castle_tab == 1:
		_set_tab(0)
	tab_bar.visible = mine and any_build
	recruit_box.visible = mine and castle_tab == 0
	rally_row.visible = mine
	var has_flag: bool = mine and game.castle_flag(cid) != null
	rally_btn.visible = has_flag
	var join := _rally_to_join(cid) if mine and not has_flag else -1
	rally_join_btn.visible = join >= 0
	if join >= 0:
		rally_join_btn.text = "Al pentolone di %s" % game.castles[join].name
		rally_join_btn.set_meta("from", join)
	rally_lbl.text = "Reclute al pentolone" if has_flag else ("Clic destro: un pentolone nuovo" if join >= 0 else "Clic destro sulla mappa: pentolone di raduno")
	build_box.visible = mine and castle_tab == 1
	build_hint.visible = mine and castle_tab == 1
	var any_def := false
	for k: String in def_btns:
		(def_btns[k] as Control).visible = game.allowed("defense", k)
		any_def = any_def or (def_btns[k] as Control).visible
	def_box.visible = mine and any_def
	for k in tab_btns.size():
		tab_btns[k].set_pressed_no_signal(k == castle_tab)
	enemy_hint.visible = not mine
	var for_sale: bool = not mine and o == Defs.NEUTRAL and _lord_of(cid) != "" and String(game.castles[cid].get("trait", "")) == "compra"
	buy_btn.visible = for_sale and game.my_house >= 0
	if for_sale:
		buy_btn.text = "Compra %s · %d fiorini" % [game.castles[cid].name, Defs.LORD_PRICE]
		buy_btn.disabled = game.gold() < Defs.LORD_PRICE
	if not mine:
		enemy_hint.text = "Premi T per selezionare i soldati, poi fai clic destro su questo castello."
		if o == Defs.NEUTRAL and _lord_of(cid) != "":
			enemy_hint.text = "%s.\n%s" % [LORD_TRAITS.get(String(game.castles[cid].get("trait", "")), "Non attacca nessuno, ma si difende"), enemy_hint.text]
		return
	var g: int = game.gold()
	var church: bool = game.has_shop(Defs.B_CHIESA)
	var cap := _my_cap()
	var at_cap := _my_troops_and_queue() >= cap
	var sale := _sale_left()
	for t in recruit_btns.size():
		recruit_btns[t].visible = game.allowed("unit", t)
		var d: Dictionary = Defs.UNITS[t]
		var cost: int = ceili(float(d.cost) * 0.5) if sale > 0 else int(d.cost)
		var can := g >= cost and (t != Defs.FRATE or church) and not at_cap
		# non disabilitato: il clic deve poter dire perché no (un pulsante spento non risponde)
		var why := ""
		if at_cap:
			why = "Limite di %d truppe raggiunto: conquista castelli per alzarlo" % cap
		elif t == Defs.FRATE and not church:
			why = "Il frate vuole una chiesa: costruiscila dalla scheda Costruzioni"
		elif g < cost:
			why = "%s: servono %d fiorini, ne hai %d" % [d.name, cost, g]
		recruit_btns[t].set_meta("why", why)
		recruit_btns[t].modulate = Color.WHITE if can else Color(1, 1, 1, 0.5)
		var tip := "%s: %d fiorini\n%s\nVita %d · Velocità %d" % [d.name, d.cost, d.desc, d.hp, int(d.speed)]
		if sale > 0:
			tip = "%s: %d fiorini invece di %d, saldi ancora per %d secondi\n%s\nVita %d · Velocità %d" % [d.name, cost, d.cost, sale, d.desc, d.hp, int(d.speed)]
		recruit_cost[t].text = ("%d -50%%" % cost) if sale > 0 else str(cost)
		if at_cap:
			tip += "\nLimite di %d truppe raggiunto: conquista castelli per alzarlo" % cap
		elif t == Defs.FRATE and not church:
			tip += "\nServe una chiesa: costruiscila dalla scheda Costruzioni"
		if recruit_btns[t].tooltip_text != tip:
			recruit_btns[t].tooltip_text = tip
		recruit_cost[t].add_theme_color_override("font_color", (SALE_COLOR if sale > 0 else UiStyle.GOLD) if can else UiStyle.DANGER_TEXT)
	var mg: float = c[Sim.CS_SHOT_CD]
	var ol: float = c[Sim.CS_OIL_CD]
	(def_btns["mangano"] as Button).disabled = mg > 0.0
	_def_state("mangano", "Pronto fra %d s" % ceili(mg) if mg > 0.0 else "")
	(def_btns["oil"] as Button).disabled = ol > 0.0 or g < 25
	_def_state("oil", ("Pronto fra %d s" % ceili(ol)) if ol > 0.0 else ("Servono 25 fiorini" if g < 25 else ""))
	# ripara tutto: costo e tempo prima, avanzamento durante i lavori
	var miss: int = int(c[Sim.CS_MISSING]) if c.size() > Sim.CS_MISSING else 0
	var rb := def_btns["repair"] as Button
	if c[Sim.CS_REPAIR]:
		rb.disabled = true
		_def_state("repair", "Lavori: %d%%" % int(float(c[Sim.CS_REPAIR_PROG]) * 100.0))
	elif miss <= 0:
		rb.disabled = true
		_def_state("repair", "")
	else:
		var cost := Sim.repair_cost(miss)
		rb.disabled = g < cost
		_def_state("repair", ("%d fiorini · %d s" % [cost, Sim.repair_secs(miss)]) if g >= cost else ("Servono %d fiorini" % cost), g < cost)
	# schede delle botteghe: quante ne hai, se te le puoi permettere
	var have: Array[int] = []
	have.resize(Defs.BUILDING_COUNT)
	have.fill(0)
	for bd: Array in game.buildings():
		if int(bd[2]) == game.my_house:
			have[int(bd[1])] += 1
	for k in Defs.BUILDING_COUNT:
		var bc: int = Defs.BUILDINGS[k].cost
		var ok := g >= bc
		build_btns[k].disabled = not ok
		build_costs[k].add_theme_color_override("font_color", UiStyle.GOLD if ok else UiStyle.DANGER_TEXT)
		build_counts[k].text = "×%d" % have[k] if have[k] > 0 else ""
		if build_glyphs[k].dim == ok:
			build_glyphs[k].dim = not ok
			build_glyphs[k].queue_redraw()


## Il pentolone di un altro mio castello a cui unirsi: il più vicino a questo, o -1 se non ce ne sono.
func _rally_to_join(cid: int) -> int:
	var best := -1
	var bd := 1e12
	var ce: Vector3 = game.castles[cid].center
	for c: Dictionary in game.castles:
		if c.id == cid or game.castle_owner(c.id) != game.my_house:
			continue
		var f: Variant = game.castle_flag(c.id)
		if f != null and (f as Vector3).distance_squared_to(ce) < bd:
			bd = (f as Vector3).distance_squared_to(ce)
			best = c.id
	return best


func _join_rally() -> void:
	var cid: int = game.ctrl.selected_castle
	var from := int(rally_join_btn.get_meta("from", -1))
	if cid < 0 or from < 0:
		return
	var f: Variant = game.castle_flag(from)
	if f != null:
		game.send_cmd("rally", [cid, f])
		game.fx.sfx.play_flat("bell", -12.0)


## Il mio limite di truppe: cresce con i castelli (vedi Sim.unit_cap).
func _my_cap() -> int:
	var n := 0
	if not game.state.is_empty():
		for i in game.castles.size():
			if int((game.state[0][i] as Array)[0]) == game.my_house:
				n += 1
	return Defs.unit_cap(n)


func _my_troops_and_queue() -> int:
	var n := 0
	for u: Game.VU in game.vunits.values():
		if u.team == game.my_house:
			n += 1
	if not game.state.is_empty():
		for i in game.castles.size():
			var row: Array = game.state[0][i]
			if int(row[0]) == game.my_house:
				n += (row[8] as Array).size()
	return n


func _set_tab(k: int) -> void:
	castle_tab = k
	for i in tab_btns.size():
		tab_btns[i].set_pressed_no_signal(i == k)


func _build_card(k: int) -> Button:
	var d: Dictionary = Defs.BUILDINGS[k]
	var pw := ""
	for p in Defs.POWER_COUNT:
		if Defs.POWER_BUILDING[p] == k:
			pw = Defs.POWERS[p].name
	var b := UiStyle.button("", "%s → %s\n%s\nCon %s · %d fiorini" % [d.name, pw, d.desc, d.worker, d.cost], func(): game.ctrl.start_action("build", k), CARD_W, CARD_H)
	var g := Glyph.new(Defs.BUILDING_GLYPHS[k])
	g.position = Vector2(4, 6)
	g.size = Vector2(34, 34)
	b.add_child(g)
	var n := UiStyle.label(d.short, 11, UiStyle.INK)
	n.position = Vector2(50, 3)
	b.add_child(n)
	var c := UiStyle.label(str(d.cost), 18, UiStyle.GOLD, true)
	c.position = Vector2(50, 24)
	b.add_child(c)
	var cnt := UiStyle.label("", 13, UiStyle.INK)
	cnt.position = Vector2(CARD_W - 28, 24)
	cnt.size = Vector2(24, 18)
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.add_child(cnt)
	build_btns.append(b)
	build_costs.append(c)
	build_counts.append(cnt)
	build_glyphs.append(g)
	return b


func _refresh_army(sel: Dictionary, _has_units: bool) -> void:
	var counts: Array[int] = []
	counts.resize(Defs.UNIT_TYPES)
	counts.fill(0)
	var total := 0
	for id: int in sel:
		var u: Game.VU = game.vunits.get(id)
		if u:
			counts[u.type] += 1
			total += 1
	army_lbl.text = str(total)
	for t in counts.size():
		army_cells[t].visible = counts[t] > 0
		army_counts[t].text = str(counts[t])


## La riga guida compare quando la situazione cambia e poi si fa da parte.
func _refresh_hint(cid: int, has_units: bool) -> void:
	var text := ""
	if not game.ctrl.pending.is_empty():
		text = "Scegli il bersaglio con il clic sinistro, clic destro per annullare"
	elif game.state.is_empty() or game.my_house < 0:
		text = ""
	elif has_units:
		text = "Clic destro dove vuoi mandarli: su un castello nemico lo attaccano"
	elif cid >= 0 and game.castle_owner(cid) == game.my_house:
		text = "Crea soldati qui sotto, poi premi T per selezionarli"
	elif cid >= 0:
		text = "Premi T, poi clic destro su questo castello per attaccarlo"
	else:
		text = "Clicca il tuo castello per creare soldati, o premi T"
	if hint_lbl.text != text:
		hint_lbl.text = text
		_hint_t = HINT_LIFE
	var a := clampf(_hint_t, 0.0, 1.0) if game.ctrl.pending.is_empty() else 1.0
	hint_lbl.modulate.a = 0.0 if hud_hidden else a


func _refresh_powers() -> void:
	if game.state.is_empty() or game.my_house < 0:
		return
	# storia: si vedono solo i poteri sbloccati; senza poteri né potere della casata la barra sparisce
	var any_power := false
	for k in power_btns.size():
		power_btns[k].visible = game.allowed("power", k)
		any_power = any_power or power_btns[k].visible
	power_board.visible = any_power or special_btn.visible
	faith_pair.visible = game.allowed("faith")
	taunt_row.visible = game.allowed("taunts")
	var hcd: Array = game.state[1][game.my_house][Sim.HS_CD]
	var fa: int = game.faith()
	for k in power_btns.size():
		var d: Dictionary = Defs.POWERS[k]
		var cd: float = hcd[k]
		var poor: bool = fa < int(d.cost)
		var locked: bool = not game.has_shop(Defs.POWER_BUILDING[k])
		power_btns[k].disabled = cd > 0.0 or poor or locked
		var tip := "[%s] %s: %d fede\n%s" % [Controller.key_label(Controller.POWER_KEYS[k]), d.name, d.cost, d.desc]
		if locked:
			tip += "\nServe: %s in un tuo castello" % Defs.BUILDINGS[Defs.POWER_BUILDING[k]].name
		if power_btns[k].tooltip_text != tip:
			power_btns[k].tooltip_text = tip
		power_btns[k].modulate = Color.WHITE
		power_locks[k].visible = locked
		var dim: bool = cd > 0.0 or poor or locked
		if power_glyphs[k].dim != dim:
			power_glyphs[k].dim = dim
			power_glyphs[k].queue_redraw()
		power_cd[k].text = str(ceili(cd)) if cd > 0.0 and not locked else ""
		# bloccato: al posto del nome, la bottega che serve; senza Fede: costo in rosso
		power_cost[k].text = "" if locked else str(d.cost)
		power_cost[k].add_theme_color_override("font_color", UiStyle.DANGER_TEXT if poor else UiStyle.INK)
		power_names[k].text = String(Defs.BUILDINGS[Defs.POWER_BUILDING[k]].short) if locked else String(d.short)
		power_names[k].add_theme_color_override("font_color", UiStyle.GOLD if locked else UiStyle.INK)
	_update_special()
	var have: Array[int] = []
	have.resize(Defs.BUILDING_COUNT)
	have.fill(0)
	for bd: Array in game.buildings():
		if int(bd[2]) == game.my_house and bool(bd[9]):
			have[int(bd[1])] += 1
	for k in Defs.BUILDING_COUNT:
		shop_counts[k].text = str(have[k])
		var none := have[k] == 0
		if shop_glyphs[k].dim != none:
			shop_glyphs[k].dim = none
			shop_glyphs[k].queue_redraw()
		shop_counts[k].add_theme_color_override("font_color", UiStyle.OFF if none else UiStyle.GOLD)


class DragRect:
	extends Control
	var ctrl: Controller
	func _draw() -> void:
		if ctrl and ctrl.dragging and ctrl.drag_now.distance_to(ctrl.drag_start) > 8.0:
			var r := Rect2(ctrl.drag_start, Vector2.ZERO).expand(ctrl.drag_now)
			draw_rect(r, Color(1.0, 0.82, 0.35, 0.12))
			draw_rect(r, Color(1.0, 0.82, 0.35, 0.95), false, 1.5)


class Minimap:
	extends TextureRect
	var game: Node
	const MW := 156.0
	const MH := 183.0

	func setup(g: Node) -> void:
		game = g
		var w: VoxelWorld = game.world
		const STEP := int(2 * Defs.MAP_SCALE)  # un pixel ogni STEP voxel: la minimappa resta leggera
		var img := Image.create(Defs.WX / STEP, Defs.WZ / STEP, false, Image.FORMAT_RGB8)
		for z in Defs.WZ / STEP:
			for x in Defs.WX / STEP:
				var tx := x * STEP
				var tz := z * STEP
				var top := w.top_y(tx, tz)
				var col := Color(0.07, 0.2, 0.34)
				if top > Defs.SEA:
					var m := w.get_v(tx, top - 1, tz)
					col = Defs.mat_color(m) if m < Defs.TEAM0 else Color.WHITE
					col = col.darkened(0.18)
				img.set_pixel(x, z, col)
		texture = ImageTexture.create_from_image(img)
		custom_minimum_size = Vector2(MW, MH)
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_SCALE
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "Clic sinistro: sposta la vista\nClic destro: manda i soldati selezionati"

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed or (e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT):
			var p: Vector2 = e.position
			var world_p := Vector3(p.x / size.x * Defs.WX, 0, p.y / size.y * Defs.WZ)
			if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
				var sel: Dictionary = game.renderer.selected
				if not sel.is_empty():
					var ids := PackedInt32Array()
					for id: int in sel:
						ids.append(id)
					world_p.y = game.world.top_y(int(world_p.x), int(world_p.z))
					game.send_cmd("order", [ids, world_p, false])
			else:
				game.ctrl.focus.x = world_p.x
				game.ctrl.focus.z = world_p.z

	func _draw() -> void:
		var sx := size.x / Defs.WX
		var sz := size.y / Defs.WZ
		# quello che inquadra la telecamera: i quattro angoli dello schermo proiettati sul terreno,
		# così il riquadro gira e si allarga come la vista vera
		var f: Vector3 = game.ctrl.focus
		var cam: Camera3D = game.ctrl.cam
		var pts := PackedVector2Array()
		if cam != null and cam.is_inside_tree():
			var vs := cam.get_viewport().get_visible_rect().size
			var far: float = float(game.ctrl.dist) * 3.0
			for sp: Vector2 in [Vector2.ZERO, Vector2(vs.x, 0), vs, Vector2(0, vs.y)]:
				var o := cam.project_ray_origin(sp)
				var n := cam.project_ray_normal(sp)
				var t := far
				if n.y < -0.001:
					t = minf((f.y - o.y) / n.y, far)
				var g := o + n * t
				pts.append(Vector2(clampf(g.x * sx, 0.0, size.x), clampf(g.z * sz, 0.0, size.y)))  # resta dentro la minimappa
			pts.append(pts[0])
			draw_polyline(pts, Color(1, 1, 1, 0.8), 1.0, true)
		else:
			var half: float = game.ctrl.dist * 0.45
			draw_rect(Rect2((f.x - half) * sx, (f.z - half) * sz, half * 2 * sx, half * 2 * sz), Color(1, 1, 1, 0.8), false, 1.0)
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 300.0)
		var drc: int = game.hud.drappo_castle() if game.hud else -1
		for c: Dictionary in game.castles:
			var ce: Vector3 = c.center
			var o: int = game.castle_owner(c.id)
			var pt := Vector2(ce.x * sx, ce.z * sz)
			if c.id == drc:
				# il Drappo: anello d'oro e rosso che pulsa
				draw_arc(pt, 11.0 + pulse * 5.0, 0.0, TAU, 24, Color(0.95, 0.2, 0.15), 3.0, true)
				draw_arc(pt, 7.0 + pulse * 3.0, 0.0, TAU, 20, Color(1.0, 0.82, 0.25), 2.0, true)
			if o == game.my_house:
				# il proprio castello è l'unico a rombo, con alone dorato (rosso e largo se lo attaccano)
				if not game.state.is_empty() and game.state[0][c.id][Sim.CS_ATTACKED]:
					var fp := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
					draw_arc(pt, 10.0 + fp * 8.0, 0.0, TAU, 24, UiStyle.DANGER_TEXT, 3.0, true)
				draw_arc(pt, 8.0 + pulse * 4.0, 0.0, TAU, 20, UiStyle.GOLD, 2.0, true)
				var d := PackedVector2Array([pt + Vector2(0, -7), pt + Vector2(7, 0), pt + Vector2(0, 7), pt + Vector2(-7, 0)])
				draw_colored_polygon(d, Defs.HOUSES[o].color)
				var dc := d.duplicate()
				dc.append(d[0])
				draw_polyline(dc, UiStyle.GOLD, 2.0, true)
			else:
				var r := Rect2(pt - Vector2(4, 4), Vector2(8, 8))
				draw_rect(r, Defs.HOUSES[o].color)
				draw_rect(r, Color.BLACK, false, 1.0)
		# truppe in campo (quelle nei castelli le rappresenta già il castello): puntini con bordo scuro, i propri sopra gli altri e con bordo chiaro: si vedono su ogni terreno
		var mine: Array[Vector2] = []
		for u: Game.VU in game.vunits.values():
			if _in_castle(u.cur):
				continue
			var q := Vector2(u.cur.x * sx, u.cur.z * sz)
			if u.team == game.my_house:
				mine.append(q)
				continue
			draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color(0, 0, 0, 0.85))
			draw_rect(Rect2(q - Vector2(1.2, 1.2), Vector2(2.4, 2.4)), Defs.HOUSES[u.team].color)
		if not mine.is_empty():
			var mc: Color = Defs.HOUSES[game.my_house].color
			for q in mine:
				draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), Color(1, 0.95, 0.75))
			for q in mine:
				draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), mc)


	func _in_castle(p: Vector3) -> bool:
		for c: Dictionary in game.castles:
			var ce: Vector3 = c.center
			if absf(p.x - ce.x) < Sim.R + 2.0 and absf(p.z - ce.z) < Sim.R + 2.0:
				return true
		return false
