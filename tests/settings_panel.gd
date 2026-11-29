extends SceneTree
## Il pannello delle impostazioni si costruisce senza errori, i cursori salvano e i tasti si cambiano
## (scambio fra comandi, tasti riservati rifiutati, «Come prima»). Senza finestra.
##   "$GODOT" --headless --path . -s tests/settings_panel.gd

var fails := 0


func check(what: String, ok: bool) -> void:
	print(("OK   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _init() -> void:
	Settings.PATH = "user://prova_impostazioni.cfg"  # i progressi veri di chi gioca restano intatti
	_run.call_deferred()


func press(k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = true
	root.push_input(e)


func _run() -> void:
	Settings.reset_keys()
	Settings.apply()
	var p := Settings.SettingsPanel.new()
	root.add_child(p)
	await process_frame
	await process_frame
	check("il pannello ha la sezione dei tasti", p._key_btns.size() == Settings.KEY_ACTIONS.size())
	check("i bus Musica ed Effetti esistono", AudioServer.get_bus_index(Settings.BUS_MUSIC) > 0 and AudioServer.get_bus_index(Settings.BUS_SFX) > 0)

	# Parmigiano su Y: il tasto si cambia
	p._listen("power0")
	press(KEY_Y)
	await process_frame
	check("Parmigiano ora sta su Y", Settings.key_of("power0") == KEY_Y)
	Controller.reload_keys()
	check("il controllo legge il tasto nuovo", Controller.POWER_KEYS[0] == KEY_Y)

	# X è del Vino: Parmigiano su X, il Vino prende Y
	p._listen("power0")
	press(KEY_X)
	await process_frame
	check("tasto già usato: i due comandi si scambiano", Settings.key_of("power0") == KEY_X and Settings.key_of("power1") == KEY_Y)

	# W serve alla vista: rifiutato
	p._listen("army")
	press(KEY_W)
	await process_frame
	check("un tasto della vista non si assegna", Settings.key_of("army") == KEY_T)

	# Esc mentre aspetta: resta com'era e il pannello non si chiude
	var closed := [false]
	p.closed.connect(func() -> void: closed[0] = true)
	p._listen("army")
	press(KEY_ESCAPE)
	await process_frame
	check("Esc mentre aspetta lascia il tasto com'era", Settings.key_of("army") == KEY_T and not closed[0])

	# salvato e riletto
	Settings._loaded = false
	Settings.keys.clear()
	Settings.load_all()
	check("i tasti cambiati si ritrovano dopo il salvataggio", Settings.key_of("power0") == KEY_X)

	Settings.reset_keys()
	Controller.reload_keys()
	check("«Come prima» rimette Z", Settings.key_of("power0") == KEY_Z and Controller.POWER_KEYS[0] == KEY_Z)
	Settings.save_all()

	print("FINE: %d errori" % fails)
	quit(mini(fails, 1))
