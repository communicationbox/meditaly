class_name Settings
extends RefCounted
## Impostazioni del giocatore (audio, schermo, difficoltà), salvate in user://impostazioni.cfg.

## var e non const: i test usano un file loro e non toccano i progressi di chi gioca.
static var PATH := "user://impostazioni.cfg"
## Difficoltà: quanto attacca l'IA, quanta rendita prende rispetto a un umano, quanto esercito può avere.
const DIFFS := [
	{"name": "Facile", "aggr": 0.6, "income": 0.6, "cap": 0.7, "desc": "L'IA attacca poco e raccoglie meno fiorini"},
	{"name": "Normale", "aggr": 1.0, "income": 0.8, "cap": 1.0, "desc": "Partita equilibrata"},
	{"name": "Difficile", "aggr": 1.5, "income": 1.0, "cap": 1.35, "desc": "L'IA è aggressiva, ricca e numerosa"},
]

static var volume := 0.8
static var muted := false
static var music := true
## Volumi dei bus Musica ed Effetti, sotto quello generale (0-1).
static var music_vol := 1.0
static var sfx_vol := 1.0
## Tremolio dello schermo (0 = spento) e lampi di luce delle esplosioni ridotti.
static var shake := 1.0
static var soft_flashes := false
## Dimensione dell'interfaccia: 1 = come disegnata, di più per schermi grandi o per chi vede meno.
static var ui_scale := 1.0
static var fullscreen := false
## Qualità grafica (vedi apply_gfx). Sui Mac Intel parte da Leggera: la GPU integrata non regge
## la risoluzione Retina piena con MSAA, bagliore e ombre a due fasce.
const GFX := [
	{"name": "Leggera", "desc": "La più fluida, per computer poco potenti"},
	{"name": "Media", "desc": "Più nitida, ombre e bagliore restano"},
	{"name": "Alta", "desc": "Tutto al massimo"},
]
const GFX_LIGHT := 0
const GFX_MID := 1
const GFX_HIGH := 2
static var gfx := GFX_LIGHT if OS.has_feature("macos") and OS.has_feature("x86_64") else GFX_HIGH
static var difficulty := 1
static var equal_houses := false
## Modalità della partita libera: vedi Defs.MODES.
static var mode := 0
static var player_name := ""
## Chiave segreta di chi gioca: in rete, rientrando, riprende la sua casata solo chi ha la stessa chiave.
static var player_token := ""
## Tasti dei comandi (tasti fisici: stanno nello stesso posto su ogni tastiera). Si cambiano dalle impostazioni.
const KEY_ACTIONS := [
	["power0", "Parmigiano", KEY_Z], ["power1", "Vino", KEY_X], ["power2", "Terremoto", KEY_C],
	["power3", "Scudo", KEY_V], ["power4", "Mucche", KEY_B], ["special", "Potere della casata", KEY_F],
	["army", "Tutta l'armata", KEY_T], ["garrison", "Balestrieri sulle mura", KEY_G], ["repair", "Ripara tutto", KEY_R],
	["mangano", "Mangano", KEY_M], ["oil", "Olio bollente", KEY_O], ["rally_clear", "Spegni il pentolone", KEY_P],
	["north", "Nord in alto", KEY_N], ["hide_ui", "Nascondi l'interfaccia", KEY_H],
]
## Tasti che hanno già un compito fisso (vista, gruppi, menu): non si assegnano.
const KEYS_RESERVED := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT,
	KEY_ESCAPE, KEY_SPACE, KEY_TAB, KEY_BACKSPACE, KEY_ENTER, KEY_KP_ENTER, KEY_F1, KEY_F2, KEY_MINUS,
	KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]
static var keys: Dictionary = {}


static func key_of(action: String) -> Key:
	if keys.has(action):
		return keys[action] as Key
	for a: Array in KEY_ACTIONS:
		if a[0] == action:
			return a[2] as Key
	return KEY_NONE


## Assegna un tasto a un comando. Se lo usava già un altro comando, i due si scambiano.
static func bind_key(action: String, k: Key) -> bool:
	if k in KEYS_RESERVED or k == KEY_NONE:
		return false
	var old := key_of(action)
	for a: Array in KEY_ACTIONS:
		if a[0] != action and key_of(a[0]) == k:
			keys[a[0]] = old
	keys[action] = k
	return true


static func reset_keys() -> void:
	keys.clear()


## Storia: l'ultima missione vinta (0 = nessuna). Le missioni si aprono una dopo l'altra.
static var story_done := 0
static var _loaded := false


static func load_all() -> void:
	if _loaded:
		return
	_loaded = true
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK or cf.load(PATH + ".bak") == OK:
		volume = clampf(float(cf.get_value("audio", "volume", volume)), 0.0, 1.0)
		muted = bool(cf.get_value("audio", "muto", muted))
		music = bool(cf.get_value("audio", "musica", music))
		music_vol = clampf(float(cf.get_value("audio", "volume_musica", music_vol)), 0.0, 1.0)
		sfx_vol = clampf(float(cf.get_value("audio", "volume_effetti", sfx_vol)), 0.0, 1.0)
		shake = clampf(float(cf.get_value("schermo", "tremolio", shake)), 0.0, 1.0)
		soft_flashes = bool(cf.get_value("schermo", "lampi_ridotti", soft_flashes))
		ui_scale = clampf(float(cf.get_value("schermo", "interfaccia", ui_scale)), 0.8, 1.5)
		fullscreen = bool(cf.get_value("schermo", "intero", fullscreen))
		gfx = clampi(int(cf.get_value("schermo", "grafica", gfx)), 0, GFX.size() - 1)
		difficulty = clampi(int(cf.get_value("partita", "difficolta", difficulty)), 0, DIFFS.size() - 1)
		equal_houses = bool(cf.get_value("partita", "casate_uguali", equal_houses))
		mode = clampi(int(cf.get_value("partita", "modalita", mode)), 0, Defs.MODES.size() - 1)
		player_name = String(cf.get_value("partita", "nome", player_name))
		player_token = String(cf.get_value("partita", "chiave", player_token))
		keys.clear()
		for a: Array in KEY_ACTIONS:
			var v: int = int(cf.get_value("tasti", a[0], -1))
			if v > 0 and not v in KEYS_RESERVED:
				keys[a[0]] = v as Key
		story_done = clampi(int(cf.get_value("storia", "vinte", story_done)), 0, Campaign.MISSIONS.size())
	# per le prove: --grafica leggera|media|alta vale solo per questa volta (non si salva)
	var a := OS.get_cmdline_user_args()
	var gi := a.find("--grafica")
	if gi >= 0 and gi + 1 < a.size():
		for k in GFX.size():
			if (GFX[k].name as String).to_lower() == a[gi + 1].to_lower():
				gfx = k
	apply()


static func token() -> String:
	if player_token == "":
		player_token = Crypto.new().generate_random_bytes(12).hex_encode()
	return player_token


static func save_all() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "volume", volume)
	cf.set_value("audio", "muto", muted)
	cf.set_value("audio", "musica", music)
	cf.set_value("audio", "volume_musica", music_vol)
	cf.set_value("audio", "volume_effetti", sfx_vol)
	cf.set_value("schermo", "tremolio", shake)
	cf.set_value("schermo", "lampi_ridotti", soft_flashes)
	cf.set_value("schermo", "interfaccia", ui_scale)
	cf.set_value("schermo", "intero", fullscreen)
	cf.set_value("schermo", "grafica", gfx)
	cf.set_value("partita", "difficolta", difficulty)
	cf.set_value("partita", "casate_uguali", equal_houses)
	cf.set_value("partita", "modalita", mode)
	cf.set_value("partita", "nome", player_name)
	cf.set_value("partita", "chiave", token())
	for a: Array in KEY_ACTIONS:
		if keys.has(a[0]):
			cf.set_value("tasti", a[0], int(keys[a[0]]))
	cf.set_value("storia", "vinte", story_done)
	if cf.save(PATH + ".tmp") == OK:
		SaveGame.commit(PATH)


## Bus audio: Musica ed Effetti vanno nel Master, che ha un limitatore: con duecento soldati
## e un crollo insieme il suono non distorce.
const BUS_MUSIC := "Musica"
const BUS_SFX := "Effetti"


static func ensure_buses() -> void:
	for n: String in [BUS_MUSIC, BUS_SFX]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, n)
			AudioServer.set_bus_send(i, "Master")
	var has_lim := false
	for k in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, k) is AudioEffectHardLimiter:
			has_lim = true
	if not has_lim:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, lim)


## Cursore lineare → decibel: al quadrato, così metà corsa suona davvero a metà.
static func _db(v: float) -> float:
	return linear_to_db(maxf(v * v, 0.00001))


static func apply() -> void:
	ensure_buses()
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))  # il generale resta com'era
	AudioServer.set_bus_mute(0, muted or volume <= 0.001)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_MUSIC), _db(music_vol))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_SFX), _db(sfx_vol))
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		tree.root.content_scale_factor = ui_scale
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and not (not fullscreen and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)
	apply_gfx()


## Applica la qualità grafica alla finestra e a ogni scena 3D nel gruppo "gfx" (environment.gd).
static func apply_gfx() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or DisplayServer.get_name() == "headless":
		return
	var vp := tree.root
	var hidpi := DisplayServer.screen_get_scale() >= 1.5
	# 3D a risoluzione ridotta e ingrandito con FSR; l'interfaccia resta nitida
	var scale := 1.0
	if gfx == GFX_LIGHT:
		scale = 0.5 if hidpi else 0.75
	elif gfx == GFX_MID:
		scale = 0.75 if hidpi else 1.0
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale
	vp.fsr_sharpness = 0.4
	vp.msaa_3d = Viewport.MSAA_2X if gfx == GFX_HIGH else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if gfx == GFX_HIGH else Viewport.SCREEN_SPACE_AA_FXAA
	RenderingServer.directional_shadow_atlas_set_size(2048 if gfx == GFX_LIGHT else 4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD if gfx == GFX_LIGHT else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	tree.call_group("gfx", "apply_gfx")


static func diff() -> Dictionary:
	return DIFFS[difficulty]


## Pannello delle impostazioni, uguale nel menu principale e nella pausa: velo scuro su tutto lo
## schermo, scheda al centro divisa in sezioni (Audio, Schermo, Difficoltà). Esc o clic fuori chiude.
class SettingsPanel:
	extends Control
	signal closed

	const W := 680.0
	var _diff_cards: Array[Button] = []
	var _gfx_cards: Array[Button] = []

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var dim := ColorRect.new()
		dim.color = Color(0.03, 0.02, 0.015, 0.72)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
				closed.emit())
		add_child(dim)
		var card := PanelContainer.new()
		var sb := UiStyle.panel_box(UiStyle.WALNUT, UiStyle.GOLD_DIM, 0)
		sb.content_margin_left = 34
		sb.content_margin_right = 34
		sb.content_margin_top = 26
		sb.content_margin_bottom = 26
		sb.border_width_top = 3
		sb.border_color = UiStyle.GOLD_DIM
		sb.shadow_size = 24
		sb.shadow_color = Color(0, 0, 0, 0.6)
		card.add_theme_stylebox_override("panel", sb)
		card.custom_minimum_size = Vector2(W, 0)
		card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		card.grow_horizontal = Control.GROW_DIRECTION_BOTH
		card.grow_vertical = Control.GROW_DIRECTION_BOTH
		add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		card.add_child(v)
		# intestazione
		var head := HBoxContainer.new()
		var title := UiStyle.label("Impostazioni", 32, UiStyle.GOLD, true)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		var x := _flat_btn("✕", "Chiudi (Esc)")
		x.add_theme_font_size_override("font_size", 20)
		x.pressed.connect(func(): closed.emit())
		head.add_child(x)
		v.add_child(head)
		v.add_child(_rule())
		# il contenuto scorre: con tutte le voci a 720 righe non entrerebbe
		var outer := v
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, minf(get_viewport_rect().size.y - 260.0, 560.0))
		outer.add_child(scroll)
		v = VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(v)
		# audio
		v.add_child(_section("AUDIO"))
		v.add_child(_slider_row("Generale", Settings.volume, 0.0, 1.0, func(val: float):
			Settings.volume = val))
		v.add_child(_gap(6))
		v.add_child(_slider_row("Musica", Settings.music_vol, 0.0, 1.0, func(val: float):
			Settings.music_vol = val))
		v.add_child(_gap(6))
		v.add_child(_slider_row("Effetti", Settings.sfx_vol, 0.0, 1.0, func(val: float):
			Settings.sfx_vol = val))
		v.add_child(_gap(10))
		v.add_child(_switch_row("Muto", "Spegne tutti i suoni", Settings.muted, func(on: bool):
			Settings.muted = on
			Settings.apply()
			Settings.save_all()))
		v.add_child(_switch_row("Musica", "Musica medievale di sottofondo", Settings.music, func(on: bool):
			Settings.music = on
			Settings.save_all()
			if Music.me:
				Music.me.refresh()))
		# schermo
		v.add_child(_section("SCHERMO"))
		v.add_child(_switch_row("Schermo intero", "Occupa tutto lo schermo", Settings.fullscreen, func(on: bool):
			Settings.fullscreen = on
			Settings.apply()
			Settings.save_all()))
		v.add_child(_switch_row("Lampi ridotti", "Esplosioni e fulmini illuminano meno", Settings.soft_flashes, func(on: bool):
			Settings.soft_flashes = on
			Settings.save_all()))
		v.add_child(_gap(6))
		v.add_child(_slider_row("Tremolio", Settings.shake, 0.0, 1.0, func(val: float):
			Settings.shake = val))
		v.add_child(_gap(6))
		v.add_child(_slider_row("Interfaccia", Settings.ui_scale, 0.8, 1.5, func(val: float):
			Settings.ui_scale = val, true))
		v.add_child(_gap(10))
		v.add_child(UiStyle.label("Grafica", 20, UiStyle.INK))
		v.add_child(_gap(6))
		var gh := HBoxContainer.new()
		gh.add_theme_constant_override("separation", 10)
		for k in Settings.GFX.size():
			var gc := _card(Settings.GFX[k], 96.0, func():
				Settings.gfx = k
				Settings.apply_gfx()
				Settings.save_all()
				_paint_cards(_gfx_cards, Settings.gfx))
			gh.add_child(gc)
			_gfx_cards.append(gc)
		v.add_child(gh)
		# difficoltà
		v.add_child(_section("DIFFICOLTÀ"))
		var dh := HBoxContainer.new()
		dh.add_theme_constant_override("separation", 10)
		for k in Settings.DIFFS.size():
			var c := _card(Settings.DIFFS[k], 142.0, func():
				Settings.difficulty = k
				Settings.save_all()
				_refresh_diff())
			dh.add_child(c)
			_diff_cards.append(c)
		v.add_child(dh)
		v.add_child(_gap(8))
		v.add_child(UiStyle.label("Vale dalla prossima partita.", 17, UiStyle.MUTED))
		# tasti
		v.add_child(_section("TASTI"))
		var kg := GridContainer.new()
		kg.columns = 2
		kg.add_theme_constant_override("h_separation", 14)
		kg.add_theme_constant_override("v_separation", 6)
		for a: Array in Settings.KEY_ACTIONS:
			var kr := HBoxContainer.new()
			kr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var kl := UiStyle.label(String(a[1]), 17, UiStyle.INK)
			kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			kr.add_child(kl)
			var kb := UiStyle.button("", "Clicca, poi premi il tasto nuovo", Callable(), 74.0, 32.0)
			kb.pressed.connect(func() -> void: _listen(String(a[0])))
			kr.add_child(kb)
			_key_btns[String(a[0])] = kb
			kg.add_child(kr)
		v.add_child(kg)
		v.add_child(_gap(8))
		var krow := HBoxContainer.new()
		_key_hint = UiStyle.label("Si cambiano qui. Un tasto già usato passa all'altro comando.", 16, UiStyle.MUTED)
		_key_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		krow.add_child(_key_hint)
		krow.add_child(UiStyle.button("Come prima", "Rimette i tasti di partenza", func() -> void:
			Settings.reset_keys()
			Settings.save_all()
			_paint_keys(), 130.0, 32.0))
		v.add_child(krow)
		_paint_keys()
		v = outer
		v.add_child(_gap(22))
		# piede
		var foot := HBoxContainer.new()
		var hint := UiStyle.label("Le scelte si salvano da sole", 17, UiStyle.MUTED)
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(hint)
		var done := UiStyle.button("Fatto", "Chiudi (Esc)", func(): closed.emit(), 150.0, 44.0)
		UiStyle.style_button(done, Color(1.0, 0.76, 0.22), UiStyle.OUTLINE, Color(1.0, 0.86, 0.38))
		for kk: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			done.add_theme_color_override(kk, Color(0.17, 0.09, 0.03))
		done.add_theme_font_override("font", UiStyle.title_font())
		done.add_theme_font_size_override("font_size", 23)
		foot.add_child(done)
		v.add_child(foot)
		_refresh_diff()
		_paint_cards(_gfx_cards, Settings.gfx)
		# entra con una piccola dissolvenza
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.15)

	var _key_btns: Dictionary = {}
	var _key_hint: Label
	var _listening := ""

	func _listen(action: String) -> void:
		_listening = action
		_paint_keys()
		_key_hint.text = "Premi il tasto nuovo (Esc: lascia com'era)"

	func _paint_keys() -> void:
		for act: String in _key_btns:
			var b: Button = _key_btns[act]
			b.text = "…" if act == _listening else Controller.key_label(Settings.key_of(act))

	func _input(e: InputEvent) -> void:
		# mentre aspetta un tasto lo prende prima di tutti, anche di Esc che chiuderebbe il pannello
		var k := e as InputEventKey
		if _listening == "" or k == null or not k.pressed or k.echo:
			return
		get_viewport().set_input_as_handled()
		var act := _listening
		_listening = ""
		if k.physical_keycode == KEY_ESCAPE:
			_key_hint.text = "Tasto lasciato com'era"
		elif Settings.bind_key(act, k.physical_keycode):
			Settings.save_all()
			_key_hint.text = "Fatto: le etichette dei pulsanti si aggiornano dalla prossima partita"
		else:
			_key_hint.text = "%s serve già alla vista, ai gruppi o al menu: scegline un altro" % OS.get_keycode_string(k.physical_keycode)
		_paint_keys()

	func _unhandled_key_input(e: InputEvent) -> void:
		if e.is_pressed() and (e as InputEventKey).keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			closed.emit()

	## Una riga con nome, cursore e percentuale. live = false: l'interfaccia si ridimensiona solo al rilascio,
	## se no il cursore le scapperebbe da sotto il mouse.
	func _slider_row(text: String, value: float, lo: float, hi: float, set_value: Callable, on_release := false) -> Control:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var l := UiStyle.label(text, 20, UiStyle.INK)
		l.custom_minimum_size.x = 150
		row.add_child(l)
		var sl := _slider()
		sl.min_value = lo
		sl.max_value = hi
		sl.value = value
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sl)
		var pct := UiStyle.label("%d%%" % int(round(value * 100)), 16, UiStyle.GOLD, true)
		pct.custom_minimum_size.x = 56
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(pct)
		var commit := func(val: float) -> void:
			set_value.call(val)
			Settings.apply()
			Settings.save_all()
		sl.value_changed.connect(func(val: float) -> void:
			pct.text = "%d%%" % int(round(val * 100))
			if not on_release or not sl.get_meta("drag", false):
				commit.call(val))  # un clic sul binario vale subito; il trascinamento solo al rilascio
		if on_release:
			sl.drag_started.connect(func() -> void: sl.set_meta("drag", true))
			sl.drag_ended.connect(func(changed: bool) -> void:
				sl.set_meta("drag", false)
				if changed:
					commit.call(sl.value))
		return row

	func _gap(h: float) -> Control:
		var c := Control.new()
		c.custom_minimum_size = Vector2(0, h)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return c

	func _rule() -> Control:
		var box := VBoxContainer.new()
		box.add_child(_gap(12))
		var r := ColorRect.new()
		r.color = Color(UiStyle.GOLD_DIM, 0.45)
		r.custom_minimum_size = Vector2(0, 1)
		box.add_child(r)
		return box

	## Titoletto di sezione in maiuscolette spaziate, come nel menu.
	func _section(t: String) -> Control:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		box.add_child(_gap(22))
		var l := UiStyle.label(t.capitalize(), 22, UiStyle.GOLD, true)
		box.add_child(l)
		box.add_child(_gap(10))
		return box

	func _flat_btn(t: String, tip: String) -> Button:
		var b := Button.new()
		b.text = t
		b.tooltip_text = tip
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_color_override("font_color", UiStyle.MUTED)
		b.add_theme_color_override("font_hover_color", UiStyle.GOLD)
		b.add_theme_color_override("font_pressed_color", UiStyle.GOLD)
		return b

	func _slider() -> HSlider:
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.focus_mode = Control.FOCUS_NONE
		s.custom_minimum_size = Vector2(0, 28)
		s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.06, 0.04, 0.03)
		track.border_color = Color(UiStyle.GOLD_DIM, 0.6)
		track.set_border_width_all(1)
		track.set_corner_radius_all(4)
		track.content_margin_top = 4
		track.content_margin_bottom = 4
		var fill := StyleBoxFlat.new()
		fill.bg_color = UiStyle.GOLD_DIM
		fill.set_corner_radius_all(4)
		fill.content_margin_top = 4
		fill.content_margin_bottom = 4
		var fill_h := fill.duplicate() as StyleBoxFlat
		fill_h.bg_color = UiStyle.GOLD
		s.add_theme_stylebox_override("slider", track)
		s.add_theme_stylebox_override("grabber_area", fill)
		s.add_theme_stylebox_override("grabber_area_highlight", fill_h)
		s.add_theme_icon_override("grabber", _knob(UiStyle.GOLD))
		s.add_theme_icon_override("grabber_highlight", _knob(Color(1.0, 0.86, 0.5)))
		return s

	## Pomello rotondo dorato con bordo scuro, disegnato al volo.
	static func _knob(c: Color) -> ImageTexture:
		var n := 20
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length()
				var a := clampf(n / 2.0 - d, 0.0, 1.0)
				var col := c if d < n / 2.0 - 2.0 else Color(0.18, 0.1, 0.04)
				img.set_pixel(x, y, Color(col, a))
		return ImageTexture.create_from_image(img)

	func _switch_row(t: String, sub: String, on: bool, cb: Callable) -> Control:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UiStyle.label(t, 20, UiStyle.INK))
		col.add_child(UiStyle.label(sub, 17, UiStyle.MUTED))
		row.add_child(col)
		var sw := Switch.new()
		sw.button_pressed = on
		sw.toggled.connect(cb)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sw)
		return row

	## Tre schede affiancate: nome e due righe di spiegazione; quella scelta è dorata.
	## Scheda di una scelta (difficoltà, grafica): nome e descrizione, si accende quella scelta.
	func _card(d: Dictionary, h: float, on_pick: Callable) -> Button:
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(0, h)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inner := VBoxContainer.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 12
		inner.offset_right = -12
		inner.offset_top = 10
		inner.offset_bottom = -10
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 4)
		var n := UiStyle.label(d.name, 22, UiStyle.INK, true)
		inner.add_child(n)
		var ds := UiStyle.label(d.desc, 17, UiStyle.MUTED)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		inner.add_child(ds)
		b.add_child(inner)
		b.set_meta("name_lbl", n)
		b.pressed.connect(on_pick)
		return b

	func _refresh_diff() -> void:
		_paint_cards(_diff_cards, Settings.difficulty)

	func _paint_cards(cards: Array[Button], selected: int) -> void:
		for k in cards.size():
			var b := cards[k]
			var sel := k == selected
			b.set_pressed_no_signal(sel)
			var bg := Color(0.52, 0.31, 0.11) if sel else Color(0.17, 0.095, 0.045)
			var bd := UiStyle.GOLD if sel else UiStyle.OUTLINE
			for st: String in ["normal", "pressed", "hover", "hover_pressed"]:
				var sbx := StyleBoxFlat.new()
				sbx.bg_color = bg if st != "hover" or sel else Color(0.26, 0.15, 0.07)
				sbx.border_color = bd if st != "hover" or sel else UiStyle.GOLD_DIM
				sbx.set_border_width_all(3)
				sbx.set_corner_radius_all(9)
				b.add_theme_stylebox_override(st, sbx)
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			(b.get_meta("name_lbl") as Label).add_theme_color_override("font_color", UiStyle.GOLD if sel else UiStyle.INK)


## Interruttore a pillola: grigio scuro spento, oro acceso, con il pomello che scorre.
class Switch:
	extends Button
	var _t := 0.0

	func _init() -> void:
		toggle_mode = true
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(52, 28)
		toggled.connect(func(_on: bool): set_process(true))

	func _ready() -> void:
		_t = 1.0 if button_pressed else 0.0

	func _process(dt: float) -> void:
		var want := 1.0 if button_pressed else 0.0
		_t = move_toward(_t, want, dt * 8.0)
		queue_redraw()
		if is_equal_approx(_t, want):
			set_process(false)

	func _draw() -> void:
		var r := Rect2(Vector2(0, (size.y - 26) / 2.0), Vector2(52, 26))
		var off := Color(0.46, 0.38, 0.30)
		var bg := off.lerp(Color(0.78, 0.58, 0.24), _t)
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = UiStyle.OUTLINE if not is_hovered() else UiStyle.GOLD
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(13)
		draw_style_box(sb, r)
		var cx := lerpf(r.position.x + 13, r.end.x - 13, _t)
		draw_circle(Vector2(cx, r.get_center().y), 9.5, Color(0.15, 0.09, 0.04).lerp(Color(1, 0.95, 0.85), 0.25 + _t * 0.75))
