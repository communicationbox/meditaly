extends SceneTree
## Aggiornamenti: un server HTTP locale fa la parte del Release di GitHub.
##   godot --headless --path . -s tests/updater.gd
## Scarica il pacchetto nuovo e ne controlla lo sha256, ignora versioni vecchie e file guasti,
## chiede la versione completa se cambia il motore, e il menu mostra (e richiude) l'avviso.
## Il manifesto vale solo firmato: qui con una chiave fatta al volo (la vera privata non serve e non si
## tocca). boot.gd carica solo pacchetti col loro .ok e butta quello che ha fatto cadere il gioco.

const PORT := 27891

var fails := 0
var srv_dir := ""
var srv_pid := -1
var key: CryptoKey
var pub := ""
var Boot: GDScript = load("res://scripts/boot.gd")

func check(n: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "FAIL", n])
	if not ok:
		fails += 1

func _init() -> void:
	_run.call_deferred()


## Scrive il manifesto e la sua firma. sign: "ok", "none" (niente .sig), "tamper" (firma del manifesto
## prima di una modifica), "other" (firmato con un'altra chiave).
func _manifest(build: int, engine: String, sha: String, sign := "ok", extra := {}) -> void:
	var m := {"build": build, "engine": engine, "note": "Prova",
		"pck": {OS.get_name(): {"url": "http://127.0.0.1:%d/meditaly.pck" % PORT, "sha256": sha}}}
	m.merge(extra)
	var body := JSON.stringify(m).to_utf8_buffer()
	var k := key
	if sign == "other":
		k = Crypto.new().generate_rsa(2048)
	var sig := _sign(body, k)
	if sign == "tamper":
		body = JSON.stringify(m).replace("Prova", "Prov4").to_utf8_buffer()
	var f := FileAccess.open(srv_dir + "/aggiornamento.json", FileAccess.WRITE)
	f.store_buffer(body)
	f.close()
	DirAccess.remove_absolute(srv_dir + "/aggiornamento.json.sig")
	if sign != "none":
		f = FileAccess.open(srv_dir + "/aggiornamento.json.sig", FileAccess.WRITE)
		f.store_buffer(sig)
		f.close()


func _sign(data: PackedByteArray, k: CryptoKey) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return Crypto.new().sign(HashingContext.HASH_SHA256, h.finish(), k)


func _updater() -> Updater:
	var u := Updater.new()
	u.manifest_url = "http://127.0.0.1:%d/aggiornamento.json" % PORT
	u.public_key = pub
	return u


## Esegue un controllo e dice quali segnali sono arrivati (e lo stato finale).
func _check_once(u: Updater = null) -> Dictionary:
	var got := {}
	if u == null:
		u = _updater()
	u.update_ready.connect(func(b: int, _n: String): got.ready = b)
	u.full_needed.connect(func(b: int, p: String): got.full = b; got.page = p)
	root.add_child(u)
	await u.check()
	got.status = u.status
	u.queue_free()
	return got


func _wipe() -> void:
	var d := DirAccess.open(Updater.DIR)
	if d:
		for f in d.get_files():
			d.remove(f)


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _run() -> void:
	srv_dir = OS.get_cache_dir().path_join("meditaly_updater_test")
	DirAccess.make_dir_recursive_absolute(srv_dir)
	var pck := FileAccess.open(srv_dir + "/meditaly.pck", FileAccess.WRITE)
	pck.store_buffer("finto pacchetto".repeat(5000).to_utf8_buffer())
	pck.close()
	var sha := FileAccess.get_sha256(srv_dir + "/meditaly.pck")
	key = Crypto.new().generate_rsa(2048)
	pub = key.save_to_string(true)
	srv_pid = OS.create_process("python3", ["-m", "http.server", str(PORT), "--bind", "127.0.0.1", "--directory", srv_dir])
	await create_timer(1.5).timeout
	_wipe()
	var next := Version.build() + 1

	check("dall'editor non si aggiorna", not Updater.enabled())
	check("versione letta da version.txt", Version.build() > 0)
	check("la chiave pubblica nel codice si legge", CryptoKey.new().load_from_string(Updater.PUBLIC_KEY, true) == OK)
	_openssl_compat()

	_manifest(Version.build(), Updater.engine_version(), sha)
	var g := await _check_once()
	check("stessa versione: nessun avviso", not g.has("ready") and not g.has("full") and g.status == "uptodate")

	# firma: senza, manomessa o di un'altra chiave il manifesto non conta
	for s in ["none", "tamper", "other"]:
		_manifest(next, Updater.engine_version(), sha, s)
		g = await _check_once()
		check("firma «%s»: manifesto rifiutato, niente scaricato" % s,
			g.status == "rejected" and not g.has("ready") and not FileAccess.file_exists(Updater.pck_path(next)))
	var real := Updater.new()
	real.manifest_url = "http://127.0.0.1:%d/aggiornamento.json" % PORT
	_manifest(next, Updater.engine_version(), sha)
	g = await _check_once(real)  # chiave vera nel codice: la firma di prova non è sua
	check("firmato con la chiave di prova: la chiave vera lo rifiuta", g.status == "rejected")

	_manifest(next, Updater.engine_version(), "0".repeat(64))
	g = await _check_once()
	check("sha256 sbagliato: nessun avviso", not g.has("ready"))
	check("…e niente file a metà", not FileAccess.file_exists(Updater.pck_path(next)) and not FileAccess.file_exists(Updater.pck_path(next) + ".part"))

	_manifest(next, Updater.engine_version(), sha)
	var small := _updater()
	small.max_pck_bytes = 1000
	g = await _check_once(small)
	check("pacchetto oltre il limite: scartato", not g.has("ready") and not FileAccess.file_exists(Updater.pck_path(next)) and not FileAccess.file_exists(Updater.pck_path(next) + ".part"))

	_manifest(next, "3.0.0", sha)
	g = await _check_once()
	check("motore diverso: serve la versione completa", g.get("full", 0) == next and not g.has("ready"))
	check("…senza «completa» si apre l'ultimo Release", g.get("page", "") == "https://github.com/%s/releases/latest" % Version.REPO)
	var page := "https://github.com/%s/releases/tag/b3" % Version.REPO
	_manifest(next, "3.0.0", sha, "ok", {"completa": {"tag": "b3", "url": page}})
	g = await _check_once()
	check("«Scarica» porta all'ultimo Release con le build intere", g.get("page", "") == page)
	_manifest(next, "3.0.0", sha, "ok", {"completa": {"tag": "x", "url": "https://esempio.it/gioco"}})
	g = await _check_once()
	check("«completa» fuori dal repo: ignorato", g.get("page", "") == "https://github.com/%s/releases/latest" % Version.REPO)

	_manifest(next, Updater.engine_version(), sha)
	g = await _check_once()
	check("firma valida, versione nuova: pronta", g.get("ready", 0) == next)
	check("pacchetto scaricato e integro", FileAccess.get_sha256(Updater.pck_path(next)) == sha)
	check("accanto il .ok con lo sha256", FileAccess.get_file_as_string(Updater.pck_path(next) + ".ok") == sha)
	check("all'avvio si sceglie il pacchetto nuovo", Updater.newest_downloaded() == Updater.pck_path(next))
	g = await _check_once()
	check("già scaricato: avviso subito", g.get("ready", 0) == next)

	await _boot_checks(next, sha)

	# i pacchetti più vecchi di questa versione si cancellano
	var old := Updater.pck_path(Version.build() - 1)
	_write(old, "vecchio")
	_write(old + ".ok", "x")
	Updater.newest_downloaded()
	check("pacchetto vecchio cancellato", not FileAccess.file_exists(old) and not FileAccess.file_exists(old + ".ok"))

	await _menu_checks(next, sha)


## boot.gd: .ok, sha256 ricalcolato e sentinella anti-caduta.
func _boot_checks(next: int, sha: String) -> void:
	var p := Updater.pck_path(next)
	check("boot: niente pacchetti più nuovi di questa versione", Boot.choose_pack(next) == "")
	check("boot: carica il pacchetto verificato", Boot.choose_pack(Version.build()) == p)
	check("boot: lascia la sentinella «provo b%d»" % next, FileAccess.get_file_as_string(Boot.SENTINEL) == "provo b%d" % next)
	Updater.mark_ok()
	check("menu pronto: sentinella tolta", not FileAccess.file_exists(Boot.SENTINEL))
	check("boot: dopo un avvio riuscito lo ricarica", Boot.choose_pack(Version.build()) == p)
	# il gioco cade prima del menu: niente mark_ok
	check("boot: dopo una caduta parte con i contenuti dell'app", Boot.choose_pack(Version.build()) == "")
	check("…il pacchetto caduto è cancellato, la sentinella pure",
		not FileAccess.file_exists(p) and not FileAccess.file_exists(p + ".ok") and not FileAccess.file_exists(Boot.SENTINEL))
	check("…e il suo sha256 è fra gli scartati", sha in FileAccess.get_file_as_string(Boot.REJECTED))
	check("boot: all'avvio dopo non resta niente da caricare", Boot.choose_pack(Version.build()) == "")
	_manifest(next, Updater.engine_version(), sha)
	var g: Dictionary = await _check_once()
	check("lo stesso pacchetto non si riscarica", g.status == "broken" and not FileAccess.file_exists(p))
	DirAccess.remove_absolute(Boot.REJECTED)
	g = await _check_once()
	check("tolto dagli scartati si riscarica", g.get("ready", 0) == next)

	# .ok che non torna col file (o file senza .ok): non si carica
	_write(p + ".ok", "f".repeat(64))
	check("boot: .ok diverso dal file, rifiutato", Boot.choose_pack(Version.build()) == "" and not FileAccess.file_exists(p))
	check("…e nessuna sentinella", not FileAccess.file_exists(Boot.SENTINEL))
	_write(p, "messo lì da qualcun altro")
	check("boot: pacchetto senza .ok, ignorato", Boot.choose_pack(Version.build()) == "")
	check("Updater: senza .ok non è «scaricato»", Updater.newest_downloaded() == "")
	DirAccess.remove_absolute(p)
	# torna come prima per il resto dei test
	_manifest(next, Updater.engine_version(), sha)
	await _check_once()


## La firma di `openssl dgst -sha256 -sign` (quella dello script di pubblicazione) passa in Godot.
func _openssl_compat() -> void:
	var dir := OS.get_cache_dir().path_join("meditaly_updater_test_key")
	DirAccess.make_dir_recursive_absolute(dir)
	key.save(dir + "/k.pem")
	_write(dir + "/m.json", "{\"build\": 1}")
	var out := []
	var rc := OS.execute("openssl", ["dgst", "-sha256", "-sign", dir + "/k.pem", "-out", dir + "/m.sig", dir + "/m.json"], out, true)
	if rc != 0:
		print("SALTO firma openssl: %s" % "".join(out))
	else:
		var ok := Updater.verify(FileAccess.get_file_as_bytes(dir + "/m.json"), FileAccess.get_file_as_bytes(dir + "/m.sig"), pub)
		check("firma fatta da openssl: Godot la verifica", ok)
	for f in ["k.pem", "m.json", "m.sig"]:
		DirAccess.remove_absolute(dir + "/" + f)


## il riquadro nel menu: versione, «Cerca aggiornamenti», download e riavvio da solo
func _menu_checks(next: int, sha: String) -> void:
	_wipe()
	root.size = Vector2i(1600, 900)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await create_timer(0.3).timeout
	var u: Updater = main.updater
	u.manifest_url = "http://127.0.0.1:%d/aggiornamento.json" % PORT
	u.public_key = pub
	var restarted := [false]
	u.restart_hook = func(): restarted[0] = true
	var box := _box(main)
	check("il menu ha il riquadro della versione", box != null)
	if box == null:
		_end()
		return
	await process_frame
	check("mostra la versione", box.title.text == "Versione %d" % Version.build())
	check("pulsante «Cerca aggiornamenti»", box.btn.text == "Cerca aggiornamenti" and not box.btn.disabled)
	_manifest(Version.build(), Updater.engine_version(), sha)
	box.btn.pressed.emit()
	await _settle(u)
	check("già aggiornato: lo dice", box.info.text == "Hai l'ultima versione." and not restarted[0])
	_manifest(next, Updater.engine_version(), sha, "tamper")
	box.btn.pressed.emit()
	await _settle(u)
	await _frames()
	check("firma non valida: lo dice e non riavvia", u.status == "rejected" and box.info.text.contains("firma") and not restarted[0])
	_manifest(next, Updater.engine_version(), sha)
	box.btn.pressed.emit()
	await _settle(u)
	check("pulsante: scarica e riavvia da solo", restarted[0] and FileAccess.get_sha256(Updater.pck_path(next)) == sha)
	# il controllo d'avvio invece non riavvia: propone «Aggiorna ora»
	restarted[0] = false
	u.status = ""
	await u.check()
	await _frames()
	check("controllo d'avvio: «Aggiorna ora», senza riavviare", box.btn.text == "Aggiorna ora" and box.title.text == "Versione %d pronta" % next and not restarted[0])
	box.btn.pressed.emit()
	check("«Aggiorna ora» riavvia", restarted[0])
	u.status = "ready"
	main.back_to_menu()
	await create_timer(0.2).timeout
	box = _box(main)
	check("tornando al menu il riquadro ricorda l'aggiornamento", box != null and box.btn.text == "Aggiorna ora")
	_manifest(next + 1, "3.0.0", sha)
	u.status = ""
	await u.check(true)
	await _frames()
	check("motore diverso: «Scarica», niente riavvio", box != null and box.btn.text == "Scarica" and u.status == "full")
	_manifest(next, Updater.engine_version(), sha)
	OS.kill(srv_pid)
	u.status = ""
	_wipe()
	await u.check(true)
	await _frames()
	check("senza rete: lo dice e si può riprovare", box != null and u.status == "failed" and not box.btn.disabled)
	_end()


func _box(main: Node) -> UpdateNotice:
	var l: Array = main.menu.find_children("", "UpdateNotice", true, false)
	return l[0] if l.size() == 1 else null


func _settle(u: Updater) -> void:
	await process_frame
	var t := Time.get_ticks_msec()
	while u.status in ["checking", "downloading"] and Time.get_ticks_msec() - t < 20000:
		await process_frame
	await process_frame


## process_frame arriva prima del _process dei nodi: con due il riquadro ha già ridisegnato
func _frames() -> void:
	await process_frame
	await process_frame


func _end() -> void:
	_wipe()
	OS.kill(srv_pid)
	Boot = null
	print("FAIL: %d" % fails if fails else "TUTTO OK")
	quit(1 if fails else 0)
